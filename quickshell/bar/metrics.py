"""One sampler per open panel. Exit when Quickshell closes the pipe."""
import json
import os
import time
from pathlib import Path


def counters():
    with open("/proc/stat") as f:
        ticks = list(map(int, f.readline().split()[1:9]))
    interfaces = {}
    for line in Path("/proc/net/dev").read_text().splitlines()[2:]:
        name, fields = line.split(":", 1)
        if name.strip() != "lo":
            values = fields.split()
            interfaces[name.strip()] = (int(values[0]), int(values[8]))
    return time.monotonic(), sum(ticks), ticks[3] + ticks[4], interfaces


def sample(previous, current):
    start, total, idle, old = previous
    now, ticks, rest, net = current
    cpu = 100 * (1 - (rest - idle) / max(1, ticks - total))
    rates = [sum(max(0, net[n][i] - old[n][i]) for n in net.keys() & old.keys())
             / (now - start) for i in range(2)]
    mem = {row.split(':')[0]: int(row.split()[1]) for row in
           Path("/proc/meminfo").read_text().splitlines()}
    ram = mem['MemTotal']
    used = ram - mem['MemAvailable']
    fs = os.statvfs("/")
    taken = fs.f_blocks - fs.f_bfree
    disk = taken + fs.f_bavail
    hours, minutes = divmod(int(float(Path('/proc/uptime').read_text().split()[0]) / 60), 60)
    return dict(cpu=round(cpu), ram=round(used * 100 / ram),
                memory=f"{used / 2**20:.1f} / {ram / 2**20:.1f} GiB",
                disk=round(taken * 100 / max(1, disk)),
                free=f"{fs.f_bavail * fs.f_frsize / 2**30:.1f} GiB free",
                down=rates[0], up=rates[1], uptime=f"{hours}h {minutes:02}m")


if __name__ == "__main__":
    before = counters()
    time.sleep(0.25)
    try:
        while True:
            after = counters()
            print(json.dumps(sample(before, after)), flush=True)
            before = after
            time.sleep(1)
    except BrokenPipeError:
        pass
