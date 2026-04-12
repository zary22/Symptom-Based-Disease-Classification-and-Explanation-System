"""
Health AI Backend v2 — Server Launcher.

Starts the FastAPI application with uvicorn using settings from .env.

Usage:
    python run.py
"""

import uvicorn
from app.core.config import get_settings


def main():
    settings = get_settings()

    local_url = f"http://localhost:{settings.PORT}"
    print("=" * 60)
    print(f"  {settings.APP_NAME} v{settings.APP_VERSION}")
    print(f"  Binding to   : http://{settings.HOST}:{settings.PORT}")
    print(f"  Local URL   : {local_url}")
    print(f"  Swagger docs: {local_url}/docs")
    print("=" * 60)

    try:
        uvicorn.run(
            "app.main:app",
            host=settings.HOST,
            port=settings.PORT,
            reload=settings.DEBUG,
            log_level=settings.LOG_LEVEL.lower(),
        )
    except OSError as exc:
        if getattr(exc, "errno", None) == 10048:
            print(f"ERROR: Port {settings.PORT} is already in use.")
            print("Stop the process using this port or update PORT in backend/.env.")
            print(f"If the backend is already running, open {local_url}/docs instead.")
            raise
        raise


if __name__ == "__main__":
    main()
