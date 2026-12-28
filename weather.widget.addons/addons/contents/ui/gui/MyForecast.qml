/*
 * X-Seti - Dec 2026 - Atmosphere: My forecast - guess tomorrow's weather, and see how you did
 *
 * Five questions about tomorrow. The computer's own forecast (Open-Meteo) answers the same five at the same
 * moment. You can look at its answers once you've saved yours, but then yours can't be changed. When the day is over both are marked against what the
 * nearest airfield measured (METAR), or Open-Meteo's record of the day where no airfield reports.
 *
 * Guesses are kept in the widget's settings (`guesses`, the last 90). The marking rules are in code/guess.js.
 */
// Functions - open, keep, reveal, find, answerText, lookAhead, save, check, mark, summary
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import "../../code/guess.js" as Guess
import "../../code/metar.js" as Metar

Item {
    id: mf

    property bool located: false
    property real lat: 0
    property real lon: 0
    property string placeName: ""
    signal marked(string text)                        // a line for the diary

    // [{ day, lat, lon, place, mine, model, real, source, me, them }]
    readonly property var guesses: { try { var l = JSON.parse(plasmoid.configuration.guesses); return Array.isArray(l) ? l : [] } catch (e) { return [] } }
    property string tomorrow: Guess.dayFrom(Guess.dayKey(new Date()), 1)
    property var draft: ({})                          // the answers being chosen
    property var model: null                          // the computer's, for tomorrow
    property bool failed: false
    property bool changing: false                     // choosing again after saving
    readonly property var saved: find(tomorrow)
    readonly property var done: guesses.filter(function(g) { return g.real })

    readonly property var questions: [
        { key: "rain", name: i18n("Rain"), ask: i18n("Rain?"), options: [i18n("Dry"), i18n("A little"), i18n("Wet")],
          hint: lat >= 0 ? i18n("Falling pressure, with wind from the west or south-west, often brings it.") : i18n("Falling pressure, with wind from the west or north-west, often brings it.") },
        { key: "temp", name: i18n("Highest temperature"), ask: i18n("Warmer or colder than today?"), options: [i18n("Colder"), i18n("About the same"), i18n("Warmer")],
          hint: i18n("Where is the air coming from? The highest temperature counts, and it needs 2°C to make a difference.") },
        { key: "wind", name: i18n("Strongest wind"), ask: i18n("How windy at its strongest?"), options: [i18n("Light"), i18n("Breezy"), i18n("Strong")],
          hint: i18n("Look at the pressure map: the closer the lines, the stronger the wind. Breezy is 10 to 20 knots (12 to 23 mph).") },
        { key: "from", name: i18n("Wind from"), ask: i18n("Wind from?"), options: [i18n("North"), i18n("East"), i18n("South"), i18n("West")],
          hint: lat >= 0 ? i18n("It goes anticlockwise round a low and clockwise round a high. In between, like south-west, either side counts.")
                         : i18n("It goes clockwise round a low and anticlockwise round a high. In between, like south-west, either side counts.") },
        { key: "press", name: i18n("Pressure"), ask: i18n("Pressure, morning to night?"), options: [i18n("Falling"), i18n("Steady"), i18n("Rising")],
          hint: i18n("Is a low or a high heading your way? It takes 3 hPa to count as a change.") }
    ]

    function find(day) { return guesses.find(function(g) { return g.day === day }) ?? null }
    function keep(l) { plasmoid.configuration.guesses = JSON.stringify(l.slice(-90)) }
    function answerText(key, a) {
        var q = questions.find(function(q) { return q.key === key })
        if (key === "from" && a.dir !== undefined)
            return [i18n("North"), i18n("North-east"), i18n("East"), i18n("South-east"), i18n("South"), i18n("South-west"), i18n("West"), i18n("North-west")][Math.round(a.dir / 45) % 8]
        return q.options[a[key]] ?? "-"
    }
    function dayName(day) {
        var p = day.split("-")
        return Qt.formatDate(new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2])), "dddd d MMMM")
    }

    function open() {
        tomorrow = Guess.dayFrom(Guess.dayKey(new Date()), 1)
        changing = false
        draft = saved ? saved.mine : ({})
        model = null
        lookAhead()
        check()
        window.active = true
        window.item.show()
        window.item.raise()
        window.item.requestActivate()
    }

    // the computer's answers for tomorrow
    function hourly(la, lo, more) {
        return "https://api.open-meteo.com/v1/forecast?latitude=" + Number(la).toFixed(2) + "&longitude=" + Number(lo).toFixed(2)
            + "&hourly=temperature_2m,wind_speed_10m,wind_direction_10m,pressure_msl,precipitation&wind_speed_unit=kn&timeformat=unixtime" + more
    }
    function lookAhead() {
        if (!located) return
        var day = tomorrow
        failed = false
        Metar.getJson(hourly(lat, lon, "&past_days=1&forecast_days=3"), function(d) {
            if (day !== tomorrow) return
            var p = d && d.hourly ? Guess.fromModel(d.hourly) : []
            model = Guess.answers(Guess.facts(p, day), Guess.facts(p, Guess.dayFrom(day, -1)))
            failed = !model
        })
    }
    function save() {
        // past midnight with the window open: that day has already started
        if (tomorrow !== Guess.dayFrom(Guess.dayKey(new Date()), 1)) { open(); return }
        var g = { day: tomorrow, lat: Number(lat).toFixed(2), lon: Number(lon).toFixed(2), place: placeName, mine: draft, model: model }
        keep(guesses.filter(function(x) { return x.day !== tomorrow }).concat(g))
        changing = false
    }

    // show the computer's answers: from then on yours stay as they are
    function reveal() { keep(guesses.map(function(x) { return x.day === tomorrow ? Object.assign({}, x, { shown: true }) : x })) }

    // ---- marking ----
    property bool checking: false
    Timer { interval: 1800000; running: true; repeat: true; onTriggered: mf.check() }
    Timer { interval: 20000; running: true; onTriggered: mf.check() }        // soon after starting
    function check() {
        if (checking) return
        var now = Date.now() / 1000
        // an hour after the day ends; after two weeks, let it go
        var due = guesses.filter(function(g) { var end = Guess.span(g.day)[1]; return !g.real && now > end + 3600 && now < end + 14 * 86400 })
        if (!due.length) return
        var g = due[0], before = Guess.dayFrom(g.day, -1)
        checking = true
        var hours = (now - Guess.span(before)[0]) / 3600 + 1
        Metar.nearest(Number(g.lat), Number(g.lon), hours, function(station, reports) {
            var p = station ? Guess.fromReports(reports, Metar.weather) : []
            var was = Guess.answers(Guess.facts(p, g.day), Guess.facts(p, before))
            if (was) { mark(g, was, station.name); return }
            // no airfield, or it missed too much of the day
            Metar.getJson(hourly(g.lat, g.lon, "&forecast_days=1&past_days=" + Math.ceil(hours / 24 + 1)), function(d) {
                var p = d && d.hourly ? Guess.fromModel(d.hourly) : []
                var was = Guess.answers(Guess.facts(p, g.day), Guess.facts(p, before))
                if (was) mark(g, was, "")
                else checking = false
            })
        })
    }
    function mark(g, was, source) {
        var m = Object.assign({}, g, { real: was, source: source, me: Guess.score(g.mine, was) })
        if (g.model) m.them = Guess.score(g.model, was)
        keep(guesses.map(function(x) { return x.day === g.day ? m : x }))
        checking = false
        marked(i18n("My forecast for %1: %2 out of 5", dayName(g.day), m.me) + (g.model ? i18n(" (the computer got %1)", m.them) : "") + ". "
               + questions.map(function(q) {
                     var ok = Guess.right(q.key, g.mine, was)
                     return q.name + ": " + answerText(q.key, { [q.key]: g.mine[q.key] }) + (ok ? i18n(", right") : i18n(", but it was %1", answerText(q.key, was).toLowerCase()))
                 }).join("; ") + ".")
        Qt.callLater(check)                                    // any more waiting?
    }

    // ================= the window =================
    Loader {
        id: window
        active: false
        sourceComponent: Window {
            id: win
            readonly property int fs: plasmoid.configuration.diaryFontSize > 0 ? plasmoid.configuration.diaryFontSize
                                           : Math.round(Kirigami.Theme.defaultFont.pointSize * (Screen.pixelDensity > 0 && Screen.pixelDensity < 2.9 ? 1.7 : 1.1))
            readonly property bool choosing: !mf.saved || mf.changing
            width: Math.min(Screen.width * 0.9, 640 + Math.max(0, fs - 11) * 46)
            height: Math.min(Screen.height * 0.92, page.implicitHeight + 48)
            flags: Qt.Window
            title: i18n("My forecast")
            color: sheet.Kirigami.Theme.backgroundColor
            onClosing: Qt.callLater(function() { window.active = false })
            palette {
                window: sheet.Kirigami.Theme.backgroundColor
                windowText: sheet.Kirigami.Theme.textColor
                base: Qt.tint(sheet.Kirigami.Theme.backgroundColor, Qt.alpha(sheet.Kirigami.Theme.textColor, 0.06))
                text: sheet.Kirigami.Theme.textColor
                button: Qt.tint(sheet.Kirigami.Theme.backgroundColor, Qt.alpha(sheet.Kirigami.Theme.textColor, 0.14))
                buttonText: sheet.Kirigami.Theme.textColor
                highlight: sheet.Kirigami.Theme.highlightColor
                highlightedText: sheet.Kirigami.Theme.highlightedTextColor
            }
            Rectangle {
                id: sheet
                anchors.fill: parent
                Kirigami.Theme.inherit: false
                Kirigami.Theme.colorSet: Kirigami.Theme.Window
                color: Kirigami.Theme.backgroundColor
            }
            component Say: Label {
                color: sheet.Kirigami.Theme.textColor
                font.pointSize: win.fs
                wrapMode: Text.WordWrap
            }

            ScrollView {
                anchors.fill: parent
                anchors.margins: 20
                contentWidth: availableWidth
                ColumnLayout {
                    id: page
                    width: parent.width
                    spacing: 8

                    Say { Layout.fillWidth: true; font.pointSize: win.fs + 3; font.bold: true; text: i18n("Tomorrow, %1", mf.dayName(mf.tomorrow)) }
                    Say {
                        Layout.fillWidth: true
                        opacity: 0.7
                        text: win.choosing ? i18n("What will it do in %1 between 6 in the morning and 10 at night? The computer has answered too, and you can compare once you've saved.", mf.placeName)
                                           : i18n("Saved. It will be marked tomorrow night, and the result goes in your diary.")
                    }

                    // the questions, while choosing
                    Repeater {
                        model: win.choosing ? mf.questions : []
                        ColumnLayout {
                            id: q
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.topMargin: 6
                            spacing: 2
                            RowLayout {
                                Layout.fillWidth: true
                                Say { Layout.fillWidth: true; font.bold: true; text: q.modelData.ask }
                                Repeater {
                                    model: q.modelData.options
                                    AbstractButton {
                                        id: chip
                                        required property int index
                                        required property string modelData
                                        readonly property bool on: mf.draft[q.modelData.key] === index
                                        text: modelData
                                        padding: win.fs * 0.6
                                        leftPadding: win.fs; rightPadding: win.fs
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checked: on
                                        onClicked: mf.draft = Object.assign({}, mf.draft, { [q.modelData.key]: index })
                                        contentItem: Label {
                                            text: chip.text
                                            font.pointSize: win.fs
                                            horizontalAlignment: Text.AlignHCenter
                                            color: chip.on ? sheet.Kirigami.Theme.highlightedTextColor : sheet.Kirigami.Theme.textColor
                                        }
                                        background: Rectangle {
                                            radius: 5
                                            color: chip.on ? sheet.Kirigami.Theme.highlightColor : Qt.alpha(sheet.Kirigami.Theme.textColor, chip.hovered ? 0.2 : 0.1)
                                            border.width: chip.visualFocus ? 2 : 0
                                            border.color: sheet.Kirigami.Theme.textColor
                                        }
                                    }
                                }
                            }
                            Say { Layout.fillWidth: true; opacity: 0.65; font.pointSize: Math.max(7, win.fs - 1); text: q.modelData.hint }
                        }
                    }
                    RowLayout {
                        visible: win.choosing
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        Say {
                            Layout.fillWidth: true; opacity: 0.7
                            text: mf.failed ? i18n("Couldn't get the computer's forecast. You can still save yours.") : ""
                        }
                        Button {
                            text: i18n("Save my forecast")
                            icon.name: "dialog-ok"
                            font.pointSize: win.fs
                            highlighted: true
                            enabled: mf.questions.every(function(q) { return mf.draft[q.key] !== undefined }) && (mf.model !== null || mf.failed)
                            onClicked: mf.save()
                        }
                    }

                    // answers side by side: tomorrow's once saved, and the last one marked
                    component Answers: GridLayout {
                        id: table
                        property var g
                        readonly property bool both_: !!g && (!!g.real || !!g.shown)
                        Layout.fillWidth: true
                        columns: 4
                        columnSpacing: 16; rowSpacing: 3
                        Repeater {
                            model: !table.g ? [] : [["", 1], [i18n("You"), 1], [both_ ? i18n("Computer") : "", 1], [table.g.real ? i18n("It was") : "", 1]].map(c => ({ t: c[0], b: true })).concat(
                                ...mf.questions.map(function(q) {
                                    var r = table.g.real, m = r || table.g.shown ? table.g.model : null
                                    function cell(a) { return { t: a ? mf.answerText(q.key, { [q.key]: a[q.key] }) : "-", ok: r && a ? (Guess.right(q.key, a, r) ? 1 : -1) : 0 } }
                                    return [{ t: q.name, dim: true }, cell(table.g.mine), table.both_ ? cell(m) : { t: "" }, { t: r ? mf.answerText(q.key, r) : "" }]
                                }))
                            Say {
                                required property var modelData
                                Layout.fillWidth: modelData.dim === true
                                font.bold: modelData.b === true
                                opacity: modelData.dim ? 0.7 : 1
                                text: (modelData.ok === 1 ? "✓ " : modelData.ok === -1 ? "✗ " : "") + modelData.t
                                color: modelData.ok === 1 ? sheet.Kirigami.Theme.positiveTextColor : modelData.ok === -1 ? sheet.Kirigami.Theme.negativeTextColor : sheet.Kirigami.Theme.textColor
                            }
                        }
                    }
                    Answers { visible: !win.choosing; g: win.choosing ? null : mf.saved }
                    RowLayout {
                        visible: !win.choosing && !!mf.saved && !mf.saved.shown
                        Layout.fillWidth: true
                        Item { Layout.fillWidth: true }
                        Button {
                            text: i18n("Change it")
                            icon.name: "edit-undo"
                            font.pointSize: win.fs
                            onClicked: { mf.draft = mf.saved.mine; mf.lookAhead(); mf.changing = true }
                        }
                        Button {
                            text: i18n("Show the computer's (no more changes)")
                            icon.name: "view-visible"
                            font.pointSize: win.fs
                            onClicked: mf.reveal()
                        }
                    }

                    // how it's going
                    Kirigami.Separator { Layout.fillWidth: true; Layout.topMargin: 6 }
                    readonly property var latest: mf.done.length ? mf.done[mf.done.length - 1] : null
                    Say {
                        visible: !page.latest
                        Layout.fillWidth: true; opacity: 0.7
                        text: i18n("Your score will build up here. Being wrong is the useful part: look at the pressure map afterwards and see what it did instead.")
                    }
                    Say {
                        visible: !!page.latest
                        Layout.fillWidth: true
                        font.bold: true
                        text: page.latest ? i18n("%1: you got %2 out of 5", mf.dayName(page.latest.day), page.latest.me) + (page.latest.them !== undefined ? i18n(", the computer %1", page.latest.them) : "") : ""
                    }
                    Answers { visible: !!page.latest; g: page.latest }
                    Say {
                        visible: !!page.latest
                        Layout.fillWidth: true; opacity: 0.65; font.pointSize: Math.max(7, win.fs - 1)
                        text: !page.latest ? "" : page.latest.source ? i18n("Marked with what %1 airfield measured.", page.latest.source) : i18n("Marked with Open-Meteo's record of the day, as no airfield nearby reported enough of it.")
                    }
                    Say {
                        // over the last 30
                        readonly property var l: mf.done.slice(-30)
                        readonly property var both: l.filter(function(g) { return g.them !== undefined })
                        function part(list, k) { return Math.round(list.reduce(function(n, g) { return n + g[k] }, 0) * 20 / list.length) }
                        visible: l.length > 1
                        Layout.fillWidth: true
                        text: l.length > 1 ? i18n("Your last %1: %2% right", l.length, part(l, "me")) + (both.length ? i18n(". The computer: %1%", part(both, "them")) : "") + "." : ""
                    }
                }
            }
        }
    }
}
