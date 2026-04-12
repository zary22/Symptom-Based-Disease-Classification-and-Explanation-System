"""
Explanation writer — generates human-readable plain-English
explanations of the AI prediction for non-medical users.

Backward-compatible with the existing Flutter `_writtenExplanationCard()`.
"""

from __future__ import annotations

from typing import Dict, List

from app.core.logging_config import get_logger

logger = get_logger("services.explanation_writer")


def generate_written_explanation(
    disease: str,
    symptoms: List[str],
    xai_scores: Dict[str, float],
    confidence: float,
    doctor: str,
) -> str:
    """
    Generate a 3-5 sentence plain-English explanation of the prediction.

    Parameters
    ----------
    disease    : Predicted disease name.
    symptoms   : List of matched symptom identifiers.
    xai_scores : {symptom/token: importance_score} from XAI analysis.
    confidence : Prediction probability (0-1).
    doctor     : Recommended specialist type.

    Returns
    -------
    Human-readable explanation string.
    """

    # ── 1. Sort symptoms by XAI importance ─────────────────────────────
    sorted_scores = sorted(
        xai_scores.items(), key=lambda x: abs(x[1]), reverse=True
    )

    # ── 2. Readable symptom names ──────────────────────────────────────
    def readable(s: str) -> str:
        return s.replace("_", " ").strip()

    # ── 3. Confidence wording ──────────────────────────────────────────
    if confidence >= 0.85:
        conf_word = "very high"
    elif confidence >= 0.70:
        conf_word = "high"
    elif confidence >= 0.50:
        conf_word = "moderate"
    else:
        conf_word = "low"

    # ── 4. Top contributing factors ────────────────────────────────────
    top_factors = [readable(s) for s, _ in sorted_scores[:3]]

    if len(top_factors) == 0:
        key_part = "the reported symptoms"
    elif len(top_factors) == 1:
        key_part = f"the symptom of {top_factors[0]}"
    elif len(top_factors) == 2:
        key_part = f"the symptoms of {top_factors[0]} and {top_factors[1]}"
    else:
        key_part = (
            f"the symptoms of {top_factors[0]}, {top_factors[1]}, "
            f"and {top_factors[2]}"
        )

    # ── 5. Supporting symptoms ─────────────────────────────────────────
    supporting = [readable(s) for s, _ in sorted_scores[3:6]]
    support_sentence = ""
    if supporting:
        support_sentence = (
            f"Additional factors such as {', '.join(supporting)} "
            f"further supported this diagnosis. "
        )

    # ── 6. Symptom count ──────────────────────────────────────────────
    symptom_count = len(symptoms) if symptoms else len(xai_scores)
    symptom_plural = "symptom" if symptom_count == 1 else "symptoms"

    # ── 7. XAI method credit ──────────────────────────────────────────
    xai_method = (
        "The AI model used attention-based analysis and integrated gradients "
        "to determine which symptoms most strongly influenced the prediction."
    )

    # ── 8. Build explanation ──────────────────────────────────────────
    explanation = (
        f"Based on the {symptom_count} {symptom_plural} you reported, "
        f"the AI model predicted {disease} with {conf_word} confidence "
        f"({confidence * 100:.1f}%). "
        f"The prediction was primarily driven by {key_part}, which are "
        f"strongly associated with {disease} according to the "
        f"Bio_ClinicalBERT model. "
        f"{support_sentence}"
        f"{xai_method} "
        f"We recommend consulting a {doctor} for a proper clinical "
        f"examination and confirmation of this AI-generated prediction."
    )

    return explanation
