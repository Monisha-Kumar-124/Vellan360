"""Server-side multilingual Text-to-Speech service using gTTS (EN / TA / HI)."""

import io
import re

from gtts import gTTS

SUPPORTED_TTS_LANGS = ("en", "ta", "hi")
MAX_TTS_CHARS = 1500


def clean_text_for_speech(text: str) -> str:
    """Clean markdown, symbols, and long URLs so TTS sounds natural."""
    cleaned = (text or "").strip()
    if not cleaned:
        return ""
    # Replace full URLs with readable domain names
    cleaned = re.sub(
        r"https?://(?:www\.)?([A-Za-z0-9.\-]+)[^\s)]*",
        r"\1",
        cleaned,
    )
    # Remove formatting characters that read awkwardly aloud
    cleaned = re.sub(r"[•*|#`_\[\]]+", " ", cleaned)
    cleaned = re.sub(r"\s*[-–—]{2,}\s*", ", ", cleaned)
    cleaned = re.sub(r"\s+", " ", cleaned).strip()
    if len(cleaned) > MAX_TTS_CHARS:
        cutoff = cleaned.rfind(".", 0, MAX_TTS_CHARS)
        cleaned = cleaned[: cutoff + 1] if cutoff > 200 else cleaned[:MAX_TTS_CHARS]
    return cleaned


def synthesize_speech_mp3(text: str, lang: str = "en") -> bytes:
    """Synthesize text into MP3 audio bytes in English, Tamil, or Hindi."""
    cleaned = clean_text_for_speech(text)
    if not cleaned:
        raise ValueError("Text for speech synthesis cannot be empty.")

    target_lang = lang if lang in SUPPORTED_TTS_LANGS else "en"
    tts = (
        gTTS(text=cleaned, lang="en", tld="co.in", slow=False)
        if target_lang == "en"
        else gTTS(text=cleaned, lang=target_lang, slow=False)
    )

    buffer = io.BytesIO()
    tts.write_to_fp(buffer)
    audio_bytes = buffer.getvalue()
    if not audio_bytes:
        raise RuntimeError("TTS engine returned empty audio.")
    return audio_bytes
