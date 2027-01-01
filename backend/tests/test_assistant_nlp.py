"""Tests for multilingual NLP intent detection, DB retrieval, and conversation history CRUD."""


def test_multilingual_assistant_intents(client, auth_headers):
    cases = [
        ("What fertilizer should I use for groundnut?", "en", "fertilizer_advice", "groundnut"),
        ("How can I prevent pests in paddy?", "en", "pest_disease", "paddy"),
        ("How much rainfall is expected?", "en", "rainfall_query", None),
        ("What government schemes are available for farmers?", "en", "government_schemes", None),
        ("Compare paddy market prices in Madurai", "en", "market_prices", "paddy"),
        ("நிலக்கடலைக்கு எந்த உரம் பயன்படுத்த வேண்டும்?", "ta", "fertilizer_advice", "groundnut"),
        ("விவசாயிகளுக்கு என்ன அரசு திட்டங்கள் உள்ளன?", "ta", "government_schemes", None),
        ("धान में कीटों से बचाव कैसे करें?", "hi", "pest_disease", "paddy"),
        ("किसानों के लिए कौन सी सरकारी योजनाएं हैं?", "hi", "government_schemes", None),
    ]
    for query, expected_lang, expected_intent, expected_crop in cases:
        resp = client.post(
            "/api/assistant/query",
            headers=auth_headers,
            json={"query": query, "input_mode": "voice"},
        )
        assert resp.status_code == 200, f"Failed for query: {query}"
        data = resp.get_json()
        assert data["detected_language"] == expected_lang, f"Lang mismatch for {query}: {data}"
        assert data["intent"] == expected_intent, f"Intent mismatch for {query}: {data}"
        if expected_crop:
            assert data["matched_crop"] == expected_crop
        assert data["answer"]
        assert data["conversation_id"] is not None
        assert data["source"] == "local_nlp_kb"


def test_conversation_history_crud(client, auth_headers):
    q = client.post(
        "/api/assistant/query",
        headers=auth_headers,
        json={"query": "Tell me about coconut irrigation", "language": "en"},
    )
    assert q.status_code == 200
    cid = q.get_json()["conversation_id"]

    hist = client.get("/api/assistant/history?q=coconut", headers=auth_headers)
    assert hist.status_code == 200
    assert hist.get_json()["count"] >= 1

    del_one = client.delete(f"/api/assistant/history/{cid}", headers=auth_headers)
    assert del_one.status_code == 200

    clear = client.delete("/api/assistant/history", headers=auth_headers)
    assert clear.status_code == 200
    assert client.get("/api/assistant/history", headers=auth_headers).get_json()["count"] == 0


def test_tts_endpoint_validation_and_synthesis(client, monkeypatch):
    bad = client.post("/api/assistant/tts", json={"text": "   ", "language": "ta"})
    assert bad.status_code == 400

    captured = {}

    def fake_synth(text, lang="en"):
        captured["text"] = text
        captured["lang"] = lang
        return b"ID3\x03\x00\x00\x00\x00\x00\x00fake-mp3-bytes"

    monkeypatch.setattr("app.routes.assistant.synthesize_speech_mp3", fake_synth)

    ta_resp = client.post(
        "/api/assistant/tts",
        json={"text": "நெல் பூச்சி மற்றும் நோய் தடுப்பு முறைகள்", "language": "ta"},
    )
    assert ta_resp.status_code == 200
    assert ta_resp.mimetype == "audio/mpeg"
    assert ta_resp.headers["X-TTS-Language"] == "ta"
    assert ta_resp.data.startswith(b"ID3")
    assert captured["lang"] == "ta"

    # Auto-detects Tamil script even if caller passed default 'en'
    auto_ta = client.post(
        "/api/assistant/tts",
        json={"text": "வணக்கம் விவசாயி", "language": "en"},
    )
    assert auto_ta.status_code == 200
    assert auto_ta.headers["X-TTS-Language"] == "ta"

    hi_resp = client.post(
        "/api/assistant/tts",
        json={"text": "धान में कीटों से बचाव", "language": "hi"},
    )
    assert hi_resp.status_code == 200
    assert hi_resp.headers["X-TTS-Language"] == "hi"

