#!/usr/bin/env python3
# X-Seti - Dec 2026 - Atmosphere weather widget - active window watcher
#
# Tells the desktop effects about the windows, through a tiny KWin script that reports back
# to this process over D-Bus (Wayland and X11):
#   $XDG_RUNTIME_DIR/atmosphere-window.json   the active window and whether it is fullscreen,
#                                             so effects can hide for excluded apps / fullscreen
#   $XDG_RUNTIME_DIR/atmosphere-windows.json  every visible window and panel on the current
#                                             desktop, bottom to top, for snow that settles on them
#   $XDG_RUNTIME_DIR/atmosphere-idle.json     when the mouse last moved (or a key was pressed,
#                                             where the session reports it) and whether something
#                                             (a video, a call) is keeping the screen awake
# The KWin script also keeps the widget's one window for snow, ice and the wet screen
# ("Weather Atmosphere Overlay") above other windows, and its night layer for the desktop icons
# ("Weather Atmosphere Dim") just above the desktop and below every window - all full screen
# and out of the taskbar and window switcher.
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

BUS_NAME = "org.mooheda.atmosphere.WindowWatch"
OBJ_PATH = "/Watch"
IFACE = "org.mooheda.atmosphere.WindowWatch"
PLUGIN = "atmosphere-window-watch"
RUNTIME = os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()
STATE_FILE = os.path.join(RUNTIME, "atmosphere-window.json")
WINDOWS_FILE = os.path.join(RUNTIME, "atmosphere-windows.json")
IDLE_FILE = os.path.join(RUNTIME, "atmosphere-idle.json")
SCRIPT_FILE = os.path.join(RUNTIME, "atmosphere-window-watch.js")

# KWin (Plasma 6) script: report the active window, and again when it goes (un)fullscreen
KWIN_SCRIPT = """
var NAME = "%(name)s", PATH = "%(path)s", IFACE = "%(iface)s";
var LAYERS = ["Weather Atmosphere Overlay", "Weather Atmosphere Dim"];
var BELOW = "Weather Atmosphere Dim";      // night dimming of the icons: just above the desktop, below windows

// ---- user activity: the mouse moving or another window being activated (throttled)
var lastPoke = 0;
function poke() {
    var now = Date.now();
    if (now - lastPoke < 250) return;
    lastPoke = now;
    callDBus(NAME, PATH, IFACE, "Activity");
}

// ---- the active window and its fullscreen state
var watched = null;
function report(w) {
    callDBus(NAME, PATH, IFACE, "Update",
             w ? String(w.resourceClass || "") : "",
             w ? String(w.resourceName || "") : "",
             w ? !!w.fullScreen : false);
}
function onFullScreen() { report(watched); }
var lastReal = null;                      // the window you were using
function track(w) {
    if (w && ownLayer(w)) {               // one of ours opened: it must not take the keyboard
        try { if (lastReal && !lastReal.deleted && !lastReal.minimized) workspace.activeWindow = lastReal; } catch (e) {}
        return;
    }
    lastReal = w;
    if (watched) { try { watched.fullScreenChanged.disconnect(onFullScreen); } catch (e) {} }
    watched = w;
    if (w) { try { w.fullScreenChanged.connect(onFullScreen); } catch (e) {} }
    report(w);
    poke();
}

// ---- every window and panel, for settling snow
function ownLayer(w) { return String(w.caption || "").indexOf("Weather Atmosphere") === 0; }
function claim(w) {                       // keep our windows in place, whole screen, out of the taskbar
    if (!w) return;
    var title = String(w.caption || "");      // some hosts add " - program" to the title
    if (!LAYERS.some(function (l) { return title.indexOf(l) === 0; })) return;
    try {
        var below = title.indexOf(BELOW) === 0;
        w.keepAbove = !below;
        w.keepBelow = below;
        w.skipTaskbar = true;
        w.skipSwitcher = true;
        w.skipPager = true;
        w.frameGeometry = workspace.clientArea(KWin.FullScreenArea, w);
    } catch (e) {}
}
function onDesktop(w) {
    if (!w.desktops || w.desktops.length === 0) return true;          // on all desktops
    var cur = workspace.currentDesktop;
    for (var i = 0; i < w.desktops.length; i++)
        if (w.desktops[i] === cur || (cur && w.desktops[i].id === cur.id)) return true;
    return false;
}
function sendWindows() {
    var list = [], panels = [];
    var order = workspace.stackingOrder;                                // bottom to top
    for (var i = 0; i < order.length; i++) {
        var w = order[i];
        try {
            if (!w || ownLayer(w) || w.minimized || w.desktopWindow || !onDesktop(w)) continue;
            var g = w.frameGeometry;
            var r = [Math.round(g.x), Math.round(g.y), Math.round(g.width), Math.round(g.height)];
            if (w.dock) { panels.push(r); continue; }
            if (!(w.normalWindow || w.dialog || w.utility)) continue;
            list.push({ id: String(w.internalId), x: r[0], y: r[1], w: r[2], h: r[3], fs: !!w.fullScreen });
        } catch (e) {}
    }
    callDBus(NAME, PATH, IFACE, "Windows", JSON.stringify({ windows: list, panels: panels }));
}
var hooked = {};
function hook(w) {
    if (!w) return;
    claim(w);
    var id = String(w.internalId);
    if (hooked[id]) return;
    hooked[id] = true;
    try { w.frameGeometryChanged.connect(sendWindows); } catch (e) {}
    try { w.minimizedChanged.connect(sendWindows); } catch (e) {}
    try { w.fullScreenChanged.connect(sendWindows); } catch (e) {}
    try { w.desktopsChanged.connect(sendWindows); } catch (e) {}
    try { w.captionChanged.connect(function () { claim(w); }); } catch (e) {}
}

workspace.windowActivated.connect(track);
workspace.windowAdded.connect(function (w) { hook(w); sendWindows(); });
workspace.windowRemoved.connect(function (w) { if (w === lastReal) lastReal = null; try { delete hooked[String(w.internalId)]; } catch (e) {} sendWindows(); });
try { workspace.stackingOrderChanged.connect(sendWindows); } catch (e) {}
try { workspace.currentDesktopChanged.connect(sendWindows); } catch (e) {}
try { workspace.cursorPosChanged.connect(poke); } catch (e) {}
var all = workspace.stackingOrder;
for (var k = 0; k < all.length; k++) hook(all[k]);
track(workspace.activeWindow);
sendWindows();
""" % {"name": BUS_NAME, "path": OBJ_PATH, "iface": IFACE}

state = {"class": "", "name": "", "fullscreen": False, "t": 0, "source": "kwin"}


def write_state(**changes):
    state.update(changes)
    state["t"] = time.time()
    write_json(STATE_FILE, json.dumps(state))


idle = {"activity": time.time(), "inhibited": False, "keys": False, "t": 0}


def write_idle(**changes):
    idle.update(changes)
    idle["t"] = time.time()
    write_json(IDLE_FILE, json.dumps(idle))


def write_json(path, data):
    fd, tmp = tempfile.mkstemp(dir=RUNTIME, prefix=".atmosphere-")
    with os.fdopen(fd, "w") as f:
        f.write(data)
    os.replace(tmp, path)


class Watch(dbus.service.Object):
    pending_windows = None

    @dbus.service.method(IFACE, in_signature="ssb")
    def Update(self, resource_class, resource_name, fullscreen):
        write_state(**{"class": str(resource_class).lower(), "name": str(resource_name).lower(),
                       "fullscreen": bool(fullscreen)})

    @dbus.service.method(IFACE, in_signature="")
    def Activity(self):
        write_idle(activity=time.time())

    @dbus.service.method(IFACE, in_signature="s")
    def Windows(self, data):
        # windows report on every move while dragging - write the latest one, at most every 80 ms
        first = self.pending_windows is None
        self.pending_windows = str(data)
        if first:
            GLib.timeout_add(80, self.flush_windows)

    def flush_windows(self):
        try:
            d = json.loads(self.pending_windows)
            d["t"] = time.time()
            write_json(WINDOWS_FILE, json.dumps(d))
        except (ValueError, TypeError):
            pass
        self.pending_windows = None
        return False


def scripting(bus):
    return dbus.Interface(bus.get_object("org.kde.KWin", "/Scripting"), "org.kde.kwin.Scripting")


def load_kwin_script(bus):
    with open(SCRIPT_FILE, "w") as f:
        f.write(KWIN_SCRIPT)
    kw = scripting(bus)
    if kw.isScriptLoaded(PLUGIN):
        kw.unloadScript(PLUGIN)
    # KWin has two loadScript calls (one name, two names) and python-dbus can pick the wrong one
    # and stop with a TypeError, so say exactly which one
    sid = int(bus.call_blocking("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "loadScript",
                                "ss", (SCRIPT_FILE, PLUGIN)))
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


def session_idle_ms(bus):
    """the session's idle time in ms (keyboard too), or None. Plasma on Wayland often says 0."""
    for path in ("/ScreenSaver", "/org/freedesktop/ScreenSaver"):
        try:
            ss = dbus.Interface(bus.get_object("org.freedesktop.ScreenSaver", path), "org.freedesktop.ScreenSaver")
            return int(ss.GetSessionIdleTime())
        except dbus.DBusException:
            continue
    return None


def inhibited(bus):
    """something (video, presentation, call) is keeping the screen awake"""
    try:
        pm = dbus.Interface(bus.get_object("org.freedesktop.PowerManagement", "/org/freedesktop/PowerManagement/Inhibit"),
                            "org.freedesktop.PowerManagement.Inhibit")
        return bool(pm.HasInhibit())
    except dbus.DBusException:
        return False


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
        KWIN_SCRIPT = KWIN_SCRIPT.replace('var NAME = "%s"' % BUS_NAME,
                                          'var NAME = "%s.Once%d"' % (BUS_NAME, os.getpid()), 1)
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
        for f in (STATE_FILE, WINDOWS_FILE, IDLE_FILE):
            try:
                os.remove(f)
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
        write_idle()
        return True

    def check_idle():
        # keys: only where the session's idle time works (X11, newer Plasma); the mouse always
        ms = session_idle_ms(bus)
        if ms is not None and ms > 1500:
            idle["keys"] = True
        if idle["keys"] and ms is not None:
            last = time.time() - ms / 1000.0
            if last > idle["activity"] + 0.5:
                write_idle(activity=last)
        inh = inhibited(bus)
        if inh != idle["inhibited"]:
            write_idle(inhibited=inh)
        return True

    # GLib's own signal handling: Python handlers wouldn't run while the loop waits
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, stop)
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGINT, stop)
    GLib.timeout_add_seconds(10, heartbeat)
    GLib.timeout_add(1000, check_idle)
    write_state()
    write_idle()
    loop.run()
    return 0


if __name__ == "__main__":
    sys.exit(main())
