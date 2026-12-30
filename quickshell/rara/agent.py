"""Local commands are matched before consulting the configured model."""
import json
import re
import sqlite3
import subprocess
from contextlib import closing
from dataclasses import dataclass
from datetime import datetime, timedelta
from pathlib import Path
from zoneinfo import ZoneInfo

from providers import answer, settings

HOME = Path.home()
APPS = {"firefox": ["/usr/bin/firefox"], "thunar": ["/usr/bin/thunar"],
        "chrome": ["/usr/bin/google-chrome-stable"],
        "kitty": ["/usr/bin/kitty"], "alarm": [str(HOME / ".local/bin/alarm-ku")]}
# Only audited desktop apps can ever be exempted from confirmation.
DIRECT_APPS = frozenset({"firefox", "thunar"})
ALIASES = {"browser": "firefox", "file manager": "thunar", "pengelola file": "thunar",
           "google chrome": "chrome",
           "terminal": "kitty", "jam alarm": "alarm"}


def schedule(day):
    database = HOME / ".local/share/resolusi27/log.sqlite"
    with closing(sqlite3.connect(database.as_uri() + "?mode=ro", uri=True, timeout=1)) as db:
        fields = dict(db.execute("SELECT k,v FROM log WHERE day=?", (str(day),)))
        agenda = db.execute("SELECT day,v FROM log WHERE k='agenda' AND day>=? "
                            "AND trim(v)<>'' ORDER BY day LIMIT 1", (str(day),)).fetchone()
    parts = []
    if agenda:
        parts.append("Agenda terdekat, " + datetime.fromisoformat(agenda[0]).strftime("%d/%m") +
                     ", " + agenda[1])
    if fields.get("plan"):
        plan = json.loads(fields["plan"])
        parts.append("Mode " + plan["mode"])
        # Tracking derives the afternoon session from hours, outside the stored order.
        order = plan["order"].copy()
        if "follow" in plan["hours"] and "follow" not in order:
            position = order.index("Review") if "Review" in order else len(order)
            order.insert(position, "follow")
        for key in order:
            if plan["mode"] == "Libur" or (plan["mode"] == "Minimum" and key != "TA"):
                continue
            if key == "Lab" and (not plan["skill"] or plan["mode"] == "Deadline"):
                continue
            if fields.get(key) == "1" or fields.get(key+"Status") == "skipped":
                continue
            label = {"TA": "Tugas akhir", "Lab": "Skill", "Review": "Evaluasi",
                     "follow": "TA lanjutan"}[key]
            description = plan.get(key, "Lanjutkan pekerjaan pagi, baca satu jurnal atau rapikan catatan TA.")
            parts.append(plan["hours"][key] + " " + label + ", " + description)
    else:
        parts.append("Jadwal harian belum tersimpan. Buka Tracking untuk melihat rencananya.")
    return ". ".join(part.rstrip(".") for part in parts) + "."


@dataclass(frozen=True)
class LaunchRequest:
    target: str
    command: tuple[str, ...]

    @property
    def description(self):
        return "Buka " + self.target + " · " + self.command[0]


def allowed_launch(target, config):
    permissions = config["permissions"]
    # Existing configs must opt in explicitly, even when the old allowlist is present.
    if permissions.get("read_only", True) is not False:
        return None
    if target == "Tracking":
        if permissions.get("tracking") is True:
            return LaunchRequest(target, (str(HOME / ".local/bin/resolusi27"),))
    elif (target in APPS and isinstance(permissions.get("apps"), list)
          and target in permissions["apps"]):
        return LaunchRequest(target, tuple(APPS[target]))
    return None


def direct_launch_allowed(request, config):
    safe_apps = config["permissions"].get("safe_apps", [])
    return (isinstance(safe_apps, list) and request.target in DIRECT_APPS
            and request.target in safe_apps
            and allowed_launch(request.target, config) == request)


def set_volume(percent, cancelled=None):
    permissions = settings()["permissions"]
    actions = permissions.get("safe_actions", [])
    if (permissions.get("read_only", True) is not False or not isinstance(actions, list)
            or "set_volume" not in actions):
        return "Izin mengatur volume belum aktif."
    if type(percent) is not int or not 0 <= percent <= 100:
        return "Pilih volume antara 0 dan 100 persen."
    if cancelled and cancelled.is_set():
        return "Aksi dibatalkan."
    try:
        result = subprocess.run(
            ["/usr/bin/wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", f"{percent}%"],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            timeout=3, check=False)
    except (OSError, subprocess.TimeoutExpired):
        return "Volume belum berhasil diubah."
    if result.returncode:
        return "Volume belum berhasil diubah."
    return f"Volume speaker diatur ke {percent} persen."


def execute_launch(request, *, direct=False, cancelled=None):
    # Recheck the exact target, executable and permissions at the point of use.
    config = settings()
    if (allowed_launch(request.target, config) != request
            or (direct and not direct_launch_allowed(request, config))):
        return "Izin berubah. Aksi dibatalkan."
    if cancelled and cancelled.is_set():
        return "Aksi dibatalkan."
    subprocess.Popen(request.command, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                     stderr=subprocess.DEVNULL, start_new_session=True)
    return "Aku buka " + request.target + "."


class Agent:
    def __init__(self, cancelled=None):
        self.cancelled = cancelled
        self.history = []
        self.profile = None

    def reply(self, text):
        config = settings()
        permissions = config["permissions"]
        phrase = re.sub(r"[?!.,]+", " ", text.casefold())
        phrase = " ".join(phrase.split())
        phrase = re.sub(r"\b(?:jatual|jadual|jadwal|jad wall)\b", "jadwal", phrase)
        phrase = re.sub(r"\b(?:treking|trekking|traking|trek ing)\b", "tracking", phrase)
        phrase = re.sub(r"^(?:(?:hai|halo|rara|runa|sayang|tolong|coba|bisa) )+", "", phrase)
        phrase = re.sub(r" (?:dong|ya|sayang|rara|runa)$", "", phrase)
        if phrase in ("hai", "halo", "rara", "sayang", "tes", "halo rara", "runa"):
            return "Hai, sayang. Aku dengar kamu."
        phrase = re.sub(r"\bjambar apa\b", "jam berapa", phrase)
        if phrase in ("jam berapa", "sekarang jam berapa", "jam berapa sekarang"):
            return "Sekarang pukul " + datetime.now(ZoneInfo("Asia/Makassar")).strftime("%H:%M") + " WITA."
        if re.fullmatch(r"(?:(?:cek|check|lihat|tampilkan|baca|apa) )?(?:jadwal|agenda|rutinitas|tracking|tracker)(?: (?:saya|gue|aku))?(?: (?:hari ini|besok))?(?: apa)?", phrase):
            if permissions.get("schedule") is not True:
                return "Akses jadwal sedang dimatikan."
            day = datetime.now(ZoneInfo("Asia/Makassar")).date()
            if phrase.endswith("besok"):
                day += timedelta(days=1)
            try:
                return schedule(day)
            except (sqlite3.Error, ValueError, KeyError):
                return "Jadwal Tracking belum bisa dibaca. Coba buka sidebar."
        # Match the original text: punctuation must not turn a shell command into a safe action.
        request_text = " ".join(text.casefold().split()).removesuffix(".").rstrip("?!")
        request_text = re.sub(r"^(?:(?:hai|halo|rara|runa|sayang|tolong|coba|bisa) )+", "", request_text)
        request_text = re.sub(r" (?:dong|ya|sayang|rara|runa)$", "", request_text)
        volume = re.fullmatch(r"(?:atur|setel) volume (?:ke )?([0-9]{1,3}) *(?:%|persen)", request_text)
        if volume:
            return set_volume(int(volume[1]), self.cancelled)
        match = re.fullmatch(r"(?:buka aplikasi|buka|bukakan) (.+)", request_text)
        if match:
            name = ALIASES.get(match[1], match[1])
            if name in ("tracking", "tracker", "tracker rutinitas", "resolusi", "resolusi 2027"):
                name = "Tracking"
            if permissions.get("read_only", True) is not False:
                return "Mode baca saja aktif. Aku bisa membaca jadwal, tetapi belum bisa membuka aplikasi."
            request = allowed_launch(name, config)
            if request is None:
                return "Aplikasi itu belum diizinkan."
            if direct_launch_allowed(request, config):
                return execute_launch(request, direct=True, cancelled=self.cancelled)
            return request
        if re.match(r"^(?:hapus|matikan|shutdown|reboot|restart|install|instal|pasang|ubah|"
                    r"jalankan|eksekusi|sudo|su|pkexec|pacman|atur|setel|buka|bukakan|shell|"
                    r"terminal|tulis|edit|hapuskan|uninstall|perbarui)\b", phrase):
            return "Tindakan itu belum tersedia di Runa. Aku hanya bisa menjalankan fungsi yang diizinkan."
        profile = tuple(config.get(k) for k in ("provider", "endpoint", "model", "keyring_id"))
        if profile != self.profile:
            self.history.clear()
            self.profile = profile
        response = answer(config, self.history, text)
        if config["provider"] != "local":
            self.history.extend([{"role": "user", "content": text},
                                 {"role": "assistant", "content": response}])
            turns = max(0, min(10, int(config["memory_turns"])))
            self.history = self.history[-2*turns:] if turns else []
        return response
