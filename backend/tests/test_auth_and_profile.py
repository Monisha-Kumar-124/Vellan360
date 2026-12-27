"""Tests for registration, login, logout, password hashing, and farmer profile management."""

from app.models.user import User


def test_register_and_profile_lifecycle(client):
    payload = {
        "full_name": "Kavitha Selvam",
        "email": "kavitha@example.com",
        "password": "StrongPassword@1",
        "phone": "+919840012345",
        "village": "Pattukkottai",
        "district": "Thanjavur",
        "state": "Tamil Nadu",
        "preferred_language": "ta",
        "primary_crop": "groundnut",
    }
    resp = client.post("/api/auth/register", json=payload)
    assert resp.status_code == 201
    data = resp.get_json()
    assert data["success"] is True
    assert data["token"]
    assert data["user"]["profile"]["full_name"] == "Kavitha Selvam"
    assert data["user"]["profile"]["preferred_language"] == "ta"

    # Password must be hashed, never plaintext
    user = User.query.filter_by(email="kavitha@example.com").first()
    assert user is not None
    assert user.password_hash != "StrongPassword@1"
    assert user.check_password("StrongPassword@1")

    # Duplicate registration rejected
    dup = client.post("/api/auth/register", json=payload)
    assert dup.status_code == 409

    headers = {"Authorization": f"Bearer {data['token']}"}
    me = client.get("/api/auth/me", headers=headers)
    assert me.status_code == 200
    assert me.get_json()["user"]["email"] == "kavitha@example.com"

    # Update profile
    upd = client.put(
        "/api/profile",
        headers=headers,
        json={"district": "Madurai", "primary_crop": "banana", "preferred_language": "hi"},
    )
    assert upd.status_code == 200
    prof = upd.get_json()["profile"]
    assert prof["district"] == "Madurai"
    assert prof["primary_crop"] == "banana"
    assert prof["preferred_language"] == "hi"

    logout = client.post("/api/auth/logout", headers=headers)
    assert logout.status_code == 200


def test_registration_validation_errors(client):
    resp = client.post(
        "/api/auth/register",
        json={"email": "not-an-email", "password": "short", "preferred_language": "fr"},
    )
    assert resp.status_code == 422
    details = resp.get_json()["details"]
    assert "email" in details
    assert "password" in details
    assert "preferred_language" in details


def test_login_invalid_and_protected_route(client):
    bad = client.post("/api/auth/login", json={"email": "farmer@vellan360.demo", "password": "wrong"})
    assert bad.status_code == 401

    unauth = client.get("/api/profile")
    assert unauth.status_code == 401
