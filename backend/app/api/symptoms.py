"""
GET /symptoms — Returns the list of all known symptoms.

Used by the Flutter app to populate the symptom selection UI.
Backward-compatible with the existing Flutter `getSymptoms()` method.
"""

from __future__ import annotations

from fastapi import APIRouter, HTTPException

from app.core.logging_config import get_logger
from app.ml.model_manager import model_manager
from app.models.schemas import SymptomsResponse

logger = get_logger("api.symptoms")

router = APIRouter()


@router.get(
    "/symptoms",
    response_model=SymptomsResponse,
    summary="Get all known symptoms",
    description=(
        "Returns the complete list of symptoms the model was trained on. "
        "Used by the mobile app for the symptom selection interface."
    ),
)
async def get_symptoms() -> SymptomsResponse:
    """Return the full symptom list."""

    if not model_manager.is_loaded:
        raise HTTPException(
            status_code=503,
            detail="Model not loaded — symptom list unavailable.",
        )

    symptoms = model_manager.symptom_list

    if not symptoms:
        logger.warning("Symptom list is empty")
        raise HTTPException(
            status_code=404,
            detail="Symptom list not found in model artifacts.",
        )

    return SymptomsResponse(
        symptoms=symptoms,
        count=len(symptoms),
    )
