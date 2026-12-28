// X-Seti - Dec 2026 - Atmosphere: places on the coast for the tide curve
//#this belongs in contents/code/ports.js - Version: 1
// [name, latitude, longitude]. The nearest one is used until another is picked; any other town can be searched for.
.pragma library
var list = [
  ["Aberystwyth", 52.41, -4.09], ["Barmouth", 52.72, -4.06], ["Pwllheli", 52.88, -4.40], ["Holyhead", 53.31, -4.62], ["Llandudno", 53.33, -3.83],
  ["Liverpool", 53.42, -3.02], ["Blackpool", 53.82, -3.06], ["Morecambe", 54.07, -2.88], ["Whitehaven", 54.55, -3.60], ["Douglas", 54.15, -4.47],
  ["Fishguard", 52.01, -4.98], ["Milford Haven", 51.70, -5.04], ["Tenby", 51.67, -4.70], ["Swansea", 51.61, -3.92], ["Cardiff", 51.45, -3.16],
  ["Weston-super-Mare", 51.35, -2.99], ["Minehead", 51.21, -3.47], ["Ilfracombe", 51.21, -4.11], ["Newquay", 50.42, -5.09], ["St Ives", 50.21, -5.48],
  ["Penzance", 50.12, -5.53], ["Falmouth", 50.15, -5.05], ["Plymouth", 50.36, -4.15], ["Torquay", 50.46, -3.52], ["Weymouth", 50.61, -2.45],
  ["Bournemouth", 50.71, -1.87], ["Portsmouth", 50.79, -1.11], ["Brighton", 50.81, -0.13], ["Eastbourne", 50.77, 0.29], ["Hastings", 50.85, 0.58],
  ["Dover", 51.12, 1.32], ["Margate", 51.39, 1.38], ["Southend", 51.53, 0.72], ["Harwich", 51.95, 1.29], ["Lowestoft", 52.47, 1.75],
  ["Cromer", 52.93, 1.30], ["Hunstanton", 52.94, 0.48], ["Skegness", 53.14, 0.35], ["Grimsby", 53.58, -0.06], ["Scarborough", 54.28, -0.39],
  ["Whitby", 54.49, -0.61], ["Hartlepool", 54.69, -1.18], ["Tynemouth", 55.01, -1.41], ["Berwick", 55.77, -1.98], ["Leith", 55.99, -3.18],
  ["Dundee", 56.46, -2.88], ["Aberdeen", 57.14, -2.07], ["Inverness", 57.50, -4.23], ["Wick", 58.44, -3.08], ["Lerwick", 60.15, -1.14],
  ["Ullapool", 57.90, -5.16], ["Stornoway", 58.21, -6.38], ["Oban", 56.41, -5.48], ["Ayr", 55.47, -4.64], ["Stranraer", 54.91, -5.03],
  ["Belfast", 54.66, -5.80], ["Portrush", 55.21, -6.66], ["Dublin", 53.34, -6.19], ["Cork", 51.81, -8.28], ["Galway", 53.25, -9.05],
  ["St Helier", 49.18, -2.12], ["St Malo", 48.65, -2.03], ["Brest", 48.37, -4.49], ["Le Havre", 49.48, 0.09], ["Ostend", 51.24, 2.92],
  ["The Hague", 52.11, 4.26], ["Esbjerg", 55.47, 8.41], ["Bergen", 60.39, 5.30], ["Bordeaux coast", 44.65, -1.25], ["Bilbao", 43.36, -3.05],
  ["Lisbon", 38.69, -9.42], ["Boston", 42.35, -70.98], ["New York", 40.58, -74.00], ["Halifax", 44.63, -63.55], ["Charleston", 32.75, -79.87],
  ["San Francisco", 37.80, -122.52], ["Vancouver", 49.30, -123.20], ["Sydney", -33.85, 151.28], ["Auckland", -36.83, 174.82],
  ["Cape Town", -33.90, 18.40], ["Mumbai", 18.92, 72.80]
]
function km(la1, lo1, la2, lo2) {
    var r = Math.PI / 180, a = Math.pow(Math.sin((la2 - la1) * r / 2), 2) + Math.cos(la1 * r) * Math.cos(la2 * r) * Math.pow(Math.sin((lo2 - lo1) * r / 2), 2)
    return 12742 * Math.asin(Math.sqrt(a))
}
function nearest(la, lo) {
    var best = null
    for (var i = 0; i < list.length; i++) {
        var d = km(la, lo, list[i][1], list[i][2])
        if (!best || d < best.km) best = { name: list[i][0], lat: list[i][1], lon: list[i][2], km: d }
    }
    return best && best.km < 400 ? best : null
}
// high and low waters: heights every 15 minutes -> [{ i, m, high }]
function turns(v) {
    var out = [], reach = 9
    for (var i = 1; i < v.length - 1; i++) {
        if (v[i] === null) continue
        var hi = true, lo = true
        for (var j = Math.max(0, i - reach); j <= Math.min(v.length - 1, i + reach) && (hi || lo); j++) {
            if (j === i || v[j] === null) continue
            if (v[j] > v[i] || (v[j] === v[i] && j < i)) hi = false
            if (v[j] < v[i] || (v[j] === v[i] && j < i)) lo = false
        }
        if (hi !== lo && i >= 3 && i < v.length - 3) out.push({ i: i, m: v[i], high: hi })
    }
    return out
}
// days since the last new or full moon, 0 to 14.8: the biggest tides come a day or two after
function sinceSyzygy(sec) { var d = (sec / 86400 - 10962.7597) % 14.765294; return d < 0 ? d + 14.765294 : d }
