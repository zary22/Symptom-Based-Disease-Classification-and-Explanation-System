"""
Application configuration loaded from environment variables / .env file.

Uses pydantic-settings for type-safe, validated configuration with
automatic .env file loading.
"""

from __future__ import annotations

import os
from functools import lru_cache
from typing import List

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """
    Central configuration for the Health AI backend.
    Values are loaded from .env file or environment variables.
    """

    model_config = SettingsConfigDict(
        env_file=os.path.join(os.path.dirname(__file__), "..", "..", ".env"),
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    # ── Application ────────────────────────────────────────────────────
    APP_NAME: str = "Health AI API"
    APP_VERSION: str = "2.0.0"
    APP_DESCRIPTION: str = "Disease Prediction Using Explainable AI (XAI)"
    DEBUG: bool = False

    # ── Server ─────────────────────────────────────────────────────────
    HOST: str = "0.0.0.0"
    PORT: int = 8001

    # ── Model ──────────────────────────────────────────────────────────
    MODEL_PATH: str = "model/biobert_finetuned"
    BASE_MODEL_NAME: str = "emilyalsentzer/Bio_ClinicalBERT"
    MAX_INPUT_LENGTH: int = 256
    TOP_K_PREDICTIONS: int = 3

    # ── XAI ────────────────────────────────────────────────────────────
    ENABLE_SHAP: bool = False  # Disabled by default (slow ~3-5s)
    ENABLE_INTEGRATED_GRADIENTS: bool = True
    ENABLE_ATTENTION: bool = True

    # ── CORS ───────────────────────────────────────────────────────────
    CORS_ORIGINS: List[str] = ["*"]

    # ── Logging ────────────────────────────────────────────────────────
    LOG_LEVEL: str = "INFO"
    LOG_FILE: str = "logs/health_ai.log"


@lru_cache()
def get_settings() -> Settings:
    """Return a cached singleton Settings instance."""
    return Settings()
