"""One resident process per overlay. Only explicit listen commands open the mic."""
import json
import sys
import threading
import secrets
import time

from agent import Agent, LaunchRequest, execute_launch
from providers import ProviderError


def emit(kind, text="", **details):
    print(json.dumps({"kind": kind, "text": text, **details}, ensure_ascii=False), flush=True)


class Session:
    def __init__(self):
        self.cancelled = threading.Event()
        self.agent = Agent(self.cancelled)
        self.voice = None
        self.thread = None
        self.muted = False
        self.recording = False
        self.speaking = False
        self.pending = None
        self.action_lock = threading.Lock()

    def propose(self, request, resume=False):
        with self.action_lock:
            if self.cancelled.is_set():
                return
            identifier = secrets.token_hex(16)
            self.pending = (identifier, request, time.monotonic() + 30, resume)
            emit("confirm", request.description, identifier=identifier, resume=resume)

    def confirm(self, identifier):
        with self.action_lock:
            pending, self.pending = self.pending, None
            if (not pending or not isinstance(identifier, str) or identifier != pending[0]
                    or self.cancelled.is_set()
                    or self.thread is not None):
                emit("error", "Konfirmasi tidak berlaku. Ajukan permintaan baru.")
                return
            if time.monotonic() >= pending[2]:
                self.resolve(pending, "Konfirmasi kedaluwarsa.")
                return
            try:
                response = execute_launch(pending[1])
            except (OSError, ValueError, KeyError, TypeError):
                response = "Aksi gagal. Periksa izin dan konfigurasi."
            self.resolve(pending, response)

    def resolve(self, pending, response):
        if pending[3]:
            self.start(None, response)
        else:
            emit("reply", response)

    def turn(self, prompt, response=None):
        # A call owns its microphone until cancelled, idle timeout, or an error.
        try:
            if response is not None:
                self.respond(response)
            while not self.cancelled.is_set():
                if not self.exchange(prompt) or prompt is not None:
                    break
        except ProviderError as exc:
            emit("error", str(exc))
        except Exception as exc:
            if not self.cancelled.is_set():
                print(type(exc).__name__, file=sys.stderr)
                emit("error", "Periksa mikrofon, audio, atau konfigurasi Runa.")
        finally:
            self.recording = False
            self.speaking = False
            with self.action_lock:
                self.thread = None
                emit("idle")

    def exchange(self, prompt):
        prompt_from_mic = prompt is None
        if prompt_from_mic:
            self.recording = True
            emit("status", "Menyiapkan mikrofon…")
            if self.voice is None:
                from voice import Voice
                self.voice = Voice()
            if self.cancelled.is_set():
                return
            self.voice.stop.clear()
            self.voice.cancel.clear()
            if self.cancelled.is_set():
                return
            raw = self.voice.capture(lambda: emit("recording", "Mendengarkan"))
            self.recording = False
            if self.cancelled.is_set():
                return
            emit("status", "Mengenali ucapan…")
            prompt = self.voice.transcribe(raw)
            if self.cancelled.is_set():
                return
            if not prompt:
                emit("status", "Sesi dijeda. Tekan Bicara untuk melanjutkan.")
                return
        if self.cancelled.is_set():
            return
        emit("user", prompt)
        emit("status", "Menyiapkan jawaban…")
        response = self.agent.reply(prompt)
        if self.cancelled.is_set():
            return
        if isinstance(response, LaunchRequest):
            self.propose(response, resume=prompt_from_mic)
            return
        return self.respond(response)

    def respond(self, response):
        if self.cancelled.is_set():
            return False
        emit("reply", response)
        if not self.muted:
            if self.voice is None:
                from voice import Voice
                self.voice = Voice()
            self.voice.cancel.clear()
            if self.cancelled.is_set() or self.muted:
                return not self.cancelled.is_set()
            self.speaking = True
            emit("speaking", "Menjawab…")
            try:
                self.voice.speak(response)
            except BrokenPipeError:
                if not self.voice.cancel.is_set():
                    raise
            finally:
                self.speaking = False
        return not self.cancelled.is_set()

    def command(self, data):
        action = data["op"]
        if action == "confirm":
            self.confirm(data.get("identifier"))
            return
        if action == "dismiss":
            with self.action_lock:
                pending, self.pending = self.pending, None
                if pending and pending[3] and not self.cancelled.is_set():
                    self.resolve(pending, "Aksi dibatalkan.")
            return
        if action in ("cancel", "new", "listen", "text"):
            with self.action_lock:
                self.pending = None
                if action == "cancel":
                    self.cancelled.set()
        if action == "cancel":
            if self.voice:
                self.voice.interrupt()
        elif action == "interrupt":
            if self.speaking and self.voice:
                self.voice.interrupt()
        elif action == "finish":
            if self.recording and self.voice:
                self.voice.stop.set()
        elif action == "mute":
            self.muted = bool(data["value"])
            if self.muted and self.voice and self.speaking:
                self.voice.interrupt()
        elif action == "new":
            self.agent = Agent(self.cancelled)
        elif action in ("listen", "text"):
            if self.thread is not None:
                emit("error", "Tunggu sebentar sampai sesi sebelumnya selesai.")
                return
            self.cancelled.clear()
            prompt = data["text"].strip() if action == "text" else None
            self.start(prompt)

    def start(self, prompt, response=None):
        self.thread = threading.Thread(target=self.turn, args=(prompt, response), daemon=True)
        self.thread.start()


if __name__ == "__main__":
    session = Session()
    for line in sys.stdin:
        try:
            session.command(json.loads(line))
        except (KeyError, TypeError, ValueError):
            emit("error", "Pesan tidak valid.")
    session.command({"op": "cancel"})
    pending = session.thread
    if pending:
        pending.join(timeout=3)
