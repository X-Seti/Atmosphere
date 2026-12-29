/*
 * X-Seti - Dec 2026 - Atmosphere: snow that settles on windows, panels and the screen bottom
 *
 * Drawn in the one window above the others (OverlayWindow.qml, shared with IdleWet.qml). It reads
 * $XDG_RUNTIME_DIR/atmosphere-windows.json - every visible window and panel, bottom to top -
 * and lets snow build up on the parts of their top edges you can see, on the top of a bottom
 * panel, and along the bottom of the screen when there's no panel there.
 * Moving or resizing a window knocks its snow off; when it stops snowing the snow melts.
 * Also: water dripping from window bottoms while it rains, icicles on window bottoms (and a
 * top panel) when it freezes after rain or snow, puddles along the bottom of the screen, and
 * strong wind blowing snow off the drifts.
 * "showing" says when there is something to draw; the shared window is closed otherwise.
 */
import QtQuick
import QtQuick.Window
import org.kde.plasma.plasma5support as Plasma5Support

Item {
    id: caps

    // ---- in from main.qml ----
    property bool settleEnabled: false
    property bool snowing: false
    property real intensity: 0.5            // 0..1
    property bool hidden: false             // e.g. a fullscreen / excluded app is focused
    property bool raining: false
    property real temperature: 10           // degrees C
    property real windAngle: 0              // where the wind blows from
    property real windSpeed: 0              // m/s
    property bool dripsOn: true
    property bool iciclesOn: true
    property bool puddlesOn: true
    property bool snowFloorOn: true         // snow also piles up along the screen bottom / a bottom panel
    property bool windOn: true
    property real iceSpeed: 1               // test mode speeds icicles / puddles up
    property bool shadowsWanted: false      // the wallpaper wants window positions for sun shadows

    // ---- state ----
    readonly property int col: 6            // snow depth is kept per 6 px column
    property var windows: []                // [{id, x, y, w, h, fs}] bottom to top, screen coords
    property var panels: []                 // [[x, y, w, h]]
    property var piles: ({})                // surface key -> { x, y, w, cols: [depth...] }
    property var clumps: []                 // falling snow knocked off a window
    property bool hasSnow: false
    property double lastData: 0
    property double watcherStartedAt: 0
    property int watcherLaunches: 0
    property string watcherPath: Qt.resolvedUrl("../../code/window-watch.py").toString().replace(/^file:\/\//, "")
    property var icicles: ({})              // bottom-edge key -> { x, y, w, list: [{ dx, len, max }] }
    property var puddles: ({})              // bottom surface key -> [{ cx, w, max }]
    property double lastWet: 0              // when it last rained or snowed (ms)
    readonly property real windX: -Math.sin(windAngle * Math.PI / 180)
    readonly property bool anyOn: settleEnabled || dripsOn || iciclesOn || puddlesOn
    readonly property bool working: anyOn && (snowing || raining || temperature <= 0 || hasSnow)

    // anything to show (snow, ice, water): the shared window opens for this
    readonly property bool showing: anyOn && working && hasSnow && !hidden
    anchors.fill: parent
    visible: showing

    // ---- the windows, from the KWin helper ----
    Plasma5Support.DataSource {
        id: io
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            if (sourceName.indexOf("# atmosphere-snow-read") === -1) return
            var d = null
            try { d = JSON.parse((data["stdout"] || "").trim()) } catch (e) {}
            if (d && d.t && Date.now() / 1000 - d.t < 3600) {
                caps.lastData = Date.now()
                caps.takeWindows(d.windows || [], d.panels || [])
            } else if (Date.now() - caps.watcherStartedAt > 20000) {
                caps.watcherStartedAt = Date.now()           // no helper yet: start it (one per session)
                caps.watcherLaunches++
                io.connectSource("python3 '" + caps.watcherPath + "' # atmosphere-watch-snow " + caps.watcherLaunches)
            }
        }
    }
    Timer {
        interval: caps.working ? 300 : 1000
        running: caps.working || caps.shadowsWanted
        repeat: true
        triggeredOnStart: true
        onTriggered: io.connectSource("cat \"${XDG_RUNTIME_DIR:-/tmp}/atmosphere-windows.json\" 2>/dev/null # atmosphere-snow-read")
    }

    function takeWindows(ws, ps) {
        var ox = Screen.virtualX, oy = Screen.virtualY
        var list = []
        for (var i = 0; i < ws.length; i++)
            list.push({ id: ws[i].id, x: ws[i].x - ox, y: ws[i].y - oy, w: ws[i].w, h: ws[i].h, fs: ws[i].fs === true })
        var pl = []
        for (i = 0; i < ps.length; i++)
            pl.push([ps[i][0] - ox, ps[i][1] - oy, ps[i][2], ps[i][3]])

        // a window that moved or was resized drops its snow
        var seen = {}
        for (i = 0; i < list.length; i++) {
            var w = list[i], key = "w:" + w.id, p = piles[key]
            seen[key] = true
            if (!p) continue
            if (Math.abs(p.x - w.x) > 2 || Math.abs(p.y - w.y) > 2 || Math.abs(p.w - w.w) > col) {
                shakeOff(p)
                delete piles[key]
            }
        }
        for (var k in piles)                                   // closed windows: their snow falls
            if (k.indexOf("w:") === 0 && !seen[k]) {
                shakeOff(piles[k])
                delete piles[k]
            }
        windows = list
        panels = pl
        snowCanvas.requestPaint()
    }

    // ---- where snow can lie: visible stretches of top edges ----
    // returns [{key, x1, x2, y, max}] in screen coordinates
    // the screen bottom, or a bottom panel standing in for it
    function isFloor(key) { return key === "floor" || key.indexOf("p:") === 0 }

    // the stretches of the screen bottom (or a bottom panel) with no window standing on them: snow and
    // puddles there would lie over the window you're using
    function uncovered(x1, x2, y) {
        var parts = [[x1, x2]]
        for (var j = 0; j < windows.length && parts.length; j++) {
            var a = windows[j], next = []
            if (a.y > y - 6 || a.y + a.h < y - 6) continue
            for (var n = 0; n < parts.length; n++) {
                var s = parts[n]
                if (a.x >= s[1] || a.x + a.w <= s[0]) { next.push(s); continue }
                if (a.x > s[0]) next.push([s[0], a.x])
                if (a.x + a.w < s[1]) next.push([a.x + a.w, s[1]])
            }
            parts = next
        }
        return parts.filter(function (s) { return s[1] - s[0] >= col * 3 })
    }

    function surfaces() {
        var out = []
        var W = caps.width, H = caps.height
        for (var i = 0; i < windows.length; i++) {
            var w = windows[i]
            if (w.fs || w.y < 6 || w.y > H - 4) continue          // fullscreen / at the very top
            var parts = [[Math.max(0, w.x), Math.min(W, w.x + w.w)]]
            for (var j = i + 1; j < windows.length && parts.length; j++) {    // windows above it
                var a = windows[j]
                if (a.y > w.y - 1 || a.y + a.h < w.y - 1) continue           // doesn't cover the edge
                var next = []
                for (var n = 0; n < parts.length; n++) {
                    var s = parts[n]
                    if (a.x >= s[1] || a.x + a.w <= s[0]) { next.push(s); continue }
                    if (a.x > s[0]) next.push([s[0], a.x])
                    if (a.x + a.w < s[1]) next.push([a.x + a.w, s[1]])
                }
                parts = next
            }
            for (n = 0; n < parts.length; n++)
                if (parts[n][1] - parts[n][0] >= col * 3)
                    out.push({ key: "w:" + w.id, ox: w.x, x1: parts[n][0], x2: parts[n][1], y: w.y, w: w.w, max: 14 })
        }
        var bottomPanel = false
        for (i = 0; i < panels.length; i++) {
            var p = panels[i]
            if (p[1] < H / 2 || p[2] < p[3]) continue              // only panels along the bottom
            bottomPanel = true
            uncovered(Math.max(0, p[0]), Math.min(W, p[0] + p[2]), p[1]).forEach(function (s) {
                out.push({ key: "p:" + i, ox: p[0], x1: s[0], x2: s[1], y: p[1], w: p[2], max: 18 }) })
        }
        if (!bottomPanel)
            uncovered(0, W, H).forEach(function (s) { out.push({ key: "floor", ox: 0, x1: s[0], x2: s[1], y: H, w: W, max: 26 }) })
        return out
    }

    // visible stretches of window bottoms, and the bottom of a top panel: [{key, ox, x1, x2, y, w}]
    function bottomEdges() {
        var out = []
        var W = caps.width, H = caps.height
        for (var i = 0; i < windows.length; i++) {
            var w = windows[i], y = w.y + w.h
            if (w.fs || y > H - 6 || y < 20) continue
            var parts = [[Math.max(0, w.x), Math.min(W, w.x + w.w)]]
            for (var j = i + 1; j < windows.length && parts.length; j++) {
                var a = windows[j]
                if (a.y > y + 2 || a.y + a.h < y + 2) continue        // doesn't cover just below the edge
                var next = []
                for (var n = 0; n < parts.length; n++) {
                    var s = parts[n]
                    if (a.x >= s[1] || a.x + a.w <= s[0]) { next.push(s); continue }
                    if (a.x > s[0]) next.push([s[0], a.x])
                    if (a.x + a.w < s[1]) next.push([a.x + a.w, s[1]])
                }
                parts = next
            }
            for (n = 0; n < parts.length; n++)
                if (parts[n][1] - parts[n][0] >= 24)
                    out.push({ key: "w:" + w.id, ox: w.x, x1: parts[n][0], x2: parts[n][1], y: y, w: w.w })
        }
        for (i = 0; i < panels.length; i++) {
            var p = panels[i]
            if (p[1] > H / 2 || p[2] < p[3]) continue                 // only panels along the top
            var px1 = Math.max(0, p[0]), px2 = Math.min(W, p[0] + p[2]), py = p[1] + p[3], covered = false
            for (j = 0; j < windows.length && !covered; j++) {     // a window right under the panel: nothing hangs over it
                a = windows[j]
                covered = a.y < py + 40 && a.y + a.h > py + 4 && a.x < px2 && a.x + a.w > px1
            }
            if (!covered) out.push({ key: "p:" + i, ox: p[0], x1: px1, x2: px2, y: py, w: p[2] })
        }
        return out
    }

    // is this spot on a window? "own" is the edge the water hangs from, which doesn't count
    function onWindow(x, y, own) {
        for (var i = 0; i < windows.length; i++) {
            var w = windows[i]
            if (own !== "w:" + w.id && x >= w.x && x <= w.x + w.w && y >= w.y && y <= w.y + w.h) return true
        }
        return false
    }

    function pileFor(s) {
        var p = piles[s.key]
        var n = Math.max(1, Math.ceil(s.w / col))
        if (!p || p.cols.length !== n) {
            var cols = [], lump = []
            // how much snow each column catches: a smooth random wave, so drifts form unevenly
            var a1 = Math.random() * 6, a2 = Math.random() * 6, f1 = 0.18 + Math.random() * 0.2, f2 = 0.05 + Math.random() * 0.06
            for (var i = 0; i < n; i++) {
                cols.push(0)
                lump.push(Math.max(0.35, 0.78 + 0.22 * Math.sin(i * f1 + a1) + 0.2 * Math.sin(i * f2 + a2)
                                         + 0.09 * Math.sin(i * 0.9 + a1 * 3) + (Math.random() - 0.5) * 0.12))
            }
            p = { x: s.ox, y: s.y, w: s.w, cols: cols, lump: lump }
            piles[s.key] = p
        }
        return p
    }

    // ---- snow builds up / melts ----
    Timer {
        interval: 500
        running: caps.working
        repeat: true
        onTriggered: caps.step()
    }
    function step() {
        var ss = surfaces()
        var any = false
        // full depth after roughly 4 minutes of heavy snow, longer when light
        var rate = snowing ? (0.025 + intensity * 0.06) : 0
        for (var i = 0; i < (settleEnabled ? ss.length : 0); i++) {
            var s = ss[i]
            if (!snowFloorOn && isFloor(s.key)) continue
            var p = pileFor(s)
            var c0 = Math.max(0, Math.floor((s.x1 - s.ox) / col))
            var c1 = Math.min(p.cols.length, Math.ceil((s.x2 - s.ox) / col))
            for (var c = c0; c < c1; c++) {
                // snow can't pile up near the ends - it slips off the edge
                var edge = Math.min(c - c0, c1 - 1 - c)
                var cap = Math.min(s.max * p.lump[c], 1.5 + edge * 1.1)
                if (snowing)
                    p.cols[c] = Math.min(cap, p.cols[c] + rate * p.lump[c] * (0.4 + Math.random() * 1.2))
                else
                    p.cols[c] *= 0.9985                       // melts away over several minutes
                if (p.cols[c] < 0.05) p.cols[c] = 0
                if (p.cols[c] > 0) any = true
            }
            // settle: no column much higher than its neighbours (snow slumps into drifts)
            for (c = c0 + 1; c < c1; c++) {
                var d = p.cols[c] - p.cols[c - 1]
                if (Math.abs(d) > 2.2) {
                    var m = (Math.abs(d) - 2.2) / 2 * Math.sign(d)
                    p.cols[c] -= m
                    p.cols[c - 1] += m
                }
            }
        }
        // ---- strong wind blows snow off the drifts in sideways puffs
        if (windOn && windSpeed > 8) {
            var gust = Math.min(1, (windSpeed - 8) / 10)
            for (var key in piles) {
                var pp = piles[key]
                for (var t = 0; t < 3; t++) {
                    if (Math.random() > gust * 0.6) continue
                    var cc = Math.floor(Math.random() * pp.cols.length)
                    if (pp.cols[cc] < 1) continue
                    var take = Math.min(pp.cols[cc], 0.8 + Math.random() * 1.5)
                    pp.cols[cc] -= take
                    for (var q = 0; q < 3; q++)
                        clumps.push({ x: pp.x + cc * col, y: pp.y - pp.cols[cc] - Math.random() * 3,
                                      vx: windX * (2.5 + Math.random() * 3.5) * (0.5 + gust), vy: -0.6 - Math.random() * 0.8,
                                      r: 0.8 + Math.random() * 1.4, a: 0.8, puff: true })
                }
            }
            if (clumps.length) clumpTimer.start()
        }

        var now = Date.now()
        if (snowing || raining) lastWet = now
        var be = bottomEdges()

        // ---- icicles: below freezing, within 3 hours of rain or snow; melt (and drip) above it
        var freezing = iciclesOn && temperature <= 0 && now - lastWet < 3 * 3600 * 1000
        for (i = 0; i < be.length; i++) {
            var e = be[i]
            var ic = icicles[e.key]
            if (!ic || Math.abs(ic.x - e.ox) > 2 || Math.abs(ic.y - e.y) > 2 || Math.abs(ic.w - e.w) > 4) {
                if (!freezing) continue
                var list = [], xx = 6 + Math.random() * 20
                while (xx < e.w - 6) {
                    list.push({ dx: xx, len: 0, max: 6 + Math.pow(Math.random(), 1.5) * 44,
                                v: Math.floor(Math.random() * 30),          // which icicle (effects/ice/)
                                fat: 0.75 + Math.random() * 0.5 })
                    xx += 10 + Math.random() * 34
                }
                ic = { x: e.ox, y: e.y, w: e.w, list: list }
                icicles[e.key] = ic
            }
            for (var m = 0; m < ic.list.length; m++) {
                var c2 = ic.list[m]
                var xa = ic.x + c2.dx
                if (xa < e.x1 || xa > e.x2) continue                  // covered by another window
                if (freezing) c2.len = Math.min(c2.max, c2.len + 0.012 * iceSpeed * (0.5 + Math.random()))
                else if (c2.len > 0) {
                    c2.len = Math.max(0, c2.len - 0.02 * iceSpeed)
                    if (dripsOn && Math.random() < 0.02 * iceSpeed) dropFrom(xa, ic.y + c2.len, e.key)
                }
                if (c2.len > 0.3) any = true
            }
        }
        // window moved, resized or closed: its icicles fall off
        var edgeAt = {}
        for (i = 0; i < be.length; i++) edgeAt[be[i].key] = be[i]
        for (var k in icicles) {
            var ed0 = edgeAt[k], held = icicles[k]
            var still = ed0 && Math.abs(held.x - ed0.ox) <= 2 && Math.abs(held.y - ed0.y) <= 2 && Math.abs(held.w - ed0.w) <= 4
            if (!still) {
                var gone = icicles[k]
                for (m = 0; m < gone.list.length; m++)
                    if (gone.list[m].len > 2) clumps.push({ x: gone.x + gone.list[m].dx, y: gone.y, vx: (Math.random() - 0.5), vy: 0,
                                                           r: 1.2, a: 0.9, ice: gone.list[m].len })
                delete icicles[k]
                if (clumps.length) clumpTimer.start()
            }
        }

        // ---- puddles along the screen bottom / a bottom panel while it rains; dry afterwards
        if (puddlesOn) {
            var floors = surfaces().filter(function(f) { return f.key === "floor" || f.key.indexOf("p:") === 0 })
            for (i = 0; i < floors.length; i++) {
                var f = floors[i], pl = puddles[f.key]
                if (!pl && raining) {
                    pl = []
                    var span = f.w, count = Math.max(2, Math.round(span / 380))        // along all of it, whatever stands there now
                    for (var u = 0; u < count; u++)
                        pl.push({ cx: f.ox + span * (u + 0.2 + Math.random() * 0.6) / count, w: 0, max: 60 + Math.random() * 170 })
                    puddles[f.key] = pl
                }
                if (!pl) continue
                for (u = 0; u < pl.length; u++) {
                    var pd = pl[u]
                    if (pd.cx < f.x1 || pd.cx > f.x2) continue          // a window stands there
                    if (raining) pd.w = Math.min(pd.max, pd.w + 0.15 * iceSpeed * (0.5 + intensity))
                    else pd.w = Math.max(0, pd.w - 0.06 * iceSpeed)          // dries in ~20-40 min
                    if (pd.w > 1) any = true
                    if (raining && pd.w > 20 && Math.random() < 0.25 + intensity * 0.5)
                        ripples.append({ x: pd.cx + (Math.random() - 0.5) * pd.w * 0.8, y: f.y - 2, r: 1, a: 0.5 })
                }
            }
        }

        // ---- water beads along window bottoms while it rains
        if (dripsOn && raining) {
            for (i = 0; i < be.length; i++) {
                var ed = be[i]
                if (Math.random() < (0.15 + intensity * 0.5) * (ed.x2 - ed.x1) / 600) {
                    var bx = ed.x1 + Math.random() * (ed.x2 - ed.x1)
                    if (!onWindow(bx, ed.y + 6, ed.key)) beads.append({ x: bx, y: ed.y, r: 0.6, edge: ed.key })
                }
            }
        }
        if (beads.count || drops.count || ripples.count) { any = true; waterTimer.start() }

        hasSnow = any || clumps.length > 0
        snowCanvas.requestPaint()
    }

    // ---- water: beads hanging under window edges, drops falling, puddle ripples (GPU items)
    // forget everything on the windows and the screen bottom at once (e.g. after a test preview,
    // whose snow, ice and water weren't real weather); real weather builds it up again
    function reset() {
        piles = ({})
        icicles = ({})
        puddles = ({})
        clumps = []
        lastWet = 0
        hasSnow = false
        beads.clear()
        drops.clear()
        ripples.clear()
        snowCanvas.requestPaint()
    }

    ListModel { id: beads }      // { x, y, r, edge }
    ListModel { id: drops }      // { x, y, vy, own }
    ListModel { id: ripples }    // { x, y, r, a }
    function dropFrom(x, y, own) { drops.append({ x: x, y: y, vy: 1, own: own }); waterTimer.start() }
    Timer {
        id: waterTimer
        interval: 33
        repeat: true
        onTriggered: {
            for (var i = beads.count - 1; i >= 0; i--) {
                var b = beads.get(i)
                var r = b.r + 0.025 + Math.random() * 0.03
                if (r > 2.8 + Math.random() * 1.2) {                   // heavy enough: let go
                    drops.append({ x: b.x, y: b.y + r, vy: 1.5, own: b.edge })
                    beads.remove(i)
                } else beads.setProperty(i, "r", r)
            }
            for (i = drops.count - 1; i >= 0; i--) {
                var d = drops.get(i)
                var vy = Math.min(14, d.vy + 0.6)
                if (d.y > caps.height + 10) { drops.remove(i); continue }
                // a drop never runs down over another window: it splashes on the top edge and is gone
                if (caps.onWindow(d.x, d.y + vy, d.own)) {
                    ripples.append({ x: d.x, y: d.y + vy, r: 0.6, a: 0.35 })
                    drops.remove(i)
                    continue
                }
                drops.setProperty(i, "vy", vy)
                drops.setProperty(i, "y", d.y + vy)
            }
            for (i = ripples.count - 1; i >= 0; i--) {
                var p = ripples.get(i)
                if (p.a < 0.03) { ripples.remove(i); continue }
                ripples.setProperty(i, "r", p.r + 0.6)
                ripples.setProperty(i, "a", p.a * 0.93)
            }
            if (!beads.count && !drops.count && !ripples.count) stop()
        }
    }
    Repeater {
        model: beads
        Rectangle {
            x: model.x - model.r; y: model.y - model.r * 0.4
            width: model.r * 2; height: model.r * 2.3; radius: model.r
            color: Qt.rgba(0.85, 0.92, 1.0, 0.5)
            border.width: 0.6; border.color: Qt.rgba(1, 1, 1, 0.6)
        }
    }
    Repeater {
        model: drops
        Rectangle {
            x: model.x - 1; y: model.y - height
            width: 2; height: Math.min(18, 3 + model.vy * 1.4); radius: 1
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0.85, 0.92, 1.0, 0) }
                GradientStop { position: 1; color: Qt.rgba(0.9, 0.95, 1.0, 0.75) }
            }
        }
    }
    Repeater {
        model: ripples
        Rectangle {
            x: model.x - model.r * 2; y: model.y - model.r * 0.45
            width: model.r * 4; height: model.r * 0.9; radius: height / 2
            color: "transparent"
            border.width: 1; border.color: Qt.rgba(1, 1, 1, model.a)
        }
    }

    // ---- snow knocked off a window falls in clumps ----
    function shakeOff(p) {
        if (!p) return
        var total = 0
        for (var i = 0; i < p.cols.length; i++) total += p.cols[i]
        if (total < 4) return
        var n = Math.min(40, Math.round(total / 6))
        for (i = 0; i < n; i++) {
            var c = Math.floor(Math.random() * p.cols.length)
            if (p.cols[c] < 0.5) continue
            clumps.push({ x: p.x + c * col, y: p.y - p.cols[c], vx: (Math.random() - 0.5) * 1.6,
                          vy: -Math.random() * 1.5, r: 1.5 + Math.random() * Math.min(4, p.cols[c] * 0.5),
                          a: 0.95 })
        }
        clumpTimer.start()
    }
    Timer {
        id: clumpTimer
        interval: 30
        repeat: true
        onTriggered: {
            var keep = []
            for (var i = 0; i < caps.clumps.length; i++) {
                var k = caps.clumps[i]
                k.vy += k.puff ? 0.05 : 0.35
                k.x += k.vx
                k.y += k.vy
                k.a -= k.puff ? 0.03 : 0.012
                if (k.y < caps.height + 10 && k.a > 0) keep.push(k)
            }
            caps.clumps = keep
            if (!keep.length) stop()
            snowCanvas.requestPaint()
        }
    }

    // ---- drawing ----
    Canvas {
        id: snowCanvas
        anchors.fill: parent
        function iceUrl(v) { return Qt.resolvedUrl("../effects/ice/icicle-" + (v < 10 ? "0" : "") + v + ".png") }
        Component.onCompleted: { for (var v = 0; v < 30; v++) loadImage(iceUrl(v)) }
        onImageLoaded: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            var ss = caps.surfaces()
            for (var i = 0; i < ss.length; i++) {
                var s = ss[i], p = caps.piles[s.key]
                if (!p) continue
                var c0 = Math.max(0, Math.floor((s.x1 - s.ox) / caps.col))
                var c1 = Math.min(p.cols.length, Math.ceil((s.x2 - s.ox) / caps.col))
                var top = 0
                for (var c = c0; c < c1; c++) top = Math.max(top, p.cols[c])
                if (top < 0.3) continue
                var base = s.y + 1                               // sits on the edge
                // soft shadow the snow casts on the window just below the edge
                var sh = ctx.createLinearGradient(0, base - 1, 0, base + 4)
                sh.addColorStop(0, "rgba(10,20,40," + Math.min(0.22, top * 0.03) + ")")
                sh.addColorStop(1, "rgba(10,20,40,0)")
                ctx.fillStyle = sh
                ctx.fillRect(s.x1, base - 1, s.x2 - s.x1, 5)
                // outline: along the top of the snow, smoothed, then back along the edge
                ctx.beginPath()
                ctx.moveTo(s.x1, base)
                var px = s.x1, py = base - p.cols[c0]
                ctx.lineTo(px, py)
                for (c = c0 + 1; c < c1; c++) {
                    var nx = Math.min(s.x2, s.ox + c * caps.col + caps.col / 2)
                    var ny = base - p.cols[c]
                    ctx.quadraticCurveTo(px, py, (px + nx) / 2, (py + ny) / 2)
                    px = nx
                    py = ny
                }
                ctx.lineTo(s.x2, base - p.cols[c1 - 1] * 0.6)
                ctx.lineTo(s.x2, base)
                ctx.closePath()
                var g = ctx.createLinearGradient(0, base - top, 0, base)
                g.addColorStop(0.0, "rgba(255,255,255,0.98)")
                g.addColorStop(0.5, "rgba(246,249,255,0.97)")
                g.addColorStop(1.0, "rgba(200,214,234,0.96)")      // shaded underside
                ctx.fillStyle = g
                ctx.fill()
                ctx.strokeStyle = "rgba(150,170,200,0.35)"          // soft outline so it reads on white windows
                ctx.lineWidth = 0.8
                ctx.stroke()
            }
            // icicles: one of 30 (effects/ice/), drawn at their current length, so they get
            // longer and thicker as they grow
            var be = caps.bottomEdges()
            for (i = 0; i < be.length; i++) {
                var ic = caps.icicles[be[i].key]
                if (!ic) continue
                for (var m = 0; m < ic.list.length; m++) {
                    var c2 = ic.list[m], xa = ic.x + c2.dx
                    if (c2.len < 0.5 || xa < be[i].x1 || xa > be[i].x2) continue
                    var v = c2.v !== undefined ? c2.v : (Math.round(c2.dx) % 30)
                    var url = snowCanvas.iceUrl(v)
                    if (snowCanvas.isImageLoaded(url)) {
                        var iw = Math.max(3, c2.len * 0.25 * (c2.fat || 1))
                        ctx.drawImage(url, xa - iw / 2, ic.y - 1, iw, c2.len + 1)
                        continue
                    }
                    var wdt = Math.min(5, 1.6 + c2.len * 0.16)            // until the images load
                    var gi = ctx.createLinearGradient(xa - wdt, 0, xa + wdt, 0)
                    gi.addColorStop(0, "rgba(200,225,250,0.55)")
                    gi.addColorStop(0.45, "rgba(250,253,255,0.92)")
                    gi.addColorStop(1, "rgba(170,200,235,0.6)")
                    ctx.fillStyle = gi
                    ctx.beginPath()
                    ctx.moveTo(xa - wdt, ic.y)
                    ctx.quadraticCurveTo(xa - wdt * 0.4, ic.y + c2.len * 0.6, xa, ic.y + c2.len)
                    ctx.quadraticCurveTo(xa + wdt * 0.4, ic.y + c2.len * 0.6, xa + wdt, ic.y)
                    ctx.closePath()
                    ctx.fill()
                }
            }
            // puddles: flat, reflective, on the screen bottom / a bottom panel
            var ss2 = caps.surfaces()
            for (i = 0; i < ss2.length; i++) {
                var pl = caps.puddles[ss2[i].key]
                if (!pl) continue
                for (m = 0; m < pl.length; m++) {
                    var pd = pl[m]
                    var room = 2 * Math.min(pd.cx - ss2[i].x1, ss2[i].x2 - pd.cx), pw = Math.min(pd.w, room)
                    if (pw < 2) continue
                    var py = ss2[i].y, ph = Math.max(2, Math.min(7, pw * 0.05))
                    var gp = ctx.createLinearGradient(0, py - ph, 0, py)
                    gp.addColorStop(0, "rgba(190,210,235,0.55)")
                    gp.addColorStop(1, "rgba(110,130,165,0.45)")
                    ctx.fillStyle = gp
                    ctx.beginPath()
                    ctx.ellipse(pd.cx - pw / 2, py - ph, pw, ph * 2)
                    ctx.fill()
                    ctx.strokeStyle = "rgba(255,255,255,0.35)"        // a highlight along the far edge
                    ctx.lineWidth = 1
                    ctx.beginPath()
                    ctx.moveTo(pd.cx - pw * 0.35, py - ph + 1)
                    ctx.lineTo(pd.cx + pw * 0.25, py - ph + 1)
                    ctx.stroke()
                }
            }
            // clumps falling off; puffs blown by the wind; falling ice
            for (i = 0; i < caps.clumps.length; i++) {
                var k = caps.clumps[i]
                ctx.fillStyle = (k.ice ? "rgba(235,245,255," : "rgba(255,255,255,") + Math.max(0, k.a) + ")"
                ctx.beginPath()
                if (k.ice) {
                    ctx.moveTo(k.x - 1.5, k.y); ctx.lineTo(k.x + 1.5, k.y); ctx.lineTo(k.x, k.y + k.ice)
                    ctx.closePath()
                } else ctx.arc(k.x, k.y, k.r, 0, Math.PI * 2)
                ctx.fill()
            }
        }
    }

    onSettleEnabledChanged: if (!settleEnabled) { piles = ({}); clumps = [] }
    onIciclesOnChanged: if (!iciclesOn) icicles = ({})
    onPuddlesOnChanged: if (!puddlesOn) puddles = ({})
    onSnowFloorOnChanged: if (!snowFloorOn) {
        var kept = ({})
        for (var k in piles) if (!isFloor(k)) kept[k] = piles[k]
        piles = kept
    }
}
