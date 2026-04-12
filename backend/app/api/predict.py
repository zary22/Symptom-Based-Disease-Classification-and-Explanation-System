"""
POST /predict — Disease prediction endpoint.

Accepts symptom input in two formats:
  1. Symptom list:  {"symptoms": ["headache", "fever"]}
  2. Free text:     {"symptoms_text": "I have headache and fever"}
  3. Both combined.

Returns predicted disease, confidence, XAI explanations, and medical advice.
"""

from __future__ import annotations

from fastapi import APIRouter, HTTPException

from app.core.logging_config import get_logger
from app.ml.model_manager import model_manager
from app.models.schemas import PredictRequest, PredictResponse
from app.services.prediction import predict_disease

logger = get_logger("api.predict")

router = APIRouter()


@router.post(
    "/predict",
    response_model=PredictResponse,
    summary="Predict disease from symptoms",
    description=(
        "Submit symptoms via a structured list, free text, or both. "
        "Returns the predicted disease, confidence score, XAI explanations, "
        "medical advice, and a human-readable explanation."
    ),
    responses={
        200: {"description": "Successful prediction"},
        400: {"description": "Invalid input"},
        503: {"description": "Model not loaded"},
    },
)
async def predict(request: PredictRequest) -> PredictResponse:
    """Run the full prediction pipeline."""

    # Verify model is loaded
    if not model_manager.is_loaded:
        raise HTTPException(
            status_code=503,
            detail=(
                "Model is not loaded. Please ensure the model has been "
                "fine-tuned and the server has started correctly."
            ),
        )

    try:
        logger.info(
            f"Prediction request: "
            f"symptoms={request.symptoms}, "
            f"text={'yes' if request.symptoms_text else 'no'}, "
            f"shap={request.enable_shap}"
        )

        response = await predict_disease(
            symptoms=request.symptoms,
            symptoms_text=request.symptoms_text,
            enable_shap=request.enable_shap,
        )

        logger.info(
            f"Prediction result: {response.predicted_disease} "
            f"({response.confidence:.2%})"
        )

        return response

    except ValueError as e:
        logger.warning(f"Validation error: {e}")
        raise HTTPException(status_code=400, detail=str(e))

    except Exception as e:
        logger.error(f"Prediction failed: {e}", exc_info=True)
        raise HTTPException(
            status_code=500,
            detail=f"Prediction failed: {str(e)}",
        )
