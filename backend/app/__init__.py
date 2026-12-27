"""Flask application factory for Vellan360."""

import logging
import os
from pathlib import Path

from dotenv import load_dotenv
from flask import Flask, jsonify, send_from_directory

from app.config import CONFIG_MAP
from app.extensions import cors, db, migrate
from app.routes import register_blueprints


def create_app(config_name: str | None = None) -> Flask:
    load_dotenv()

    env = config_name or os.getenv("FLASK_ENV", "development").lower()
    config_cls = CONFIG_MAP.get(env, CONFIG_MAP["development"])

    app = Flask(__name__)
    app.config.from_object(config_cls)

    # Ensure instance & upload directories exist for SQLite and reference images
    instance_dir = Path(app.root_path).parent / "instance"
    instance_dir.mkdir(parents=True, exist_ok=True)
    Path(app.config["UPLOAD_FOLDER"]).mkdir(parents=True, exist_ok=True)

    logging.basicConfig(
        level=logging.INFO if not app.config.get("TESTING") else logging.WARNING,
        format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
    )

    db.init_app(app)
    migrate.init_app(app, db)

    cors_origins = app.config.get("CORS_ORIGINS", "*")
    origins = (
        "*"
        if cors_origins == "*"
        else [o.strip() for o in str(cors_origins).split(",") if o.strip()]
    )
    cors.init_app(app, resources={r"/api/*": {"origins": origins}})

    # Import models so SQLAlchemy/Alembic detects all tables
    from app import models  # noqa: F401

    register_blueprints(app)
    _register_error_handlers(app)

    web_dist_dir = Path(app.root_path).parent / "web_dist"
    has_web_dist = (web_dist_dir / "index.html").exists()

    @app.get("/")
    def index():
        if has_web_dist:
            return send_from_directory(web_dist_dir, "index.html")
        return jsonify(
            {
                "name": "Vellan360 – Smart Multilingual Agricultural Assistant API",
                "version": app.config["APP_VERSION"],
                "health": "/api/health",
                "docs": "/api/docs",
            }
        )

    if has_web_dist:

        @app.get("/<path:asset_path>")
        def serve_web_app(asset_path: str):
            if asset_path.startswith("api/"):
                return jsonify({"success": False, "error": "Resource not found."}), 404
            candidate = web_dist_dir / asset_path
            if candidate.is_file():
                return send_from_directory(web_dist_dir, asset_path)
            return send_from_directory(web_dist_dir, "index.html")

    return app


def _register_error_handlers(app: Flask) -> None:
    @app.errorhandler(400)
    def bad_request(_err):
        return jsonify({"success": False, "error": "Bad request."}), 400

    @app.errorhandler(404)
    def not_found(_err):
        return jsonify({"success": False, "error": "Resource not found."}), 404

    @app.errorhandler(405)
    def method_not_allowed(_err):
        return jsonify({"success": False, "error": "HTTP method not allowed."}), 405

    @app.errorhandler(413)
    def payload_too_large(_err):
        return jsonify({"success": False, "error": "Uploaded file exceeds maximum allowed size."}), 413

    @app.errorhandler(500)
    def internal_error(err):
        app.logger.exception("Internal server error: %s", err)
        return jsonify({"success": False, "error": "Internal server error."}), 500
