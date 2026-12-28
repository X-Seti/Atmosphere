// X-Seti - Dec 2026 - Atmosphere: official weather warnings for one place
//#this belongs in contents/code/warnings.js - Version: 1
//
// UK:     MeteoAlarm's public feed (Met Office and the flood agencies). The whole feed is fetched and searched
//         here, so the place isn't sent. Terms: like CC BY 4.0, unchanged text, with the issuer, the time of
//         issue and their notice shown, and on average less than five minutes behind - so ask every four.
// USA:    National Weather Service, api.weather.gov (free, no key). Canada: Environment Canada, GeoMet (open data).
//         Both are asked about the place, rounded to about 1 km.
// The rest of MeteoAlarm's countries only name their districts, without outlines that may be passed on, so a
// place can't be matched to them: nothing is shown there, and covered() says so.
.pragma library
//##Methods list -
// covered, inside, unXml, tag, level, fetch, uk, us, canada, get

var cap = {}                                                  // full UK warnings already read, by address

function covered(la, lo) {
    //vers 1
    if (la > 49.7 && la < 61.2 && lo > -8.7 && lo < 2.1) return "uk"
    var out = []
    if ((la > 17 && la < 72 && lo > -180 && lo < -64) || (la > 12 && la < 21 && lo > 143 && lo < 147)) out.push("us")
    if (la > 41.6 && lo > -141.1 && lo < -52) out.push("ca")
    return out.join("+")
}
function inside(poly, la, lo) {                               // poly: [[lat, lon], ...]
    //vers 1
    var on = false
    for (var i = 0, j = poly.length - 1; i < poly.length; j = i++)
        if (poly[i][0] > la !== poly[j][0] > la && lo < (poly[j][1] - poly[i][1]) * (la - poly[i][0]) / (poly[j][0] - poly[i][0]) + poly[i][1]) on = !on
    return on
}
function unXml(s) {
    //vers 1
    return String(s).replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;/g, "'")
                    .replace(/&#(\d+);/g, function(m, n) { return String.fromCharCode(n) }).replace(/&amp;/g, "&").trim()
}
function tag(x, name) {
    //vers 1
    var m = x.match(new RegExp("<(?:cap:)?" + name + "(?:\\s[^>]*)?>([\\s\\S]*?)</(?:cap:)?" + name + ">"))
    return m ? unXml(m[1]) : ""
}
function level(words) {                                       // 1 yellow, 2 orange (amber), 3 red
    //vers 1
    return /red|extreme/i.test(words) ? 3 : /orange|amber|severe/i.test(words) ? 2 : 1
}
function fetch(url, done, accept) {
    //vers 1
    var x = new XMLHttpRequest()
    x.onreadystatechange = function() { if (x.readyState === XMLHttpRequest.DONE) done(x.status === 200 ? x.responseText : null, x.status) }
    x.open("GET", url)
    x.setRequestHeader("Accept", accept || "*/*")
    x.send()
}

function uk(la, lo, done) {
    //vers 1
    fetch("https://feeds.meteoalarm.org/feeds/meteoalarm-legacy-atom-united-kingdom", function(text) {
        if (text === null || text.indexOf("<feed") < 0) { done(null); return }
        var mine = (text.match(/<entry>[\s\S]*?<\/entry>/g) || []).filter(function(e) {
            if (tag(e, "status") !== "Actual" || tag(e, "message_type") === "Cancel" || Date.parse(tag(e, "expires")) < Date.now()) return false
            return (e.match(/<cap:polygon>[^<]*/g) || []).some(function(p) {
                return inside(p.replace("<cap:polygon>", "").trim().split(/\s+/).map(function(q) { return q.split(",").map(Number) }), la, lo)
            })
        })
        var out = [], left = mine.length
        if (!left) { done([]); return }
        mine.forEach(function(e) {
            var link = (e.match(/type="application\/cap\+xml" href="([^"]+)"/) || [])[1] || ""
            var w = { id: tag(e, "identifier") + "/" + tag(e, "areaDesc"), title: tag(e, "title"), event: tag(e, "event"), area: tag(e, "areaDesc"),
                      level: level(tag(e, "title").split(" ")[0]), sent: Date.parse(tag(e, "sent")), from: Date.parse(tag(e, "onset")), until: Date.parse(tag(e, "expires")),
                      by: "", text: "", advice: "", web: "https://www.meteoalarm.org/en/live/region/UK", source: "meteoalarm" }
            function add(c) {
                if (c) {
                    w.by = tag(c, "senderName"); w.text = tag(c, "description"); w.advice = tag(c, "instruction")
                    if (tag(c, "headline")) w.title = tag(c, "headline")
                    if (/^https:/.test(tag(c, "web"))) w.web = tag(c, "web")
                    var v = c.match(/<valueName>awareness_level<\/valueName>\s*<value>([^<]*)/)
                    if (v) w.level = level(v[1].split(";")[1] || v[1])
                }
                w.flood = /flood/i.test(w.event)
                if (!out.some(function(o) { return o.id === w.id })) out.push(w)
                if (--left === 0) done(out)
            }
            if (!link || cap[link]) add(cap[link] || "")
            else fetch(link, function(c) { if (c) cap[link] = c; add(c) })
        })
    })
}
function us(la, lo, done) {
    //vers 1
    fetch("https://api.weather.gov/alerts/active?status=actual&point=" + la.toFixed(2) + "," + lo.toFixed(2), function(text, status) {
        if (status === 400) { done([]); return }              // not in the USA
        var d = null
        try { d = JSON.parse(text).features } catch (e) {}
        done(!d ? null : d.map(function(f) { return f.properties }).filter(function(p) { return p.messageType !== "Cancel" && Date.parse(p.ends || p.expires) > Date.now() }).map(function(p) {
            // their own words: a warning is for danger, a watch for what may come, an advisory for nuisance
            return { id: p.id, title: p.headline || p.event, event: p.event, area: p.areaDesc, level: p.severity === "Extreme" ? 3 : /Warning$/.test(p.event) ? 2 : 1,
                     sent: Date.parse(p.sent), from: Date.parse(p.onset || p.effective), until: Date.parse(p.ends || p.expires), by: p.senderName, text: p.description || "",
                     advice: p.instruction || "", web: "https://www.weather.gov/", source: "nws", flood: /flood/i.test(p.event) }
        }))
    }, "application/geo+json")
}
function canada(la, lo, done) {
    //vers 1
    var b = [lo - 0.02, la - 0.02, lo + 0.02, la + 0.02].map(function(v) { return v.toFixed(2) }).join()
    fetch("https://api.weather.gc.ca/collections/weather-alerts/items?f=json&limit=40&bbox=" + b, function(text) {
        var d = null
        try { d = JSON.parse(text).features } catch (e) {}
        done(!d ? null : d.filter(function(f) {
            var g = f.geometry, p = f.properties, all = !g ? [] : g.type === "Polygon" ? [g.coordinates[0]] : g.type === "MultiPolygon" ? g.coordinates.map(function(c) { return c[0] }) : []
            return p.status_en !== "ended" && Date.parse(p.event_end_datetime || p.expiration_datetime) > Date.now()
                   && all.some(function(c) { return inside(c.map(function(q) { return [q[1], q[0]] }), la, lo) })
        }).map(function(f) {
            var p = f.properties
            return { id: f.id || p.alert_code + p.feature_id + p.publication_datetime, title: p.alert_name_en.charAt(0).toUpperCase() + p.alert_name_en.slice(1), event: p.alert_name_en, area: p.feature_name_en,
                     level: p.risk_colour_en ? level(p.risk_colour_en) : p.alert_type === "warning" ? 2 : 1, sent: Date.parse(p.publication_datetime),
                     from: Date.parse(p.validity_datetime || p.publication_datetime), until: Date.parse(p.event_end_datetime || p.expiration_datetime), by: "Environment and Climate Change Canada",
                     text: p.alert_text_en || "", advice: "", web: "https://weather.gc.ca/", source: "eccc", flood: false }
        }))
    })
}
// done(list), worst first, or done(null) when nothing could be read
function get(la, lo, done) {
    //vers 1
    var from = covered(la, lo).split("+").filter(Boolean), all = null, left = from.length
    if (!left) { done([]); return }
    from.forEach(function(k) {
        (k === "uk" ? uk : k === "us" ? us : canada)(la, lo, function(l) {
            if (l) all = (all || []).concat(l)
            if (--left === 0) done(all ? all.sort(function(a, b) { return b.level - a.level || a.from - b.from }) : null)
        })
    })
}
