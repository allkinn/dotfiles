"""Local, on-demand actions for the dashboard. No shell interpolation."""
import json
import ctypes
import signal
import os
import re
import subprocess as sp
import sys
import time
import themes
from pathlib import Path

HOME = Path.home()
WALL = HOME / "Pictures/Wallpapers"
CACHE = HOME / ".cache/current_wallpaper"
CLIP = Path(os.environ["XDG_RUNTIME_DIR"]) / "dashboard-clipboard.db"
OPTIONS = {"Blur": ("decoration:blur:enabled", "bool"), "Animations": ("animations:enabled", "bool"),
           "Rounding": ("decoration:rounding", "int"), "Inner gaps": ("general:gaps_in", "css"),
           "Inactive opacity": ("decoration:inactive_opacity", "float")}


def require(ok):
    if not ok:
        raise ValueError("Invalid dashboard option")


def run(*args, timeout=6):
    return sp.check_output(args, text=True, timeout=timeout).strip()


def monitor():
    active = json.loads(run("hyprctl", "-j", "monitors"))
    return next((m for m in active if m["name"] == "eDP-1"), active[0])


def current_wall():
    for row in run("awww", "query").splitlines():
        if "image: " in row:
            return Path(row.split("image: ", 1)[1])
    return CACHE


def status():
    m = monitor()
    try:
        wallpaper = current_wall()
    except sp.SubprocessError:
        wallpaper = CACHE
    return dict(output=m["name"], width=m["width"], height=m["height"],
                hz=round(m["refreshRate"], 2), scale=m["scale"],
                wallpaper=wallpaper.as_uri())


def end_selector_with_parent():
    # Exit if the dashboard job is stopped or reloaded during selection.
    parent = os.getppid()
    libc = ctypes.CDLL(None, use_errno=True)
    if libc.prctl(1, signal.SIGTERM, 0, 0, 0) != 0:
        raise OSError(ctypes.get_errno(), "prctl")
    if os.getppid() != parent:
        os._exit(1)


def shot(kind, output):
    os.umask(0o077)
    target = HOME / "Pictures" / time.strftime("Screenshot_%Y%m%d_%H%M%S.png")
    target.parent.mkdir(parents=True, exist_ok=True)
    if kind == "area":
        box = sp.run(["slurp"], text=True, capture_output=True, stdin=sp.DEVNULL, preexec_fn=end_selector_with_parent)
        if box.returncode or not box.stdout.strip():
            error = box.stderr.strip()
            if error and "cancel" not in error.lower():
                raise RuntimeError("Pemilih area gagal: " + error[:180])
            return
        args = ["-g", box.stdout.strip()]
    else:
        args = ["-o", output]
    run("grim", *args, str(target), timeout=20)
    with target.open("rb") as picture:
        sp.run(["wl-copy", "--type", "image/png"], stdin=picture, check=True)
    sp.run(["notify-send", "Screenshot", target.name])


def options():
    rows = []
    for name, (key, kind) in OPTIONS.items():
        value = json.loads(run("hyprctl", "-j", "getoption", key))[kind]
        if kind == "css":
            value = int(value.split()[0])
        rows.append(dict(name=name, value=value, kind=kind))
    return rows


def apply_lua(cmd):
    reply = run("hyprctl", "eval", cmd)
    if reply and reply.lower() not in ("ok", "nil", "true"):
        raise RuntimeError(reply[:90])


def tweak(name, value):
    key, kind = OPTIONS[name]
    if kind == "bool":
        require(value in ("true", "false"))
    elif kind == "float":
        value = str(max(0.3, min(1, float(value))))
    else:
        value = str(max(0, min(40, int(value))))
    for keypart in reversed(key.split(":")):
        value = "{" + keypart + "=" + value + "}"
    apply_lua("hl.config(" + value + ")")
    return options()


def display_rows():
    m = monitor()
    rows = [dict(name=mode, action="mode", value=mode.removesuffix("Hz"))
            for mode in m["availableModes"] if re.fullmatch(r"\d+x\d+@[\d.]+Hz", mode)]
    return rows + [dict(name="Scale  " + str(round(x*100)) + "%", action="scale", value=str(x))
                   for x in [1, 1.25, 1.5, 2]]


def display(action, value):
    m = monitor()
    require(any(r["action"] == action and r["value"] == value for r in display_rows()))
    old = f'{m["width"]}x{m["height"]}@{m["refreshRate"]}'
    def change(mode, scale):
        require(re.fullmatch(r"[a-zA-Z0-9_.-]+", m["name"]))
        apply_lua('hl.monitor({output="%s", mode="%s", position="%dx%d", scale=%s})' %
                  (m["name"], mode, m["x"], m["y"], scale))
    keep = False
    try:
        change(value if action == "mode" else old, value if action == "scale" else m["scale"])
        keep = sp.run(["zenity", "--question", "--timeout=12", "--title=Display",
                       "--text=Pertahankan perubahan layar?", "--ok-label=Simpan", "--cancel-label=Batalkan"],
                      timeout=16).returncode == 0
    finally:
        if not keep:
            change(old, m["scale"])


def gallery():
    return [dict(name=p.stem, url=p.as_uri(), value=p.name) for p in sorted(WALL.iterdir())
            if p.is_file() and p.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}]


def wallpaper(name):
    require(name in [r["value"] for r in gallery()])
    path = WALL / name
    run("awww", "img", str(path), timeout=25)
    if CACHE.is_symlink() or not CACHE.exists():
        temp = CACHE.with_name(f".dashboard-wall-{os.getpid()}")
        temp.symlink_to(path)
        temp.replace(CACHE)
    return status()


def clips():
    if not CLIP.exists():
        return []
    result = run("cliphist", "-db-path", str(CLIP), "list")
    return [dict(name=s.split("\t", 1)[1], id=s.split("\t", 1)[0])
            for s in result.splitlines() if "\t" in s][:50]


def copy(entry):
    require(entry.isdecimal())
    raw = sp.check_output(["cliphist", "-db-path", str(CLIP), "decode"], input=(entry + "\titem\n").encode())
    sp.run(["wl-copy"], input=raw, check=True)


def history():
    items = json.loads(run("dunstctl", "history"))["data"][0]
    return [dict(name=str(i["summary"]["data"]), detail=str(i["appname"]["data"]),
                 id=str(i["id"]["data"])) for i in items]


def main(cmd, *args):
    if cmd == "themes":
        return themes.listing()
    if cmd == "capture":
        return shot(*args)
    if cmd == "dnd":
        if args:
            run("dunstctl", "set-paused", "toggle")
        return {"paused": run("dunstctl", "is-paused") == "true"}
    if cmd == "restore":
        require(args[0].isdecimal())
        run("dunstctl", "history-pop", args[0])
        return history()
    if cmd == "watch":
        os.umask(0o077)
        os.execlp("wl-paste", "wl-paste", "--type", "text", "--watch", "cliphist",
                  "-db-path", str(CLIP), "-max-items", "50", "store")
    if cmd == "record":
        directory = HOME / "Videos"
        directory.mkdir(exist_ok=True)
        path = directory / time.strftime("Dashboard_%Y%m%d_%H%M%S.mkv")
        if path.exists():
            raise FileExistsError
        binary = str(Path(__file__).with_name("recorder"))
        os.umask(0o077)
        os.execl(binary, binary, "--no-dmabuf", "-o", args[0], "-f", str(path))
    return {"status": status, "tweaks": options, "tweak": tweak, "display": display_rows,
            "apply": display, "gallery": gallery, "wall": wallpaper, "history": history,
            "clips": clips, "copy": copy}[cmd](*args)


if __name__ == "__main__":
    try:
        print(json.dumps(main(*sys.argv[1:])))
    except Exception as exc:
        print(json.dumps({"error": str(exc) or type(exc).__name__}))
        sys.exit(1)
