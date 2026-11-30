# Aasha Saathi — deployment & sharing guide

This app has **three pieces**. You do not need all three to share a working test build.

| Piece | Host | Needed for testing? |
|---|---|---|
| Flutter Web | Vercel | Only if you want a browser link |
| FastAPI backend | Render (recommended) / Railway | Only for cloud AI + Gnani voice |
| Android APK | Share the `.apk` file | Yes — works fully offline in Demo Mode |

The Flutter app has a deterministic offline fallback. If `BACKEND_URL` is empty, it runs in
**Demo Mode / device speech** with no server at all. That is the safest build to share first.

---

## 1. Push to GitHub (already done in this workspace)

```powershell
git remote -v
git log -1 --oneline
```

Repo: `https://github.com/Jathin-24/aasha-saathi`

`.env` is git-ignored — **never commit API keys**. The cloud platform gets them as env vars.

### Build the APK and web in GitHub (recommended)

`.github/workflows/build.yml` builds both on every push to `main`.

1. GitHub → repo → **Settings → Secrets and variables → Actions → New repository secret**
   - Name: `BACKEND_URL`
   - Value: your deployed backend URL, e.g. `https://aasha-saathi-api.onrender.com`
   - If you leave this unset, both builds run in **offline Demo Mode** (still fully testable).
2. Push a commit (or run **Actions → Build APK and Web → Run workflow**).
3. Download from the completed run:
   - `aasha-saathi-apk` → `app-release.apk` (share this file with testers)
   - `aasha-saathi-web` → contents of `build/web` (upload to Vercel)
4. For a permanent download link, push a tag:
   ```powershell
   git tag v1.0.0
   git push origin v1.0.0
   ```
   The workflow attaches the APK to a GitHub Release automatically.

---

## 2. Deploy the backend (FastAPI) — Render

1. Go to <https://dashboard.render.com/> → **New + → Web Service** → connect the GitHub repo.
2. Render detects `render.yaml`. If it asks manually, use:
   - **Build command:** `pip install -r backend/requirements.txt`
   - **Start command:** `uvicorn backend.main:app --host 0.0.0.0 --port $PORT`
3. In **Environment**, add the keys from your local `.env` (values only, no quotes):
   - `LLM_PROVIDER`, `LLM_FALLBACK_PROVIDERS`, `LLM_MODEL`
   - one real provider key, e.g. `GEMINI_API_KEY` or `OPENROUTER_API_KEY`
   - `OLLAMA_CLOUD_API_KEY`, `OLLAMA_CLOUD_BASE_URL`, `OLLAMA_CLOUD_MODEL` (if using Ollama Cloud)
   - `GNANI_API_KEY` (only if you want server STT/TTS)
   - `ALLOWED_ORIGINS` — set to your Vercel URL, e.g. `https://aasha-saathi.vercel.app` (comma-separated for multiple)
4. Deploy. Confirm: `https://<your-service>.onrender.com/health` returns JSON with `"ok": true`.

> Render free instances sleep after inactivity; the first request after a pause can take ~30 s.
> The app falls back to offline mode while the backend wakes up.

**Railway alternative:** new project → deploy from GitHub → same start command → add the same env vars.

---

## 3. Deploy Flutter Web to Vercel

Your Vercel CLI login is **expired** (`npx vercel whoami` → `login_required`). Re-login first:

```powershell
cd C:\Users\user\Downloads\Aasha_Saathi_Complete_Submission_v2\aasha_saathi
npx vercel login
```

Then build locally with your public backend URL and deploy the prebuilt output:

```powershell
flutter build web --release --dart-define=BACKEND_URL=https://<your-service>.onrender.com
npx vercel build
npx vercel deploy --prebuilt --prod
```

`vercel.json` sets `build/web` as the output directory and rewrites all routes to `index.html`
(required for Flutter's URL routing).

If you prefer the Vercel dashboard: **Add New → Project → import the GitHub repo**, set
**Output Directory = `build/web`**, and connect a GitHub Action that runs the Flutter build first.

---

## 4. Build the APK you share

With a hosted backend (AI enabled):

```powershell
flutter build apk --release --dart-define=BACKEND_URL=https://<your-service>.onrender.com
```

For an **offline Demo Mode APK** (no backend, safest to share, no keys involved):

```powershell
flutter build apk --release
```

APK location:
`build\app\outputs\flutter-apk\app-release.apk`

The release build currently uses the debug signing key, which is fine for test distribution.
It is **not** a Play Store signing key.

---

## 5. What testers need to know

- Open the app → onboarding → try a Demo Mode scenario first.
- Voice on device uses `flutter_tts` / `speech_to_text`; cloud STT/TTS needs `GNANI_API_KEY` on the backend.
- If the backend is asleep or unreachable, the app still answers using local deterministic logic —
  so a tester without internet can still explore the UI.
- For web, microphone permission must be granted in the browser.

---

## Security notes

- API keys live **only** in the backend environment. The Flutter bundle contains only the backend URL.
- `ALLOWED_ORIGINS` must include your real Vercel domain or browser `/chat` calls will be blocked by CORS.
- Rotating a key means changing it in the hosting dashboard and redeploying the backend.
