"""OpenWeatherMap service with honest caching and unconfigured/offline fallbacks."""

import json
import logging
from datetime import datetime, timezone

import requests
from flask import current_app

from app.extensions import db
from app.models.weather import WeatherRecord

logger = logging.getLogger(__name__)


def _normalize_location_key(location: str) -> str:
    return (location or "thanjavur").strip().lower().split(",")[0].strip()


def _latest_cached(location_key: str) -> WeatherRecord | None:
    return (
        WeatherRecord.query.filter_by(location_key=location_key)
        .order_by(WeatherRecord.fetched_at.desc())
        .first()
    )


def get_weather_for_location(location: str) -> dict:
    """Fetch live OpenWeatherMap weather + forecast server-side, falling back honestly to cache."""
    query_location = (location or "Thanjavur").strip()
    city_only = query_location.split(",")[0].strip()
    location_key = _normalize_location_key(city_only)
    api_key = current_app.config.get("OPENWEATHER_API_KEY", "").strip()

    if not api_key:
        cached = _latest_cached(location_key)
        if cached:
            return {
                "status": "cached",
                "weather_api_configured": False,
                "message": "OPENWEATHER_API_KEY is not configured; returning previously cached weather.",
                "weather": cached.to_dict(is_cached=True),
            }
        return {
            "status": "unavailable",
            "weather_api_configured": False,
            "message": (
                "Live weather requires OPENWEATHER_API_KEY in backend/.env. "
                "No cached weather data is available yet for this location."
            ),
            "weather": None,
        }

    base_url = current_app.config["OPENWEATHER_BASE_URL"]
    timeout = current_app.config.get("OPENWEATHER_TIMEOUT_SECONDS", 8)

    try:
        current_resp = requests.get(
            f"{base_url}/weather",
            params={"q": query_location, "appid": api_key, "units": "metric"},
            timeout=timeout,
        )
        if current_resp.status_code != 200:
            raise ValueError(f"OpenWeatherMap returned HTTP {current_resp.status_code}")
        cur = current_resp.json()

        forecast_items: list[dict] = []
        try:
            fc_resp = requests.get(
                f"{base_url}/forecast",
                params={"q": query_location, "appid": api_key, "units": "metric", "cnt": 16},
                timeout=timeout,
            )
            if fc_resp.status_code == 200:
                fc_json = fc_resp.json()
                for entry in fc_json.get("list", [])[::2][:6]:
                    weather_arr = entry.get("weather") or [{}]
                    forecast_items.append(
                        {
                            "dt_txt": entry.get("dt_txt"),
                            "temp_c": round(entry.get("main", {}).get("temp", 0), 1),
                            "humidity": entry.get("main", {}).get("humidity"),
                            "condition": weather_arr[0].get("main"),
                            "description": weather_arr[0].get("description"),
                            "icon_code": weather_arr[0].get("icon"),
                            "rain_mm": round(entry.get("rain", {}).get("3h", 0.0), 1),
                            "wind_speed_ms": round(entry.get("wind", {}).get("speed", 0.0), 1),
                        }
                    )
        except Exception as fc_exc:
            logger.warning("Forecast fetch failed for %s: %s", query_location, fc_exc)

        weather_arr = cur.get("weather") or [{}]
        rain_mm = cur.get("rain", {}).get("1h") or cur.get("rain", {}).get("3h") or 0.0

        record = WeatherRecord(
            location_key=location_key,
            city_name=cur.get("name") or city_only.title(),
            country=cur.get("sys", {}).get("country"),
            temperature_c=round(float(cur.get("main", {}).get("temp", 0)), 1),
            feels_like_c=round(float(cur.get("main", {}).get("feels_like", 0)), 1),
            humidity=cur.get("main", {}).get("humidity"),
            wind_speed_ms=round(float(cur.get("wind", {}).get("speed", 0)), 1),
            rainfall_mm=round(float(rain_mm), 1),
            condition=weather_arr[0].get("main"),
            description=weather_arr[0].get("description"),
            icon_code=weather_arr[0].get("icon"),
            forecast_json=json.dumps(forecast_items),
            source="openweathermap_live",
            fetched_at=datetime.now(timezone.utc),
        )
        db.session.add(record)
        db.session.commit()

        return {
            "status": "live",
            "weather_api_configured": True,
            "message": "Live weather fetched from OpenWeatherMap.",
            "weather": record.to_dict(is_cached=False),
        }

    except Exception as exc:
        logger.warning("Weather lookup failed for %s: %s", query_location, exc)
        cached = _latest_cached(location_key)
        if cached:
            return {
                "status": "cached",
                "weather_api_configured": True,
                "message": f"OpenWeatherMap unreachable ({exc}); showing cached forecast.",
                "weather": cached.to_dict(is_cached=True),
            }
        return {
            "status": "error",
            "weather_api_configured": True,
            "message": f"Unable to fetch live weather for '{query_location}'. No cached data found.",
            "weather": None,
        }
