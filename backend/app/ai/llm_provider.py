"""Optional external LLM adapter (disabled by default; strictly env-configured)."""

import logging
import requests
from flask import current_app

logger = logging.getLogger(__name__)


class OptionalLLMProvider:
    """Calls OpenAI or Gemini only when explicitly configured via env vars."""

    def enhance_answer(self, query: str, context: str, language: str) -> str | None:
        provider = current_app.config.get("AI_PROVIDER", "none")
        if provider == "openai":
            return self._call_openai(query, context, language)
        if provider == "gemini":
            return self._call_gemini(query, context, language)
        return None

    def _build_system_prompt(self, language: str) -> str:
        lang_name = {"en": "English", "ta": "Tamil", "hi": "Hindi"}.get(language, "English")
        return (
            f"You are Vellan360, a responsible agricultural assistant. Reply in {lang_name}. "
            "Use ONLY the verified facts provided in the context. Never invent chemical fertilizer "
            "dosages, live market prices, weather values, or government scheme rules. Keep advice concise "
            "and practical for farmers."
        )

    def _call_openai(self, query: str, context: str, language: str) -> str | None:
        api_key = current_app.config.get("OPENAI_API_KEY", "")
        model = current_app.config.get("OPENAI_MODEL", "gpt-4o-mini")
        if not api_key:
            return None
        try:
            resp = requests.post(
                "https://api.openai.com/v1/chat/completions",
                headers={"Authorization": f"Bearer {api_key}", "Content-Type": "application/json"},
                json={
                    "model": model,
                    "messages": [
                        {"role": "system", "content": self._build_system_prompt(language)},
                        {"role": "user", "content": f"Context:\n{context}\n\nFarmer question: {query}"},
                    ],
                    "temperature": 0.2,
                    "max_tokens": 400,
                },
                timeout=12,
            )
            resp.raise_for_status()
            return resp.json()["choices"][0]["message"]["content"].strip()
        except Exception as exc:
            logger.warning("OpenAI provider failed; falling back to DB retrieval: %s", exc)
            return None

    def _call_gemini(self, query: str, context: str, language: str) -> str | None:
        api_key = current_app.config.get("GEMINI_API_KEY", "")
        model = current_app.config.get("GEMINI_MODEL", "gemini-2.0-flash")
        if not api_key:
            return None
        try:
            url = (
                f"https://generativelanguage.googleapis.com/v1beta/models/"
                f"{model}:generateContent?key={api_key}"
            )
            prompt = f"{self._build_system_prompt(language)}\n\nContext:\n{context}\n\nFarmer question: {query}"
            resp = requests.post(
                url,
                json={"contents": [{"parts": [{"text": prompt}]}]},
                timeout=12,
            )
            resp.raise_for_status()
            return resp.json()["candidates"][0]["content"]["parts"][0]["text"].strip()
        except Exception as exc:
            logger.warning("Gemini provider failed; falling back to DB retrieval: %s", exc)
            return None
