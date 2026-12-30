"""BAT0 sampler and temporary power-saver hold for the bar."""
import json
import sys
from pathlib import Path

import dbus
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

BAT = Path("/sys/class/power_supply/BAT0")
PREF = Path(__file__).with_name(".auto-saver")
PPD = "org.freedesktop.UPower.PowerProfiles"
DEVICE = "org.freedesktop.UPower.Device"
PATH = "/org/freedesktop/UPower/devices/battery_BAT0"


def telemetry():
    fields = dict(row.split("=", 1) for row in (BAT / "uevent").read_text().splitlines())
    def get(key):
        return fields["POWER_SUPPLY_" + key]
    def micro(key):
        return int(get(key)) / 1e6
    full = micro("ENERGY_FULL")
    return dict(pct=int(get("CAPACITY")), status=get("STATUS"),
                watts=micro("POWER_NOW"), volts=micro("VOLTAGE_NOW"),
                full=full, energy=micro("ENERGY_NOW"),
                health=full * 100 / micro("ENERGY_FULL_DESIGN"),
                cycles=int(get("CYCLE_COUNT")),
                end=int((BAT / "charge_control_end_threshold").read_text()))


class Monitor:
    def __init__(self):
        self.bus = dbus.SystemBus()
        self.auto = not PREF.exists() or PREF.read_text().strip() != "off"
        self.cookie = None
        self.override = False
        self.last_alert = 101
        self.message = ""
        self.bus.add_signal_receiver(self.released, signal_name="ProfileReleased",
                                     dbus_interface=PPD, bus_name=PPD)

    def released(self, cookie):
        if self.cookie == cookie:
            self.cookie = None
            self.override = True

    def profiles(self):
        return dbus.Interface(self.bus.get_object(PPD, "/org/freedesktop/UPower/PowerProfiles"), PPD)

    def update(self):
        try:
            data = telemetry()
        except (OSError, KeyError, ValueError, ZeroDivisionError):
            print('{"error":true}', flush=True)
            return True
        discharging = data["status"] == "Discharging"
        pct = data["pct"]
        data["alert"] = 0
        if not discharging:
            self.last_alert = 101
        else:
            level = next((n for n in (10, 20) if pct <= n), 101)
            if level < self.last_alert:
                data["alert"] = self.last_alert = level
        if not discharging or pct >= 20:
            self.override = False
        should_hold = self.auto and not self.override and discharging and pct < 20
        try:
            if should_hold and self.cookie is None:
                self.cookie = self.profiles().HoldProfile("power-saver", "Battery below 20%", "quickshell-bar")
            elif not should_hold and self.cookie is not None:
                self.profiles().ReleaseProfile(self.cookie)
                self.cookie = None
        except dbus.DBusException:
            self.message = "Profil otomatis tidak tersedia"
        try:
            device = self.bus.get_object("org.freedesktop.UPower", PATH)
            props = dbus.Interface(device, dbus.PROPERTIES_IFACE).GetAll(DEVICE)
            data.update(limited=bool(props.get("ChargeThresholdEnabled")),
                        supported=bool(props.get("ChargeThresholdSupported")),
                        limit=int(props.get("ChargeEndThreshold", 80)),
                        start=int(props.get("ChargeStartThreshold", 70)),
                        seconds=int(props.get("TimeToEmpty" if discharging else "TimeToFull", 0)))
        except dbus.DBusException:
            data.update(limited=False, supported=False, seconds=0)
        data.update(auto=self.auto, holding=self.cookie is not None, message=self.message)
        print(json.dumps(data), flush=True)
        self.message = ""
        return True

    def command(self, source, condition):
        line = source.readline()
        if not line:
            loop.quit()
            return False
        if line.strip() == "toggle":
            try:
                PREF.write_text("off" if self.auto else "on")
                self.auto = not self.auto
                self.override = False
            except OSError:
                self.message = "Pengaturan tidak bisa disimpan"
        return self.update()


if __name__ == "__main__":
    DBusGMainLoop(set_as_default=True)
    loop = GLib.MainLoop()
    monitor = Monitor()
    monitor.update()
    GLib.timeout_add_seconds(3, monitor.update)
    GLib.io_add_watch(sys.stdin, GLib.IO_IN | GLib.IO_HUP, monitor.command)
    loop.run()
