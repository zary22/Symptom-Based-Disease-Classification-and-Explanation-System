"""
Pydantic schemas for API request / response validation.

These models enforce strict typing, provide auto-documentation
in Swagger UI, and ensure backward compatibility with the
existing Flutter mobile application.
"""

from __future__ import annotations

from typing import Dict, List, Optional

from pydantic import BaseModel, Field, model_validator


# ── Request Models ─────────────────────────────────────────────────────


class PredictRequest(BaseModel):
    """
    Prediction request — supports both symptom-list and free-text input.

    At least one of `symptoms` or `symptoms_text` must be provided.
    If both are provided, they are merged.
    """

    symptoms: Optional[List[str]] = Field(
        default=None,
        description='List of symptom identifiers, e.g. ["headache", "fever"]',
        json_schema_extra={"example": ["headache", "fever", "nausea"]},
    )
    symptoms_text: Optional[str] = Field(
        default=None,
        description="Free-text symptom description",
        json_schema_extra={
            "example": "I have a severe headache and high fever with nausea"
        },
    )
    enable_shap: bool = Field(
        default=False,
        description="Enable full SHAP analysis (slower, ~3-5 seconds extra)",
    )

    @model_validator(mode="after")
    def validate_at_least_one_input(self) -> "PredictRequest":
        if not self.symptoms and not self.symptoms_text:
            raise ValueError(
                "At least one of 'symptoms' (list) or 'symptoms_text' (string) "
                "must be provided."
            )
        return self


# ── Response Models ────────────────────────────────────────────────────


class PredictionResult(BaseModel):
    """A single disease prediction with confidence score."""

    disease: str = Field(description="Predicted disease name")
    confidence: float = Field(description="Prediction probability (0-1)")


class MedicalAdvice(BaseModel):
    """Medical advice for a predicted disease."""

    precautions: List[str] = Field(description="Recommended precautions")
    doctor: str = Field(description="Recommended specialist type")


class ModelInfo(BaseModel):
    """Metadata about the model used for prediction."""

    name: str = Field(description="Model name")
    version: str = Field(description="API version")


class PredictResponse(BaseModel):
    """
    Full prediction response.

    Backward-compatible keys (Flutter app uses these):
      - predicted_disease, confidence
      - shap_explanation, lime_explanation
      - medical_advice, written_explanation

    New keys:
      - top_predictions, attention_explanation
      - integrated_gradients_explanation
      - matched_symptoms, model_info
    """

    # ── Backward-compatible fields ─────────────────────────────────────
    predicted_disease: str = Field(description="Top predicted disease")
    confidence: float = Field(description="Top prediction confidence (0-1)")
    shap_explanation: Dict[str, float] = Field(
        default_factory=dict,
        description="Symptom → importance score (attention-based by default)",
    )
    lime_explanation: Dict[str, float] = Field(
        default_factory=dict,
        description="Symptom → importance score (Integrated Gradients based)",
    )
    medical_advice: MedicalAdvice = Field(
        description="Precautions and recommended doctor"
    )
    written_explanation: str = Field(
        description="Human-readable AI explanation"
    )

    # ── New fields ─────────────────────────────────────────────────────
    top_predictions: List[PredictionResult] = Field(
        default_factory=list,
        description="Top-K disease predictions with probabilities",
    )
    attention_explanation: Dict[str, float] = Field(
        default_factory=dict,
        description="Attention-based symptom importance scores",
    )
    integrated_gradients_explanation: Dict[str, float] = Field(
        default_factory=dict,
        description="Integrated Gradients attribution scores",
    )
    matched_symptoms: List[str] = Field(
        default_factory=list,
        description="Symptoms recognised from input",
    )
    model_info: ModelInfo = Field(description="Model metadata")


# ── Health Endpoint ────────────────────────────────────────────────────


class HealthResponse(BaseModel):
    """Response for the GET /health endpoint."""

    status: str = Field(description="Server status")
    model_loaded: bool = Field(description="Whether the ML model is loaded")
    version: str = Field(description="API version")
    uptime_seconds: float = Field(description="Server uptime in seconds")


# ── Symptoms Endpoint ─────────────────────────────────────────────────


class SymptomsResponse(BaseModel):
    """Response for the GET /symptoms endpoint."""

    symptoms: List[str] = Field(description="List of all known symptoms")
    count: int = Field(description="Total number of symptoms")
