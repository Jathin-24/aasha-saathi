# Testing and verification

## Execution status

No Flutter/Dart SDK is installed in the generation environment. Therefore **no Flutter analyzer, unit test, widget test, integration test, Android build, Web build or device/browser test has been executed**. Do not treat source presence as a passing test result.

Python source was syntax-compiled with `py_compile`; ZIP integrity is checked during packaging. Backend runtime and optional Gnani model execution remain unverified.

## Automated tests included

- `test/core_services_test.dart`: scam classification, emergency phrases in Telugu/Hindi/English, dose status progression, explicit confirmation persistence, disallowed action and simulated emergency alerts.
- `test/engine_test.dart`: mixed-language confirmation, invalid LLM fallback, blocked actions, emergency-before-LLM and no false medicine confirmation.
- `test/reminder_test.dart`: first reminder, one repeat, missed status and simulated guardian log.
- `test/voice_test.dart`: Demo Voice transcript, missing-Gnani fallback and no-speech behavior.
- `integration_test/app_flow_test.dart`: onboarding demo-profile path and five primary destinations.

## Commands to run locally

```powershell
.\scripts\bootstrap.ps1
flutter analyze
flutter test
flutter test integration_test
flutter run -d chrome
flutter run                         # Android device/emulator
flutter build web --release
flutter build apk --debug
```

## Manual acceptance checklist

1. Complete onboarding and restart; profile remains persisted.
2. Load demo profile and long-press the logo; verify all 13 demo scenarios.
3. Confirm a scheduled dose; verify dashboard and medicine screen update.
4. Say/type a negative medicine statement (e.g. "I have not taken my BP tablet"); verify it is not confirmed.
5. Test OTP-only, KYC, shortened URL and harmless text; verify risk labels and reasons.
6. Trigger chest pain/dizziness; verify confirmation countdown and cancel behavior.
7. Confirm emergency; verify all external actions are labelled simulated.
8. Android: grant microphone and notification permissions; test Telugu/Hindi/English on a device with matching speech packs.
9. Web: test HTTPS microphone permission, typed fallback, browser speech support and narrow/wide layouts.
10. Backend: verify `/health`, `/chat` fallback, Gnani 503 without key, then configure keys and verify speech endpoints.

## Known unverified areas

Package-version compatibility, Flutter compile, notification plugin receiver setup, Hive persistence on target devices, record/WAV support on each browser, Gnani API entitlement and model downloads, Anthropic model access, Firebase/Netlify deployment and Docker image build.
