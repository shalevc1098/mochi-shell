#!/usr/bin/env python3
"""The AI chat's one way out (services/Ai.qml): sends a conversation to a model provider and
streams the answer back as JSON lines. Standard library only; run it with `python3 -I`.

  ai.py --chat         request JSON on stdin; prints {"t": "model" | "thinking" | "text" | "done" | "error", ...}
  ai.py --models       request JSON on stdin; prints {"ok", "models": [{"id", "name"}]} or {"ok": false, "error"}
  ai.py --save-key P   the key in MOCHI_AI_KEY (never on the command line, which every user can read)
  ai.py --forget-key P
  ai.py --has-key P    {"ok", "saved", "env"}

Keys are kept in the keyring (secret-tool) or, without one, in a private file. The provider's
usual environment variable (ANTHROPIC_API_KEY...) works too.
"""

import json
import os
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local" / "state") / "mochi-shell"
SECRETS = STATE / "ai-secrets.json"  # only without a keyring
USER_AGENT = "mochi-shell"
ANTHROPIC_VERSION = "2026-10-21"
ENV_KEYS = {
    "anthropic": ["ANTHROPIC_API_KEY"],
    "openai": ["OPENAI_API_KEY"],
    "gemini": ["GEMINI_API_KEY", "GOOGLE_API_KEY"],
    "openrouter": ["OPENROUTER_API_KEY"],
}
# Claude models whose refusals the API can re-run on another model by itself (`fallbacks`)
FALLBACK_MODELS = ["claude-opus-5-5", "claude-opus-5", "claude-sonnet-5-5", "claude-fable-5-1", "claude-fable-5-2"]


class AiError(Exception):
    pass


def emit(obj):
    sys.stdout.write(json.dumps(obj) + "\n")
    sys.stdout.flush()


# --- keys ---

def secret_get(provider):
    try:
        r = subprocess.run(["secret-tool", "lookup", "application", "mochi-shell", "ai", provider],
                           capture_output=True, text=True, timeout=20, stdin=subprocess.DEVNULL)
        if r.returncode == 0 and r.stdout:
            return r.stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        pass
    try:
        return json.loads(SECRETS.read_text()).get(provider)
    except (OSError, ValueError):
        return None


def secrets_file(change):
    try:
        data = json.loads(SECRETS.read_text())
    except (OSError, ValueError):
        data = {}
    if not change(data):
        return
    STATE.mkdir(parents=True, exist_ok=True)
    tmp = SECRETS.with_suffix(".tmp")
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f:
        json.dump(data, f)
    os.replace(tmp, SECRETS)


def secret_store(provider, key):
    """Where it went: "keyring", or "file" when there's no keyring to keep it in."""
    try:
        r = subprocess.run(["secret-tool", "store", "--label", f"mochi-shell AI ({provider})",
                            "application", "mochi-shell", "ai", provider],
                           input=key, capture_output=True, text=True, timeout=120)
        if r.returncode == 0:
            secrets_file(lambda d: d.pop(provider, None) is not None)
            return "keyring"
    except (OSError, subprocess.TimeoutExpired):
        pass
    secrets_file(lambda d: d.update({provider: key}) or True)
    return "file"


def secret_forget(provider):
    try:
        subprocess.run(["secret-tool", "clear", "application", "mochi-shell", "ai", provider],
                       capture_output=True, timeout=20, stdin=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired):
        pass
    secrets_file(lambda d: d.pop(provider, None) is not None)


def env_key(provider):
    for name in ENV_KEYS.get(provider, []):
        if os.environ.get(name):
            return os.environ[name]
    return None


def key_for(req):
    return secret_get(req["provider"]) or env_key(req["provider"]) or ""


# --- HTTP ---

def error_text(e):
    """The provider's own message from an error response, else the HTTP status."""
    try:
        body = json.loads(e.read().decode("utf-8", "replace"))
        err = body.get("error", body)
        if isinstance(err, list):
            err = err[0] if err else {}
        if isinstance(err, dict) and err.get("message"):
            return f"{err['message']} ({e.code})"
        if isinstance(err, str):
            return f"{err} ({e.code})"
    except Exception:
        pass
    return f"HTTP {e.code} {e.reason}"


def request(url, headers, body=None):
    data = json.dumps(body).encode() if body is not None else None
    h = {"User-Agent": USER_AGENT, **headers}
    if data is not None:
        h["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=data, headers=h, method="POST" if data is not None else "GET")
    try:
        return urllib.request.urlopen(req, timeout=300)
    except urllib.error.HTTPError as e:
        raise AiError(error_text(e)) from None
    except urllib.error.URLError as e:
        raise AiError(f"couldn't reach {urllib.parse.urlsplit(url).netloc}: {e.reason}") from None


def sse(resp):
    """The JSON of each `data:` line of a server-sent event stream."""
    for raw in resp:
        line = raw.decode("utf-8", "replace").rstrip("\r\n")
        if not line.startswith("data:"):
            continue
        data = line[5:].strip()
        if not data or data == "[DONE]":
            continue
        try:
            yield json.loads(data)
        except ValueError:
            continue


def get_json(url, headers):
    with request(url, headers) as r:
        return json.loads(r.read().decode("utf-8", "replace"))


# --- providers ---

def anthropic_headers(key, model=""):
    h = {"x-api-key": key, "anthropic-version": ANTHROPIC_VERSION}
    if fallback_ok(model):
        h["anthropic-beta"] = "server-side-fallback-2026-07-01"
    return h


def fallback_ok(model):
    return any(model == m or model.startswith(m + "-2") for m in FALLBACK_MODELS)


def anthropic_chat(req, key):
    if not key:
        raise AiError("add your Anthropic API key in Settings > AI chat")
    base = (req.get("base") or "https://api.anthropic.com").rstrip("/")
    model = req["model"]
    body = {
        "model": model,
        "max_tokens": int(req.get("maxTokens") or 64000),
        "stream": True,
        "messages": [{"role": m["role"], "content": m["text"]} for m in req["messages"]],
    }
    if req.get("system"):
        body["system"] = req["system"]
    if fallback_ok(model):
        # a declined request is re-run on Anthropic's recommended model inside the same call
        body["fallbacks"] = "default"
    stop = None
    with request(f"{base}/v1/messages", anthropic_headers(key, model), body) as r:
        for ev in sse(r):
            kind = ev.get("type")
            if kind == "message_start":
                emit({"t": "model", "model": ev.get("message", {}).get("model", "")})
            elif kind == "content_block_start":
                block = ev.get("content_block", {})
                if block.get("type") in ("thinking", "redacted_thinking"):
                    emit({"t": "thinking"})
                elif block.get("type") == "fallback":
                    emit({"t": "model", "model": block.get("to", {}).get("model", "")})
            elif kind == "content_block_delta":
                delta = ev.get("delta", {})
                if delta.get("type") == "text_delta":
                    emit({"t": "text", "text": delta.get("text", "")})
            elif kind == "message_delta":
                stop = ev.get("delta", {}).get("stop_reason") or stop
            elif kind == "error":
                raise AiError(ev.get("error", {}).get("message", "the stream broke off"))
    if not stop:
        # the connection dropped midway: half an answer looked like a whole one
        raise AiError("the answer broke off")
    return stop


def openai_chat(req, key):
    base = (req.get("base") or "https://api.openai.com/v1").rstrip("/")
    headers = {"Authorization": f"Bearer {key}"} if key else {}
    messages = ([{"role": "system", "content": req["system"]}] if req.get("system") else []) + \
        [{"role": m["role"], "content": m["text"]} for m in req["messages"]]
    stop = None
    thinking = False
    with request(f"{base}/chat/completions", headers, {"model": req["model"], "stream": True, "messages": messages}) as r:
        for ev in sse(r):
            if ev.get("error"):
                err = ev["error"]
                raise AiError(err.get("message", str(err)) if isinstance(err, dict) else str(err))
            for choice in ev.get("choices") or []:
                delta = choice.get("delta") or {}
                if (delta.get("reasoning") or delta.get("reasoning_content")) and not thinking:
                    thinking = True
                    emit({"t": "thinking"})
                if delta.get("content"):
                    emit({"t": "text", "text": delta["content"]})
                stop = choice.get("finish_reason") or stop
    return "refusal" if stop == "content_filter" else stop


def gemini_chat(req, key):
    if not key:
        raise AiError("add your Gemini API key in Settings > AI chat")
    base = (req.get("base") or "https://generativelanguage.googleapis.com/v1beta").rstrip("/")
    body = {"contents": [{"role": "model" if m["role"] == "assistant" else "user", "parts": [{"text": m["text"]}]}
                         for m in req["messages"]]}
    if req.get("system"):
        body["systemInstruction"] = {"parts": [{"text": req["system"]}]}
    stop = None
    model = req["model"].removeprefix("models/")
    with request(f"{base}/models/{model}:streamGenerateContent?alt=sse", {"x-goog-api-key": key}, body) as r:
        for ev in sse(r):
            block = (ev.get("promptFeedback") or {}).get("blockReason")
            if block:
                return "refusal"
            for cand in ev.get("candidates") or []:
                for part in (cand.get("content") or {}).get("parts") or []:
                    if part.get("thought"):
                        emit({"t": "thinking"})
                    elif part.get("text"):
                        emit({"t": "text", "text": part["text"]})
                stop = cand.get("finishReason") or stop
    return "refusal" if stop in ("SAFETY", "PROHIBITED_CONTENT", "BLOCKLIST", "SPII") else stop


def chat(req):
    key = key_for(req)
    kind = req.get("kind")
    if kind == "anthropic":
        stop = anthropic_chat(req, key)
    elif kind == "gemini":
        stop = gemini_chat(req, key)
    else:
        stop = openai_chat(req, key)
    emit({"t": "done", "stop": stop or ""})


def models(req):
    key = key_for(req)
    kind = req.get("kind")
    out = []
    if kind == "anthropic":
        base = (req.get("base") or "https://api.anthropic.com").rstrip("/")
        after = None
        while True:
            page = get_json(f"{base}/v1/models?limit=1000" + (f"&after_id={after}" if after else ""), anthropic_headers(key))
            out += [{"id": m["id"], "name": m.get("display_name") or m["id"]} for m in page.get("data", [])]
            if not page.get("has_more") or not page.get("last_id"):
                break
            after = page["last_id"]
    elif kind == "gemini":
        base = (req.get("base") or "https://generativelanguage.googleapis.com/v1beta").rstrip("/")
        token = None
        while True:
            page = get_json(f"{base}/models?pageSize=1000" + (f"&pageToken={token}" if token else ""), {"x-goog-api-key": key})
            out += [{"id": m["name"].removeprefix("models/"), "name": m.get("displayName") or m["name"]}
                    for m in page.get("models", []) if "generateContent" in m.get("supportedGenerationMethods", [])]
            token = page.get("nextPageToken")
            if not token:
                break
    else:
        base = (req.get("base") or "https://api.openai.com/v1").rstrip("/")
        page = get_json(f"{base}/models", {"Authorization": f"Bearer {key}"} if key else {})
        out = sorted(({"id": m["id"], "name": m.get("name") or m["id"]} for m in page.get("data", [])), key=lambda m: m["id"])
    return out


def main():
    arg = sys.argv[1] if len(sys.argv) > 1 else ""
    if arg == "--chat":
        try:
            chat(json.load(sys.stdin))
        except AiError as e:
            emit({"t": "error", "message": str(e)})
        except Exception as e:
            emit({"t": "error", "message": f"{type(e).__name__}: {e}"})
        return
    if arg == "--models":
        try:
            emit({"ok": True, "models": models(json.load(sys.stdin))})
        except Exception as e:
            emit({"ok": False, "error": str(e)})
        return
    provider = sys.argv[2] if len(sys.argv) > 2 else ""
    if not provider:
        sys.exit("usage: ai.py --chat | --models | --save-key P | --forget-key P | --has-key P")
    if arg == "--save-key":
        key = os.environ.get("MOCHI_AI_KEY", "").strip()
        if not key:
            emit({"ok": False, "error": "no key given"})
            return
        emit({"ok": True, "where": secret_store(provider, key)})
    elif arg == "--forget-key":
        secret_forget(provider)
        emit({"ok": True})
    elif arg == "--has-key":
        emit({"ok": True, "saved": bool(secret_get(provider)), "env": bool(env_key(provider))})


if __name__ == "__main__":
    main()
