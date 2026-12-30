"""Render the Kitty startup panel with local Fastfetch telemetry."""
import json
import shutil
import subprocess
from pathlib import Path

cols, height = shutil.get_terminal_size()
width = min(94, cols - 1)
if width < 50 or height < 21:
    raise SystemExit
logo = min(32, width - 46)
if logo < 12:
    logo = 0
raw = subprocess.check_output(["fastfetch", "-s", "kernel:cpu:gpu:memory:battery:uptime",
                               "--format", "json"], timeout=4)
data = {r["type"]: r.get("result") for r in json.loads(raw)}


def color(n, text):
    return f"\033[38;5;{n}m{text}\033[0m"


def line(label, value):
    return color(38, f"{label:<10}") + color(255, str(value)[:width - logo - 18])


def meter(label, used, total, note):
    filled = round(used / total * 14)
    return (color(38, f"{label:<10}") + color(45 if used / total < .8 else 215, "▰" * filled)
            + color(24, "▰" * (14 - filled)) + color(153, "  " + note))


mem = data["Memory"]
# Match the bar by excluding reserved blocks from usable capacity.
disk = shutil.disk_usage("/")
gpu = data.get("GPU") or []
battery = data.get("Battery") or []
gib = 1024 ** 3
hours, minutes = divmod(data["Uptime"]["uptime"] // 60000, 60)
rows = [
    "", "",
    line("Kernel", data["Kernel"]["release"]),
    line("Shell", "Bash  /  Kitty"),
    line("Uptime", f"{hours//24}d {hours%24}h {minutes:02d}m"),
    line("CPU", data["CPU"]["cpu"]),
    line("GPU", gpu[0]["name"].split(" / ")[0]) if gpu else "",
    "",
    meter("Memory", mem["used"], mem["total"], f"{mem['used']/gib:.1f} / {mem['total']/gib:.1f} GiB"),
    meter("Disk", disk.used, max(1, disk.used + disk.free), f"{disk.free/gib:.1f} GiB free"),
    meter("Battery", battery[0]["capacity"], 100, f"{battery[0]['capacity']:.0f}%") if battery else "",
    "", " ".join(f"\033[{i}m██\033[0m" for i in (34,36,96,32,33,31,35,37)), "", ""
]
print(color(45,"╭─  ")+color(153,"allkinn")+color(24,"  "+"─"*(width-14))+color(45,"╮"))
for row in rows:
    print(" "*(logo+2)+color(24,"│")+"    "+row)
print(color(24,"╰"+"─"*(width-2))+color(45,"╯"))
if logo:
    print("\0337",end="",flush=True)
    try:
        subprocess.run(["kitten","icat","--stdin=no","--transfer-mode=stream",
                        "--unicode-placeholder", "--place", f"{logo}x15@1x1",str(Path(__file__).with_name("pixel.png"))], timeout=4)
    finally:
        print("\0338",end="",flush=True)
