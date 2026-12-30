"""BlueZ agent scoped to one outgoing pairing request from the bar."""
import json
import sys
import select

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

AGENT = "org.bluez.Agent1"
PATH = "/org/quickshell/BarPair"
TARGET = sys.argv[1]
DBusGMainLoop(set_as_default=True)
bus = dbus.SystemBus()
loop = GLib.MainLoop()
bluez = bus.get_name_owner("org.bluez")
manager = dbus.Interface(bus.get_object(bluez, "/org/bluez"), "org.bluez.AgentManager1")
device = dbus.Interface(bus.get_object(bluez, TARGET), "org.bluez.Device1")


def emit(kind, text=""):
    print(json.dumps({"kind": kind, "text": str(text)}), flush=True)


class Rejected(dbus.DBusException):
    _dbus_error_name = "org.bluez.Error.Rejected"


def method(signature="", output=""):
    return dbus.service.method(AGENT, in_signature=signature, out_signature=output,
                               sender_keyword="sender")


class Agent(dbus.service.Object):
    def check(self, path, sender):
        if sender != bluez or path != TARGET:
            raise Rejected("Unexpected peer")

    def ask(self, path, sender, kind, prompt=""):
        self.check(path, sender)
        emit(kind, prompt)
        if not select.select([sys.stdin], [], [], 45)[0]:
            raise Rejected("Timeout")
        answer = sys.stdin.readline().rstrip("\n")
        if not answer:
            raise Rejected("Cancelled")
        emit("waiting")
        return answer

    @method("o", "s")
    def RequestPinCode(self, path, sender=None):
        return self.ask(path, sender, "pin")

    @method("o", "u")
    def RequestPasskey(self, path, sender=None):
        key = self.ask(path, sender, "passkey")
        if not key.isascii() or not key.isdigit() or len(key) > 6:
            raise Rejected("Invalid passkey")
        return dbus.UInt32(int(key))

    @method("ou")
    def RequestConfirmation(self, path, key, sender=None):
        if self.ask(path, sender, "confirm", f"{key:06d}") != "yes":
            raise Rejected("Mismatch")

    @method("o")
    def RequestAuthorization(self, path, sender=None):
        if self.ask(path, sender, "authorize") != "yes":
            raise Rejected("Denied")

    @method("os")
    def AuthorizeService(self, path, uuid, sender=None):
        if self.ask(path, sender, "authorize", uuid) != "yes":
            raise Rejected("Denied")

    @method("os")
    def DisplayPinCode(self, path, pin, sender=None):
        self.check(path, sender)
        emit("display", pin)

    @method("ouq")
    def DisplayPasskey(self, path, key, entered, sender=None):
        self.check(path, sender)
        emit("display", f"{key:06d}")

    @method()
    def Cancel(self, sender=None):
        if sender == bluez:
            emit("cancelled")
            loop.quit()

    @method()
    def Release(self, sender=None):
        if sender == bluez:
            loop.quit()


def finish(kind):
    emit(kind)
    loop.quit()


agent = Agent(bus, PATH)
manager.RegisterAgent(PATH, "KeyboardDisplay")
try:
    device.Pair(reply_handler=lambda: finish("paired"),
                error_handler=lambda error: finish("failed"), timeout=90)
    loop.run()
finally:
    manager.UnregisterAgent(PATH)
