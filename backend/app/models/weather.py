"""WeatherRecord ORM model for caching live OpenWeatherMap responses."""

import json
from datetime import datetime, timezone

from app.extensions import db


def utcnow() -> datetime:
    return datetime.now(timezone.utc)


class WeatherRecord(db.Model):
    __tablename__ = "weather_records"

    id = db.Column(db.Integer, primary_key=True)
    location_key = db.Column(db.String(120), nullable=False, index=True)
    city_name = db.Column(db.String(120), nullable=False)
    country = db.Column(db.String(10), nullable=True)
    temperature_c = db.Column(db.Float, nullable=True)
    feels_like_c = db.Column(db.Float, nullable=True)
    humidity = db.Column(db.Integer, nullable=True)
    wind_speed_ms = db.Column(db.Float, nullable=True)
    rainfall_mm = db.Column(db.Float, nullable=True, default=0.0)
    condition = db.Column(db.String(80), nullable=True)
    description = db.Column(db.String(160), nullable=True)
    icon_code = db.Column(db.String(20), nullable=True)
    forecast_json = db.Column(db.Text, nullable=True)
    source = db.Column(db.String(40), nullable=False, default="openweathermap_live")
    fetched_at = db.Column(db.DateTime(timezone=True), default=utcnow, nullable=False, index=True)
    created_at = db.Column(db.DateTime(timezone=True), default=utcnow, nullable=False)

    def get_forecast(self) -> list[dict]:
        if not self.forecast_json:
            return []
        try:
            return json.loads(self.forecast_json)
        except (TypeError, json.JSONDecodeError):
            return []

    def to_dict(self, is_cached: bool = False) -> dict:
        return {
            "id": self.id,
            "location": self.city_name,
            "country": self.country,
            "temperature_c": self.temperature_c,
            "feels_like_c": self.feels_like_c,
            "humidity": self.humidity,
            "wind_speed_ms": self.wind_speed_ms,
            "rainfall_mm": self.rainfall_mm if self.rainfall_mm is not None else 0.0,
            "condition": self.condition,
            "description": self.description,
            "icon_code": self.icon_code,
            "forecast": self.get_forecast(),
            "source": "cached" if is_cached else self.source,
            "is_cached": is_cached,
            "last_updated": self.fetched_at.isoformat() if self.fetched_at else None,
        }
