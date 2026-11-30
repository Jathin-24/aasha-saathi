# Build status — Aasha Saathi

**Source generation status: application code and integration scaffolding updated. Build/test status: unverified.**

| Area | Status | Notes |
|---|---|---|
| Flutter/Dart source | Present | Five primary screens, onboarding, settings, Riverpod services and local models |
| Local persistence | Present | Hive + MemoryStore fallback; profile, app settings, medicines, guardians and events |
| Demo Mode | Present | 13 scenarios; reset uses a restricted local service action |
| AI architecture | Present | Optional backend LLM, structured JSON validation, explicit medicine confirmation guard, deterministic fallback |
| Voice | Present | Gnani proxy adapter, device provider, demo provider and fallback chain; credentials required for Gnani |
| Gnani backend | Present | `/voice/stt` and `/voice/tts`; optional Hugging Face dependencies; not runtime-verified |
| Android shared text | Present | `receive_sharing_intent` wired to Scam Check; Android intent filter template included |
| Local notifications | Present | Android/iOS daily medicine, meal and summary reminders; Android permission/receiver setup template included |
| Onboarding | Present | Elder name, language, guardian contact, optional first medicine, demo profile path |
| Backend | Present | FastAPI `/health`, `/chat`, `/voice/stt`, `/voice/tts`; optional credentials |
| Android/Web scaffolding | Not generated | Intentionally generated on user's machine with `scripts/bootstrap.ps1` (Windows) or `sh scripts/bootstrap.sh` (macOS/Linux) |
| Android APK | Not built | No Flutter/Android SDK in generation environment |
| Flutter Web build | Not built | No Flutter SDK in generation environment |
| Tests | Written, not run | Flutter/Dart unavailable here |
| Backend runtime | Not run | Python syntax compilation only |
| Deployment | Not done | Hosting configs and commands included; account authorization required |
| GitHub | Not published | Repository-ready source only |
| Pitch deck | Included | Editable PPTX and PDF carried forward from uploaded archive; not regenerated in this pass |
| ZIP | To be repackaged | Final archive verification performed after packaging |

## Environment inspected

- Flutter: unavailable
- Dart: unavailable
- Java: available
- Git: available
- Docker: unavailable
- Python: 3.13.5

## Remaining actions for the owner

1. Install Flutter/Dart and Android SDK.
2. Run `sh scripts/bootstrap.sh` to generate Android/Web platform folders.
3. Run `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter test integration_test`; resolve SDK/package-version-specific issues.
4. Configure backend secrets in the server environment; install `backend/requirements-gnani.txt` only if using Gnani.
5. Verify microphone/notification behavior on actual Android devices and browsers.
6. Build APK/Web output and deploy with your own hosting accounts.
7. Add guardian authentication and secure synchronization before any real-world pilot.

## Implementation phase map

| Prompt phase | Code/configuration in this archive | Owner-side step still required |
|---|---|---|
| 0. Environment inspection | Current generation environment inspected | None; this environment has no Flutter/Dart/Docker |
| 1. Flutter foundation | Core Flutter app, five screens, responsive shell, onboarding, settings, demo panel | Generate SDK platform folders and compile |
| 2. Local functionality | Local models/store, medicine, scam, emergency, mood, summary and activity workflows | Run tests and validate device persistence |
| 3. Voice | Gnani proxy adapter, device STT/TTS, Demo Voice, fallback, permissions and volume/voice preferences | Add Gnani key/dependencies; test mic/voice on device/browser |
| 4. AI | Optional LLM proxy, structured parser, conversation context, allow-list and deterministic fallback | Add LLM key/model and verify provider access |
| 5. Complete flows | Typed, voice and demo paths share the validated service pipeline; emergency and medicine safeguards | Execute full manual/demo checks |
| 6. Backend | FastAPI health/chat/Gnani STT/TTS routes, validation, rate limit and env configuration | Install/run backend and set secrets |
| 7. Web | Flutter Web-compatible Dart UI and Firebase/Netlify/nginx configuration | Generate `web/`, build and deploy |
| 8. Android | Manifest template, permissions, notification receivers, share-text intent and bootstrap scripts | Generate `android/`, install SDK packages, build APK |
| 9. Deployment | Firebase, Netlify and Docker configs/commands | Owner login, hosting project/domain and publish |
| 10. Testing | Unit and integration tests written | Owner runs analyzer/tests and fixes SDK-specific findings |
| 11. Documentation/deck | Required Markdown docs plus PPTX/PDF deck | Review final content and record pitch/demo |
| 12. ZIP/GitHub | Source archive prepared; GitHub-ready ignore/config | Publish to an authorized GitHub repository if desired |

The implementation phases have been filled in source/configuration to the extent possible without the local Flutter SDK, credentials or deployment accounts. A runnable build is the intended next owner-side check, not a result verified in this environment.
