# Architecture

```mermaid
flowchart LR
  Mic[User taps microphone] --> VP[Voice provider chain]
  Typed[Typed input] --> CE[ConversationEngine]
  Demo[Hidden demo panel] --> CE
  VP --> CE
  CE --> ED[Deterministic emergency detector]
  ED -->|possible emergency| Confirm[Confirmation UI]
  ED -->|ordinary input| LLM[Optional backend LLM]
  LLM --> Validate[Structured JSON validation]
  Validate -->|invalid or unavailable| Rules[Rule-based fallback]
  Validate -->|valid| Actions[Validated action dispatcher]
  Rules --> Actions
  Actions --> Store[(Hive / MemoryStore)]
  Store --> Screens[Five Flutter screens]
```

## Flutter application

One Flutter/Dart Material 3 application serves Android and Web. `Shell` provides exactly five primary destinations and uses a bottom navigation bar on narrow layouts and a navigation rail on wide layouts. First launch opens `OnboardingScreen`; the demo profile is available there without credentials. `AppServices` is injected with Riverpod.

## Voice architecture

`VoiceProvider` is an interface. The runtime fallback chain is Gnani proxy (only when `BACKEND_URL` exists) → device speech → Demo Voice. The microphone is user-initiated; the Gnani recorder stops after a bounded 12-second session. `speech_to_text`/`flutter_tts` provide device/browser fallbacks. Speech recognition confidence remains null unless a provider actually reports it.

## AI architecture

1. Deterministic emergency phrase detection runs before network/LLM access.
2. Optional backend LLM returns structured intent JSON.
3. Dart validates language, response size and an LLM-specific allow-list.
4. Medicine confirmation additionally requires an explicit positive confirmation in the original utterance; negative/ambiguous phrases do not confirm a dose.
5. `AppServices.dispatch()` executes validated local actions and derives factual responses from persisted data.
6. Invalid/unavailable LLM output falls back to `RuleUnderstander`.

The LLM cannot place calls, send messages, create confirmed emergency events, reset demo data, change medicine schedules or modify dosage.

## Core services and data

`AppServices` owns validated actions, medicine status calculation, scam analysis, mood/emergency event logging and daily summaries. Hive stores JSON maps in collections for medicines, medicine events, guardians, activity, profile and app settings. `MemoryStore` is used when local Hive initialization fails or in tests.

Dose status is derived from scheduled time: pending under 15 minutes, unconfirmed from 15 to under 60 minutes, missed at 60 minutes or later; explicit confirmation overrides derived status. These are prototype assumptions, not clinical recommendations.

## Notifications

Android/iOS schedules medicine reminders at configured times plus optional default meal reminders and evening-summary reminder. These are local notifications, not guardian alerts. Android notification permission is requested. Browser background notifications are not promised; the in-app reminder timer is the fallback.

## Backend

FastAPI is optional and separate from Flutter. Routes: `/health`, `/chat`, `/voice/stt`, `/voice/tts`. Anthropic and Gnani credentials stay server-side. Gnani's heavier Hugging Face pipeline dependencies are optional under `backend/requirements-gnani.txt`.

## Platform and deployment

The ZIP intentionally omits SDK-generated `android/` and full `web/` scaffolding. `scripts/bootstrap.sh` runs `flutter create` using the installed SDK version and applies the Android manifest template. Hosting configs target Flutter's `build/web/` output (Firebase, Netlify, nginx/Docker).

```mermaid
flowchart TB
  Flutter[Flutter source] --> Android[Generated Android platform] --> APK[APK build]
  Flutter --> Web[Generated Web platform] --> WebBuild[build/web]
  WebBuild --> Host[Firebase / Netlify / nginx]
  Flutter -.optional secure calls.-> API[FastAPI proxy] --> LLM[Anthropic]
  API --> Gnani[Gnani Prisma / Timbre]
```

## Production work not included

Guardian authentication, consent management, encrypted cloud sync, external guardian notifications, real phone calls, real location sharing, audit controls and clinical validation must be designed and security-reviewed before a real pilot. Prototype guardian mode is a local role switch only.
