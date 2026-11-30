
"""
Aasha Saathi API Proxy
Providers: Gemini, OpenRouter, xAI, Mistral,
           Ollama Cloud, Local Ollama.

Free-only mode is enabled by default.
API keys stay on the backend.
"""

import os
import time
import asyncio
import base64
import tempfile

from pathlib import Path
from collections import defaultdict
from typing import Literal

import httpx

from dotenv import load_dotenv
from fastapi import (
    FastAPI, HTTPException, Request,
    UploadFile, File, Form
)
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field


# --------------------------------------------------
# ENVIRONMENT
# --------------------------------------------------

ROOT = Path(__file__).resolve().parent

for directory in [ROOT, *ROOT.parents]:
    for filename in [".env", ".jenv"]:
        env_file = directory / filename
        if env_file.is_file():
            load_dotenv(env_file, override=False)

# Also support environment files in the backend folder.
load_dotenv(override=False)

FREE_ONLY = os.getenv("LLM_FREE_ONLY", "true").lower() == "true"

SYSTEM_PROMPT = """
You are Aasha Saathi, a caring companion for elderly Indians.

Reply ONLY with valid JSON in this structure:

{
  "intent": "string",
  "language": "te|hi|en",
  "entities": {},
  "action": "none|confirm_medicine_taken|get_missed_medicines|check_suspicious_message|create_mood_event|retrieve_spiritual_content|create_daily_summary|get_medicine_schedule|get_guardian_contacts",
  "requires_confirmation": true,
  "response": "string"
}

Rules:
- Reply in the elder's language.
- Use short, simple, warm sentences.
- Never provide a medical diagnosis.
- Never suggest changing medicine dosage or prescriptions.
- Never independently confirm medicine consumption.
- Never place calls or send messages.
- Ask for confirmation before sensitive actions.
- For emergencies, advise contacting a trusted person
  or local emergency services.
- Return valid JSON only.
"""


app = FastAPI(title="Aasha Saathi API")

origins = [
    x.strip()
    for x in os.getenv(
        "ALLOWED_ORIGINS",
        "http://localhost:3000"
    ).split(",")
    if x.strip()
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_methods=["GET", "POST"],
    allow_headers=["*"],
)

RATE_LIMIT = int(os.getenv("RATE_LIMIT_PER_MIN", "20"))
WINDOW = 60

_hits = defaultdict(list)


# --------------------------------------------------
# REQUEST MODELS
# --------------------------------------------------

class Msg(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(max_length=2000)


class ChatReq(BaseModel):
    system: str | None = None
    messages: list[Msg] = Field(min_length=1, max_length=12)
    provider: str | None = None


# --------------------------------------------------
# RATE LIMIT
# --------------------------------------------------

def _limit(ip: str):
    now = time.time()

    _hits[ip] = [
        t for t in _hits[ip]
        if now - t < WINDOW
    ]

    if len(_hits[ip]) >= RATE_LIMIT:
        raise HTTPException(429, "rate_limited")

    _hits[ip].append(now)


# --------------------------------------------------
# PROVIDERS
# --------------------------------------------------

PROVIDERS = {

    "gemini": {
        "base": "https://generativelanguage.googleapis.com/v1beta/openai",
        "key": "GEMINI_API_KEY",
        "model": "GEMINI_MODEL",
        "default_model": "gemini-2.0-flash",
    },

    "openrouter": {
        "base": "https://openrouter.ai/api/v1",
        "key": "OPENROUTER_API_KEY",
        "model": "OPENROUTER_MODEL",
        "default_model": "openrouter/free",
    },

    "xai": {
        "base": "https://api.x.ai/v1",
        "key": "XAI_API_KEY",
        "model": "XAI_MODEL",
        "default_model": "grok-3-mini",
    },

    "mistral": {
        "base": "https://api.mistral.ai/v1",
        "key": "MISTRAL_API_KEY",
        "model": "MISTRAL_MODEL",
        "default_model": "mistral-small-latest",
    },

    "groq": {
        "base": "https://api.groq.com/openai/v1",
        "key": "GROQ_API_KEY",
        "model": "GROQ_MODEL",
        "default_model": "qwen/qwen3.8-27b",
    },

    "ollama-cloud": {
        "base_env": "OLLAMA_CLOUD_BASE_URL",
        "default_base": "https://ollama.com/v1",
        "key": "OLLAMA_CLOUD_API_KEY",
        "model": "OLLAMA_CLOUD_MODEL",
        "default_model": "gpt-oss:20b",
    },

    "ollama": {
        "base_env": "OLLAMA_BASE_URL",
        "default_base": "http://127.0.0.1:11434/v1",
        "key": "OLLAMA_API_KEY",
        "model": "OLLAMA_MODEL",
        "default_model": "llama3.2:3b",
        "optional_key": True,
    },
}


def _provider_keys(name):

    """All usable credentials for a provider, in priority order."""

    if name == "gemini":

        primary = os.getenv("GEMINI_API_KEY", "").strip()

        extra = [
            key.strip()
            for key in os.getenv("GEMINI_API_KEYS", "").split(",")
            if key.strip()
        ]

        return (
            list(dict.fromkeys([primary] + extra))
            if primary
            else extra
        )

    return [
        os.getenv(
            PROVIDERS[name].get("key", ""), ""
        ).strip()
    ]


def _provider_config(name):

    cfg = PROVIDERS[name]

    base = os.getenv(
        cfg.get("base_env", ""),
        cfg.get("default_base", cfg.get("base", ""))
    ).strip().rstrip("/")

    keys = _provider_keys(name)

    model = os.getenv(
        cfg.get("model", ""),
        cfg["default_model"]
    ).strip()

    configured = bool(
        base and model and
        (any(keys) or cfg.get("optional_key", False))
    )

    return {
        "base": base,
        "keys": keys,
        "key": keys[0] if keys else "",
        "model": model,
        "configured": configured,
    }


# --------------------------------------------------
# FREE MODEL ALLOWLIST
# --------------------------------------------------

def _free_allowlist():

    """
    Example:
    LLM_FREE_ALLOWLIST=gemini:gemini-2.0-flash,
    mistral:mistral-small-latest,
    ollama-cloud:gpt-oss:20b

    Only add models whose free eligibility you have verified.
    """

    raw = os.getenv("LLM_FREE_ALLOWLIST", "")

    result = set()

    for item in raw.split(","):
        item = item.strip()

        if ":" in item:
            provider, model = item.split(":", 1)
            result.add((provider.strip(), model.strip()))

    return result


def _zero_price(value):

    try:
        return float(value) == 0
    except (TypeError, ValueError):
        return False


async def _openrouter_is_free(model):

    """
    Check OpenRouter's published model pricing.
    No inference request is made.
    """

    async with httpx.AsyncClient(
        timeout=httpx.Timeout(15.0)
    ) as client:

        response = await client.get(
            "https://openrouter.ai/api/v1/models"
        )

        response.raise_for_status()

        models = response.json().get("data", [])

        for item in models:

            if item.get("id") == model:

                pricing = item.get("pricing", {})

                return (
                    _zero_price(pricing.get("prompt"))
                    and
                    _zero_price(pricing.get("completion"))
                )

    return False


async def _check_free_access(name, model):

    if not FREE_ONLY:
        return

    # Local inference does not require paid API inference.
    if name == "ollama":
        return

    # xAI is not permitted in free-only mode.
    if name == "xai":
        raise RuntimeError("xai_blocked_free_only")

    # OpenRouter pricing is verified dynamically.
    if name == "openrouter":

        if not await _openrouter_is_free(model):
            raise RuntimeError("openrouter_model_not_free")

        return

    # Other hosted providers require explicit allowlisting.
    if (name, model) not in _free_allowlist():
        raise RuntimeError(
            f"{name}_model_not_verified_free"
        )


# --------------------------------------------------
# PROVIDER ORDER
# --------------------------------------------------

def _provider_order(req_provider=None):

    primary = (
        req_provider or
        os.getenv("LLM_PROVIDER", "gemini")
    ).strip().lower()

    if primary not in PROVIDERS:
        raise HTTPException(422, "unsupported_provider")

    fallback_raw = os.getenv(
        "LLM_FALLBACK_PROVIDERS",
        "ollama,openrouter,gemini,mistral,ollama-cloud"
    )

    fallback = [
        p.strip().lower()
        for p in fallback_raw.split(",")
        if p.strip()
    ]

    if any(p not in PROVIDERS for p in fallback):
        raise HTTPException(
            500,
            "invalid_server_provider_fallback_config"
        )

    return list(dict.fromkeys([primary] + fallback))


# --------------------------------------------------
# LLM REQUEST
# --------------------------------------------------

async def _call_provider(name, messages):

    cfg = _provider_config(name)

    if not cfg["configured"]:
        raise RuntimeError(f"{name}_not_configured")

    await _check_free_access(name, cfg["model"])

    headers = {
        "Content-Type": "application/json"
    }

    if name == "openrouter":

        headers["HTTP-Referer"] = os.getenv(
            "OPENROUTER_SITE_URL",
            "https://aashasaathi.app"
        )

        headers["X-Title"] = "Aasha Saathi"

    payload = {
        "model": cfg["model"],
        "messages": [
            {
                "role": "system",
                "content": SYSTEM_PROMPT
            }
        ] + messages,
        "temperature": 0.2,
        "max_tokens": 500,
    }

    def _content(data):

        content = (
            data.get("choices", [{}])[0]
            .get("message", {})
            .get("content")
        )

        if isinstance(content, list):

            content = "".join(
                part.get("text", "")
                for part in content
                if isinstance(part, dict)
            )

        if not isinstance(content, str) or not content.strip():
            raise RuntimeError(f"{name}_empty_response")

        return content.strip()

    last_error = None

    async with httpx.AsyncClient(
        timeout=httpx.Timeout(35.0, connect=8.0)
    ) as client:

        for key in cfg["keys"] or [""]:

            attempt_headers = dict(headers)

            if key:
                attempt_headers["Authorization"] = (
                    f"Bearer {key}"
                )

            try:

                response = await client.post(
                    f"{cfg['base']}/chat/completions",
                    headers=attempt_headers,
                    json=payload
                )

                response.raise_for_status()

                return _content(response.json())

            except Exception as exc:

                last_error = exc
                continue

    raise last_error or RuntimeError(
        f"{name}_no_credentials"
    )


# --------------------------------------------------
# HEALTH
# --------------------------------------------------

@app.get("/health")
def health():

    providers = {}

    for name in PROVIDERS:

        cfg = _provider_config(name)

        providers[name] = {
            "configured": cfg["configured"],
            "model": cfg["model"] if cfg["configured"] else None,
        }

    return {
        "ok": True,
        "free_only": FREE_ONLY,
        "active_provider": os.getenv(
            "LLM_PROVIDER", "gemini"
        ),
        "llm_configured": any(
            p["configured"] for p in providers.values()
        ),
        "providers": providers,
        "gnani_configured": bool(
            os.getenv("GNANI_API_KEY", "").strip()
        ),
    }


# --------------------------------------------------
# CHAT
# --------------------------------------------------

@app.post("/chat")
async def chat(req: ChatReq, request: Request):

    _limit(
        request.client.host
        if request.client else "unknown"
    )

    if req.messages[-1].role != "user":
        raise HTTPException(
            422,
            "last_message_must_be_user"
        )

    messages = [
        m.model_dump()
        for m in req.messages
    ]

    failures = []

    for name in _provider_order(req.provider):

        try:

            result = await _call_provider(
                name,
                messages
            )

            return {
                "text": result,
                "provider": name
            }

        except Exception as exc:

            # Never expose credentials or provider response bodies.
            failures.append(
                f"{name}:{type(exc).__name__}"
            )

            continue

    raise HTTPException(
        503,
        "no_llm_provider_available: " +
        ",".join(failures)
    )


# --------------------------------------------------
# GNANI STT / TTS
# Official REST API (api.vachana.ai). No local models,
# no transformers/torch, nothing extra to install.
# --------------------------------------------------

_GNANI_BASE = os.getenv(
    "GNANI_BASE_URL", "https://api.vachana.ai"
).rstrip("/")

_GNANI_TTS_MODEL = os.getenv(
    "GNANI_TTS_MODEL", "timbre-v2.5"
)

_GNANI_TIMEOUT = httpx.Timeout(45.0)

_GNANI_LANGS = {
    "te-IN", "hi-IN", "en-IN", "ta-IN",
    "kn-IN", "ml-IN", "mr-IN", "bn-IN",
    "gu-IN", "pa-IN"
}

# App voice -> a voice supported by the Gnani model.
# "Shubhra" is not in the Gnani catalog, so it maps to Kaveri.
_GNANI_VOICE_MAP = {
    "Pranav": "Pranav",
    "Kaveri": "Kaveri",
    "Deepak": "Deepak",
    "Shubhra": "Kaveri",
}


def _gnani_key():
    key = os.getenv("GNANI_API_KEY", "").strip()
    if not key:
        raise HTTPException(503, "gnani_not_configured")
    return key


def _gnani_headers(json_body=False):
    headers = {"X-API-Key-ID": _gnani_key()}
    if json_body:
        headers["Content-Type"] = "application/json"
    return headers


def _gnani_error(exc):
    # Never let a provider error echo the key back to the client.
    key = os.getenv("GNANI_API_KEY", "").strip()
    return str(exc).replace(key, "[REDACTED]")[:200]


@app.post("/voice/stt")
async def gnani_stt(
    request: Request,
    audio: UploadFile = File(...),
    language: str = Form("te-IN")
):

    _limit(
        request.client.host
        if request.client else "unknown"
    )

    if language not in _GNANI_LANGS:
        raise HTTPException(422, "unsupported_language")

    if audio.content_type not in {
        "audio/wav",
        "audio/x-wav",
        "application/octet-stream"
    }:
        raise HTTPException(415, "wav_audio_required")

    raw = await audio.read()

    if not raw or len(raw) > 15 * 1024 * 1024:
        raise HTTPException(
            413,
            "audio_missing_or_too_large"
        )

    def transcribe():

        with httpx.Client(timeout=_GNANI_TIMEOUT) as client:

            response = client.post(
                f"{_GNANI_BASE}/stt/v3",
                headers=_gnani_headers(),
                files={
                    "audio_file": (
                        "audio.wav", raw, "audio/wav"
                    )
                },
                data={"language_code": language}
            )

        if response.status_code != 200:
            raise RuntimeError(
                f"http_{response.status_code}: "
                f"{' '.join(response.text.split())[:160]}"
            )

        payload = response.json()

        return str(
            payload.get("transcript", "")
        ).strip()

    try:

        text = await asyncio.to_thread(transcribe)

        return {
            "text": text,
            "language": language
        }

    except HTTPException:
        raise

    except Exception as exc:
        raise HTTPException(
            502,
            f"gnani_stt_failed: {type(exc).__name__}: "
            f"{_gnani_error(exc)}"
        )


class GnaniTtsReq(BaseModel):

    text: str = Field(
        min_length=1,
        max_length=1200
    )

    language: str = "te-IN"
    voice: str = "Shubhra"


@app.post("/voice/tts")
async def gnani_tts(
    req: GnaniTtsReq,
    request: Request
):

    _limit(
        request.client.host
        if request.client else "unknown"
    )

    if req.language not in _GNANI_LANGS:
        raise HTTPException(422, "unsupported_language")

    if req.voice not in _GNANI_VOICE_MAP:
        raise HTTPException(422, "unsupported_voice")

    def synthesize():

        with httpx.Client(timeout=_GNANI_TIMEOUT) as client:

            response = client.post(
                f"{_GNANI_BASE}/api/v1/tts/inference",
                headers=_gnani_headers(json_body=True),
                json={
                    "text": req.text,
                    "voice": _GNANI_VOICE_MAP[req.voice],
                    "model": _GNANI_TTS_MODEL,
                    "language": req.language,
                    "speed": 1.0,
                    "audio_config": {
                        "sample_rate": 22050,
                        "num_channels": 1,
                        "sample_width": 2,
                        "encoding": "linear_pcm",
                        "container": "wav"
                    }
                }
            )

        if response.status_code != 200:
            raise RuntimeError(
                f"http_{response.status_code}: "
                f"{' '.join(response.text.split())[:160]}"
            )

        audio = response.content

        if len(audio) < 44 or not audio.startswith(b"RIFF"):
            raise ValueError(
                "provider returned invalid wav audio"
            )

        return audio

    try:

        audio = await asyncio.to_thread(synthesize)

        return {
            "audio_base64": base64.b64encode(
                audio
            ).decode("ascii"),
            "content_type": "audio/wav"
        }

    except HTTPException:
        raise

    except Exception as exc:
        raise HTTPException(
            502,
            f"gnani_tts_failed: {type(exc).__name__}: "
            f"{_gnani_error(exc)}"
        )
