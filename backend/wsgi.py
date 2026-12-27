"""Production WSGI entry point for Gunicorn / Google Cloud Run."""

import sys

# Minimal Cloud Run python313 images omit system libsqlite3.so.0.
# Fall back transparently to the statically-linked pysqlite3-binary wheel.
try:
    import sqlite3  # noqa: F401
except ImportError:
    import pysqlite3

    sys.modules["sqlite3"] = pysqlite3
    sys.modules["sqlite3.dbapi2"] = pysqlite3.dbapi2

from app import create_app
from app.extensions import db
from app.utils.seed_data import seed_database

app = create_app()

with app.app_context():
    db.create_all()
    seed_database(include_demo_user=app.config.get("SEED_DEMO_ACCOUNT", True))
