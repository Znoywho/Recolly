# ---
# jupyter:
#   jupytext:
#     text_representation:
#       extension: .py
#       format_name: hydrogen
#       format_version: '1.3'
#       jupytext_version: 1.19.6
#   kernelspec:
#     display_name: Python 3
#     language: python
#     name: python3
# ---

# %% [markdown]
# # Recolly: Ollama + PhoWhisper on Kaggle
#
# Runs an Ollama server (LLM) and a speech server with PhoWhisper (speech-to-text) on Kaggle's GPUs, and exposes both through Cloudflare tunnels so the Recolly backend can call them. These models are too slow on a laptop CPU, so the backend has no local model.
#
# **Before running** (right sidebar, *Session options*):
# - Accelerator: **GPU T4 x2**
# - Internet: **On** (needs a phone-verified Kaggle account)
#
# Optional (Add-ons > Secrets, attach to this notebook): `NGROK_AUTHTOKEN` + `NGROK_DOMAIN` (free ngrok account, dashboard > Domains) give the speech server a fixed URL; `ASR_TOKEN` keeps its token fixed. Without them, both use random Cloudflare quick tunnels.
#
# Then *Run All*. The last cells print the public URL to put in the server's `.env`.
#
# **Warning:** Ollama has no authentication. Anyone with the tunnel URL can use the model, so stop the session when the demo is over. The speech server checks a random token made each session (`ASR_TOKEN`). Never commit this notebook with its outputs: they contain the URLs and the token.

# %% [markdown]
# ## 1. Settings

# %%
# Models to pull. The first one is the main (large) model.
# Add a second, smaller one for JSON extraction, e.g. "qwen2.5:7b".
MODEL_NAMES = ["qwen2.5:14b"]  # chosen in kaggle_voice_eval.ipynb: best TSR on real audio with A2a repair

OLLAMA_PORT = 11434
OLLAMA_URL = f"http://localhost:{OLLAMA_PORT}"
OLLAMA_LOG_PATH = "/kaggle/working/ollama.log"
TUNNEL_LOG_PATH = "/kaggle/working/cloudflared.log"

# Speech-to-text. medium: best deadline accuracy in kaggle_voice_eval (0.968), faster than large.
ASR_MODEL_NAME = "vinai/PhoWhisper-medium"
ASR_PORT = 8001
ASR_GPU = "1"  # second T4; Ollama keeps its model on the first one
ASR_SERVER_PATH = "/kaggle/working/asr_server.py"
ASR_LOG_PATH = "/kaggle/working/asr_server.log"
ASR_TUNNEL_LOG_PATH = "/kaggle/working/cloudflared_asr.log"
NGROK_LOG_PATH = "/kaggle/working/ngrok_asr.log"


def read_kaggle_secret(name: str) -> str | None:
    """Return a Kaggle secret (Add-ons > Secrets), or None when it is not set or not attached."""
    try:
        from kaggle_secrets import UserSecretsClient
        return UserSecretsClient().get_secret(name).strip()  # a pasted secret often carries a trailing newline
    except Exception:
        return None


# Optional Kaggle secrets. With NGROK_AUTHTOKEN + NGROK_DOMAIN the speech server gets a fixed URL,
# and with ASR_TOKEN its token stays the same too, so the server .env needs no edit per session.
NGROK_AUTHTOKEN = read_kaggle_secret("NGROK_AUTHTOKEN")
NGROK_DOMAIN = read_kaggle_secret("NGROK_DOMAIN")  # e.g. "abc-123.ngrok-free.app"


# %% [markdown]
# ## 2. Check the GPUs
# You should see two Tesla T4 cards with about 15 GB each.

# %%
!nvidia-smi --query-gpu=index,name,memory.total,memory.used --format=csv

# %% [markdown]
# ## 3. Install Ollama

# %%
!apt-get install -y -qq zstd > /dev/null
!curl -fsSL https://ollama.com/install.sh | sh
!ollama --version

# %% [markdown]
# ## 4. Start the Ollama server

# %%
import json
import os
import subprocess
import time
import urllib.request


def start_ollama_server() -> subprocess.Popen:
    """Start `ollama serve` in the background, writing its output to a log file."""
    environment = dict(os.environ)
    environment["OLLAMA_HOST"] = f"0.0.0.0:{OLLAMA_PORT}"
    environment["OLLAMA_MAX_LOADED_MODELS"] = str(len(MODEL_NAMES))  # keep every model in VRAM
    environment["OLLAMA_KEEP_ALIVE"] = "-1"  # never unload a model between requests
    log_file = open(OLLAMA_LOG_PATH, "a")  # "w" would wipe the log of a server that is still running
    return subprocess.Popen(["ollama", "serve"], env=environment, stdout=log_file, stderr=log_file)


def server_answers(url: str) -> bool:
    """Return True when GET `url` succeeds, i.e. that server is already up."""
    try:
        urllib.request.urlopen(url, timeout=5)
        return True
    except OSError:
        return False


def wait_until_server_is_ready(timeout_seconds: int = 60) -> None:
    """Poll GET /api/tags until the server answers, or fail after the timeout."""
    deadline = time.time() + timeout_seconds
    while time.time() < deadline:
        try:
            urllib.request.urlopen(f"{OLLAMA_URL}/api/tags", timeout=2)
            return
        except OSError:
            time.sleep(1)
    raise RuntimeError(f"Ollama did not start, see {OLLAMA_LOG_PATH}")


# A re-run must not start a second copy: it loses the port, exits, and `ollama_process` would point at it
if not server_answers(f"{OLLAMA_URL}/api/tags"):
    ollama_process = start_ollama_server()
wait_until_server_is_ready()
print("Ollama server is running")

# %% [markdown]
# ## 5. Pull the models
# `gemma3:12b` is about 8 GB, so this takes a few minutes on every new session.

# %%
for model_name in MODEL_NAMES:
    print(f"Pulling {model_name} ...")
    subprocess.run(["ollama", "pull", model_name], check=True)

!ollama list


# %% [markdown]
# ## 6. Load the models and test them in Vietnamese
# The first call loads the model into VRAM (slow); later calls are fast.

# %%
def send_chat_request(model_name: str, system_prompt: str, user_message: str) -> str:
    """Call POST /api/chat on the local server and return the reply text."""
    payload = {
        "model": model_name,
        "messages": [
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": user_message},
        ],
        "stream": False,
    }
    request = urllib.request.Request(
        f"{OLLAMA_URL}/api/chat",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(request, timeout=600) as response:
        return json.loads(response.read())["message"]["content"].strip()


TEST_SYSTEM_PROMPT = (
    'Bạn là Recolly. Tính cách: bạn thân hay cà khịa nhẹ. '
    'Người dùng đang nợ 3.5 giờ ngủ. Deadline gần nhất: Báo cáo AI, 9 giờ sáng mai. '
    'Viết đúng 1 câu động viên bằng tiếng Việt, xưng "tui", gọi "bạn". Chỉ trả về câu đó.'
)

for model_name in MODEL_NAMES:
    start_time = time.time()
    reply = send_chat_request(model_name, TEST_SYSTEM_PROMPT, "Cho tui một câu đi.")
    print(f"[{model_name}] ({time.time() - start_time:.1f}s) {reply}")

!ollama ps
!nvidia-smi --query-gpu=index,memory.used,memory.total --format=csv

# %% [markdown]
# ## 7. Start the speech server (PhoWhisper)
#
# A small HTTP server (standard library only) on its own GPU. `POST /transcribe` takes raw audio bytes with `Authorization: Bearer <ASR_TOKEN>` and returns `{"text": ...}`; `GET /health` answers without a token. The first start downloads the model (about 1.5 GB). Timetable photos are read by Gemini, not here (see `docs/ocr-pipeline.md`).

# %%
import secrets
import shutil

if shutil.which("ffmpeg") is None:  # decodes the uploaded phone audio
    subprocess.run("apt-get -qq update && apt-get -qq install -y ffmpeg > /dev/null", shell=True, check=True)

ASR_SERVER_CODE = r"""
import hmac
import json
import os
import subprocess
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import numpy as np
import torch
import transformers
from transformers import pipeline

MODEL_NAME = os.environ["ASR_MODEL"]
TOKEN = os.environ["ASR_TOKEN"]
SAMPLE_RATE = 16_000  # Whisper models expect 16 kHz mono audio
MAX_AUDIO_BYTES = 25 * 1024 * 1024  # same limit as the backend

dtype_name = "dtype" if int(transformers.__version__.split(".")[0]) >= 5 else "torch_dtype"
asr = pipeline("automatic-speech-recognition", model=MODEL_NAME, device=0, chunk_length_s=30,
               **{dtype_name: torch.float16})
gpu_lock = threading.Lock()  # one GPU: run one model call at a time


def decode_audio(audio_bytes: bytes) -> np.ndarray:
    '''Decode any audio file to a 16 kHz mono float32 waveform with ffmpeg.

    Goes through a temp file: phone .m4a files keep their index at the end, which a pipe cannot seek to.
    '''
    with tempfile.NamedTemporaryFile() as audio_file:
        audio_file.write(audio_bytes)
        audio_file.flush()
        output = subprocess.run(["ffmpeg", "-v", "error", "-i", audio_file.name, "-f", "f32le", "-ac", "1",
                                 "-ar", str(SAMPLE_RATE), "-"], capture_output=True, check=True)
    return np.frombuffer(output.stdout, dtype=np.float32).copy()


class AsrHandler(BaseHTTPRequestHandler):
    '''GET /health and POST /transcribe (audio).'''

    def do_GET(self):
        '''Health check, no token needed.'''
        if self.path == "/health":
            self.reply(200, {"status": "ok", "model": MODEL_NAME})
        else:
            self.reply(404, {"error": "not found"})

    def do_POST(self):
        '''Check the path, token and size, then run speech-to-text.'''
        if self.path != "/transcribe":
            return self.reply(404, {"error": "not found"})
        if not hmac.compare_digest(self.headers.get("Authorization", ""), f"Bearer {TOKEN}"):
            return self.reply(401, {"error": "bad token"})
        length = int(self.headers.get("Content-Length") or 0)
        if not 0 < length <= MAX_AUDIO_BYTES:
            return self.reply(413, {"error": f"body must be 1 byte to {MAX_AUDIO_BYTES // 2**20} MB"})
        body = self.rfile.read(length)
        try:
            waveform = decode_audio(body)
        except subprocess.CalledProcessError:
            return self.reply(400, {"error": "cannot decode audio"})
        with gpu_lock:
            output = asr({"raw": waveform, "sampling_rate": SAMPLE_RATE},
                         generate_kwargs={"language": "vi", "task": "transcribe"})
        self.reply(200, {"text": output["text"].strip()})

    def reply(self, status: int, body: dict) -> None:
        '''Send a JSON response.'''
        payload = json.dumps(body, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)


ThreadingHTTPServer(("0.0.0.0", int(os.environ["ASR_PORT"])), AsrHandler).serve_forever()
"""

# Kept on a cell re-run: the speech server already running still checks the old token
if "ASR_TOKEN" not in globals():
    ASR_TOKEN = read_kaggle_secret("ASR_TOKEN") or secrets.token_urlsafe(24)  # random each session without the secret


def start_asr_server() -> subprocess.Popen:
    """Write the speech server script and run it in the background on its own GPU."""
    with open(ASR_SERVER_PATH, "w") as script_file:
        script_file.write(ASR_SERVER_CODE)
    environment = dict(os.environ, CUDA_VISIBLE_DEVICES=ASR_GPU, ASR_MODEL=ASR_MODEL_NAME,
                       ASR_TOKEN=ASR_TOKEN, ASR_PORT=str(ASR_PORT))
    log_file = open(ASR_LOG_PATH, "a")
    return subprocess.Popen(["python", ASR_SERVER_PATH], env=environment, stdout=log_file, stderr=log_file)


def wait_until_asr_is_ready(timeout_seconds: int = 600) -> None:
    """Poll GET /health until the model is loaded, or fail after the timeout."""
    deadline = time.time() + timeout_seconds
    while time.time() < deadline:
        if asr_process.poll() is not None:
            raise RuntimeError(f"Speech server crashed, see {ASR_LOG_PATH}")
        try:
            urllib.request.urlopen(f"http://localhost:{ASR_PORT}/health", timeout=2)
            return
        except OSError:
            time.sleep(2)
    raise RuntimeError(f"Speech server did not start, see {ASR_LOG_PATH}")


if not server_answers(f"http://localhost:{ASR_PORT}/health"):  # same re-run guard as Ollama
    asr_process = start_asr_server()
    wait_until_asr_is_ready()
print(f"Speech server is running ({ASR_MODEL_NAME})")

# %% [markdown]
# ## 8. Open the public tunnels

# %%
import re

!wget -q https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 -O /kaggle/working/cloudflared
!chmod +x /kaggle/working/cloudflared


def start_tunnel(port: int, log_path: str) -> subprocess.Popen:
    """Start a Cloudflare quick tunnel that forwards to a local port."""
    log_file = open(log_path, "w")
    command = [
        "/kaggle/working/cloudflared", "tunnel",
        "--url", f"http://localhost:{port}",
        "--http-host-header", f"localhost:{port}",  # Ollama rejects other Host headers
    ]
    return subprocess.Popen(command, stdout=log_file, stderr=log_file)


def wait_for_tunnel_url(log_path: str, timeout_seconds: int = 60) -> str:
    """Read the tunnel log until the public trycloudflare.com URL appears."""
    deadline = time.time() + timeout_seconds
    while time.time() < deadline:
        with open(log_path) as log_file:
            text = log_file.read()
        match = re.search(r"https://[a-z0-9-]+\.trycloudflare\.com", text)
        if match:
            return match.group(0)
        failure = re.search(r".*provisioning failed.*", text)
        if failure:  # e.g. status 429: too many quick tunnels from this IP lately
            raise RuntimeError(failure.group(0))
        time.sleep(1)
    raise RuntimeError(f"No tunnel URL found, see {log_path}")


def start_tunnel_with_retry(port: int, log_path: str, attempts: int = 5,
                            first_wait_seconds: int = 30) -> tuple[subprocess.Popen, str]:
    """Start a quick tunnel and return (process, URL); on a failure (Cloudflare's 429) wait, doubling, and retry."""
    wait_seconds = first_wait_seconds
    for attempt in range(1, attempts + 1):
        process = start_tunnel(port, log_path)
        try:
            return process, wait_for_tunnel_url(log_path)
        except RuntimeError as error:
            process.terminate()
            if attempt == attempts:
                raise
            print(f"Tunnel for port {port} failed ({error}); retry {attempt + 1}/{attempts} in {wait_seconds} s")
            time.sleep(wait_seconds)
            wait_seconds *= 2


def start_ngrok_tunnel(port: int, domain: str, authtoken: str, log_path: str,
                       timeout_seconds: int = 60) -> tuple[subprocess.Popen, str]:
    """Start an ngrok tunnel on the account's fixed dev domain and wait until GET /health answers through it."""
    log_file = open(log_path, "w")
    environment = dict(os.environ, NGROK_AUTHTOKEN=authtoken)  # env, not argv, so it stays out of the process list
    command = ["/kaggle/working/ngrok", "http", str(port), f"--url=https://{domain}", "--log=stdout"]
    process = subprocess.Popen(command, env=environment, stdout=log_file, stderr=log_file)
    url = f"https://{domain}"
    deadline = time.time() + timeout_seconds
    while time.time() < deadline:
        if process.poll() is not None:
            raise RuntimeError(f"ngrok stopped, see {log_path}")
        try:
            urllib.request.urlopen(f"{url}/health", timeout=5)
            return process, url
        except OSError:
            time.sleep(2)
    process.terminate()
    raise RuntimeError(f"ngrok URL did not answer, see {log_path}")


# Ollama has no auth, so it stays on a random quick-tunnel URL; the token-protected speech server gets the fixed one.
tunnel_process, public_url = start_tunnel_with_retry(OLLAMA_PORT, TUNNEL_LOG_PATH)
if NGROK_AUTHTOKEN and NGROK_DOMAIN:
    !wget -q https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-amd64.tgz -O /tmp/ngrok.tgz
    !tar -xzf /tmp/ngrok.tgz -C /kaggle/working
    asr_tunnel_process, asr_public_url = start_ngrok_tunnel(ASR_PORT, NGROK_DOMAIN, NGROK_AUTHTOKEN, NGROK_LOG_PATH)
else:
    asr_tunnel_process, asr_public_url = start_tunnel_with_retry(ASR_PORT, ASR_TUNNEL_LOG_PATH)

# `restart` keeps the old container and its old env; `up -d` recreates it with the new .env
print("Put these lines in the Recolly server .env, then: docker compose up -d server voice-worker\n")
print(f"OLLAMA_BASE_URL={public_url}")
print(f"OLLAMA_MODEL={MODEL_NAMES[0]}")
print(f"ASR_BASE_URL={asr_public_url}")
print(f"ASR_TOKEN={ASR_TOKEN}")
print(f"PHOWHISPER_MODEL={ASR_MODEL_NAME}")
print("# Timetable OCR runs on Gemini: set OCR_PROVIDER=gemini and GEMINI_API_KEY in the server .env")


# %% [markdown]
# ## 9. Keep the session alive
#
# Leave this cell running during the demo. It prints a heartbeat every minute and stops with an error if Ollama, the speech server or a tunnel dies. Interrupt it (stop button) when you are done, then stop the session.

# %%
def keep_session_alive(check_interval_seconds: int = 60) -> None:
    """Print a heartbeat forever and raise if a server or a tunnel has stopped."""
    while True:
        # Servers are asked over HTTP: their Popen handle may be lost after a cell re-run
        if not server_answers(f"{OLLAMA_URL}/api/tags"):
            raise RuntimeError(f"Ollama stopped, see {OLLAMA_LOG_PATH}")
        if tunnel_process.poll() is not None:
            raise RuntimeError(f"Tunnel stopped, see {TUNNEL_LOG_PATH}")
        if not server_answers(f"http://localhost:{ASR_PORT}/health"):
            raise RuntimeError(f"Speech server stopped, see {ASR_LOG_PATH}")
        if asr_tunnel_process.poll() is not None:
            raise RuntimeError(f"Speech tunnel stopped, see {ASR_TUNNEL_LOG_PATH}")
        print(time.strftime("%H:%M:%S"), "alive:", public_url, asr_public_url)
        time.sleep(check_interval_seconds)


keep_session_alive()
