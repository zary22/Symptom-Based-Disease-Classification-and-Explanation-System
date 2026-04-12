"""
Structured logging configuration.

Sets up console + rotating file logging with a clean format that
includes timestamp, level, and module name.
"""

from __future__ import annotations

import logging
import os
import sys
from logging.handlers import RotatingFileHandler

from app.core.config import get_settings


def setup_logging() -> logging.Logger:
    """
    Configure and return the root application logger.

    - Console handler  : always enabled, coloured output
    - File handler     : rotating file (5 MB × 3 backups)
    """
    settings = get_settings()

    # ── Create log directory ───────────────────────────────────────────
    log_dir = os.path.dirname(settings.LOG_FILE)
    if log_dir:
        os.makedirs(log_dir, exist_ok=True)

    # ── Formatter ──────────────────────────────────────────────────────
    fmt = logging.Formatter(
        fmt="%(asctime)s | %(levelname)-8s | %(name)-25s | %(message)s",
        datefmt="%Y-%m-%d %H:%M:%S",
    )

    # ── Console handler ────────────────────────────────────────────────
    console_handler = logging.StreamHandler(sys.stdout)
    console_handler.setFormatter(fmt)

    # ── File handler ───────────────────────────────────────────────────
    file_handler = RotatingFileHandler(
        settings.LOG_FILE,
        maxBytes=5 * 1024 * 1024,  # 5 MB
        backupCount=3,
        encoding="utf-8",
    )
    file_handler.setFormatter(fmt)

    # ── Root logger ────────────────────────────────────────────────────
    logger = logging.getLogger("health_ai")
    logger.setLevel(getattr(logging, settings.LOG_LEVEL.upper(), logging.INFO))
    logger.addHandler(console_handler)
    logger.addHandler(file_handler)

    # Silence noisy third-party loggers
    logging.getLogger("uvicorn.access").setLevel(logging.WARNING)
    logging.getLogger("transformers").setLevel(logging.WARNING)

    return logger


def get_logger(name: str) -> logging.Logger:
    """Return a child logger under the health_ai namespace."""
    return logging.getLogger(f"health_ai.{name}")
