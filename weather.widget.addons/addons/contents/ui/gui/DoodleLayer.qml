/*
 * X-Seti - Dec 2026 - Atmosphere: Doodle style (also the lite mode)
 * Instead of the realistic effects, simple hand-drawn doodles float by for the weather:
 * raindrops, snowflakes, hail, autumn leaves, spring petals, fireflies, stars, the sun, clouds,
 * lightning and wind. At most 30 of each (fewer on lower Effects quality); one model and two
 * timers - light enough for small computers like the Orange Pi.
 * Doodles: effects/doodle/<kind>.svg (light halo + dark ink, so they show on any wallpaper).
 */
import QtQuick

Item {
    id: dl

    property bool active: false
    property real quality: 1             // Effects quality: 0.4 Low .. 1.5 Ultra (still at most 30 each)
    property bool rain: false
    property bool snow: false
    property bool hail: false
    property bool sleet: false
    property bool thunder: false
    property bool isDaytime: true
    property string seasonKind: ""       // leaves | petals | fireflies | ""
    property real cloudiness: 0
    property real rainIntensity: 0.5
    property real windSpeed: 0
    property real windAngle: 0
    property real nightDepth: 0

    readonly property int cap: 30
    readonly property real dir: -Math.sin(windAngle * Math.PI / 180) >= 0 ? 1 : -1      // from the west: to the right
    readonly property real windX: -Math.sin(windAngle * Math.PI / 180) * Math.min(windSpeed, 20) * 0.15
    readonly property var kinds: ["cloud", "sun", "star", "drop", "flake", "hail", "leaf", "petal", "firefly", "wind", "bolt"]
    readonly property var still: ({ "sun": true, "star": true, "firefly": true, "cloud": true, "bolt": true })   // fade out when no longer wanted
    property var counts: ({})
    property bool fresh: true            // just switched on: the first ones start anywhere, not only at the edge

    visible: active

    function lim(n) { return Math.max(0, Math.min(cap, Math.round(n))) }
    function want(k) {
        var q = quality, wet = rain || snow
        switch (k) {
        case "drop":    return rain ? lim((sleet ? 12 : 16 + 14 * rainIntensity) * q) : 0
        case "flake":   return (snow || sleet) ? lim((sleet && !snow ? 12 : 26) * q) : 0
        case "hail":    return hail ? lim(20 * q) : 0
        case "leaf":    return seasonKind === "leaves" && !wet ? lim((14 + Math.min(14, windSpeed)) * q) : 0
        case "petal":   return seasonKind === "petals" && !wet ? lim(22 * q) : 0
        case "firefly": return seasonKind === "fireflies" && !wet ? lim(22 * q) : 0
        case "star":    return !isDaytime && cloudiness < 60 && !wet ? lim(28 * q * (1 - cloudiness / 60)) : 0
        case "sun":     return isDaytime && cloudiness < 70 && !wet ? 1 : 0
        case "cloud":   return cloudiness > 25 ? lim(cloudiness / 100 * 9 * Math.max(0.6, q)) : 0
        case "bolt":    return thunder ? 1 : 0
        case "wind":    return windSpeed > 6 && !wet ? lim(Math.min(14, windSpeed) * q) : 0
        }
        return 0
    }

    ListModel { id: items }

    function spawn(k, anywhere) {
        var W = width, H = height, r = Math.random
        var o = { "k": k, "px": r() * W, "py": anywhere ? r() * H : -40, "vx": 0, "vy": 0, "sz": 30,
                  "rot": 0, "spin": 0, "ph": r() * 6.28, "op": 0.95, "life": -1, "age": 0, "out": false }
        switch (k) {
        case "drop":  o.vy = 8 + r() * 5; o.vx = windX; o.sz = 16 + r() * 12
                      o.rot = -Math.atan2(o.vx, o.vy) * 180 / Math.PI; break
        case "flake": o.vy = 1.2 + r() * 1.4; o.vx = windX * 0.6; o.sz = 18 + r() * 18; o.spin = (r() - 0.5) * 3; break
        case "hail":  o.vy = 9 + r() * 4; o.vx = windX * 0.3; o.sz = 12 + r() * 10; break
        case "leaf":  o.vy = 1.4 + r() * 1.2; o.vx = windX + dir * 0.6; o.sz = 28 + r() * 22; o.spin = (r() - 0.5) * 5; o.rot = r() * 360; break
        case "petal": o.vy = 0.8 + r() * 0.8; o.vx = windX * 0.8; o.sz = 18 + r() * 14; o.spin = (r() - 0.5) * 3; o.rot = r() * 360; break
        case "firefly": o.py = H * (0.4 + 0.6 * r()); o.vx = (r() - 0.5) * 0.8; o.vy = (r() - 0.5) * 0.6
                      o.sz = 14 + r() * 8; o.life = 300 + r() * 300; o.op = 0; break
        case "star":  o.py = r() * H * 0.45; o.sz = 12 + r() * 16; o.life = 400 + r() * 600; o.op = 0; break
        case "sun":   o.px = W * 0.84; o.py = H * 0.14; o.sz = Math.max(90, Math.min(W, H) * 0.12); o.spin = 0.25; o.op = 0; break
        case "cloud": o.py = 20 + r() * H * 0.28; o.vx = dir * (0.3 + Math.min(windSpeed, 15) * 0.06); o.sz = 120 + r() * 100
                      if (!anywhere) o.px = dir > 0 ? -o.sz : W + o.sz
                      o.op = anywhere ? 0 : 0.95; break
        case "bolt":  o.px = W * (0.15 + 0.7 * r()); o.py = H * (0.08 + 0.2 * r()); o.sz = 70 + r() * 60; o.life = 16; break
        case "wind":  o.px = dir > 0 ? -140 : W + 140; o.py = r() * H * 0.85; o.vx = dir * (6 + windSpeed * 0.4); o.sz = 70 + r() * 60; break
        }
        items.append(o)
        counts[k] = (counts[k] || 0) + 1
    }

    // add what's missing, a few at a time
    Timer {
        interval: 200
        running: dl.active
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            for (var i = 0; i < dl.kinds.length; i++) {
                var k = dl.kinds[i], have = dl.counts[k] || 0, w = dl.want(k)
                if (k === "bolt") {                        // a flash now and then in a storm
                    if (w > 0 && have === 0 && Math.random() < 0.05) dl.spawn(k, false)
                    continue
                }
                for (var n = 0; have + n < w && n < (dl.fresh ? w : 2); n++)
                    dl.spawn(k, dl.fresh || dl.still[k] === true)
            }
            dl.fresh = false
        }
    }

    // move everything (30 fps)
    Timer {
        interval: 33
        running: dl.active && items.count > 0
        repeat: true
        onTriggered: {
            var W = dl.width, H = dl.height, wantNow = ({})
            for (var j = 0; j < dl.kinds.length; j++) wantNow[dl.kinds[j]] = dl.want(dl.kinds[j])
            // how many of each "still" kind should leave: the surplus, minus those already going
            var excess = ({})
            for (j = 0; j < dl.kinds.length; j++) excess[dl.kinds[j]] = (dl.counts[dl.kinds[j]] || 0) - wantNow[dl.kinds[j]]
            for (j = 0; j < items.count; j++) if (items.get(j).out) excess[items.get(j).k]--
            for (var i = items.count - 1; i >= 0; i--) {
                var d = items.get(i)
                var k = d.k, x = d.px, y = d.py, op = d.op, rot = d.rot, age = d.age + 1, ph = d.ph + 0.05
                switch (k) {
                case "drop": case "hail": x += d.vx; y += d.vy; break
                case "flake": x += d.vx + Math.sin(ph) * 0.6; y += d.vy; rot += d.spin; break
                case "leaf": case "petal":
                    x += d.vx + Math.sin(ph) * 1.2; y += d.vy * (0.8 + 0.4 * Math.abs(Math.sin(ph))); rot += d.spin; break
                case "firefly": x += d.vx + Math.sin(ph) * 0.4; y += d.vy + Math.cos(ph * 0.7) * 0.3
                                op = 0.35 + 0.65 * Math.abs(Math.sin(ph * 1.5)); break
                case "star": op = 0.45 + 0.55 * Math.abs(Math.sin(ph * 0.6)); break
                case "sun": rot += d.spin; op = Math.min(0.95, op + 0.03); break
                case "cloud": x += d.vx; op = Math.min(0.95, op + 0.02); break
                case "bolt": op = age < 3 ? 1 : Math.max(0, 1 - (age - 3) / 12); break
                case "wind": x += d.vx; y += Math.sin(ph) * 0.5; break
                }
                // fade out just the surplus of the ones that stay put, once the weather wants fewer
                var out = d.out
                if (!out && dl.still[k] === true && excess[k] > 0) { out = true; excess[k]-- }
                if (out) op = d.op - 0.04
                var gone = y > H + 60 || x < -320 || x > W + 320 || (d.life > 0 && age > d.life) || (out && op <= 0)
                if (gone) {
                    items.remove(i)
                    dl.counts[k] = Math.max(0, (dl.counts[k] || 1) - 1)
                } else {
                    items.set(i, { "px": x, "py": y, "op": op, "rot": rot, "age": age, "ph": ph, "out": out })
                }
            }
        }
    }

    onActiveChanged: if (!active) { items.clear(); counts = ({}); fresh = true }

    Repeater {
        model: items
        Image {
            readonly property real aspect: k === "cloud" ? 0.72 : k === "wind" ? 0.62 : 1
            x: px - sz / 2
            y: py - sz * aspect / 2
            width: sz
            height: sz * aspect
            source: "../effects/doodle/" + k + ".svg"
            sourceSize.width: 128
            sourceSize.height: 128
            fillMode: Image.Stretch
            smooth: true
            rotation: rot
            // a little dimmer at night, except the night doodles
            opacity: op * (k === "star" || k === "firefly" || k === "bolt" ? 1 : 1 - 0.35 * dl.nightDepth)
        }
    }
}
