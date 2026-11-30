
import os
import requests
from dotenv import load_dotenv

load_dotenv()

TIMEOUT = 15

def get_key(*names):
    for name in names:
        value = os.getenv(name)
        if value and value.strip():
            return value.strip()
    return None

def test_api(name, key, url, headers=None, params=None):
    if not key:
        print(f"[SKIP] {name}: API key not found in .env")
        return

    try:
        h = headers or {}
        response = requests.get(
            url,
            headers=h,
            params=params,
            timeout=TIMEOUT
        )

        if response.status_code == 200:
            print(f"[PASS] {name}: Key accepted, API reachable")
        elif response.status_code == 401:
            print(f"[FAIL] {name}: Invalid or unauthorized API key")
        elif response.status_code == 403:
            print(f"[FAIL] {name}: Access forbidden / tier restriction")
        elif response.status_code == 429:
            print(f"[WARN] {name}: Rate limit or quota exceeded")
        else:
            print(
                f"[WARN] {name}: HTTP {response.status_code} - "
                f"{response.text[:200]}"
            )

    except requests.exceptions.Timeout:
        print(f"[FAIL] {name}: Connection timed out")
    except requests.exceptions.ConnectionError:
        print(f"[FAIL] {name}: Cannot connect to API")
    except Exception as e:
        print(f"[FAIL] {name}: {e}")


print("\n========== LLM PROVIDER TESTS ==========\n")

# xAI
xai = get_key("XAI_API_KEY")
test_api(
    "xAI",
    xai,
    "https://api.x.ai/v1/models",
    {"Authorization": f"Bearer {xai}"} if xai else None
)

# Mistral
mistral = get_key("MISTRAL_API_KEY")
test_api(
    "Mistral",
    mistral,
    "https://api.mistral.ai/v1/models",
    {"Authorization": f"Bearer {mistral}"} if mistral else None
)

# Ollama Cloud
ollama_cloud = get_key("OLLAMA_CLOUD_API_KEY", "OLLAMA_API_KEY")
test_api(
    "Ollama Cloud",
    ollama_cloud,
    "https://ollama.com/api/tags",
    {"Authorization": f"Bearer {ollama_cloud}"} if ollama_cloud else None
)

# Local Ollama (no API key required)
try:
    host = os.getenv("OLLAMA_HOST", "http://localhost:11434")
    r = requests.get(host.rstrip("/") + "/api/tags", timeout=5)
    if r.status_code == 200:
        models = r.json().get("models", [])
        print(f"[PASS] Local Ollama: Running, {len(models)} model(s) installed")
    else:
        print(f"[WARN] Local Ollama: HTTP {r.status_code}")
except requests.exceptions.RequestException:
    print("[SKIP] Local Ollama: Not running or not reachable")

# Google Gemini
gemini = get_key("GEMINI_API_KEY", "GOOGLE_API_KEY")
test_api(
    "Google Gemini",
    gemini,
    "https://generativelanguage.googleapis.com/v1beta/models",
    params={"key": gemini} if gemini else None
)

print("\n========== TEST COMPLETE ==========\n")
