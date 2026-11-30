# Hackathon submission

## Problem / solution / impact
Aasha Saathi is a voice-first multilingual elderly-care companion focused on companionship, medicine reminders, scam awareness, emergency help flow and family visibility. The intended impact and proposed pilot measures are described in `README.md` and `docs/LAUNCH_PLAN.md`; no impact metric is claimed as achieved.

## Technology
- Flutter + Dart + Material 3; one codebase for Android and Web.
- Riverpod state management; Hive local persistence with memory fallback.
- Device speech (`speech_to_text`, `flutter_tts`) and optional Gnani Prisma/Timbre via FastAPI proxy.
- Optional FastAPI + Anthropic Messages API; deterministic fallback when unavailable.
- Local notifications on Android/iOS; browser uses in-app reminder fallback.

## Safety and API dependency behavior
- No API key or internet is required for onboarding/demo scenarios and deterministic workflows.
- LLM unavailable → deterministic rule understanding.
- Gnani unavailable → device speech; if unavailable, typed text and visible responses remain.
- Microphone denied → typed text input.
- Local storage initialization fails → in-memory store for the current session.
- Calls, guardian notifications and location sharing are simulated only.
- No dosage modification or medical diagnosis.

## Demo
Follow `docs/DEMO_SCRIPT.md`. On first launch choose Load demo profile; long-press the Aasha Saathi title on Home for the 13 scenario panel.

## Build / deploy
Run `sh scripts/bootstrap.sh`, then `flutter analyze`, `flutter test`, `flutter test integration_test`, `flutter build web --release` and `flutter build apk --debug`. Deploy `build/web/` through Firebase or Netlify using the included configuration. Docker serves the Flutter Web build on port 3000. Publishing requires the owner's hosting account and authorization.

## GitHub
```bash
git init
git add .
git commit -m "Aasha Saathi Flutter prototype"
git branch -M main
git remote add origin <your-repository-url>
git push -u origin main
```
Confirm `.env`, API keys, recordings and personal data are excluded before pushing.

## Final checklist
- [ ] Run bootstrap on local Flutter SDK
- [ ] Run analyzer, unit tests and integration tests
- [ ] Test Android permissions, voice and notifications on real device
- [ ] Test web layout and browser microphone permissions over HTTPS
- [ ] Verify backend and optional Gnani credentials/quota
- [ ] Build APK and Flutter Web release
- [ ] Deploy and record the real public URL
- [ ] Review Telugu/Hindi translations and spiritual excerpts
- [ ] Review pitch deck PDF/PPTX and record demo video
- [ ] Add production authentication/security before any real pilot
