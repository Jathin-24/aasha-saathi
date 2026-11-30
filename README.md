# Aasha Saathi

**Your caring voice companion, always by your side.**

A Flutter/Dart elderly-care companion prototype for Android and responsive web. It is designed for Telugu, Hindi and Indian English, with a voice-first elder experience and a local guardian dashboard.

> **Build status:** application code and integration scaffolding are present, but this environment does not have Flutter/Dart or Docker. No Flutter compilation, analyzer, test run, APK, web build or deployment is claimed. See [`BUILD_STATUS.md`](BUILD_STATUS.md).

## Product scope

Five fixed primary destinations:

1. **Home** — tap-to-speak, transcript, large response, typed fallback and hidden demo panel.
2. **Medicine** — scheduled doses, taken confirmation and pending/unconfirmed/missed status.
3. **Scam Check** — pasted text analysis with deterministic OTP/KYC/payment/link rules and safe-looking / suspicious / needs-verification categories.
4. **Emergency** — large help action, confirmation/countdown, cancellation and event history. Calls, messages and location sharing are simulated only.
5. **Guardian Dashboard** — medicine overview, activity timeline, guardian-mode editing and local preferences.

First launch opens a short onboarding setup. A demo profile can be loaded without any account or network. The app stores prototype data (including typed/transcribed conversation text and event metadata; not audio recordings) locally using Hive and falls back to in-memory storage if local initialization fails.

## Architecture

Flutter UI → `VoiceProvider` chain (Gnani proxy → device speech → demo) or typed/demo text → `ConversationEngine` (emergency detector → optional backend LLM → structured-output validation → deterministic fallback) → `AppServices.dispatch()` (allow-listed actions) → Hive/MemoryStore.

The LLM cannot execute emergency calls, external messages, arbitrary code, dosage changes or demo reset. Medicine confirmation is accepted only when the utterance contains an explicit positive confirmation; negative/ambiguous wording falls back instead of confirming.

## Requirements

- Flutter stable with Dart SDK `>=3.3.0 <4.0.0`.
- Android SDK + Java for Android builds.
- Chrome for browser testing.
- Optional Docker for containerized Flutter Web hosting.
- Optional Python 3.10+ for the FastAPI proxy.

## Generate platform scaffolding

The ZIP intentionally omits Flutter-generated Android and Web boilerplate. Generate version-matched platform files locally:

```bash
cd aasha_saathi
# Windows PowerShell:
.\scripts\bootstrap.ps1
# macOS / Linux / Git Bash:
sh scripts/bootstrap.sh
```

This runs `flutter create` for Android/Web, applies `deployment/android/AndroidManifest.xml`, sets Android minSdk to 23 for the recorder/notification plugins, and runs `flutter pub get`.

## Run and build

```bash
flutter analyze
flutter test
flutter test integration_test
flutter run -d chrome
flutter run                         # connected Android device/emulator
flutter build web --release
flutter build apk --debug
flutter build apk --release         # configure signing first
```

Artifacts, when successfully built, are under `build/web/` and `build/app/outputs/flutter-apk/` respectively. This archive does not contain prebuilt artifacts.

## Demo Mode

- On first launch choose **Load demo profile instead**.
- On Home, long-press the **Aasha Saathi** title to open the hidden 13-scenario panel.
- The panel exercises greeting, medicine reminder/confirmation, missed dose, loneliness, devotional snippets, OTP/KYC scam, chest pain, dizziness, guardian summary and reset.
- External alerts/calls/location are visibly marked simulated. Nothing is actually sent or called.
- Demo mode requires no API key, internet connection or microphone.

## Optional backend

The FastAPI proxy keeps API keys off the Flutter client. It supports `/health`, `/chat`, `/voice/stt` and `/voice/tts`. Without the backend, the app uses deterministic understanding and device voice.

```powershell
cd backend
py -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
$env:ANTHROPIC_API_KEY = 'your-key'
$env:LLM_MODEL = 'claude-sonnet-4-5'
uvicorn main:app --host 0.0.0.0 --port 8000
```

Set `ANTHROPIC_API_KEY` and `LLM_MODEL` in the backend process environment to enable cloud conversation. Build/run Flutter with:

```powershell
flutter run --dart-define=BACKEND_URL=http://10.0.2.2:8000
```

Use `http://127.0.0.1:8000` for a browser on the same computer; Android emulator commonly reaches the host via `10.0.2.2`. A physical phone needs the computer's LAN address and matching CORS origin.

### Optional Gnani speech

Gnani credentials stay on the backend. Install the optional heavier speech dependencies and set `GNANI_API_KEY` server-side:

```powershell
cd backend
pip install -r requirements-gnani.txt
$env:GNANI_API_KEY = 'your-gnani-key'
```


Then run Flutter with the same `BACKEND_URL`. The app records audio only after the user taps the microphone; it uploads a bounded WAV recording to the proxy. If Gnani is missing/unavailable, the provider chain falls back to device speech. Official integration details and limits are in [`docs/API_INTEGRATION.md`](docs/API_INTEGRATION.md).

## Web and hosting

Flutter Web uses the same Dart app. Browser STT/TTS and microphone support vary by browser and permission. Background browser notifications are not promised; in-app reminders remain the fallback.

Hosting configs are included:

- Firebase: `firebase.json`
- Netlify: `netlify.toml` and `web/_redirects`
- Docker/nginx: `Dockerfile`, `docker-compose.yml`, `deployment/nginx.conf`

After `flutter build web --release`, deploy with an authorized account:

```bash
firebase deploy --only hosting
# or
netlify deploy --prod --dir=build/web
# or
docker compose up --build
```

Docker serves the Flutter Web build at `http://localhost:3000`. It does not run the optional FastAPI backend.

## Documentation

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)
- [`docs/PRIVACY_AND_SAFETY.md`](docs/PRIVACY_AND_SAFETY.md)
- [`docs/API_INTEGRATION.md`](docs/API_INTEGRATION.md)
- [`docs/TESTING.md`](docs/TESTING.md)
- [`docs/DEMO_SCRIPT.md`](docs/DEMO_SCRIPT.md)
- [`docs/LAUNCH_PLAN.md`](docs/LAUNCH_PLAN.md)
- [`docs/HACKATHON_SUBMISSION.md`](docs/HACKATHON_SUBMISSION.md)
- [`docs/ASSUMPTIONS.md`](docs/ASSUMPTIONS.md)

## Limitations to understand before a real pilot

This is a hackathon prototype, not a medical device or emergency-response service. There is no guardian authentication/cloud synchronization; simulated alerts are not sent externally; device/browser speech support varies; Gnani requires a key and optional server dependencies; scam and emergency phrase detection are fallible; local notifications require Android permission and platform setup; browser background scheduling is not supported; devotional content is limited to short excerpts. Native-language content requires Telugu/Hindi review. Do not rely on this app instead of emergency services or professional medical advice.
