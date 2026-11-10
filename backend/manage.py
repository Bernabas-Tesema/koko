#!/usr/bin/env python
import os
import sys
from pathlib import Path


def _ensure_project_venv():
    """Fail fast if someone runs manage.py with system Python instead of .venv."""
    try:
        import environ  # noqa: F401
    except ImportError as exc:
        root = Path(__file__).resolve().parent
        venv_python = root / ".venv" / "Scripts" / "python.exe"
        if not venv_python.exists():
            venv_python = root / ".venv" / "bin" / "python"
        hint = (
            f'"{venv_python}" manage.py …'
            if venv_python.exists()
            else r".\.venv\Scripts\Activate.ps1   then   python manage.py …"
        )
        raise SystemExit(
            "Missing project packages (e.g. django-environ).\n"
            "You are not using the backend virtualenv.\n\n"
            f"  {hint}\n"
        ) from exc


def main():
    os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.development")
    _ensure_project_venv()
    try:
        from django.core.management import execute_from_command_line
    except ImportError as exc:
        raise ImportError(
            "Couldn't import Django. Activate .venv and install requirements."
        ) from exc
    execute_from_command_line(sys.argv)


if __name__ == "__main__":
    main()
