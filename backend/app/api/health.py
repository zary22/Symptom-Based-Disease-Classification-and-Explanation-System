"""
GET /health — Health check endpoint.

Returns server status, model loading state, version, and uptime.
Useful for monitoring and Flutter app connectivity checks.
"""

from __future__ import annotations

import time

from fastapi import APIRouter

from app.core.config import get_settings
from app.ml.model_manager import model_manager
from app.models.schemas import HealthResponse

router = APIRouter()

# Track server start time
_start_time = time.time()


@router.get(
    "/health",
    response_model=HealthResponse,
    summary="Health check",
    description="Check if the server is running and the model is loaded.",
)
async def health_check() -> HealthResponse:
    """Return server health status."""
    settings = get_settings()
    return HealthResponse(
        status="healthy" if model_manager.is_loaded else "degraded",
        model_loaded=model_manager.is_loaded,
        version=settings.APP_VERSION,
        uptime_seconds=round(time.time() - _start_time, 1),
    )


# Also register at root "/" for backward compatibility
@router.get(
    "/",
    summary="Root health check",
    description="Simple root endpoint — confirms the API is running.",
)
async def root():
    """Root endpoint for quick connectivity checks."""
    return {
        "message": "Health AI API v2 is running ✅",
        "docs": "/docs",
        "health": "/health",
    }
