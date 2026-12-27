"""Standalone CLI script to initialize tables and seed Vellan360 database."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from app import create_app
from app.extensions import db
from app.utils.seed_data import seed_database


def main() -> None:
    app = create_app()
    with app.app_context():
        db.create_all()
        summary = seed_database(include_demo_user=app.config.get("SEED_DEMO_ACCOUNT", True))
        print("Vellan360 database seeded successfully:")
        for key, value in summary.items():
            print(f"  - {key}: {value}")


if __name__ == "__main__":
    main()
