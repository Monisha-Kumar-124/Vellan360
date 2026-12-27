"""Register all Flask blueprints."""

from flask import Flask

from app.routes.assistant import assistant_bp
from app.routes.auth import auth_bp
from app.routes.crops import crops_bp
from app.routes.dashboard import dashboard_bp
from app.routes.diseases import diseases_bp
from app.routes.docs import docs_bp
from app.routes.fertilizer import fertilizer_bp
from app.routes.marketplace import marketplace_bp
from app.routes.notifications import notifications_bp
from app.routes.profile import profile_bp
from app.routes.schemes import schemes_bp
from app.routes.weather import weather_bp


def register_blueprints(app: Flask) -> None:
    for bp in (
        docs_bp,
        auth_bp,
        profile_bp,
        dashboard_bp,
        assistant_bp,
        crops_bp,
        fertilizer_bp,
        diseases_bp,
        weather_bp,
        schemes_bp,
        marketplace_bp,
        notifications_bp,
    ):
        app.register_blueprint(bp)
