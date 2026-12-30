"""Only conversational text goes to a model. Adapters never execute tools."""
import json
import os
import subprocess
import tomllib
from pathlib import Path
from urllib import error, parse, request

CONFIG = Path.home() / ".config/rara/config.toml"


def settings():
    with CONFIG.open("rb") as source:
        return tomllib.load(source)


class ProviderError(Exception):
    pass


class NoRedirect(request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def api_key(config):
    value = os.environ.get(config.get("key_env", "RARA_API_KEY"))
    if value:
        return value
    result = subprocess.run(
        ["secret-tool", "lookup", "service", "rara", "profile", config["keyring_id"]],
        capture_output=True, text=True, timeout=5)
    if result.returncode or not result.stdout.strip():
        raise ProviderError("Kunci API belum tersedia di keyring atau variabel lingkungan.")
    return result.stdout.strip()


def post(endpoint, payload, timeout, token=None):
    url = parse.urlsplit(endpoint)
    if url.scheme != "https" and not (url.scheme == "http" and url.hostname in
                                      ("127.0.0.1", "localhost", "::1")):
        raise ProviderError("Gunakan HTTPS untuk API di luar laptop.")
    if url.username or url.password or url.query or url.fragment:
        raise ProviderError("Alamat API harus bebas kredensial dan parameter.")
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    req = request.Request(endpoint, json.dumps(payload).encode(), headers)
    opener = request.build_opener(NoRedirect(), request.ProxyHandler({}))
    with opener.open(req, timeout=timeout) as response:
        return json.loads(response.read(1024 * 1024))


def ollama(config, messages):
    endpoint = config["endpoint"] or "http://127.0.0.1:11434/api/chat"
    reply = post(endpoint, {"model": config["model"], "messages": messages,
                            "stream": False, "options": {"num_predict": 300}},
                 config["timeout_seconds"])
    return reply["message"]["content"]


def compatible(config, messages):
    if not config["endpoint"]:
        raise ProviderError("Isi endpoint chat completions di konfigurasi Runa.")
    reply = post(config["endpoint"], {"model": config["model"], "messages": messages,
                                      "max_tokens": 300, "stream": False},
                 config["timeout_seconds"], api_key(config))
    return reply["choices"][0]["message"]["content"]


ADAPTERS = {"ollama": ollama, "openai_compatible": compatible}


def answer(config, history, prompt):
    provider = config["provider"]
    if provider == "local":
        return "Aku sedang dalam mode lokal. Untuk pertanyaan ini, pilih model di konfigurasi Runa."
    if provider not in ADAPTERS or not config["model"].strip():
        raise ProviderError("Periksa pilihan provider dan model di konfigurasi Runa.")
    messages = [{"role": "system", "content": "Namamu Runa. Jawab singkat dalam bahasa Indonesia "
                 "santai untuk dibacakan. Hindari emoji dan format Markdown. Jangan mengaku "
                 "melakukan tindakan di komputer. Kamu hanya bisa menjawab dengan teks."}]
    messages.extend(history)
    messages.append({"role": "user", "content": prompt})
    try:
        response = ADAPTERS[provider](config, messages)
        if not isinstance(response, str) or not response.strip():
            raise ProviderError("Model mengembalikan jawaban kosong.")
        return response.strip()
    except error.HTTPError as exc:
        raise ProviderError(f"API menolak permintaan (HTTP {exc.code}).") from None
    except (OSError, subprocess.SubprocessError, ValueError, KeyError, TypeError, IndexError):
        raise ProviderError("Model belum bisa dihubungi. Periksa alamat, model, dan koneksi.") from None
