"""Entry point for running the Vellan360 Flask API server."""

import os

from app import create_app
from app.extensions import db
from app.utils.seed_data import seed_database

app = create_app()

if __name__ == "__main__":
    with app.app_context():
        db.create_all()
        seed_database(include_demo_user=app.config.get("SEED_DEMO_ACCOUNT", True))

    host = os.getenv("FLASK_HOST", "0.0.0.0")
    port = int(os.getenv("FLASK_PORT", "5000"))
    debug = app.config.get("DEBUG", False)
    app.run(host=host, port=port, debug=debug)
