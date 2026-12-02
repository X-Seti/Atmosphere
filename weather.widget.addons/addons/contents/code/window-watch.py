#!/usr/bin/env python3
# X-Seti - Dec 2026 - Atmosphere weather widget - active window watcher
#
# Tells the desktop effects which window is active and whether it is fullscreen, so they
# can hide for excluded apps (vlc, steam, ...) and fullscreen video/games. Works on Wayland
# and X11: a tiny KWin script reports window changes back to this process over D-Bus, and
# this process writes them to $XDG_RUNTIME_DIR/atmosphere-window.json for the widget.
#
# Started by the widget (ui/gui/DesktopAtmosphere.qml) when "hide for excluded / fullscreen
# apps" is on; one copy runs per session. Stops when plasmashell goes, on SIGTERM, or when
# the widget stops it. Needs python-dbus and python-gobject.
#
#   window-watch.py            run
#   window-watch.py --once     print the active window once and exit (for testing)
import json
import os
import signal
import sys
import tempfile
import time

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

BUS_NAME = "org.xseti.atmosphere.WindowWatch"
OBJ_PATH = "/Watch"
IFACE = "org.xseti.atmosphere.WindowWatch"
PLUGIN = "atmosphere-window-watch"
RUNTIME = os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()
STATE_FILE = os.path.join(RUNTIME, "atmosphere-window.json")
SCRIPT_FILE = os.path.join(RUNTIME, "atmosphere-window-watch.js")

# KWin (Plasma 6) script: report the active window, and again when it goes (un)fullscreen
KWIN_SCRIPT = """
var watched = null;
function report(w) {
    callDBus("%(name)s", "%(path)s", "%(iface)s", "Update",
             w ? String(w.resourceClass || "") : "",
             w ? String(w.resourceName || "") : "",
             w ? !!w.fullScreen : false);
}
function onFullScreen() { report(watched); }
function track(w) {
    if (watched) { try { watched.fullScreenChanged.disconnect(onFullScreen); } catch (e) {} }
    watched = w;
    if (w) { try { w.fullScreenChanged.connect(onFullScreen); } catch (e) {} }
    report(w);
}
workspace.windowActivated.connect(track);
track(workspace.activeWindow);
""" % {"name": BUS_NAME, "path": OBJ_PATH, "iface": IFACE}

state = {"class": "", "name": "", "fullscreen": False, "t": 0, "source": "kwin"}


def write_state(**changes):
    state.update(changes)
    state["t"] = time.time()
    fd, tmp = tempfile.mkstemp(dir=RUNTIME, prefix=".atmosphere-window.")
    with os.fdopen(fd, "w") as f:
        json.dump(state, f)
    os.replace(tmp, STATE_FILE)


class Watch(dbus.service.Object):
    @dbus.service.method(IFACE, in_signature="ssb")
    def Update(self, resource_class, resource_name, fullscreen):
        write_state(**{"class": str(resource_class).lower(), "name": str(resource_name).lower(),
                       "fullscreen": bool(fullscreen)})


def scripting(bus):
    return dbus.Interface(bus.get_object("org.kde.KWin", "/Scripting"), "org.kde.kwin.Scripting")


def load_kwin_script(bus):
    with open(SCRIPT_FILE, "w") as f:
        f.write(KWIN_SCRIPT)
    kw = scripting(bus)
    if kw.isScriptLoaded(PLUGIN):
        kw.unloadScript(PLUGIN)
    sid = int(kw.loadScript(SCRIPT_FILE, PLUGIN))
    script = dbus.Interface(bus.get_object("org.kde.KWin", "/Scripting/Script%d" % sid),
                            "org.kde.kwin.Script")
    script.run()


def unload_kwin_script(bus):
    try:
        kw = scripting(bus)
        if kw.isScriptLoaded(PLUGIN):
            kw.unloadScript(PLUGIN)
    except dbus.DBusException:
        pass


def plasmashell_ancestor():
    """pid of the plasmashell that started us (through the widget's shell), or None"""
    pid = os.getppid()
    for _ in range(6):
        try:
            with open("/proc/%d/comm" % pid) as f:
                if f.read().strip() == "plasmashell":
                    return pid
            with open("/proc/%d/stat" % pid) as f:
                pid = int(f.read().rsplit(")", 1)[1].split()[1])
        except (OSError, ValueError, IndexError):
            return None
        if pid <= 1:
            return None
    return None


def main():
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus()

    if "--once" in sys.argv:
        # quick test: watch for 2 s and print what KWin reports
        name = dbus.service.BusName(BUS_NAME + ".Once%d" % os.getpid(), bus)
        loop = GLib.MainLoop()

        class Once(dbus.service.Object):
            @dbus.service.method(IFACE, in_signature="ssb")
            def Update(self, c, n, fs):
                print(json.dumps({"class": str(c), "name": str(n), "fullscreen": bool(fs)}))
                loop.quit()
        Once(name, OBJ_PATH)
        global KWIN_SCRIPT
        # only the service name changes; path and interface stay the same
        KWIN_SCRIPT = KWIN_SCRIPT.replace('callDBus("%s"' % BUS_NAME,
                                          'callDBus("%s.Once%d"' % (BUS_NAME, os.getpid()), 1)
        load_kwin_script(bus)
        GLib.timeout_add_seconds(2, loop.quit)
        loop.run()
        unload_kwin_script(bus)
        return 0

    # one copy per session
    if bus.request_name(BUS_NAME, dbus.bus.NAME_FLAG_DO_NOT_QUEUE) != dbus.bus.REQUEST_NAME_REPLY_PRIMARY_OWNER:
        return 0
    name = dbus.service.BusName(BUS_NAME, bus)
    Watch(name, OBJ_PATH)

    try:
        load_kwin_script(bus)
    except dbus.DBusException as e:
        # not KWin (or scripting off): tell the widget so it uses its fallback
        write_state(source="none", error=str(e.get_dbus_name()))
        return 1

    loop = GLib.MainLoop()
    shell = plasmashell_ancestor()

    def stop(*_):
        unload_kwin_script(bus)
        try:
            os.remove(STATE_FILE)
        except OSError:
            pass
        loop.quit()

    def heartbeat():
        if shell and not os.path.exists("/proc/%d" % shell):
            stop()                     # plasmashell gone (restart / logout)
            return False
        try:
            if not scripting(bus).isScriptLoaded(PLUGIN):
                load_kwin_script(bus)  # KWin was restarted
        except dbus.DBusException:
            pass
        write_state()                  # keeps "t" fresh so the widget knows we're alive
        return True

    # GLib's own signal handling: Python handlers wouldn't run while the loop waits
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, stop)
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGINT, stop)
    GLib.timeout_add_seconds(10, heartbeat)
    write_state()
    loop.run()
    return 0


if __name__ == "__main__":
    sys.exit(main())
