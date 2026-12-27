"""Tests for crop insights, fertilizer educational guidance, and symptom-based disease guidance."""

import io


def test_crops_multilingual_and_recommendations(client):
    en_resp = client.get("/api/crops?lang=en")
    assert en_resp.status_code == 200
    data = en_resp.get_json()
    assert data["count"] == 8

    ta_crop = client.get("/api/crops/paddy?lang=ta")
    assert ta_crop.status_code == 200
    assert "நெல்" in ta_crop.get_json()["crop"]["name"]

    hi_crop = client.get("/api/crops/groundnut?lang=hi")
    assert hi_crop.status_code == 200
    assert "मूंगफली" in hi_crop.get_json()["crop"]["name"]

    missing = client.get("/api/crops/unknown_crop")
    assert missing.status_code == 404

    recs = client.get("/api/crops/recommendations?soil_type=black")
    assert recs.status_code == 200
    assert any(r["crop_slug"] == "cotton" for r in recs.get_json()["items"])


def test_fertilizer_guidance_has_lab_disclaimer(client):
    opts = client.get("/api/fertilizer/options")
    assert opts.status_code == 200
    assert "basal" in opts.get_json()["growth_stages"]

    resp = client.post(
        "/api/fertilizer/recommend",
        json={
            "crop": "groundnut",
            "soil_type": "red",
            "soil_condition": "low_organic",
            "growth_stage": "flowering",
            "location": "Villupuram",
            "language": "en",
        },
    )
    assert resp.status_code == 200
    rec = resp.get_json()["recommendation"]
    assert rec["is_educational_general"] is True
    assert "Soil Health Card" in rec["lab_disclaimer"]
    assert rec["organic_alternatives"]
    assert rec["soil_condition_note"]


def test_disease_symptom_matching_and_honest_image_upload(client):
    listing = client.get("/api/diseases?crop=paddy&lang=en")
    assert listing.status_code == 200
    ld = listing.get_json()
    assert ld["analysis_mode"] == "symptom_based_guidance"
    assert ld["vision_model_available"] is False

    # JSON symptom diagnosis
    diag = client.post(
        "/api/diseases/diagnose",
        json={"crop": "paddy", "symptoms": ["spindle_lesions", "neck_rot"], "language": "en"},
    )
    assert diag.status_code == 200
    body = diag.get_json()
    assert body["analysis_mode"] == "symptom_based_guidance"
    assert body["vision_model_available"] is False
    assert body["possible_matches"][0]["code"] == "paddy_blast"
    assert body["possible_matches"][0]["symptom_match_count"] == 2

    # Multipart image upload must still label result honestly as symptom-based
    fake_img = (io.BytesIO(b"\x89PNG\r\n\x1a\nfake"), "leaf.png")
    upload_resp = client.post(
        "/api/diseases/diagnose",
        data={"crop": "tomato", "symptoms": "curled_leaves", "language": "en", "image": fake_img},
        content_type="multipart/form-data",
    )
    assert upload_resp.status_code == 200
    ub = upload_resp.get_json()
    assert ub["image_received"] is True
    assert ub["vision_model_available"] is False
    assert ub["analysis_mode"] == "symptom_based_guidance"
    assert ub["possible_matches"][0]["code"] == "tomato_leaf_curl"
