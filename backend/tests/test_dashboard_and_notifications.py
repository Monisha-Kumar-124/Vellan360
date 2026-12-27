"""Tests for health, API docs, dashboard aggregation, and notifications."""


def test_health_and_docs(client):
    h = client.get("/api/health")
    assert h.status_code == 200
    hd = h.get_json()
    assert hd["database"] == "connected"
    assert hd["features"]["vision_model_available"] is False

    d = client.get("/api/docs")
    assert d.status_code == 200
    assert len(d.get_json()["endpoints"]) >= 20


def test_dashboard_and_notifications(client, auth_headers):
    dash = client.get("/api/dashboard?lang=en", headers=auth_headers)
    assert dash.status_code == 200
    body = dash.get_json()
    assert body["farmer"]["full_name"] == "Arun Kumar"
    assert body["primary_crop"]["slug"] == "paddy"
    assert body["market_summary"]["is_demo_data"] is True
    assert body["notifications"]["unread_count"] >= 1

    notifs = client.get("/api/notifications", headers=auth_headers)
    assert notifs.status_code == 200
    items = notifs.get_json()["items"]
    assert len(items) >= 1

    first_id = items[0]["id"]
    mark = client.patch(f"/api/notifications/{first_id}/read", headers=auth_headers)
    assert mark.status_code == 200
    assert mark.get_json()["is_read"] is True

    mark_all = client.post("/api/notifications/read-all", headers=auth_headers)
    assert mark_all.status_code == 200
    assert client.get("/api/notifications", headers=auth_headers).get_json()["unread_count"] == 0
