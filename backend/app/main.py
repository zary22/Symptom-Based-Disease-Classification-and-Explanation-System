"""
Health AI Backend v2 — FastAPI Application Entry Point.

This module creates the FastAPI application with:
  - Lifespan events (model loading at startup)
  - CORS middleware for Flutter app
  - Request logging middleware
  - All API routers registered
  - Global exception handlers
"""

from __future__ import annotations

import time
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.api import health, predict, symptoms
from app.core.config import get_settings
from app.core.logging_config import get_logger, setup_logging
from app.ml.model_manager import model_manager

# ── Initialise logging ─────────────────────────────────────────────────
setup_logging()
logger = get_logger("main")


# ── Lifespan: startup / shutdown ───────────────────────────────────────

@asynccontextmanager
async def lifespan(app: FastAPI):
    """
    Application lifespan events.

    Startup : Load the ML model once.
    Shutdown: Cleanup resources.
    """
    # ── Startup ────────────────────────────────────────────────────────
    logger.info("=" * 60)
    logger.info("  Health AI Backend v2 — Starting up")
    logger.info("=" * 60)

    try:
        model_manager.load()
        logger.info("  [OK]  Model loaded successfully")
    except FileNotFoundError as e:
        logger.error(f"  [WARN]  Model not found: {e}")
        logger.error(
            "  Run 'python scripts/train_biobert.py' to fine-tune the model."
        )
        # Don't crash — the server will still start, but /predict will
        # return 503 until the model is available
    except Exception as e:
        logger.error(f"  [FAIL]  Model loading failed: {e}", exc_info=True)

    yield

    # ── Shutdown ───────────────────────────────────────────────────────
    logger.info("Health AI Backend v2 — Shutting down")


# ── Create FastAPI app ─────────────────────────────────────────────────

settings = get_settings()

app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    description=settings.APP_DESCRIPTION,
    docs_url="/docs",
    redoc_url="/redoc",
    lifespan=lifespan,
)


# ── CORS Middleware (Flutter app) ──────────────────────────────────────

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ── Request Logging Middleware ─────────────────────────────────────────

@app.middleware("http")
async def log_requests(request: Request, call_next):
    """Log every incoming request with method, path, and response time."""
    start = time.time()
    response = await call_next(request)
    duration = (time.time() - start) * 1000  # milliseconds

    logger.info(
        f"{request.method} {request.url.path} -> "
        f"{response.status_code} ({duration:.0f}ms)"
    )
    return response


# ── Global Exception Handlers ─────────────────────────────────────────

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    """Catch-all exception handler to prevent raw 500 errors."""
    logger.error(
        f"Unhandled exception on {request.method} {request.url.path}: {exc}",
        exc_info=True,
    )
    return JSONResponse(
        status_code=500,
        content={
            "error": "Internal server error",
            "detail": str(exc) if settings.DEBUG else "An unexpected error occurred.",
        },
    )


# ── Register Routers ──────────────────────────────────────────────────

app.include_router(health.router, tags=["Health"])
app.include_router(predict.router, tags=["Prediction"])
app.include_router(symptoms.router, tags=["Symptoms"])
