# LLM provider setup

Aasha Saathi sends model requests to the FastAPI backend. The API keys belong in the backend project's `.env`, never in Flutter/Dart files or `--dart-define` values.

## 1. Configure

1. Copy the updated `.env.example` to a file named `.env` in the project root (same level as `pubspec.yaml`).
2. Set `LLM_PROVIDER` to `gemini`, `openrouter`, `groq`, `xai`, `ollama`, `ollama-cloud`, or `mistral`.
3. Add the matching key and model ID. You may configure more than one provider.
4. Set `LLM_FALLBACK_PROVIDERS` to a comma-separated order. Providers without required credentials are skipped.
5. Install backend dependencies and start the API:

```bash
cd backend
python -m pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000
```

The `/health` endpoint reports which providers are configured, without returning keys. `/chat` returns the model text and the provider that answered.

## 2. Provider variables

| Provider | Required variables | Notes |
|---|---|---|
| Google Gemini | `GEMINI_API_KEY`, `GEMINI_MODEL` | Use a currently available model such as `gemini-3.5-flash-lite`. Add extra keys in `GEMINI_API_KEYS` (comma-separated); they are tried in order when the primary key fails. In free-only mode, allowlist the model with `LLM_FREE_ALLOWLIST=gemini:<model>`. |
| Grok / xAI | `XAI_API_KEY`, `XAI_MODEL` | API usage is billed according to your xAI account/model. |
| Local Ollama | `OLLAMA_BASE_URL`, `OLLAMA_MODEL` | Local Ollama normally needs no API key. Pull the model first with `ollama pull llama3.2:3b` or select a model you have installed. |
| Ollama Cloud | `OLLAMA_CLOUD_API_KEY`, `OLLAMA_CLOUD_MODEL` | Cloud endpoint defaults to `https://ollama.com/v1`; account access and billing/credits depend on Ollama's current offering. |
| OpenRouter | `OPENROUTER_API_KEY`, `OPENROUTER_MODEL` | Default is `openrouter/free`, a zero-priced router verified at runtime against OpenRouter pricing. Paid models stay blocked while `LLM_FREE_ONLY=true`. |
| Groq | `GROQ_API_KEY`, `GROQ_MODEL` | Default is `qwen/qwen3.8-27b`. Groq's free tier is fast but rate-limited; allowlist the exact model in `LLM_FREE_ALLOWLIST` to keep `LLM_FREE_ONLY=true`. |
| Mistral | `MISTRAL_API_KEY`, `MISTRAL_MODEL` | Use a model enabled for your Mistral API account. |

## 3. Local Ollama networking

The backend process must be able to reach Ollama. If backend and Ollama run on the same computer, `http://127.0.0.1:11434/v1` is usually correct. If the backend runs in Docker, `127.0.0.1` refers to the container, not your host; configure a host-reachable address such as `http://host.docker.internal:11434/v1` where supported, or place both services on a suitable Docker network. If the backend is on another machine, use the Ollama host's LAN address and configure Ollama/network access securely.

The Flutter app talks only to the backend. For Android emulator, use `10.0.2.2` as the host computer address when appropriate; for a physical phone, use the computer's LAN IP. Example: `flutter run --dart-define=BACKEND_URL=http://192.168.1.20:8000`. The address depends on your network.

## 4. Security

- Do not commit `.env`; keep it excluded by `.gitignore`.
- Never place provider keys in Dart, Flutter assets, APK build defines, or client-side configuration.
- The starter backend has IP-based rate limiting but no user authentication. Do not expose it publicly as a production API without authentication, abuse controls, HTTPS, monitoring, and stricter per-user quotas.
- Restrict `ALLOWED_ORIGINS` to your actual web origin(s). CORS is not authentication.
- The backend accepts a provider override in `/chat`; only allow trusted authenticated clients to use that feature in a production deployment.

## 5. Cost expectations

API keys do not make hosted inference free. xAI, OpenRouter, Mistral and Ollama Cloud costs depend on provider pricing, model, usage and account plan. Local Ollama does not charge per API token, but uses your own CPU/RAM/GPU and electricity. A laptop with 8 GB RAM may only run smaller quantized models comfortably, and performance can be slow. Gnani voice services, hosting and other cloud services may also have separate costs. Check each provider's current pricing before enabling it.

## 6. Troubleshooting

- `llm_not_configured` / `no_llm_provider_available`: check `/health`, `.env` spelling, model ID and server logs.
- Ollama connection refused: confirm Ollama is running and the backend can reach the configured URL.
- Model not found: pull the local model or choose a cloud model ID available to your account.
- Flutter still uses Demo Mode: confirm `BACKEND_URL` is set at build/run time and points to the backend, then restart the app.
