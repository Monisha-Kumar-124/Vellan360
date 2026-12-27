"""Tests for weather caching/fallback, verified govt schemes, and demo-labeled marketplace."""

from datetime import datetime, timezone

from app.extensions import db
from app.models.weather import WeatherRecord


def test_weather_unconfigured_and_cached_fallback(client, app):
    # No API key & no cache -> honest unavailable response (never fake live weather)
    resp = client.get("/api/weather?location=Thanjavur")
    assert resp.status_code == 200
    data = resp.get_json()
    assert data["weather_api_configured"] is False
    assert data["status"] == "unavailable"
    assert data["weather"] is None

    # Insert a cached weather record and verify fallback returns it marked is_cached=True
    with app.app_context():
        db.session.add(
            WeatherRecord(
                location_key="thanjavur",
                city_name="Thanjavur",
                country="IN",
                temperature_c=30.5,
                feels_like_c=33.0,
                humidity=72,
                wind_speed_ms=3.2,
                rainfall_mm=1.2,
                condition="Clouds",
                description="scattered clouds",
                icon_code="03d",
                forecast_json="[]",
                source="openweathermap_live",
                fetched_at=datetime.now(timezone.utc),
            )
        )
        db.session.commit()

    cached_resp = client.get("/api/weather?location=Thanjavur")
    assert cached_resp.status_code == 200
    cdata = cached_resp.get_json()
    assert cdata["status"] == "cached"
    assert cdata["weather"]["is_cached"] is True
    assert cdata["weather"]["temperature_c"] == 30.5


def test_government_schemes_verified_links(client):
    resp = client.get("/api/schemes?lang=en")
    assert resp.status_code == 200
    items = resp.get_json()["items"]
    assert len(items) >= 7
    codes = {s["code"] for s in items}
    assert {"pm_kisan", "pmfby", "soil_health_card", "enam", "pmksy_pdmc", "kcc"}.issubset(codes)
    for scheme in items:
        assert scheme["official_url"].startswith("https://")
        assert scheme["last_verified_date"]
        assert scheme["source_name"]

    state_resp = client.get("/api/schemes?level=state&state=Tamil Nadu&lang=ta")
    assert state_resp.status_code == 200
    assert state_resp.get_json()["count"] >= 1


def test_marketplace_demo_flag_and_comparison(client):
    prices = client.get("/api/marketplace/prices?crop=paddy&lang=en")
    assert prices.status_code == 200
    pdata = prices.get_json()
    assert pdata["is_demo_data"] is True
    assert "Demonstration" in pdata["data_source_label"]
    assert pdata["count"] >= 3

    comp = client.get("/api/marketplace/compare?crop=paddy&lang=en")
    assert comp.status_code == 200
    cdata = comp.get_json()
    assert cdata["is_demo_data"] is True
    assert cdata["summary"]["highest_price_quintal"] >= cdata["summary"]["lowest_price_quintal"]
