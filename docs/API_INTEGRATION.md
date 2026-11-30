# API integration and configuration

## Demo/offline path

The app starts without a backend or credentials. `ConversationEngine` runs the deterministic emergency detector first, then optionally calls `BackendLlmProvider`, validates JSON in Dart, and falls back to `RuleUnderstander` on missing credentials, malformed output, network errors or timeout. `AppServices.dispatch()` is the only general action dispatcher. LLM-allowed actions are a narrower allow-list than local demo actions.

## Anthropic LLM proxy

- Flutter sends only to the configured `BACKEND_URL` (`--dart-define=BACKEND_URL=...`).
- Backend route: `POST /chat`.
- The server ignores client-supplied system prompts and applies its own safety prompt.
- Set `ANTHROPIC_API_KEY` and `LLM_MODEL` in the backend process environment. Never place keys in Dart source, `--dart-define`, or the ZIP.
- Without a key, backend returns 503; Flutter falls back to local rules.
- Set `ALLOWED_ORIGINS` to the exact deployed web origin(s), comma-separated.
- `RATE_LIMIT_PER_MIN` controls the simple per-IP rate limiter.

Example:

```bash
cd backend
export ANTHROPIC_API_KEY='your-key'
export LLM_MODEL='claude-sonnet-4-5'
export ALLOWED_ORIGINS='http://localhost:3000,https://your-domain.example'
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000
```

Verify `/health` reports `llm_configured: true`. Confirm the configured model identifier against the provider account/docs before use; it is a configurable default, not a guarantee of account access.

## Gnani Prisma STT / Timbre TTS

The Flutter `GnaniVoiceProvider` uses a server proxy so credentials are not shipped to Android/Web. It captures one user-initiated WAV audio session (maximum 12 seconds) and calls:

- `POST /voice/stt` multipart fields `audio` and `language` (`te-IN`, `hi-IN`, `en-IN`).
- `POST /voice/tts` JSON `{text, language, voice}` and receives WAV audio as base64.

The backend calls Gnani's official REST API directly using `httpx`, which is already in `backend/requirements.txt`. No Hugging Face models, `transformers`, `torch`, or `gnani-vachana` install is required, so this works on Render Free without extra build steps.

Set these on the backend host:

```env
GNANI_API_KEY=<your-gnani-key>
GNANI_BASE_URL=https://api.vachana.ai
GNANI_TTS_MODEL=timbre-v2.5
```

Then run the normal server:

```bash
cd backend
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port $PORT
```

Implementation details:

- STT: `POST {GNANI_BASE_URL}/stt/v3` with header `X-API-Key-ID`, multipart `audio_file` and form field `language_code`.
- TTS: `POST {GNANI_BASE_URL}/api/v1/tts/inference` with header `X-API-Key-ID` and JSON `{text, voice, model, language, speed, audio_config}`; the response is a WAV file returned to the app as base64.
- The app's voices are mapped server-side to valid Timbre v2.5 voices: `Pranav`, `Kaveri`, `Deepak` pass through; `Shubhra` maps to `Kaveri` because it is not in Gnani's voice catalog.

Official references:

- https://docs.gnani.ai/api/introduction/introduction
- https://docs.gnani.ai/api/STT/speech-to-text.md
- https://docs.gnani.ai/api/TTS/tts-inference.md
- https://docs.gnani.ai/api/TTS/available-voices.md

Gnani API access, supported voices/languages, quotas and commercial terms are controlled by Gnani and may change. The user must obtain credentials and verify their entitlement. If the provider fails or returns an error, the Flutter provider chain falls back to device STT/TTS and then Demo Voice.

## Device speech and browser behavior

- `speech_to_text` and `flutter_tts` use platform speech services where available.
- Android microphone permission is declared in the generated manifest template; the OS permission prompt remains user-controlled.
- Browser microphone access requires HTTPS (localhost is usually allowed) and explicit browser permission. Android accepts shared `text/*` intents and forwards shared text into Scam Check; web uses paste/type input.
- Supported language packs/voices depend on the device/browser. Unsupported locales are surfaced; the app does not invent confidence scores.

## Local notifications

Android/iOS scheduled medicine, meal and evening-summary reminders use `flutter_local_notifications` plus timezone configuration. Android 13+ notification permission is requested at runtime. Web intentionally does not claim reliable background scheduling; it uses in-app reminders while the tab/app is active.

## Missing credentials / network failure

| Condition | Behavior |
|---|---|
| No `BACKEND_URL` | Local rule-based conversation |
| Backend has no Anthropic key | `/chat` returns 503; local rule fallback |
| No Gnani key/dependencies | `/voice/*` returns 503; device voice fallback |
| Browser/device speech unavailable | Typed text input and visible text response |
| Local notification plugin unsupported | In-app reminder timer; browser background reminders not guaranteed |
