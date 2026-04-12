"""
Prediction service — orchestrates the full prediction pipeline.

Connects preprocessing → model inference → XAI → explanation generation
into a single clean entry point for the API layer.
"""

from __future__ import annotations

from typing import Any, Dict, List, Optional

from app.core.config import get_settings
from app.core.logging_config import get_logger
from app.core.medical_knowledge import get_medical_advice
from app.ml.model_manager import model_manager
from app.models.schemas import (
    MedicalAdvice,
    ModelInfo,
    PredictResponse,
    PredictionResult,
)
from app.services.explainability import explain
from app.services.explanation_writer import generate_written_explanation
from app.services.preprocessing import preprocess

logger = get_logger("services.prediction")


async def predict_disease(
    symptoms: Optional[List[str]] = None,
    symptoms_text: Optional[str] = None,
    enable_shap: bool = False,
) -> PredictResponse:
    """
    Full prediction pipeline:
      1. Preprocess input (dual format)
      2. Run model inference (top-K predictions)
      3. Generate XAI explanations
      4. Build human-readable explanation
      5. Fetch medical advice
      6. Assemble response

    Parameters
    ----------
    symptoms     : Optional list of symptom identifiers.
    symptoms_text: Optional free-text symptom description.
    enable_shap  : Whether to run full SHAP (slow).

    Returns
    -------
    PredictResponse with all fields populated.
    """
    settings = get_settings()

    # ── 1. Preprocess ──────────────────────────────────────────────────
    logger.info("Starting prediction pipeline")
    processed_text, matched_symptoms = preprocess(
        symptoms=symptoms,
        symptoms_text=symptoms_text,
        known_symptoms=model_manager.symptom_list,
    )
    logger.info(f"  Preprocessed text: '{processed_text[:80]}…'")

    # ── 2. Model Inference ─────────────────────────────────────────────
    top_k = settings.TOP_K_PREDICTIONS
    predictions = model_manager.predict(processed_text, top_k=top_k)

    top_disease = predictions[0]["disease"]
    top_confidence = predictions[0]["confidence"]
    logger.info(
        f"  Prediction: {top_disease} ({top_confidence:.2%})"
    )

    top_predictions = [
        PredictionResult(disease=p["disease"], confidence=p["confidence"])
        for p in predictions
    ]

    # ── 3. XAI Explanations ────────────────────────────────────────────
    xai_results = explain(
        text=processed_text,
        predicted_class=model_manager.label2id.get(top_disease, 0),
        enable_shap=enable_shap or settings.ENABLE_SHAP,
        enable_ig=settings.ENABLE_INTEGRATED_GRADIENTS,
        enable_attention=settings.ENABLE_ATTENTION,
    )

    attention_scores = xai_results.get("attention", {})
    ig_scores = xai_results.get("integrated_gradients", {})
    shap_scores = xai_results.get("shap", {})

    # For backward compatibility:
    # - shap_explanation  → attention scores (fast, always available)
    # - lime_explanation  → integrated gradients scores
    backward_shap = shap_scores if shap_scores else attention_scores
    backward_lime = ig_scores

    # ── 4. Medical Advice ──────────────────────────────────────────────
    advice_data = get_medical_advice(top_disease)
    medical_advice = MedicalAdvice(
        precautions=advice_data["precautions"],
        doctor=advice_data["doctor"],
    )

    # ── 5. Written Explanation ─────────────────────────────────────────
    # Use the best available XAI scores for the explanation
    best_scores = attention_scores or ig_scores or shap_scores
    written = generate_written_explanation(
        disease=top_disease,
        symptoms=matched_symptoms,
        xai_scores=best_scores,
        confidence=top_confidence,
        doctor=medical_advice.doctor,
    )

    # ── 6. Assemble Response ───────────────────────────────────────────
    response = PredictResponse(
        predicted_disease=top_disease,
        confidence=top_confidence,
        top_predictions=top_predictions,
        shap_explanation=backward_shap,
        lime_explanation=backward_lime,
        attention_explanation=attention_scores,
        integrated_gradients_explanation=ig_scores,
        medical_advice=medical_advice,
        written_explanation=written,
        matched_symptoms=matched_symptoms,
        model_info=ModelInfo(
            name=model_manager.model_name or "Bio_ClinicalBERT",
            version=settings.APP_VERSION,
        ),
    )

    logger.info("  [OK]  Prediction pipeline complete")
    return response
