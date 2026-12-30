"""In-memory capture, local Indonesian speech recognition and a fixed voice."""
import select
import subprocess
import threading
import time
from pathlib import Path

import numpy as np
from faster_whisper import WhisperModel
from faster_whisper.vad import get_vad_model
from piper_tts import PiperVoice

ASSETS = Path.home() / ".local/share/codex-voice"
RATE = 16000
FRAME = 512


class Voice:
    def __init__(self):
        self.recorder = None
        self.player = None
        self.stop = threading.Event()
        self.cancel = threading.Event()
        self.vad = get_vad_model()
        self.whisper = WhisperModel(str(ASSETS / "whisper-base"), device="cpu",
                                    compute_type="int8", local_files_only=True, cpu_threads=4)
        self.piper = PiperVoice.load(ASSETS / "id_ID-news_tts-medium.onnx")

    def capture(self, on_start):
        self.recorder = subprocess.Popen(
            ["parec", "--raw", "--rate=16000", "--channels=1", "--format=s16le",
             "--latency-msec=60"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
            stdin=subprocess.DEVNULL, bufsize=0)
        data = bytearray()
        started = time.monotonic()
        last_speech = None
        next_check = 0
        try:
            on_start()
            while not self.stop.is_set() and not self.cancel.is_set():
                elapsed = time.monotonic() - started
                if elapsed > 45 or (last_speech is None and elapsed > 10):
                    break
                if not select.select([self.recorder.stdout], [], [], 0.1)[0]:
                    continue
                chunk = self.recorder.stdout.read(4096)
                if not chunk:
                    raise RuntimeError("Mikrofon terputus.")
                data.extend(chunk)
                if len(data) < next_check:
                    continue
                next_check = len(data) + 6400
                audio = np.frombuffer(bytes(data[-RATE*2:]), dtype="<i2").astype(np.float32)/32768
                frames = len(audio)//FRAME
                if not frames:
                    continue
                probabilities = self.vad(audio[-frames*FRAME:]).reshape(-1)
                recent = np.flatnonzero(probabilities >= 0.5)
                if len(recent):
                    last_speech = elapsed - (frames-1-recent[-1])*FRAME/RATE
                if last_speech is not None and elapsed - last_speech >= 0.85:
                    break
        finally:
            self.recorder.terminate()
            self.recorder.wait(timeout=2)
            self.recorder.stdout.close()
            self.recorder = None
        return bytes(data) if last_speech is not None else b""

    def transcribe(self, raw):
        if len(raw) < 3200:
            return ""
        samples = np.frombuffer(raw, dtype="<i2").astype(np.float32)/32768
        # Capture already gates speech. Preserve consonants at both ends of short words.
        segments, _ = self.whisper.transcribe(
            samples, language="id", task="transcribe", beam_size=2, temperature=0,
            vad_filter=False, condition_on_previous_text=False,
            initial_prompt="Percakapan sehari-hari dalam bahasa Indonesia. "
                           "Tes, satu, dua, tiga. Halo, apa kabar? "
                           "Jam berapa sekarang? Cek jadwal hari ini.")
        return " ".join(segment.text.strip() for segment in segments).strip()

    def speak(self, text):
        if self.cancel.is_set():
            return
        self.player = subprocess.Popen(
            ["pw-play", "--raw", "--rate="+str(self.piper.config.sample_rate),
             "--channels=1", "--format=s16", "-"], stdin=subprocess.PIPE,
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            for chunk in self.piper.synthesize(text):
                if self.cancel.is_set():
                    break
                self.player.stdin.write(chunk.audio_int16_bytes)
            self.player.stdin.close()
            if self.player.wait(timeout=90) and not self.cancel.is_set():
                raise RuntimeError("Pemutaran suara gagal.")
        finally:
            if self.player.poll() is None:
                self.player.terminate()
                self.player.wait(timeout=2)
            self.player = None

    def interrupt(self):
        self.cancel.set()
        if self.player and self.player.poll() is None:
            self.player.terminate()
