"""Production WSGI entry point for Gunicorn / Google Cloud Run."""

from app import create_app
from app.extensions import db
from app.utils.seed_data import seed_database

app = create_app()

with app.app_context():
    db.create_all()
    seed_database(include_demo_user=app.config.get("SEED_DEMO_ACCOUNT", True))
