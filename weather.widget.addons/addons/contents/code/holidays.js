// X-Seti - Dec 2026 - Atmosphere: Seasonal Holidays - which one is on, and what to hang up for it
//
// The dates that move (the lunar, Islamic, Hindu and Hebrew calendars) are in tables up to 2035; Easter is
// worked out. Eid follows the sighting of the moon, so it can be a day earlier or later where you are
// (setting). Used by ui/main.qml and ui/config/ConfigHolidays.qml.
//
// Functions -
// list()                      the holidays, for the settings page
// ownShapes()                 shapes to choose from for your own dates
// decor(now, picked, opt)     what to show now: { shapes, colours, fall, string, menorah, fireworks, name } or null
// readPictures(text), addPictures(decor, pictures)   your own pictures
// preview(id, now, opt)       the same for one holiday, whatever the date
.pragma library

var LUNAR = "2026-02-17 2027-02-06 2028-01-26 2029-02-13 2030-02-03 2031-01-23 2032-02-11 2033-01-31 2034-02-19 2035-02-08".split(" ")
var HOLI = "2026-03-04 2027-03-23 2028-03-11 2029-03-01 2030-03-20 2031-03-09 2032-03-27 2033-03-16 2034-03-05 2035-03-24".split(" ")
var DIWALI = "2026-11-08 2027-10-29 2028-10-17 2029-11-05 2030-10-26 2031-11-14 2032-11-02 2033-10-22 2034-11-10 2035-10-30".split(" ")
var FITR = "2026-03-20 2027-03-09 2028-02-26 2029-02-14 2030-02-04 2031-01-24 2032-01-14 2033-01-02 2033-12-23 2034-12-12 2035-12-01".split(" ")
var ADHA = "2026-05-27 2027-05-16 2028-05-05 2029-04-24 2030-04-13 2031-04-02 2032-03-22 2033-03-11 2034-03-01 2035-02-18".split(" ")
// the first full day; the first candle is lit the evening before
var HANUKKAH = "2026-12-05 2027-12-25 2028-12-13 2029-12-02 2030-12-21 2031-12-10 2032-11-28 2033-12-17 2034-12-07 2035-12-26".split(" ")

var ANIMALS = ["Rat", "Ox", "Tiger", "Rabbit", "Dragon", "Snake", "Horse", "Goat", "Monkey", "Rooster", "Dog", "Pig"]

// shapes to hang, colours for the lights round them, what drifts down now and then, and the string of
// lights along the top (bulbs in ui/gui/ChristmasLights.qml; Christmas has its own settings)
var KIND = {
    christmas: { name: "Christmas", when: "18 December to 1 January", shapes: ["star", "tree", "bell", "bauble", "cane", "snow"], colours: null, fall: "snow" },
    lunar:     { name: "Chinese New Year", when: "a week before to the Lantern Festival", shapes: ["LANTERN", "fu", "LANTERN", "blossom"], colours: ["#ffd34d", "#ff5a4a"], fall: "blossom",
                 string: { bulb: "lantern", colours: ["#e8252b", "#ff5a2a"] } },
    valentine: { name: "Valentine's Day", when: "12 to 14 February", shapes: ["heart"], colours: ["#ff5a7a", "#ffffff", "#ff9ec0"], fall: "heart",
                 string: { bulb: "heart", colours: ["#ff4d6d", "#ffb3c6"] } },
    patrick:   { name: "St Patrick's Day", when: "15 to 17 March", shapes: ["shamrock"], colours: ["#4cd964", "#ffffff", "#ffb347"], fall: "shamrock",
                 string: { bulb: "clover", colours: ["#3ddc5c", "#1fa63f"] } },
    holi:      { name: "Holi", when: "the day before to the day after", shapes: ["splash"], colours: ["#ff4fa3", "#ffd21f", "#22c1f0", "#35d07f", "#a45cff"], fall: "splash",
                 string: { bulb: "flower", colours: ["#ff4fa3", "#ffd21f", "#22c1f0", "#35d07f", "#a45cff"] } },
    easter:    { name: "Easter", when: "Good Friday to Easter Monday", shapes: ["egg", "daffodil"], colours: ["#ffe14d", "#ff9ed0", "#9ee6ff", "#b6f09c"], fall: "daffodil",
                 string: { bulb: "egg", colours: ["#ffe14d", "#ff9ed0", "#9ee6ff", "#b6f09c"] } },
    eid:       { name: "Eid al-Fitr and Eid al-Adha", when: "three days each", shapes: ["crescent", "fanous", "star"], colours: ["#ffe28a", "#8ff0d0"], fall: "star",
                 string: { bulb: "moon", colours: ["#ffe28a", "#8ff0d0"] } },
    halloween: { name: "Halloween", when: "25 to 31 October", shapes: ["pumpkin", "bat", "ghost"], colours: ["#ff8c1a", "#a45cff"], fall: "bat",
                 string: { bulb: "pumpkin", colours: ["#ff8c1a", "#ff6a00"] } },
    diwali:    { name: "Diwali", when: "two days before to two days after", shapes: ["diya", "rangoli"], colours: ["#ffb300", "#ff4f8b", "#ffe28a"], fall: "daffodil",
                 string: { bulb: "marigold", colours: ["#ff9a1f", "#ffc928"] } },
    hanukkah:  { name: "Hanukkah", when: "eight evenings, one more candle each night", shapes: ["magen", "dreidel"], colours: ["#5aa2ff", "#ffffff"], fall: "",
                 string: { bulb: "star6", colours: ["#4a90ff", "#cfe3ff"] } }
}
var ORDER = ["christmas", "lunar", "valentine", "patrick", "holi", "easter", "eid", "halloween", "diwali", "hanukkah"]
var OWN = [["balloon", "Balloons"], ["cake", "Birthday cake"], ["gift", "Presents"], ["star", "Stars"], ["heart", "Hearts"], ["bell", "Bells"],
           ["blossom", "Blossom"], ["daffodil", "Daffodils"], ["shamrock", "Shamrocks"], ["snow", "Snowflakes"], ["crescent", "Crescents"], ["rangoli", "Rangoli"]]

function list() { return ORDER.map(function (id) { return { id: id, name: KIND[id].name, when: KIND[id].when } }) }
function ownShapes() { return OWN.map(function (o) { return { value: o[0], text: o[1] } }) }

// days since 1970 by the calendar date, so the clocks changing makes no difference
function dayNumber(y, m, d) { return Math.round(Date.UTC(y, m - 1, d) / 86400000) }
function today(now) { return dayNumber(now.getFullYear(), now.getMonth() + 1, now.getDate()) }
function parse(s) { var p = s.split("-"); return dayNumber(+p[0], +p[1], +p[2]) }
// how many days it is past the nearest date of a table (negative: still to come)
function past(table, t, shift) {
    var best = 9999
    for (var i = 0; i < table.length; i++) {
        var k = t - parse(table[i]) - (shift || 0)
        if (Math.abs(k) < Math.abs(best)) best = k
    }
    return best
}
function easter(y) {                                         // Gregorian Easter Sunday (Meeus / Jones / Butcher)
    var a = y % 19, b = Math.floor(y / 100), c = y % 100, d = b >> 2, e = b % 4, f = Math.floor((b + 8) / 25)
    var g = Math.floor((b - f + 1) / 3), h = (19 * a + b - d - g + 15) % 30, i = c >> 2, k = c % 4
    var l = (32 + 2 * e + 2 * i - h - k) % 7, m = Math.floor((a + 11 * h + 22 * l) / 451), n = h + l - 7 * m + 114
    return dayNumber(y, Math.floor(n / 31), n % 31 + 1)
}

// which candle night it is (1..8), changing in the evening; 0 when it isn't Hanukkah
function candleNight(now) {
    var k = past(HANUKKAH, today(now)) + (now.getHours() >= 16 ? 2 : 1)
    return k >= 1 && k <= 8 ? k : (k === 9 ? 8 : 0)          // the last day, until the evening
}

function isOn(id, now, opt) {
    var y = now.getFullYear(), m = now.getMonth() + 1, d = now.getDate(), t = today(now), k
    if (id === "christmas") return (m === 12 && d >= 18) || (m === 1 && d === 1)
    if (id === "lunar") { k = past(LUNAR, t); return k >= -7 && k <= 14 }
    if (id === "valentine") return m === 2 && d >= 12 && d <= 14
    if (id === "patrick") return m === 3 && d >= 15 && d <= 17
    if (id === "holi") return Math.abs(past(HOLI, t)) <= 1
    if (id === "easter") { k = t - easter(y); return k >= -2 && k <= 1 }
    if (id === "eid") { var a = past(FITR, t, opt.eidShift), b = past(ADHA, t, opt.eidShift); return (a >= 0 && a <= 2) || (b >= 0 && b <= 2) }
    if (id === "halloween") return m === 10 && d >= 25
    if (id === "diwali") return Math.abs(past(DIWALI, t)) <= 2
    if (id === "hanukkah") return candleNight(now) > 0
    return false
}

function zodiac(now) {                                       // the year it is, or is about to be
    var y = now.getFullYear(), t = today(now)
    for (var i = 0; i < LUNAR.length; i++)
        if (+LUNAR[i].slice(0, 4) === y) return ((t >= parse(LUNAR[i]) - 7 ? y : y - 1) - 4) % 12
    return (y - 4) % 12
}

function one(id, now, forced) {
    var k = KIND[id], z = zodiac(now), h = now.getHours() + now.getMinutes() / 60, t = today(now)
    var evening = h >= 18 && h < 23
    var out = { ids: [id], shapes: k.shapes.map(function (s) { return s === "LANTERN" ? "lantern" + z : s }), colours: k.colours, fall: k.fall, menorah: 0, string: k.string || { bulb: "", colours: null },
                fireworks: 0, name: k.name }
    if (id === "lunar") {
        out.name = "Chinese New Year: Year of the " + ANIMALS[z]
        var p = past(LUNAR, t)
        if (forced || (evening && (p === -1 || p === 0))) out.fireworks = 0.6
    }
    if (id === "diwali" && (forced || (evening && past(DIWALI, t) === 0))) out.fireworks = 0.6
    if (id === "hanukkah") out.menorah = candleNight(now) || (forced ? 8 : 0)
    return out
}

function merge(all) {                                        // two at once: their shapes take turns
    if (!all.length) return null
    if (all.length === 1) return all[0]
    var out = { ids: [], shapes: [], colours: [], fall: "", string: all[0].string, menorah: 0, fireworks: 0, name: all.map(function (a) { return a.name }).join(" and ") }
    var most = Math.max.apply(null, all.map(function (a) { return a.shapes.length }))
    for (var i = 0; i < most; i++) for (var j = 0; j < all.length; j++) out.shapes.push(all[j].shapes[i % all[j].shapes.length])
    for (j = 0; j < all.length; j++) {
        out.ids = out.ids.concat(all[j].ids)
        out.colours = out.colours.concat(all[j].colours || [])
        out.fall = out.fall || all[j].fall
        out.menorah = Math.max(out.menorah, all[j].menorah)
        out.fireworks = Math.max(out.fireworks, all[j].fireworks)
    }
    if (!out.colours.length) out.colours = null
    return out
}

// your own dates: [{ name, day, month, shape }]
function ownDates(text) {
    try { var a = JSON.parse(text || "[]"); return Array.isArray(a) ? a : [] } catch (e) { return [] }
}
function own(o) { return { ids: ["mydates"], shapes: [o.shape || "balloon"], colours: null, fall: o.shape || "balloon", string: { bulb: "", colours: null }, menorah: 0, fireworks: 0, name: o.name || "" } }

function decor(now, picked, opt) {
    opt = opt || {}
    var all = []
    for (var i = 0; i < ORDER.length; i++)
        if (picked.indexOf(ORDER[i]) >= 0 && isOn(ORDER[i], now, opt)) all.push(one(ORDER[i], now, false))
    var mine = ownDates(opt.own)
    for (i = 0; i < mine.length; i++)
        if (+mine[i].day === now.getDate() && +mine[i].month === now.getMonth() + 1) all.push(own(mine[i]))
    return merge(all)
}
// your own pictures: { lunar: [paths], any: [paths] ... } from code/holiday-folder.sh list ("folder/file time" lines
// under the folder's own path); the time makes a changed picture load again
function readPictures(text) {
    var lines = String(text || "").trim().split("\n"), root = lines.shift(), out = {}
    lines.forEach(function (l) {
        var m = l.match(/^([a-z]+)\/(.+) ([0-9.]+)$/)
        if (m) (out[m[1]] = out[m[1]] || []).push(root + "/" + m[1] + "/" + m[2] + "\t" + Math.floor(+m[3]))
    })
    return out
}
function addPictures(d, mine) {
    if (!d) return d
    var all = []
    d.ids.forEach(function (id) { all = all.concat(mine[id] && mine[id].length ? mine[id] : []) })
    if (!all.length) all = mine.any || []
    function falls(p) { return /\/fall[^/]*$/i.test(p) }
    d.pictures = all.filter(function (p) { return !falls(p) }).slice(0, 24)
    d.fallPictures = all.filter(falls).slice(0, 8)
    return d
}
function preview(id, now, opt) {
    if (id === "own") { var m = ownDates((opt || {}).own); return own(m.length ? m[0] : {}) }
    return KIND[id] ? one(id, now, true) : null
}
