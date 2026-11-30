
import os
import requests
from dotenv import load_dotenv

load_dotenv(".env")

api_key = os.getenv("OPENROUTER_API_KEY", "").strip()

if not api_key:
    print("[FAIL] OPENROUTER_API_KEY not found")
    raise SystemExit(1)

try:
    response = requests.get(
        "https://openrouter.ai/api/v1/models",
        headers={"Authorization": f"Bearer {api_key}"},
        timeout=20
    )

    if response.status_code != 200:
        print(f"[FAIL] HTTP {response.status_code}")
        print(response.text[:300])
        raise SystemExit(1)

    models = response.json().get("data", [])

    free_models = [
        model for model in models
        if float(model.get("pricing", {}).get("prompt", -1)) == 0
        and float(model.get("pricing", {}).get("completion", -1)) == 0
    ]

    print("[PASS] OpenRouter API reachable")
    print(f"Total models listed: {len(models)}")
    print(f"Free-priced models found: {len(free_models)}")
    print("\nFREE-PRICED MODELS:\n")

    for model in free_models:
        print(model["id"])

except requests.exceptions.RequestException as error:
    print(f"[FAIL] Connection error: {error}")

