# Contributing to Vellan360

Thank you for your interest in contributing to **Vellan360 – Smart Multilingual Agricultural Assistant**!

## How to Contribute

1. **Fork** this repository on GitHub.
2. **Create a feature branch** from `main`:
   ```bash
   git checkout -b feature/your-feature-name
   ```
3. **Follow project conventions**:
   - **Backend (`backend/`)**: PEP 8 formatting, modular routes/services/models, input validation, no hardcoded secrets, and pytest coverage for new endpoints.
   - **Frontend (`frontend/`)**: Material 3 components, localized strings in English (`en`), Tamil (`ta`), and Hindi (`hi`), offline-first fallback support, and clean `flutter analyze`.
4. **Verify scientific and factual integrity**:
   - Never fabricate fertilizer chemical dosages as personalized prescriptions; always retain the Soil Health Card disclaimer.
   - Never label demonstration market prices as live mandi prices.
   - Never claim unverified AI plant-image classification unless a validated model is integrated and documented.
   - Keep government scheme entries backed by verified official `.gov.in` / government portal sources.
5. **Run tests before opening a Pull Request**:
   ```bash
   cd backend && .venv/bin/pytest -v
   cd frontend && flutter analyze && flutter test
   ```
6. **Commit & Push** with clear conventional commit messages (`feat:`, `fix:`, `docs:`, `test:`, `chore:`).
7. **Open a Pull Request** describing what changed, why, and how it was tested.
