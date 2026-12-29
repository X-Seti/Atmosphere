/*
 * Copyright 2015  Martin Kotelnik <clearmartin@seznam.cz>
 *
 * This program is free software; you can redistribute it and/or
 * modify it under the terms of the GNU General Public License as
 * published by the Free Software Foundation; either version 2 of
 * the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http: //www.gnu.org/licenses/>.
 */
import QtQuick 2.15
import QtCore
import QtQuick.Layouts
import QtQuick.Window 2.15
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import QtQuick.Controls
import org.kde.plasma.components 3.0 as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami
import "providers"
import "../code/data-loader.js" as DataLoader
import "../code/config-utils.js" as ConfigUtils
import "../code/icons.js" as IconTools
import "../code/unit-utils.js" as UnitUtils
import "../code/weatherMapping.js" as WeatherMap
import "../code/holidays.js" as Holidays
import "../code/timezoneData.js" as TZ
import "../code/diary.js" as Diary
import "../code/dailyState.js" as State
import "../code/warnings.js" as Warnings
import "gui" as DiaryUI
//import "gui" as AtmosphereWidget

PlasmoidItem {
    id: main

    /* Includes */
    WeatherCache {
        id: weatherCache
        cacheId: cacheData.plasmoidCacheId
    }
    Plasma5Support.DataSource {
        id: dataSource
        engine: "time"
        connectedSources: ["Local"]
        interval: 0
    }
    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: disconnectSource(sourceName)
        function exec(cmd) {
            connectSource(cmd)
        }
    }
    FontLoader {
        source: "../fonts/weathericons-regular-webfont-2.0.11.ttf"
    }
    OpenMeteo {
        id: omProvider
    }
    MetNo {
        id: metnoProvider
    }
    OpenWeatherMap {
        id: owmProvider
    }
    property bool loadingDataComplete: false

    /* GUI layout stuff */
    property Component fr: FullRepresentation { }
    property Component cr: CompactRepresentation { }
    property Component frInTray: FullRepresentationInTray { }
    property Component crInTray: CompactRepresentationInTray { }

    compactRepresentation: inTray ? crInTray : cr
    fullRepresentation: inTray ? frInTray : fr

    preferredRepresentation: inTray ? undefined : onDesktop ? (desktopMode === 1 ? fullRepresentation : compactRepresentation) : compactRepresentation

    property bool vertical: (plasmoid.formFactor === PlasmaCore.Types.Vertical)
    property bool onDesktop: (plasmoid.location === PlasmaCore.Types.Desktop || plasmoid.location === PlasmaCore.Types.Floating)

    toolTipTextFormat: Text.RichText
    // Plasma puts its own drop-down around every panel and tray widget and shows this in it (the texts are
    // kept for screen readers). A ToolTipArea of our own inside the widget loses to that one.
    toolTipItem: DiaryUI.TipView {
        id: tipItem
        title: main.currentPlace.alias
        subtitle: main.lastReloadedText
        rows: main.tipRows
        future: main.tipFuture
        style: IconTools.iconStyle(plasmoid.configuration.iconStyle)
        size: plasmoid.configuration.tipFontSize
        effect: main.tipEffect
        effectIntensity: main.calculateRainIntensity()
        effectWind: Math.max(-1, Math.min(1, -Math.sin((main.currentWeatherModel ? Number(main.currentWeatherModel.windDirection) || 0 : 0) * Math.PI / 180)
                                             * (main.sky.windSpeed || 0) / 10))
        effectStrength: (plasmoid.configuration.tipEffectStrength || 70) / 100
    }

    // ---- middle click on the panel (or tray) icon ----
    property double detailsClosedAt: 0
    function middleClicked(icon) {
        var what = plasmoid.configuration.middleClick
        if (what === "effects") {
            plasmoid.configuration.tipEffects = plasmoid.configuration.tipEffects === "off" ? "on" : "off"
        } else if (what !== "details") {
            loadingData.failedAttemptCount = 0
            loadDataFromInternet()
        } else {
            // the same click has just closed it (the window lost the focus): leave it closed
            if (detailsDialog.visible || Date.now() - detailsClosedAt < 300) { detailsDialog.visible = false; return }
            refreshTooltipSubText()
            // put Plasma's hover drop-down away first, it would be in the same place
            for (var q = icon; q; q = q.parent)
                if (typeof q.hideImmediately === "function") q.hideImmediately()
            detailsDialog.visualParent = icon
            detailsDialog.visible = true
            detailsDialog.requestActivate()
        }
    }
    PlasmaCore.Dialog {
        id: detailsDialog
        visible: false
        location: Plasmoid.location
        type: PlasmaCore.Dialog.PopupMenu
        flags: Qt.WindowStaysOnTopHint
        hideOnWindowDeactivate: true
        onVisibleChanged: if (!visible) main.detailsClosedAt = Date.now()
        mainItem: DiaryUI.TipView {
            title: tipItem.title; subtitle: tipItem.subtitle; rows: tipItem.rows; future: tipItem.future
            style: tipItem.style; size: tipItem.size
            effect: tipItem.effect; effectIntensity: tipItem.effectIntensity; effectWind: tipItem.effectWind; effectStrength: tipItem.effectStrength
            focus: true
            Keys.onEscapePressed: detailsDialog.visible = false
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: detailsDialog.visible = false }
        }
    }

    // User Preferences
    property int mgAxisFontSize: plasmoid.configuration.mgAxisFontSize
    property int mgPressureFontSize: plasmoid.configuration.mgPressureFontSize
    property int mgHoursFontSize: plasmoid.configuration.mgHoursFontSize
    property int mgTrailingZeroesFontSize: plasmoid.configuration.mgTrailingZeroesFontSize

    property int hourSpanOm: plasmoid.configuration.hourSpanOm
    property int widgetWidth: plasmoid.configuration.widgetWidth
    property int widgetHeight: plasmoid.configuration.widgetHeight
    property int layoutType: plasmoid.configuration.layoutType
    property int widgetOrder: plasmoid.configuration.widgetOrder
    property int desktopMode: plasmoid.configuration.desktopMode
    property int iconSizeMode: plasmoid.configuration.iconSizeMode
    property int textSizeMode: plasmoid.configuration.textSizeMode
    property bool debugLogging: plasmoid.configuration.debugLogging
    property int inTrayActiveTimeoutSec: plasmoid.configuration.inTrayActiveTimeoutSec
    property bool diaryLoggingEnabled: plasmoid.configuration.diaryLoggingEnabled !== undefined ? plasmoid.configuration.diaryLoggingEnabled : true
    property bool diaryAutoPopupEnabled: plasmoid.configuration.diaryAutoPopupEnabled !== undefined ? plasmoid.configuration.diaryAutoPopupEnabled : false
    property int diaryAutoPopupHour: plasmoid.configuration.diaryAutoPopupHour !== undefined ? plasmoid.configuration.diaryAutoPopupHour : 20
    property int diaryAutoPopupMinute: plasmoid.configuration.diaryAutoPopupMinute !== undefined ? plasmoid.configuration.diaryAutoPopupMinute : 0
    property string lastAutoPopupDate: plasmoid.configuration.lastAutoPopupDate || ""
    property string precipitationLastState: plasmoid.configuration.precipitationLastState || "unknown"
    // Auto-append rain/snow start/stop events to the diary (toggle in right-click menu or Diary settings)
    property bool diaryAutoWeatherEvents: plasmoid.configuration.diaryAutoWeatherEvents !== false
    // Forget the last rain/snow state whenever auto-logging is switched on or off, so the
    // first check after switching back on only records a fresh baseline (no stale event)
    function resetPrecipitationTracking() {
        precipitationLastState = "unknown"
        plasmoid.configuration.precipitationLastState = "unknown"
    }
    onDiaryAutoWeatherEventsChanged: resetPrecipitationTracking()
    onDiaryLoggingEnabledChanged: resetPrecipitationTracking()
    property string diaryLogPath: {
        var logPath = plasmoid.configuration.logPath !== undefined && plasmoid.configuration.logPath !== ""
                      ? plasmoid.configuration.logPath
                      : "";
        if (!logPath || logPath === "") {
            try {
                if (executable) {
                    return "";
                } else {
                    return "/tmp";
                }
            } catch (e) {
                return "/tmp";
            }
        }
        return logPath;
    }
    property string widgetFontName: (plasmoid.configuration.widgetFontName === "") ? Kirigami.Theme.defaultFont : plasmoid.configuration.widgetFontName
    property int widgetFontSize: plasmoid.configuration.widgetFontSize
    property int temperatureType: plasmoid.configuration.temperatureType
    property int timezoneType: plasmoid.configuration.timezoneType
    property int pressureType: plasmoid.configuration.pressureType
    property int windSpeedType: plasmoid.configuration.windSpeedType
    property int precType: plasmoid.configuration.precType
    property bool twelveHourClockEnabled: Qt.locale().timeFormat(Locale.ShortFormat).toString().indexOf('AP') > -1
    property bool env_QML_XHR_ALLOW_FILE_READ: plasmoid.configuration.qml_XHR_ALLOW_FILE_READ
    property bool inTray: (plasmoid.containment.containmentType === 129) && ((plasmoid.formFactor === 2) || (plasmoid.formFactor === 3))
    readonly property string placesStr: plasmoid.configuration.places

    // Cache, Last Load Time, Widget Status
    property string fullRepresentationAlias
    property string iconNameStr
    property string temperatureStr
    property bool meteogramModelChanged: false
    property int nextDaysCount

    property var loadingData: ({
                                   loadingDatainProgress: false,
                                   loadingDataTimeoutMs: 15000,
                                   loadingXhrs: [],
                                   loadingError: false,
                                   lastloadingStartTime: 0,
                                   lastloadingSuccessTime: 0,
                                   failedAttemptCount: 0
                               })
    property string lastReloadedText: "⬇ " + i18n("%1 ago", "?? min")

    property var cacheData: ({
                                 plasmoidCacheId: plasmoid.id,
                                 cacheKey: "",
                                 cacheMap: ({})
                             })

    property var currentPlace: ({
                                    alias: "",
                                    identifier: "",
                                    provider: "",
                                    providerId:"",
                                    timezoneID: 0,
                                    timezoneShortName: "",
                                    timezoneOffset: 0,
                                    creditLink: "",
                                    creditLabel: "",
                                    cacheID: "",
                                    nextReload: 0
                                })

    property int placesCount

    property var timerData: ({
                                 reloadIntervalMin: 0,
                                 reloadIntervalMs: 0,
                                 nextReload: 0
                             })

    property bool useOnlineWeatherData: true

    property var currentWeatherModel
    ListModel {
        id: nextDaysModel
    }
    ListModel {
        id: meteogramModel
    }

    onLoadingDataCompleteChanged: {
        dbgprint2("loadingDataComplete:" + loadingDataComplete)
    }

    onEnv_QML_XHR_ALLOW_FILE_READChanged: {
        plasmoid.configuration.qml_XHR_ALLOW_FILE_READ = env_QML_XHR_ALLOW_FILE_READ
        dbgprint("QML_XHR_ALLOW_FILE_READ Enabled: " + env_QML_XHR_ALLOW_FILE_READ)
    }

    onPlacesStrChanged: {
        let places = ConfigUtils.getPlacesArray()
        let placesCount = places.length - 1
        let i = Math.min(plasmoid.configuration.placeIndex, placesCount)
        if (currentPlace != places[i].placeAlias) {
            setNextPlace(true)
        }
    }

    function dbgprint(msg) {
        if (!debugLogging) {
            return
        }
        print("[kate weatherWidget] " + msg)
    }

    function dbgprint2(msg) {
        if (!debugLogging) {
            return
        }
        console.log("\n\n")
        console.log("*".repeat(msg.length + 4))
        console.log("* " + msg +" *")
        console.log("*".repeat(msg.length + 4))
    }

    function getLocalTimeZone() {
        return dataSource.data["Local"]["Timezone Abbreviation"]
    }

    function dateNow() {
        return new Date().getTime()
    }

    function setCurrentProviderAccordingId(providerId) {
        currentPlace.providerId = providerId
        if (providerId === "owm") return owmProvider
        if (providerId === "metno") return metnoProvider
        if (providerId === "om") return omProvider
    }

    function emptyWeatherModel() {
        return {
            temperature: -9999,
            iconName: 0,
            windDirection: 0,
            windSpeedMps: 0,
            pressureHpa: 0,
            humidity: 0,
            cloudiness: 0,
            sunRise: new Date("2000-01-01T00:00:00"),
            sunSet: new Date("2000-01-01T00:00:00"),
            sunRiseTime: "0:00",
            sunSetTime: "0:00",
            isDay: false,
            nearFutureWeather: {
                iconName: null,
                temperature: null
            }
        }
    }

    function setNextPlace(initial, direction) {
        if (direction === undefined) {
            direction = "+"
        }
        currentWeatherModel = emptyWeatherModel()
        nextDaysModel.clear()
        meteogramModel.clear()
        weatherUpdated()

        var places = ConfigUtils.getPlacesArray()
        placesCount = places.length
        var placeIndex = plasmoid.configuration.placeIndex

        if (!initial) {
            (direction === "+") ? placeIndex++ : placeIndex--
        }
        if (placeIndex > places.length - 1) placeIndex = 0
        if (placeIndex < 0) placeIndex = places.length - 1

        plasmoid.configuration.placeIndex = placeIndex
        var placeObject = places[placeIndex]

        currentPlace.identifier = placeObject.placeIdentifier
        currentPlace.alias = placeObject.placeAlias
        currentPlace.timezoneID = placeObject.timezoneID
        currentPlace.providerId = placeObject.providerId
        currentPlace.provider = setCurrentProviderAccordingId(placeObject.providerId)

        currentPlace.timezoneID = placeObject.timezoneID === undefined ? -1 : parseInt(placeObject.timezoneID)

        let tzData = TZ.TZData[currentPlace.timezoneID]
        currentPlace.timezoneShortName = "LOCAL"
        if (tzData) {
            if (currentPlace.providerId === "metno" || currentPlace.providerId === "om") {
                if (TZ.isDST(tzData.DSTData)) {
                    currentPlace.timezoneShortName = tzData.DSTName
                    currentPlace.timezoneOffset = parseInt(tzData.DSTOffset)
                } else {
                    currentPlace.timezoneShortName = tzData.TZName
                    currentPlace.timezoneOffset = parseInt(tzData.Offset)
                }
            }
        }

        fullRepresentationAlias = currentPlace.alias
        cacheData.cacheKey = DataLoader.generateCacheKey(currentPlace.identifier)
        currentPlace.cacheID = DataLoader.generateCacheKey(currentPlace.identifier)

        var ok = loadFromCache()
        if (!ok) {
            loadDataFromInternet()
        }
    }

    function loadDataFromInternet() {
        if (loadingData.loadingDatainProgress) return
        loadingDataComplete = false
        loadingData.loadingDatainProgress = true
        loadingData.lastloadingStartTime = dateNow()
        loadingData.nextReload = -1
        currentPlace.provider = setCurrentProviderAccordingId(currentPlace.providerId)
        currentPlace.creditLink = currentPlace.provider.getCreditLink(currentPlace.identifier)
        currentPlace.creditLabel = currentPlace.provider.getCreditLabel(currentPlace.identifier)
        loadingData.loadingXhrs = currentPlace.provider.loadDataFromInternet(
                    dataLoadedFromInternet,
                    reloadDataFailureCallback,
                    { placeIdentifier: currentPlace.identifier, timezoneID: currentPlace.timezoneID })
    }

    function dataLoadedFromInternet() {
        loadingData.lastloadingSuccessTime = dateNow()
        loadingData.loadingDatainProgress = false
        loadingData.nextReload = dateNow() + timerData.reloadIntervalMs
        loadingData.failedAttemptCount = 0
        currentPlace.nextReload = dateNow() + timerData.reloadIntervalMs

        nextDaysCount = nextDaysModel.count

        updateLastReloadedText()
        updateCompactItem()
        refreshTooltipSubText()
        meteogramModelChanged = !meteogramModelChanged
        weatherUpdated()

        if (!currentWeatherModel || currentWeatherModel.temperature === -9999) {
            saveToCache()
            return
        }

        saveToCache()
    }

    function reloadDataFailureCallback() {
        cacheData.loadingDatainProgress = false
        loadingData.nextReload = dateNow()
        loadFromCache()
    }

    function updateLastReloadedText() {
        if (loadingData.lastloadingSuccessTime > 0) {
            lastReloadedText = '⬇ ' + DataLoader.getLastReloadedTimeText(dateNow() - loadingData.lastloadingSuccessTime)
        }
        plasmoid.status = DataLoader.getPlasmoidStatus(loadingData.lastloadingSuccessTime, inTrayActiveTimeoutSec)
    }

    // the panel icon as a picture, when the icon style is used there too ("" = the font)
    readonly property string panelPicture: plasmoid.configuration.iconStyleInPanel !== true || panelIcon.name === undefined ? ""
                                           : IconTools.getStyledIcon(plasmoid.configuration.iconStyle, panelIcon.name, panelIcon.provider, panelIcon.part)
    property var panelIcon: ({})
    function updateCompactItem(){
        let icon = currentWeatherModel.iconName
        iconNameStr = (icon > 0) ? IconTools.getIconCode(icon, currentPlace.providerId, currentWeatherModel.isDay) : '\uf07b'
        panelIcon = icon > 0 ? { name: icon, provider: currentPlace.providerId, part: currentWeatherModel.isDay } : ({})
        // only a plausible reading is shown (upstream 4.7 fix: catches -9999 and other bad values, not just 9999)
        temperatureStr = -200 < currentWeatherModel.temperature && currentWeatherModel.temperature < 200 ? UnitUtils.getTemperatureNumberExt(currentWeatherModel.temperature, temperatureType) : '--'
    }

    // "Feels like" (apparent temperature, Steadman / Australian BoM formula) from temperature,
    // humidity and wind - works the same for every provider. Returns degrees C or null.
    property bool feelsLikeOn: plasmoid.configuration.feelsLikeTooltipEnabled !== false
    onFeelsLikeOnChanged: refreshTooltipSubText()
    function feelsLikeC() {
        if (!currentWeatherModel) return null
        var t = Number(currentWeatherModel.temperature)
        var rh = Number(currentWeatherModel.humidity)
        var ws = Number(currentWeatherModel.windSpeedMps)
        if (!isFinite(t) || t <= -9000 || !isFinite(rh) || rh <= 0 || rh > 100) return null
        if (!isFinite(ws) || ws < 0) ws = 0
        var e = rh / 100 * 6.105 * Math.exp(17.27 * t / (237.7 + t))     // vapour pressure, hPa
        return t + 0.33 * e - 0.70 * ws - 4.0
    }

    // "07:56:00 GMT+0000 (Greenwich Mean Time)" (what the providers store) -> "07:56", or "7:56 AM"
    // with a 12-hour clock (upstream 4.7 formats these too)
    function shortTime(s) {
        var m = String(s).match(/(\d{1,2}):(\d{2})/)
        if (!m) return String(s)
        var h = Number(m[1]), mm = m[2]
        if (twelveHourClockEnabled) return ((h + 11) % 12 + 1) + ":" + mm + " " + (h < 12 ? "AM" : "PM")
        return (h < 10 ? "0" : "") + h + ":" + mm
    }
    function minutesOf(s) { var m = String(s).match(/(\d{1,2}):(\d{2})/); return m ? Number(m[1]) * 60 + Number(m[2]) : NaN }
    // the moon: its phase name, how much is lit, and the matching Weather Icons glyph (28 phases)
    function moonInfo(date) {
        var p = WeatherMap.moonPhase(date)
        var names = [i18n("New moon"), i18n("Waxing crescent"), i18n("First quarter"), i18n("Waxing gibbous"),
                     i18n("Full moon"), i18n("Waning gibbous"), i18n("Last quarter"), i18n("Waning crescent")]
        return { name: names[Math.round(p * 8) % 8], lit: Math.round((1 - Math.cos(2 * Math.PI * p)) / 2 * 100),
                 glyph: String.fromCharCode(0xf095 + Math.round(p * 28) % 28) }
    }
    // how the air feels from the gap between temperature and dew point (and the humidity)
    function airState(t, dew, rh) {
        var gap = t - dew
        if (gap <= 1) return i18n("Saturated - mist or fog likely")
        if (gap <= 2.5) return i18n("Damp - dew and condensation likely")
        if (rh >= 75) return i18n("Humid")
        if (rh < 35) return i18n("Dry")
        return i18n("Comfortable")
    }

    // ---- the room: a Tuya / Smart Life WiFi thermometer, read over the home network every 5 minutes ----
    // (code/room-sensor.py; set it up once with code/setup-room-sensor.sh - without that, nothing runs)
    property var roomReading: null                 // { t, name, temperature (C), humidity }
    property double clockTick: 0
    readonly property bool roomOk: roomReading !== null && roomReading.temperature !== undefined
                                   && clockTick / 1000 - roomReading.t < 1200
    readonly property string roomText: !roomOk ? "" : roomTemperatureText(roomReading.temperature)
                                       + (roomReading.humidity !== undefined ? "  " + Math.round(roomReading.humidity) + "%" : "")
    function roomTemperatureText(c) {
        return (temperatureType === 1 ? c * 9 / 5 + 32 : temperatureType === 2 ? c + 273.15 : c).toFixed(1) + (temperatureType === 2 ? " K" : "°")
    }
    Plasma5Support.DataSource {
        id: roomIO
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            main.clockTick = Date.now()
            try { main.roomReading = JSON.parse((data["stdout"] || "").trim()) } catch (e) {}
        }
    }
    Timer {
        interval: 300000
        running: plasmoid.configuration.roomSensorOn !== false
        repeat: true
        triggeredOnStart: true
        onTriggered: roomIO.connectSource("p=\"$HOME/.local/bin/room-sensor\"; [ -s \"$HOME/.config/atmosphere/room-sensor.json\" ] && [ -x \"$p\" ] && \"$p\" log 2>/dev/null # atmosphere-room")
        onRunningChanged: if (!running) main.roomReading = null
    }

    // ---- the hover details (gui/TipView.qml) ----
    property var tipRows: []
    property var tipFuture: null
    // what plays behind them
    readonly property string tipEffect: {
        weatherTick
        if (plasmoid.configuration.tipEffects === "off" || !sky) return ""
        if (sky.thunder) return "storm"
        if (sky.hail) return "hail"
        if (sky.sleet) return "sleet"
        if (isSnowing) return "snow"
        if (isRaining) return "rain"
        if (sky.fog) return "fog"
        if (sky.cloudiness >= 35) return "clouds"
        return isDaytime ? "" : "stars"
    }
    function refreshTipRows() {
        var m = currentWeatherModel
        if (!m || !m.nearFutureWeather || m.nearFutureWeather.iconName === null) { tipRows = []; tipFuture = null; return }
        var off = (plasmoid.configuration.tipHidden || "").split(","), out = [], block = ""
        function add(group, id, row) {
            if (off.indexOf(id) >= 0) return
            row.id = id
            row.space = out.length > 0 && group !== block
            block = group
            out.push(row)
        }
        var wd = Math.round(m.windDirection), t = Number(m.temperature), rh = Number(m.humidity)
        add("a", "wind", { glyph: IconTools.getWindDirectionIconCode(wd), always: true, text: wd + "°  @ " + UnitUtils.getWindSpeedText(m.windSpeedMps, windSpeedType) })
        add("a", "pressure", { pic: "detail-pressure", glyph: "\uf079", text: UnitUtils.getPressureText(m.pressureHpa, pressureType) })
        var feels = feelsLikeOn ? feelsLikeC() : null
        if (feels !== null) add("a", "feels", { glyph: "\uf053", always: true, text: i18n("Feels like %1", UnitUtils.getTemperatureNumberExt(feels, temperatureType)) })
        if (m.humidity !== undefined && m.cloudiness !== undefined)
            add("b", "humidity", { pic: "detail-humidity", glyph: "\uf07a", text: m.humidity + "%", more: { pic: "cloudy", glyph: "\uf013", text: m.cloudiness + "%" } })
        var dew = UnitUtils.dewPointC(t, rh)
        if (-200 < t && t < 200 && isFinite(dew)) {
            add("b", "dew", { pic: "detail-dew", glyph: "\uf078", text: i18n("Dew point %1", UnitUtils.getTemperatureNumberExt(dew, temperatureType)) })
            add("b", "air", { glyph: "\uf050", pic: "wind", text: i18n("Air: %1", airState(t, dew, rh)) })
        }
        if (roomOk) add("b", "room", { pic: "detail-home", glyph: "\uf055", text: i18n("Indoors %1", roomText) })
        var tz = timezoneType === 0 ? getLocalTimeZone() : timezoneType === 1 ? "GMT" : currentPlace.timezoneShortName
        add("c", "sunrise", { pic: "detail-sunrise", glyph: "\uf051", text: shortTime(m.sunRiseTime) + " " + tz })
        add("c", "sunset", { pic: "detail-sunset", glyph: "\uf052", text: shortTime(m.sunSetTime) + " " + tz })
        var day = minutesOf(m.sunSetTime) - minutesOf(m.sunRiseTime)
        if (isFinite(day) && day > 0)
            add("c", "daylight", { pic: "detail-daylight", glyph: "\uf00d", text: i18n("Daylight %1h %2m", Math.floor(day / 60), ("0" + (day % 60)).slice(-2)) })
        var now = new Date(), moon = moonInfo(now), phase = Math.round(WeatherMap.moonPhase(now) * 8) % 8
        // south of the equator the moon is lit from the other side
        add("c", "moon", { pic: "moon-" + (placeLatitude() < 0 ? (8 - phase) % 8 : phase), glyph: moon.glyph, text: i18n("%1, %2% lit", moon.name, moon.lit) })
        for (var q = 0; q < warnings.length && q < 2; q++) add("d", "events", { text: "⚠ " + warnings[q].title })
        var shower = WeatherMap.meteorRate(now)
        if (shower && shower.shower && shower.rate >= 20)
            add("d", "events", { text: i18n("%1 meteor shower: about %2 an hour on a dark night", shower.shower, shower.rate) })
        var aurora = WeatherMap.auroraStrength(kpIndex, placeLatitude(), placeLongitude())
        if (aurora >= 0.15)
            add("d", "events", { text: aurora >= 0.5 ? i18n("Aurora likely tonight (Kp %1)", kpIndex) : i18n("Aurora possible tonight (Kp %1)", kpIndex) })
        tipRows = out
        var nf = m.nearFutureWeather, part = m.isDay ? 1 : 0
        tipFuture = off.indexOf("future") >= 0 ? null
                  : { text: UnitUtils.getTemperatureNumber(nf.temperature, temperatureType) + "°", glyph: IconTools.getIconCode(nf.iconName, currentPlace.providerId, part),
                      icon: IconTools.getStyledIcon(plasmoid.configuration.iconStyle, nf.iconName, currentPlace.providerId, part) }
    }

    function refreshTooltipSubText() {
        refreshTipRows()
        if (currentWeatherModel === undefined || currentWeatherModel.nearFutureWeather.iconName === null || currentWeatherModel.count === 0) {
            return
        }

        var nearFutureWeather = currentWeatherModel.nearFutureWeather
        var futureWeatherIcon = IconTools.getIconCode(nearFutureWeather.iconName, currentPlace.providerId, (currentWeatherModel.isDay ? 1 : 0))
        var wind1 = Math.round(currentWeatherModel.windDirection)
        var windDirectionIcon = IconTools.getWindDirectionIconCode(wind1)
        var subText = ""
        subText += "<br /><br /><font size=\"4\" style=\"font-family: weathericons;\">" + windDirectionIcon + "</font><font size=\"4\"> " + wind1 + "\u00B0 &nbsp; @ " + UnitUtils.getWindSpeedText(currentWeatherModel.windSpeedMps, windSpeedType) + "</font>"
        subText += "<br /><font size=\"4\">" + UnitUtils.getPressureText(currentWeatherModel.pressureHpa, pressureType) + "</font>"
        if (feelsLikeOn) {
            var feels = feelsLikeC()
            if (feels !== null)
                subText += "<br /><font size=\"4\">" + i18n("Feels like %1", UnitUtils.getTemperatureNumberExt(feels, temperatureType)) + "</font>"
        }
        subText += "<br /><table>"
        if ((currentWeatherModel.humidity !== undefined) && (currentWeatherModel.cloudiness !== undefined)) {
            subText += "<tr>"
            subText += "<td><font size=\"4\"><font style=\"font-family: weathericons\">\uf07a</font>&nbsp;" + currentWeatherModel.humidity + "%</font></td>"
            subText += "<td><font size=\"4\"><font style=\"font-family: weathericons\">\uf013</font>&nbsp;" + currentWeatherModel.cloudiness + "%</font></td>"
            subText += "</tr>"
            // dew point, and what the air is like (damp air: dew, condensation, mist)
            var tNow = Number(currentWeatherModel.temperature), rhNow = Number(currentWeatherModel.humidity)
            var dewNow = UnitUtils.dewPointC(tNow, rhNow)
            if (-200 < tNow && tNow < 200 && isFinite(dewNow)) {
                subText += "<tr><td colspan=\"2\"><font size=\"4\"><font style=\"font-family: weathericons\">\uf078</font>&nbsp;"
                         + i18n("Dew point %1", UnitUtils.getTemperatureNumberExt(dewNow, temperatureType)) + "</font></td></tr>"
                subText += "<tr><td colspan=\"2\"><font size=\"4\">" + i18n("Air: %1", airState(tNow, dewNow, rhNow)) + "</font></td></tr>"
            }
            if (roomOk)
                subText += "<tr><td colspan=\"2\"><font size=\"4\">" + i18n("Room %1", roomText.replace("  ", "&nbsp; ")) + "</font></td></tr>"
            subText += "<tr><td>&nbsp;</td><td></td></tr>"
        }
        subText += "<tr>"
        let tzName = "GMT"
        if (timezoneType === 0) tzName = getLocalTimeZone()
        if (timezoneType === 1) tzName = "GMT"
        if (timezoneType === 2) tzName = currentPlace.timezoneShortName
        subText += "<td><font size=\"4\"><font style=\"font-family: weathericons\">\uf051</font>&nbsp;" + shortTime(currentWeatherModel.sunRiseTime) + " " + tzName + "&nbsp;&nbsp;&nbsp;</font></td>"
        subText += "</tr>"
        subText += "<tr>"
        subText += "<td><font size=\"4\"><font style=\"font-family: weathericons\">\uf052</font>&nbsp;" + shortTime(currentWeatherModel.sunSetTime) + " " + tzName + "</font></td>"
        subText += "</tr>"
        // day length
        var dayMin = minutesOf(currentWeatherModel.sunSetTime) - minutesOf(currentWeatherModel.sunRiseTime)
        if (isFinite(dayMin) && dayMin > 0)
            subText += "<tr><td><font size=\"4\">" + i18n("Daylight %1h %2m", Math.floor(dayMin / 60), ("0" + (dayMin % 60)).slice(-2)) + "</font></td></tr>"
        // the moon
        var moon = moonInfo(new Date())
        subText += "<tr><td colspan=\"2\"><font size=\"4\"><font style=\"font-family: weathericons\">" + moon.glyph + "</font>&nbsp;"
                 + i18n("%1, %2% lit", moon.name, moon.lit) + "</font></td></tr>"
        // sky events worth a look, only when there's one
        var showerNow = WeatherMap.meteorRate(new Date())
        if (showerNow && showerNow.shower && showerNow.rate >= 20)
            subText += "<tr><td colspan=\"2\"><font size=\"4\">" + i18n("%1 meteor shower: about %2 an hour on a dark night", showerNow.shower, showerNow.rate) + "</font></td></tr>"
        var auroraNow = WeatherMap.auroraStrength(main.kpIndex, placeLatitude(), placeLongitude())
        if (auroraNow >= 0.15)
            subText += "<tr><td colspan=\"2\"><font size=\"4\">" + (auroraNow >= 0.5 ? i18n("Aurora likely tonight (Kp %1)", main.kpIndex) : i18n("Aurora possible tonight (Kp %1)", main.kpIndex)) + "</font></td></tr>"
        subText += "</table>"

        subText += "<br /><br />"
        subText += "<font size=\"3\">" + i18n("near future") + ":" + "</font>"
        subText += "<b>"
        subText += "<font size=\"6\">&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;" + UnitUtils.getTemperatureNumber(nearFutureWeather.temperature, temperatureType) + "°"
        subText += "&nbsp;&nbsp;<font style=\"font-family: weathericons\">" + futureWeatherIcon + "</font></font>"
        subText += "</b>"
        toolTipMainText = currentPlace.alias
        toolTipSubText = lastReloadedText + subText
    }

    Component.onCompleted: {
        // the app icon (contents/icons/): a KDE Store install doesn't put it in the icon theme, so the
        // widget copies it to ~/.local/share/icons once (unless a distro package installed it)
        var iconSrc = Qt.resolvedUrl("../icons/org.mooheda.atmosphere.svg").toString().replace(/^file:\/\//, "")
        executable.exec("d=\"${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps\"; "
            + "[ -f /usr/share/icons/hicolor/scalable/apps/org.mooheda.atmosphere.svg ] || cmp -s " + shQuote(iconSrc)
            + " \"$d/org.mooheda.atmosphere.svg\" || { mkdir -p \"$d\" && cp " + shQuote(iconSrc) + " \"$d/\"; } # atmosphere-icon")
        if (plasmoid.configuration.firstRun) {
            let URL = Qt.resolvedUrl("../code/db/GI.csv")
            var xhr = new XMLHttpRequest()
            xhr.timeout = loadingData.loadingDataTimeoutMs
            xhr.open('GET', URL)
            xhr.setRequestHeader("User-Agent", "Mozilla/5.0 (X11; Linux x86_64) Gecko/20100101 ")
            xhr.send()
            xhr.onload = (event) => {
                env_QML_XHR_ALLOW_FILE_READ = true
            }

            if (plasmoid.configuration.widgetFontSize === undefined) {
                plasmoid.configuration.widgetFontSize = 30
                widgetFontSize = 20
            }

            switch (Qt.locale().measurementSystem) {
            case (Locale.MetricSystem):
                plasmoid.configuration.temperatureType = 0
                plasmoid.configuration.pressureType = 0
                plasmoid.configuration.windSpeedType = 2
                break;
            case (Locale.ImperialUSSystem):
                plasmoid.configuration.temperatureType = 1
                plasmoid.configuration.pressureType = 1
                plasmoid.configuration.windSpeedType = 1
                break;
            case (Locale.ImperialUKSystem):
                plasmoid.configuration.temperatureType = 0
                plasmoid.configuration.pressureType = 0
                plasmoid.configuration.windSpeedType = 1
                break;
            }
            plasmoid.configuration.firstRun = false
        }

        timerData.reloadIntervalMin = plasmoid.configuration.reloadIntervalMin
        timerData.reloadIntervalMs = timerData.reloadIntervalMin * 60000

        var cacheContent = weatherCache.readCache()
        if (cacheContent) {
            try {
                cacheData.cacheMap = JSON.parse(cacheContent)
            } catch (error) {
                // Ignore parsing errors
            }
        }
        cacheData.cacheMap = cacheData.cacheMap || {}

        setNextPlace(true)
    }

    onTimezoneTypeChanged: {
        if (currentPlace.identifier !== "") {
            cacheData.cacheKey = DataLoader.generateCacheKey(currentPlace.identifier)
            currentPlace.cacheID = DataLoader.generateCacheKey(currentPlace.identifier)
            cacheData.alreadyLoadedFromCache = false
            loadDataFromInternet()
            meteogramModelChanged = !meteogramModelChanged
        }
    }

    function loadFromCache() {
        if (cacheData.alreadyLoadedFromCache) return true
        if (!cacheData.cacheMap || !cacheData.cacheMap[cacheData.cacheKey]) return false

        currentPlace = JSON.parse(cacheData.cacheMap[cacheData.cacheKey][1])
        currentPlace.provider = setCurrentProviderAccordingId(currentPlace.providerId)

        currentWeatherModel = cacheData.cacheMap[cacheData.cacheKey][2]
        let meteogramModelData = JSON.parse(cacheData.cacheMap[cacheData.cacheKey][3])
        let nextDaysModelData = JSON.parse(cacheData.cacheMap[cacheData.cacheKey][4])

        meteogramModel.clear()
        for (var i = 0; i < meteogramModelData.length; ++i) {
            meteogramModelData[i]['from'] = new Date(Date.parse(meteogramModelData[i]['from']))
            meteogramModelData[i]['to'] = new Date(Date.parse(meteogramModelData[i]['to']))
            meteogramModel.append(meteogramModelData[i])
        }

        nextDaysModel.clear()
        for (i = 0; i < nextDaysModelData.length; ++i) {
            nextDaysModel.append(nextDaysModelData[i])
        }
        nextDaysCount = nextDaysModel.count

        updateCompactItem()
        refreshTooltipSubText()
        meteogramModelChanged = !meteogramModelChanged
        weatherUpdated()

        return true
    }

    function saveToCache() {
        let cacheID = currentPlace.cacheID
        var meteogramModelData = []
        for (var i = 0; i < meteogramModel.count; ++i) {
            meteogramModelData.push(meteogramModel.get(i))
        }

        var nextDayModelData = []
        for (i = 0; i < nextDaysModel.count; ++i) {
            nextDayModelData.push(nextDaysModel.get(i))
        }
        currentPlace.provider = ""

        let contentToCache = {
            1: JSON.stringify(currentPlace),
            2: currentWeatherModel,
            3: JSON.stringify(meteogramModelData),
            4: JSON.stringify(nextDayModelData)
        }
        cacheData.cacheMap[cacheID] = contentToCache
    }

    // Import DiaryDialog
    DiaryUI.DiaryDialog {
        id: diaryDialog
        onMyForecast: main.openMyForecast()
    }

    // Guess tomorrow's weather, marked the day after (diary window, Now view and right-click menu)
    DiaryUI.MyForecast {
        id: myForecast
        located: main.placeLocated
        lat: located ? main.placeLatitude() : 0
        lon: located ? main.placeLongitude() : 0
        placeName: main.currentPlace ? String(main.currentPlace.alias || "").split(",")[0] : ""
        onMarked: function(text) {
            if (main.diaryLoggingEnabled)
                Diary.appendWeather(main.currentDiaryWeather(), text, executable, plasmoid.configuration.logPath, plasmoid.configuration.diaryLayoutType)
        }
    }
    function openMyForecast() { myForecast.open() }

    // ---- Living desktop atmosphere ----
    property bool weatherEffectsOn: plasmoid.configuration.weatherEffectsEnabled === true
    property bool particleEffectsOn: plasmoid.configuration.particleEffectsEnabled !== false
    property bool desktopAtmosphereOn: plasmoid.configuration.desktopAtmosphereEnabled !== false

    // none | rain | snow | clear | night  (from Desktop Effects config)
    property string testEffectMode: plasmoid.configuration.testEffectMode || "none"
    // effects clear in seconds (not minutes) for a couple of minutes after a test preview
    property double testLeftAt: 0
    onTestEffectModeChanged: {
        if (testEffectMode === "none") testLeftAt = Date.now()
        snowCaps.reset()                    // test snow, ice and puddles go straight away
    }

    // currentWeatherModel / currentPlace are plain JS objects that the providers change in
    // place, which QML can't see. weatherTick is bumped whenever new weather is in (and every
    // 30 s for day/night), so the effect bindings below re-check.
    property int weatherTick: 0
    function weatherUpdated() { weatherTick++ }

    // { kind: "rain" | "snow" | "none", intensity: 0..1, clear: bool } for the current weather
    function currentEffectInfo() {
        if (!currentWeatherModel || !currentPlace) return WeatherMap.effectInfo("", "")
        return WeatherMap.effectInfo(currentWeatherModel.iconName, currentPlace.providerId)
    }
    property var effectNow: { weatherTick; return currentEffectInfo() }

    function testIs(list) { return list.indexOf(testEffectMode) >= 0 || (holidayTest && list.indexOf("christmas") >= 0) }
    // Seasonal Holidays, style "My own pictures": what is in ~/.local/share/atmosphere/holidays
    readonly property bool ownHolidayStyle: plasmoid.configuration.holidayStyle === "own"
    property var holidayPictures: ({})
    property int holidayReads: 0
    Plasma5Support.DataSource {
        id: holidayIO
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            var p = Holidays.readPictures(data["stdout"])
            if (JSON.stringify(p) !== JSON.stringify(main.holidayPictures)) { main.holidayPictures = p; main.weatherUpdated() }
        }
    }
    Timer {
        interval: 30000; repeat: true; triggeredOnStart: true
        running: main.ownHolidayStyle && weatherEffectsOn && cfgOn("holidayEnabled")
        onTriggered: {
            main.holidayReads = main.holidayReads % 8 + 1        // the same command twice would give the old answer
            holidayIO.connectSource("sh '" + Qt.resolvedUrl("../code/holiday-folder.sh").toString().replace(/^file:\/\//, "") + "' list # atmosphere-holidays " + main.holidayReads)
        }
    }
    readonly property bool holidayTest: testEffectMode.indexOf("holiday:") === 0          // previews show at night, like Christmas
    property bool isRaining: testIs(["rain", "thunder", "warning", "idle", "hail", "sleet", "freezing"]) || (testEffectMode === "none" && effectNow.kind === "rain")
    property bool isSnowing: testIs(["snow", "icicles", "windy"]) || (testEffectMode === "none" && effectNow.kind === "snow")
    property bool isClearSky: testIs(["clear", "sunrise", "sunset", "moon", "summernight", "spring"])
                              || (testEffectMode === "none" && effectNow.clear)
    // test previews show in daylight (setting, on by default) - except the night ones
    readonly property bool testInDaylight: testEffectMode !== "none" && !testIs(["night", "moon", "summernight", "meteors", "planets", "aurora", "bats", "fireworks", "halloween", "christmas", "lunareclipse"])
                                           && (plasmoid.configuration.testDaylight !== false
                                               || testIs(["clear", "sunrise", "sunset", "spring", "autumn", "fog", "frost", "overcast", "depth"]))
    property bool isDaytime: { weatherTick
                               return testIs(["night", "moon", "summernight", "meteors", "planets", "aurora", "bats", "fireworks", "halloween", "christmas", "lunareclipse"]) ? false
                                    : testInDaylight ? true
                                    : checkIsDaytime() }

    // Used by the diary's rain/snow logging (called directly, always fresh)
    function checkIsRaining() { return currentEffectInfo().kind === "rain" }
    function checkIsSnowing() { return currentEffectInfo().kind === "snow" }
    function checkIsClearSky() { return currentEffectInfo().clear }

    function checkIsDaytime() {
        // Providers store isDay as part-of-day like the icons: 0 = day, 1 = night
        if (currentWeatherModel) {
            if (currentWeatherModel.isDay === 0) return true
            if (currentWeatherModel.isDay === 1) return false
        }
        var h = new Date().getHours()
        return h >= 6 && h < 20
    }

    function calculateRainIntensity() {
        if (testEffectMode === "rain" || testEffectMode === "snow")
            return 0.75
        var info = effectNow
        return info.kind === "none" ? 0.4 : info.intensity
    }

    // ---- Share the weather with the Atmosphere wallpaper plugin ----
    // The wallpaper draws the same effects under the desktop icons (rain on glass bends the
    // picture). It reads $XDG_RUNTIME_DIR/atmosphere-weather.json and writes a heartbeat to
    // atmosphere-wallpaper.json; while that is fresh, our own overlay window stays hidden.
    property bool wallpaperPluginActive: false
    property string lastWeatherJson: ""
    property double lastWeatherWrite: 0
    // height of the panel this widget sits in, when that panel is at the top of the screen
    readonly property real topPanelHeight: Plasmoid.location === PlasmaCore.Types.TopEdge && main.Window.window
                                           ? Math.round(main.Window.window.height) : 0
    // how wide that panel is and where it starts (top or bottom), for the Christmas lights. On Wayland a window
    // isn't always told where it is: then the panel is taken to be in the middle, as panels are unless moved.
    readonly property real panelWidth: (Plasmoid.location === PlasmaCore.Types.TopEdge || Plasmoid.location === PlasmaCore.Types.BottomEdge) && main.Window.window
                                       ? Math.round(main.Window.window.width) : 0
    readonly property real panelX: {
        if (panelWidth <= 0) return 0
        var x = main.Window.window.x - Screen.virtualX, middle = Math.round((Screen.width - panelWidth) / 2)
        return x > 0 && x + panelWidth <= Screen.width ? x : Math.max(0, middle)
    }
    // Plasma never frees the memory for a command it hasn't seen before, so the weather must not be
    // part of the command (it cost gigabytes over days). It goes through a small settings file,
    // base64 so that no quoting is needed, and the two commands below never change.
    readonly property string runtimeDir: StandardPaths.writableLocation(StandardPaths.RuntimeLocation).toString().replace(/^file:\/\//, "")
    readonly property string shareWriteCmd: "cd '" + runtimeDir + "' && sed -n 's/^weather=\"\\{0,1\\}\\([A-Za-z0-9+/=]*\\)\"\\{0,1\\}$/\\1/p' atmosphere-share.ini"
        + " | base64 -d > atmosphere-weather.json.tmp && [ -s atmosphere-weather.json.tmp ]"
        + " && mv -f atmosphere-weather.json.tmp atmosphere-weather.json # atmosphere-share-write"
    readonly property string shareReadCmd: "cat '" + runtimeDir + "/atmosphere-wallpaper.json' 2>/dev/null # atmosphere-share"
    Settings {
        id: shareFile
        location: "file://" + main.runtimeDir + "/atmosphere-share.ini"
    }
    function weatherStateJson() {
        return JSON.stringify({
            enabled: weatherEffectsOn && desktopAtmosphereOn,
            particles: particleEffectsOn,
            glass: plasmoid.configuration.glassModeEnabled === true,
            raining: isRaining, snowing: isSnowing, clear: isClearSky, day: isDaytime,
            nightDepth: Math.round(nightDepth * 100) / 100,
            frost: Number(plasmoid.configuration.glassFrost !== undefined ? plasmoid.configuration.glassFrost : 85),
            dropBrightness: Number(plasmoid.configuration.dropBrightness) || 0,
            dropContrast: Number(plasmoid.configuration.dropContrast) || 0,
            intensity: Math.round(calculateRainIntensity() * 100) / 100,
            windAngle: (weatherTick >= 0 && currentWeatherModel) ? (Number(currentWeatherModel.windDirection) || 0) : 0,
            windSpeed: sky.windSpeed,
            cloudiness: sky.cloudiness,
            sky: sky
        })
    }
    Plasma5Support.DataSource {
        id: weatherShare
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            if (sourceName !== main.shareReadCmd) return
            var hb = 0
            try { hb = Number(JSON.parse((data["stdout"] || "").trim()).t) || 0 } catch (e) {}
            main.wallpaperPluginActive = hb > 0 && (Date.now() / 1000 - hb) < 15
        }
    }
    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var json = main.weatherStateJson()
            var now = Date.now()
            if (json !== main.lastWeatherJson || now - main.lastWeatherWrite > 30000) {
                shareFile.setValue("weather", Qt.btoa(json.replace(/^\{/, "{\"t\":" + Math.floor(now / 1000) + ",")))
                shareFile.sync()
                weatherShare.connectSource(main.shareWriteCmd)
                main.lastWeatherJson = json
                main.lastWeatherWrite = now
            }
            weatherShare.connectSource(main.shareReadCmd)
        }
    }

    // ---- optional notification popups (rain/snow coming, severe weather, freezing, fog) ----
    property var notifyState: ({ rain: false, severe: false, freezing: false, fog: false })
    property var notifyLast: ({})
    Plasma5Support.DataSource {
        id: notifyIO
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) { disconnectSource(sourceName) }
    }
    function shQuote(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'" }
    function notify(kind, title, body, urgency) {
        var now = Date.now()
        if (notifyLast[kind] && now - notifyLast[kind] < 3 * 3600 * 1000) return   // quiet period
        notifyLast[kind] = now
        var place = currentPlace && currentPlace.alias ? currentPlace.alias : ""
        notifyIO.connectSource("notify-send -a 'Weather Atmosphere' -i weather-showers -u " + urgency + " "
                               + shQuote(title + (place ? " - " + place : "")) + " " + shQuote(body)
                               + " # atmosphere-notify " + now)
    }
    function checkNotifications() {
        if (plasmoid.configuration.notifyEnabled !== true || !currentWeatherModel) return
        var c = plasmoid.configuration, k = sky, st = notifyState
        var rainSoon = k.rainSoon === true
        var severe = k.severe === true || k.thunder === true
        var freezing = k.temperature <= 0
        var fog = k.fog === true
        if (rainSoon && !st.rain && c.notifyRainSoon !== false)
            notify("rain", k.soonKind === "snow" ? "Snow is on the way" : "Rain is on the way",
                   "Expected within the next few hours", "normal")
        if (severe && !st.severe && c.notifySevere !== false)
            notify("severe", k.thunder ? "Thunderstorm" : "Severe weather",
                   k.windSpeed >= 17.2 ? "Gale-force wind, " + Math.round(k.windSpeed) + " m/s" : "Take care outside", "critical")
        if (freezing && !st.freezing && c.notifyFreezing !== false)
            notify("freezing", "Below freezing", "Now " + k.temperature + "°C - watch for ice", "normal")
        if (fog && !st.fog && c.notifyFog !== false)
            notify("fog", "Fog", "Visibility may be poor", "low")
        notifyState = { rain: rainSoon, severe: severe, freezing: freezing, fog: fog }
    }
    onSkyChanged: if (testEffectMode === "none") checkNotifications()

    // ---- official warnings for this place (code/warnings.js): UK, USA, Canada ----
    property var warnings: []                // worst first
    property var warningsTold: ({})
    readonly property bool warningsOn: plasmoid.configuration.officialWarnings !== false && placeLocated
    readonly property string warningsPlace: warningsOn ? placeLatitude().toFixed(2) + "," + placeLongitude().toFixed(2) : ""
    onWarningsPlaceChanged: { warnings = []; Qt.callLater(refreshWarnings) }
    Timer { interval: 240000; running: main.warningsOn; repeat: true; onTriggered: main.refreshWarnings() }
    function refreshWarnings() {
        if (!warningsOn) { if (warnings.length) warnings = []; return }
        var place = warningsPlace
        Warnings.get(placeLatitude(), placeLongitude(), function(list) {
            if (place !== warningsPlace) return
            // couldn't be read: keep what's known, but nothing that has run out
            var next = (list || warnings).filter(function(w) { return w.until > Date.now() })
            if (JSON.stringify(next) !== JSON.stringify(warnings)) warnings = next
            next.forEach(function(w) {
                if (warningsTold[w.id]) return
                warningsTold[w.id] = true
                if (plasmoid.configuration.notifyEnabled === true && plasmoid.configuration.notifySevere !== false)
                    notify("official-" + w.id, w.title, w.by ? "Issued by " + w.by : "", w.level > 1 ? "critical" : "normal")
            })
        })
    }

    // ---- aurora: the planetary K-index from NOAA's Space Weather Prediction Center (every 30 min) ----
    property real kpIndex: 0
    function fetchKp() {
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== 4 || x.status !== 200) return
            try {
                var j = JSON.parse(x.responseText), last = j[j.length - 1]
                var v = Array.isArray(last) ? parseFloat(last[1])
                      : parseFloat(last.Kp !== undefined ? last.Kp : (last.kp_index !== undefined ? last.kp_index : last.kp))
                if (isFinite(v)) main.kpIndex = v
            } catch (e) {}
        }
        x.open("GET", "https://services.swpc.noaa.gov/products/noaa-planetary-k-index.json")
        x.send()
    }
    Timer {
        interval: 30 * 60 * 1000
        running: weatherEffectsOn && cfgOn("auroraEnabled")
        repeat: true
        triggeredOnStart: true
        onTriggered: main.fetchKp()
    }
    // when real rain last stopped (rainbows, steam off puddles)
    property double rainEndedAt: 0
    // (the change handler for isRaining is further down, with the rain sound)

    // Music (Global Player): rain on glass reacts to the bass while it plays
    property real musicLevel: 0
    Plasma5Support.DataSource {
        id: musicIO
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            var lv = null
            try { lv = JSON.parse((data["stdout"] || "").trim()) } catch (e) {}
            if (!lv || !lv.t || Date.now() / 1000 - lv.t > 2) { main.musicLevel = 0; return }
            var b = lv.bands || [], bass = 0
            for (var i = 0; i < Math.min(3, b.length); i++) bass = Math.max(bass, Number(b[i]) || 0)
            main.musicLevel = Math.min(1, b.length ? bass : Math.max(Number(lv.left) || 0, Number(lv.right) || 0))
        }
    }
    Timer {
        interval: 150
        running: desktopAtmosphere.masterEnabled && main.isRaining && cfgOn("musicReactEnabled")
                 && plasmoid.configuration.glassModeEnabled === true
        repeat: true
        onTriggered: musicIO.connectSource("cat \"${XDG_RUNTIME_DIR:-/tmp}/gpd-levels.json\" 2>/dev/null # atmosphere-music")
        onRunningChanged: if (!running) main.musicLevel = 0
    }

    // The window above the others: open only while something in it shows, and only with the
    // helper there to keep it out of the taskbar
    DiaryUI.HelperWatch {
        id: helperWatch
        needed: overlayWindow.wantsHelper || nightDimWindow.wantsHelper
    }
    DiaryUI.OverlayWindow {
        id: overlayWindow
        contentShowing: snowCaps.showing || idleWet.showing
        helperAlive: helperWatch.alive

        // Snow that settles on windows, panels and the screen bottom (drawn above windows)
        DiaryUI.SnowCaps {
            id: snowCaps
            settleEnabled: weatherEffectsOn && particleEffectsOn && plasmoid.configuration.snowSettleEnabled !== false
            snowing: main.isSnowing
            raining: main.isRaining
            intensity: (main.isSnowing || main.isRaining) ? calculateRainIntensity() : 0.5
            temperature: main.sky.temperature
            windAngle: (main.weatherTick >= 0 && currentWeatherModel) ? (Number(currentWeatherModel.windDirection) || 0) : 270
            windSpeed: main.sky.windSpeed
            iceSpeed: main.sky.iceSpeed
            dripsOn: weatherEffectsOn && particleEffectsOn && cfgOn("windowDripsEnabled")
            iciclesOn: weatherEffectsOn && cfgOn("iciclesEnabled")
            puddlesOn: weatherEffectsOn && particleEffectsOn && cfgOn("puddlesEnabled")
            snowFloorOn: plasmoid.configuration.snowSettleFloor !== false
            windOn: cfgOn("windBlowEnabled")
            shadowsWanted: weatherEffectsOn && desktopAtmosphereOn && main.wallpaperPluginActive
                           && cfgOn("windowShadowsEnabled") && main.isClearSky && main.isDaytime
        }

        // Idle: leave the computer alone while it rains or snows and the weather covers everything,
        // until the mouse moves
        DiaryUI.IdleWet {
            id: idleWet
            wanted: weatherEffectsOn && desktopAtmosphereOn && cfgOn("idleWetEnabled")
                    && plasmoid.configuration.effectsStyle !== "doodle" && (main.isRaining || main.isSnowing)
            minutes: Number(plasmoid.configuration.idleWetMinutes) || 3
            testFast: testEffectMode !== "none"
            seeThrough: cfgOn("idleSeeThrough")
            excludeApps: plasmoid.configuration.excludeApps || ""
            hideOnExcludedFocus: plasmoid.configuration.hideEffectsOnExcluded !== false
            hideOnFullscreen: plasmoid.configuration.hideEffectsOnFullscreen !== false
            raining: main.isRaining
            snowing: main.isSnowing
            particles: particleEffectsOn
            rainIntensity: calculateRainIntensity()
            windAngle: (main.weatherTick >= 0 && currentWeatherModel) ? (Number(currentWeatherModel.windDirection) || 0) : 0
            windSpeed: main.sky.windSpeed
            cloudiness: main.sky.cloudiness
            isDaytime: main.isDaytime
            frost: (plasmoid.configuration.glassFrost !== undefined ? Number(plasmoid.configuration.glassFrost) : 85) / 100
            dropBrightness: (Number(plasmoid.configuration.dropBrightness) || 0) / 100
            dropContrast: (Number(plasmoid.configuration.dropContrast) || 0) / 100
            sky: main.sky
            musicLevel: main.musicLevel
        }
    }

    // night: dim the desktop icons a little (the wallpaper can't reach them; windows and panels
    // aren't touched)
    DiaryUI.NightDim {
        id: nightDimWindow
        helperAlive: helperWatch.alive
        wanted: main.skyOnDimLayer
        amount: main.iconDimAmount
        nightDepth: main.nightDepth
        skyInfo: main.sky
        isDaytime: main.isDaytime
        isClearSky: main.isClearSky
        wet: main.isRaining || main.isSnowing
        moonStarsOn: cfgOn("moonStarsEnabled")
    }
    readonly property real iconDimAmount: (plasmoid.configuration.nightIconDim !== undefined ? Number(plasmoid.configuration.nightIconDim) : 30) / 100
    // the icon-dimming layer is in use: it draws the moon and stars (above the dimming), the wallpaper doesn't
    readonly property bool skyOnDimLayer: weatherEffectsOn && desktopAtmosphereOn && main.wallpaperPluginActive && iconDimAmount > 0

    DiaryUI.DesktopAtmosphere {
        id: desktopAtmosphere
        masterEnabled: weatherEffectsOn && desktopAtmosphereOn && !main.wallpaperPluginActive
        particlesEnabled: particleEffectsOn
        isRaining: main.isRaining
        isSnowing: main.isSnowing
        isClearSky: main.isClearSky
        isDaytime: main.isDaytime
        nightDepth: main.nightDepth
        dropBrightness: (Number(plasmoid.configuration.dropBrightness) || 0) / 100
        dropContrast: (Number(plasmoid.configuration.dropContrast) || 0) / 100
        rainIntensity: calculateRainIntensity()
        windAngle: (main.weatherTick >= 0 && currentWeatherModel) ? (Number(currentWeatherModel.windDirection) || 0) : 0
        windSpeed: main.sky.windSpeed
        cloudiness: main.sky.cloudiness
        sky: main.sky
        musicLevel: main.musicLevel
        excludeApps: plasmoid.configuration.excludeApps || ""
        hideOnExcludedFocus: plasmoid.configuration.hideEffectsOnExcluded !== false
        hideOnFullscreen: plasmoid.configuration.hideEffectsOnFullscreen !== false
        glassMode: plasmoid.configuration.glassModeEnabled === true
    }


    // === Sound Effects Handler ===
    // Sounds are switched off until sound files ship in contents/sounds/ (TODO.md).
    // Set to true then, and enable the checkbox in ui/config/ConfigEffects.qml.
    readonly property bool soundsAvailable: false
    property bool soundEnabled: soundsAvailable && (plasmoid.configuration.weatherEffectsEnabled !== undefined ? plasmoid.configuration.weatherEffectsEnabled : true) &&
                                (plasmoid.configuration.soundEffectsEnabled !== undefined ? plasmoid.configuration.soundEffectsEnabled : false)

    property bool isPlayingSound: false

    // Rain sound: plays contents/sounds/rain.mp3 in a loop while it rains. Does nothing when
    // the file isn't there (no sounds ship yet), and always stops when rain ends, sounds are
    // switched off, or the widget is removed.
    readonly property string rainSoundPath: Qt.resolvedUrl("../sounds/rain.mp3").toString().replace(/^file:\/\//, "")
    function updateRainSound() {
        var want = soundEnabled && isRaining
        if (want && !isPlayingSound) {
            isPlayingSound = true
            executable.exec("f='" + rainSoundPath + "'; [ -f \"$f\" ] && while [ -f \"$f\" ]; do "
                            + "paplay \"$f\" 2>/dev/null || mpg123 -q \"$f\" 2>/dev/null || break; done # atmosphere-rain")
        } else if (!want && isPlayingSound) {
            stopRainSound()
        }
    }
    function stopRainSound() {
        isPlayingSound = false
        // [r] etc. so the patterns don't match this shell's own command line
        executable.exec("pkill -f 'atmosphere-[r]ain' ; pkill -f 'pa[p]lay.*rain.mp3' ; pkill -f 'mp[g]123.*rain.mp3' ; true")
    }
    onIsRainingChanged: {
        if (!isRaining && testEffectMode === "none") rainEndedAt = Date.now()   // rainbows, steam
        updateRainSound()
    }
    onSoundEnabledChanged: updateRainSound()
    Component.onDestruction: if (isPlayingSound) stopRainSound()

    // === Sun times, midnight dimming, dynamic wallpaper ===

    // Today's sunrise / sunset as minutes after local midnight, from the weather data.
    // Returns null when the provider hasn't sent them (or the placeholder 2000-01-01 is in).
    function sunTimes() {
        if (!currentWeatherModel) return null
        var r = new Date(currentWeatherModel.sunRise), st = new Date(currentWeatherModel.sunSet)
        if (isNaN(r.getTime()) || isNaN(st.getTime()) || r.getFullYear() < 2001 || st.getFullYear() < 2001)
            return null
        var rise = r.getHours() * 60 + r.getMinutes()
        var set = st.getHours() * 60 + st.getMinutes()
        if (set <= rise) return null          // polar day/night or bad data
        return { rise: rise, set: set }
    }

    // How deep into the night it is: 0 by day, rising from sunset to 1 around the middle of the
    // night (local midnight-ish), falling back to 0 at sunrise. Fixed 06:00 / 20:00 without sun times.
    function nightDepthAt(date) {
        var t = date.getHours() * 60 + date.getMinutes()
        var sun = sunTimes() || { rise: 360, set: 1200 }
        if (t >= sun.rise && t < sun.set) return 0
        var length = (sun.rise + 1440) - sun.set                 // minutes of night
        var into = (t >= sun.set) ? t - sun.set : t + 1440 - sun.set
        var d = Math.sin(Math.PI * Math.min(1, into / length))   // 0 .. 1 .. 0
        if (plasmoid.configuration.nightCurve === "midnight")
            return Math.min(1, d * 1.4)                          // a broad dark spell around midnight
        // real twilight, from how far the sun is below the horizon: darkening through civil
        // twilight (to -6 degrees), dark by -12, a touch deeper by -18 (astronomical night)
        var alt = WeatherMap.sunSky(date, placeLatitude(), placeLongitude()).alt
        if (alt >= 0.5) return 0
        var k = Math.min(1, (0.5 - alt) / 12.5)
        return k * k * (3 - 2 * k) * (0.9 + 0.1 * Math.min(1, Math.max(0, (-12 - alt) / 6)))
    }
    property real nightDepth: { weatherTick
                                return testIs(["night", "moon", "meteors", "planets", "aurora", "fireworks", "christmas", "lunareclipse"]) ? 1.0
                                     : testIs(["summernight", "bats", "halloween"]) ? 0.8
                                     : testInDaylight ? 0.0
                                     : nightDepthAt(new Date()) }

    // ---- everything else the sky / air / season / window effects need, in one object ----
    // (passed to the overlay and the window layer, and sent to the Atmosphere wallpaper)
    // OpenWeatherMap places are only a town number; its answers give the position, kept here
    property var owmPositions: { try { return JSON.parse(plasmoid.configuration.owmCoords || "{}") } catch (e) { return ({}) } }
    function rememberPosition(id, lat, lon) {
        lat = parseFloat(lat); lon = parseFloat(lon)
        if (!isFinite(lat) || !isFinite(lon)) return
        var old = owmPositions[id]
        if (old && old[0] === lat && old[1] === lon) return
        var all = JSON.parse(JSON.stringify(owmPositions))
        all[id] = [lat, lon]
        plasmoid.configuration.owmCoords = JSON.stringify(all)
        weatherUpdated()
    }
    function owmPosition() {
        var id = currentPlace && currentPlace.identifier ? String(currentPlace.identifier).match(/^(?:id=)?([0-9]+)$/) : null
        return id ? owmPositions[id[1]] : undefined
    }
    readonly property bool placeLocated: owmPosition() !== undefined
                                         || /lat(?:itude)?=-?[0-9.]+/.test(String(currentPlace ? currentPlace.identifier : ""))
    function placeLatitude() {
        var p = owmPosition()
        if (p) return p[0]
        var id = currentPlace && currentPlace.identifier ? String(currentPlace.identifier) : ""
        var m = id.match(/lat(?:itude)?=(-?[0-9.]+)/)
        return m ? Number(m[1]) : 52                      // OpenWeatherMap ids: assume the north
    }
    function placeLongitude() {
        var p = owmPosition()
        if (p) return p[1]
        var id = currentPlace && currentPlace.identifier ? String(currentPlace.identifier) : ""
        var m = id.match(/lon(?:gitude)?=(-?[0-9.]+)/)
        return m ? Number(m[1]) : 0
    }
    // which autumn leaves fall: UK & Europe, USA or Canada (from the place, or chosen)
    function leafRegion() {
        var c = plasmoid.configuration.leafSet || "auto"
        if (c !== "auto") return c
        var lat = placeLatitude(), lon = placeLongitude()
        if (lon < -50 && lon > -170 && lat > 15) {                     // North America
            if (lon < -141) return "us"                                  // Alaska
            if (lat >= 49) return "ca"
            if (lon > -95 && lon <= -84.3 && lat >= 48) return "ca"      // north shore of Lake Superior
            if (lon > -84.3 && lat >= 45 && !(lon > -71.1 && lat < 47.5)) return "ca"   // Ontario, Quebec (not Maine)
            if (lon > -82.4 && lon < -79 && lat >= 42.25) return "ca"   // southern Ontario
            if (lon > -79 && lon < -76.3 && lat >= 43.6) return "ca"     // Lake Ontario's north shore
            if (lon > -67 && lat >= 43.4) return "ca"                    // Maritimes
            return "us"
        }
        return "uk"
    }
    function cfgOn(key) { return plasmoid.configuration[key] !== false }
    function cfgNum(key, def) { var v = Number(plasmoid.configuration[key]); return isNaN(v) || plasmoid.configuration[key] === undefined ? def : v }
    property var sky: { weatherTick
        var now = new Date(), m = testEffectMode, cm = currentWeatherModel, e = effectNow
        var temp = cm ? Number(cm.temperature) : NaN
        if (!isFinite(temp) || temp <= -9000) temp = 10
        var wind = cm ? (Number(cm.windSpeedMps) || 0) : 0
        var cloud = cm ? (Number(cm.cloudiness) || 0) : 0
        var sun = sunTimes() || { rise: 360, set: 1200 }
        var t = now.getHours() * 60 + now.getMinutes()
        var dayP = (t >= sun.rise && t < sun.set) ? (t - sun.rise) / (sun.set - sun.rise) : -1
        var nightLen = sun.rise + 1440 - sun.set
        var into = t >= sun.set ? t - sun.set : t + 1440 - sun.set
        var near = { kind: "none" }
        if (cm && cm.nearFutureWeather && currentPlace)
            near = WeatherMap.effectInfo(cm.nearFutureWeather.iconName, currentPlace.providerId)
        var o = {
            temperature: Math.round(temp * 10) / 10,
            windSpeed: Math.round(wind * 10) / 10,
            cloudiness: Math.round(cloud),
            fog: e.fog === true, thunder: e.thunder === true,
            severe: e.severe === true || wind >= 17.2                        // or a gale, or an official warning in force
                    || main.warnings.some(function(w) { return w.from <= Date.now() && (w.level === 3 || (w.level === 2 && !w.flood)) }),
            rainSoon: near.kind !== "none" && e.kind === "none",
            soonKind: near.kind,
            dayProgress: dayP < 0 ? -1 : Math.round(dayP * 1000) / 1000,
            nightProgress: dayP < 0 ? Math.round(Math.min(1, into / nightLen) * 1000) / 1000 : -1,
            sunGlow: Math.round(Math.max(0, 1 - Math.min(Math.abs(t - sun.rise), Math.abs(t - sun.set)) / 40) * 100) / 100,
            moonPhase: Math.round(WeatherMap.moonPhase(now) * 1000) / 1000,
            season: WeatherMap.season(now, placeLatitude()),
            frostSpeed: 1, iceSpeed: 1
        }
        // the moon's real place in the sky: across the desktop from the east horizon to the west
        o.moon = WeatherMap.moonSky(now, placeLatitude(), placeLongitude())
        // ... and the sun, planets, meteors, eclipses; aurora; what's falling; dates; living things
        var lat = placeLatitude(), lon = placeLongitude()
        var ast = WeatherMap.skyNow(now, lat, lon)
        o.sun = ast.sun; o.planets = ast.planets; o.meteors = ast.meteors
        o.solarEclipse = ast.solarEclipse; o.lunarEclipse = ast.lunarEclipse
        o.kp = main.kpIndex
        o.topPanel = main.topPanelHeight       // the Christmas lights hang from under a top panel
        o.topPanelScreen = main.topPanelHeight > 0 ? Screen.name : ""
        o.panelWidth = main.panelWidth         // ...and can be as wide as the panel
        o.panelX = main.panelX
        o.panelScreen = main.panelWidth > 0 ? Screen.name : ""
        o.aurora = Math.round(WeatherMap.auroraStrength(main.kpIndex, lat, lon) * 100) / 100
        o.humidity = cm ? (Number(cm.humidity) || 0) : 0
        o.rainEndedMin = main.rainEndedAt > 0 ? Math.round((now - main.rainEndedAt) / 60000) : 9999
        o.hail = e.hail === true
        o.sleet = e.sleet === true
        o.freezing = e.freezing === true || (e.kind === "rain" && temp <= 0)
        o.events = WeatherMap.calendarEvents(now, leafRegion())
        // Seasonal Holidays: the ones you picked, and your own dates
        var picked = String(plasmoid.configuration.holidaysPicked === undefined ? "christmas,halloween" : plasmoid.configuration.holidaysPicked).split(",")
        var hopt = { eidShift: cfgNum("holidayEidShift", 0), own: plasmoid.configuration.holidayOwn || "[]" }
        o.events.christmas = o.events.christmas && picked.indexOf("christmas") >= 0
        o.events.santa = o.events.santa && picked.indexOf("christmas") >= 0
        o.events.halloween = o.events.halloween && picked.indexOf("halloween") >= 0
        o.events.decor = Holidays.decor(now, picked, hopt)
        var sa = ast.sun.alt, wetNow = e.kind !== "none", am = now.getHours() < 12
        o.life = {
            birds: !wetNow && sa > -4 && sa < 10 && wind < 14,
            murmuration: !wetNow && !am && (o.season === "winter" || now.getMonth() === 10) && sa > -3 && sa < 4 && cloud < 90,
            swifts: !wetNow && !am && o.season === "summer" && sa > -1 && sa < 14 && temp >= 15,
            bats: !wetNow && (o.season === "summer" || (o.season === "spring" && temp >= 10) || o.events.halloween)
                  && sa < -2 && sa > -14 && temp >= 8,
            butterflies: !wetNow && (o.season === "summer" || o.season === "spring") && sa > 15 && temp >= 17 && cloud < 60 && wind < 8
        }
        // a rainbow: low sun after (or in light) rain; steam off puddles; dew; heat shimmer
        o.rainbow = (!wetNow && o.rainEndedMin < 30 && sa > 1 && sa < 41 && cloud < 80) ? Math.round((1 - o.rainEndedMin / 30) * 100) / 100
                  : (e.kind === "rain" && e.intensity <= 0.4 && cloud < 60 && sa > 1 && sa < 41) ? 0.5 : 0
        o.steam = (!wetNow && o.rainEndedMin < 60 && sa > 5 && cloud < 60 && temp >= 8) ? Math.round((1 - o.rainEndedMin / 60) * 100) / 100 : 0
        o.dew = (!wetNow && am && sa > -3 && sa < 12 && cloud < 50 && temp > 1 && temp < 22 && o.humidity >= 85)
                ? Math.round((1 - Math.max(0, sa) / 12) * 100) / 100 : 0
        o.heat = (temp >= 28 && sa > 10 && cloud < 60) ? Math.round(Math.min(1, (temp - 27) / 6) * 100) / 100 : 0
        if (m !== "none") { o.fog = false; o.thunder = false; o.severe = false; o.rainSoon = false; o.sunGlow = 0
                            o.rainbow = 0; o.steam = 0; o.dew = 0; o.heat = 0; o.aurora = 0; o.hail = false; o.sleet = false
                            o.freezing = false; o.solarEclipse = null; o.lunarEclipse = null
                            o.life = { birds: false, murmuration: false, swifts: false, bats: false, butterflies: false }
                            o.events = { fireworks: 0, occasion: "", halloween: false, christmas: false, santa: false }
                            o.meteors = { rate: 6, shower: "" }
                            if (main.testInDaylight && o.sun.alt < 8) o.sun = { x: 0.45, alt: 32, az: 175 } }
        if (m === "fog") { o.fog = true; o.cloudiness = 90 }
        else if (m === "frost") { o.temperature = -6; o.frostSpeed = 20 }
        else if (m === "thunder") { o.thunder = true; o.cloudiness = 95 }
        else if (m === "sunrise") { o.dayProgress = 0.04; o.nightProgress = -1; o.sunGlow = 1; o.cloudiness = 10 }
        else if (m === "sunset") { o.dayProgress = 0.96; o.nightProgress = -1; o.sunGlow = 1; o.cloudiness = 10 }
        else if (m === "clear") { o.dayProgress = 0.5; o.nightProgress = -1; o.cloudiness = 0 }
        else if (m === "overcast") { o.cloudiness = 100 }
        else if (m === "night" || m === "moon") {
            o.dayProgress = -1; o.nightProgress = 0.5; o.cloudiness = 0
            if (m === "moon" && o.moon.alt < 15) { o.moon.alt = 35; o.moon.x = 0.4 }   // make sure it's up
        }
        else if (m === "autumn") { o.season = "autumn"; o.windSpeed = Math.max(o.windSpeed, 5) }
        else if (m === "spring") { o.season = "spring"; o.cloudiness = 20; o.dayProgress = 0.4; o.nightProgress = -1 }
        else if (m === "summernight") { o.season = "summer"; o.temperature = 18; o.dayProgress = -1; o.nightProgress = 0.3; o.cloudiness = 10 }
        else if (m === "warning") { o.severe = true }
        else if (m === "raincoming") { o.rainSoon = true }
        else if (m === "icicles") { o.temperature = -5; o.iceSpeed = 20 }
        else if (m === "windy") { o.windSpeed = 16 }
        else if (m === "rain" || m === "snow") { o.iceSpeed = 10 }      // puddles / drifts quicker
        else if (m === "clouds") { o.cloudiness = 55; o.windSpeed = Math.max(o.windSpeed, 7); o.sun = { x: 0.3, alt: 30, az: 150 } }
        else if (m === "meteors") { o.meteors = { rate: 900, shower: "Geminids" }; o.cloudiness = 0 }
        else if (m === "rainbow") { o.rainbow = 1; o.cloudiness = 30; o.sun = { x: -0.08, alt: 14, az: 75 } }
        else if (m === "planets") {
            o.cloudiness = 0
            o.planets = [{ name: "venus", x: 0.82, alt: 12, mag: -4.4 }, { name: "jupiter", x: 0.35, alt: 38, mag: -2.4 },
                         { name: "mars", x: 0.55, alt: 26, mag: -0.6 }, { name: "saturn", x: 0.68, alt: 18, mag: 0.6 }] }
        else if (m === "aurora") { o.aurora = 1; o.cloudiness = 0 }
        else if (m === "hail") { o.hail = true; o.thunder = true; o.cloudiness = 95 }
        else if (m === "sleet") { o.sleet = true; o.temperature = 1 }
        else if (m === "freezing") { o.freezing = true; o.temperature = -2 }
        else if (m === "heat") { o.heat = 1; o.temperature = 32; o.cloudiness = 5; o.sun = { x: 0.5, alt: 55, az: 180 } }
        else if (m === "dew") { o.dew = 1; o.cloudiness = 10; o.sun = { x: 0.05, alt: 3, az: 95 } }
        else if (m === "steam") { o.steam = 1; o.cloudiness = 30; o.sun = { x: 0.4, alt: 25, az: 160 } }
        else if (m === "birds") { o.life.birds = true; o.cloudiness = 20; o.sun = { x: 0.95, alt: 4, az: 260 } }
        else if (m === "murmuration") { o.life.murmuration = true; o.cloudiness = 30; o.sun = { x: 0.95, alt: 1, az: 255 } }
        else if (m === "bats") { o.life.bats = true; o.season = "summer"; o.temperature = 10 }   // too cool for fireflies
        else if (m === "depth") { o.season = "autumn"; o.windSpeed = Math.max(o.windSpeed, 7); o.cloudiness = 15 }   // leaves and wind-blown bits, depth at full
        else if (m === "butterflies") { o.life.butterflies = true; o.season = "summer"; o.temperature = 23; o.cloudiness = 10 }
        else if (m === "fireworks") { o.events.fireworks = 1; o.events.occasion = "Test"; o.cloudiness = 10 }
        else if (m === "halloween") { o.events.halloween = true; o.life.bats = true; o.season = "autumn" }
        else if (m === "christmas") { o.events.christmas = true; o.events.santa = true; o.cloudiness = 0
                                      if (o.moon.alt < 15) { o.moon.alt = 35; o.moon.x = 0.4 } }
        if (main.holidayTest || m === "christmas" || m === "halloween") {
            var hid = main.holidayTest ? m.slice(8) : m
            o.events.decor = Holidays.preview(hid, now, hopt)
            if (hid === "christmas") o.events.christmas = true
            if (hid === "halloween") { o.events.halloween = true; o.season = "autumn" }
            o.cloudiness = 0
        }
        if (main.ownHolidayStyle) Holidays.addPictures(o.events.decor, main.holidayPictures)
        if (o.events.decor && o.events.decor.fireworks > o.events.fireworks) { o.events.fireworks = o.events.decor.fireworks; o.events.occasion = o.events.decor.name }
        if (m === "solareclipse") { o.solarEclipse = { cover: 0.86, ratio: 1.03, angle: 60, sep: 0.15 }
                                         o.sun = { x: 0.5, alt: 35, az: 180 }; o.cloudiness = 5 }
        else if (m === "lunareclipse") { o.lunarEclipse = { type: "total", umbra: 1, dim: 0.2, side: 1 }; o.cloudiness = 0
                                         if (o.moon.alt < 15) { o.moon.alt = 35; o.moon.x = 0.4 } }
        // the opposite point to the sun (a rainbow's centre); sunrise / sunset glow from the sun's height
        o.rainbowX = WeatherMap.skyScreenX((o.sun.az + 180) % 360, lat)
        if (m === "none" || m === "rainbow") o.sunGlow = Math.round(Math.max(0, 1 - Math.abs(o.sun.alt - 1) / 8) * 100) / 100
        o.switches = {
            fogOn: cfgOn("fogEnabled"), frostOn: cfgOn("frostEnabled"), lightningOn: cfgOn("lightningEnabled"),
            sunOn: cfgOn("sunEffectsEnabled"), skyTintOn: cfgOn("skyTintEnabled"), seasonOn: cfgOn("seasonalEnabled"),
            moonOn: cfgOn("moonStarsEnabled") && !main.skyOnDimLayer,   // drawn by the icon-dimming layer then
            warningOn: cfgOn("warningGlowEnabled"), rainSoonOn: cfgOn("rainSoonEnabled"),
            cloudsOn: cfgOn("cloudsEnabled"),
            skyHorizon: cfgNum("skyHorizon", 70) / 100, skyTop: Math.min(cfgNum("skyTop", 8), cfgNum("skyHorizon", 70) - 15) / 100,
            sunScale: cfgNum("sunSize", 100) / 100, moonScale: cfgNum("moonSize", 100) / 100, starScale: cfgNum("starSize", 100) / 100,
            starEvery: cfgNum("starTwinkle", 500) / 1000, cloudSpeed: cfgNum("cloudSpeed", 100) / 100, slowEvery: cfgNum("slowEvery", 1000) / 1000,
            // the "depth" test shows it at full strength whatever the setting
            depthOn: plasmoid.configuration.depthEnabled === true || m === "depth", depthAmount: m === "depth" ? 1 : cfgNum("depthAmount", 70) / 100,
            // strengths and amounts (1 = normal)
            sunGlow: cfgNum("sunGlowStrength", 100) / 100, sunRays: cfgNum("sunRayStrength", 100) / 100,
            moonHalo: cfgNum("moonHaloStrength", 100) / 100, fogDensity: cfgNum("fogDensity", 100) / 100,
            lightningStrength: cfgNum("lightningStrength", 100) / 100, rainAmount: cfgNum("rainAmount", 100) / 100,
            snowAmount: cfgNum("snowAmount", 100) / 100, rainSpeed: cfgNum("rainSpeed", 100) / 100, snowSpeed: cfgNum("snowSpeed", 100) / 100, auroraAmount: cfgNum("auroraStrength", 100) / 100,
            meteorAmount: cfgNum("meteorAmount", 100) / 100, steamAmount: cfgNum("steamAmount", 100) / 100,
            // Effects quality scales every particle count: Low (Orange Pi, older PCs) .. Ultra
            style: plasmoid.configuration.effectsStyle === "doodle" ? "doodle" : "realistic",
            quality: [0.4, 0.7, 1.0, 1.5][Math.max(0, Math.min(3, Math.round(cfgNum("effectsQuality", 2))))],
            leavesAmount: cfgNum("leavesAmount", 100) / 100, petalsAmount: cfgNum("petalsAmount", 100) / 100,
            leafSize: cfgNum("leafSize", 100) / 100, hailAmount: cfgNum("hailAmount", 100) / 100,
            windBitsAmount: cfgNum("windBitsAmount", 100) / 100,
            // "Preview amount" (Test preview): more or fewer objects, only while an effect is forced
            previewDensity: m !== "none" ? Math.max(0.25, Math.min(4, cfgNum("testDensity", 100) / 100)) : 1,
            cloudDensity: (plasmoid.configuration.cloudDensity !== undefined ? Number(plasmoid.configuration.cloudDensity) : 85) / 100,
            cloudColour: plasmoid.configuration.cloudColour || "natural", cloudShadowsOnly: plasmoid.configuration.cloudShadowsOnly === true,
            cloudInvert: plasmoid.configuration.cloudInvert === true, cloudShadowsOn: cfgOn("cloudShadowsEnabled"), meteorsOn: cfgOn("meteorsEnabled"),
            rainbowOn: cfgOn("rainbowEnabled"), rainbowWidth: cfgNum("rainbowWidth", 100) / 100,
            rainbowSize: cfgNum("rainbowSize", 100) / 100, rainbowFixed: plasmoid.configuration.rainbowFixed === true,
            rainbowAcross: cfgNum("rainbowAcross", 50) / 100, rainbowHeight: cfgNum("rainbowHeight", 90) / 100, planetsOn: cfgOn("planetsEnabled"), auroraOn: cfgOn("auroraEnabled"),
            eclipseOn: cfgOn("eclipsesEnabled"), precipOn: cfgOn("hailSleetEnabled"), heatOn: cfgOn("heatShimmerEnabled"),
            dewOn: cfgOn("dewEnabled"), steamOn: cfgOn("steamEnabled"), birdsOn: cfgOn("birdsEnabled"), batsOn: cfgOn("batsEnabled"),
            insectsOn: cfgOn("insectsEnabled"), fireworksOn: cfgOn("fireworksEnabled"), holidayOn: cfgOn("holidayEnabled"),
            lightsPattern: plasmoid.configuration.lightsPattern || "twinkle", lightsStyle: plasmoid.configuration.lightsStyle || "small",
            lightsColours: plasmoid.configuration.lightsColours || "multi", lightsSize: cfgNum("lightsSize", 100) / 100,
            lightsCount: cfgNum("lightsCount", 60), lightsEvery: cfgNum("lightsEvery", 1000) / 1000,
            lightsPanelWidth: plasmoid.configuration.lightsPanelWidth === true,
            holidayString: cfgOn("holidayString"), holidayHanging: cfgOn("holidayHanging"), holidayFalling: cfgOn("holidayFalling"), holidayOutline: cfgOn("holidayOutline"),
            holidayColours: plasmoid.configuration.holidayColours || "holiday",
            holidayStyle: plasmoid.configuration.holidayStyle || "colour",
            holidaySize: cfgNum("holidaySize", 100) / 100, holidayCount: cfgNum("holidayCount", 9),
            musicOn: cfgOn("musicReactEnabled"), shadowsOn: cfgOn("windowShadowsEnabled"),
            windGustsOn: cfgOn("windGustsEnabled"),
            testing: m !== "none",
            fast: m !== "none" || Date.now() - main.testLeftAt < 120000,
            leafSet: leafRegion(),
            fireflies: plasmoid.configuration.fireflyCount !== undefined ? Number(plasmoid.configuration.fireflyCount) : 30,
            moon: o.moon,
            // severe-weather edge glow
            warnWidth: plasmoid.configuration.warnWidth !== undefined ? Number(plasmoid.configuration.warnWidth) : 70,
            warnAlpha: (plasmoid.configuration.warnStrength !== undefined ? Number(plasmoid.configuration.warnStrength) : 55) / 100,
            warnPulse: cfgOn("warnPulse"),
            warnColour: plasmoid.configuration.warnColour || "red",
            // night: how dark (0..1), how much colour goes (0..1), moonlight (0..1)
            nightDark: (plasmoid.configuration.nightDarkness !== undefined ? Number(plasmoid.configuration.nightDarkness) : 85) / 100,
            nightBlur: (plasmoid.configuration.nightBlur !== undefined ? Number(plasmoid.configuration.nightBlur) : 40) / 100,
            nightColour: (plasmoid.configuration.nightColourFade !== undefined ? Number(plasmoid.configuration.nightColourFade) : 85) / 100,
            moonLight: cfgOn("moonlightEnabled") && o.nightProgress >= 0
                       ? Math.round((1 - Math.cos(2 * Math.PI * o.moonPhase)) / 2 * Math.max(0, 1 - o.cloudiness / 80) * 100) / 100 : 0
        }
        return o
    }

    // Dynamic wallpaper: picks the morning / afternoon / evening / night image, darkens it for the
    // time of day (deeper towards midnight) and the weather, and applies it with Plasma's own
    // plasma-apply-wallpaperimage. Shaded copies go in ~/.cache/atmosphere/ (needs ImageMagick;
    // without it the image is applied unshaded). Only re-applied when the choice changes.
    property bool wallpaperOn: weatherEffectsOn && plasmoid.configuration.wallpaperEffectsEnabled === true
    property string lastWallpaperKey: ""

    function wallpaperPeriod(date) {
        var t = date.getHours() * 60 + date.getMinutes()
        var sun = (plasmoid.configuration.useSunriseSunset !== false) ? sunTimes() : null
        if (sun && sun.rise < 720) {
            var eveningStart = Math.max(780, sun.set - 90)        // 90 min before sunset, not before 13:00
            if (t >= sun.rise && t < 720) return "Morning"
            if (t >= 720 && t < eveningStart) return "Afternoon"
            if (t >= eveningStart && t < sun.set + 60) return "Evening"
            return "Night"
        }
        if (t >= 360 && t < 720) return "Morning"
        if (t >= 720 && t < 1020) return "Afternoon"
        if (t >= 1020 && t < 1200) return "Evening"
        return "Night"
    }

    function updateDynamicWallpaper() {
        if (!wallpaperOn) return
        var now = new Date()
        var period = wallpaperPeriod(now)
        var path = (plasmoid.configuration["wallpaper" + period] || "").toString().replace(/^file:\/\//, "")
        if (path === "") return
        var shade = Number(plasmoid.configuration["shadeFactor" + period])
        if (!isFinite(shade) || shade <= 0) shade = 1.0
        if (period === "Night")                                   // deeper around midnight
            shade *= (1.0 - 0.3 * nightDepthAt(now))
        var info = currentEffectInfo()
        if (info.kind !== "none" || (currentWeatherModel && Number(currentWeatherModel.cloudiness) >= 85))
            shade *= 0.9                                          // rain, snow, heavy cloud
        shade = Math.max(0.2, Math.min(1.0, Math.round(shade * 20) / 20))   // steps of 5%
        var key = period + "|" + path + "|" + shade + "|" + wallpaperPluginActive
        if (key === lastWallpaperKey) return
        lastWallpaperKey = key

        var pct = Math.round(shade * 100)
        var cmd = "src=" + Diary.shPath(path) + "; [ -f \"$src\" ] || exit 0; "
                + "dir=\"$HOME/.cache/atmosphere\"; mkdir -p \"$dir\"; out=\"$src\"; "
        if (pct < 100) {
            cmd += "id=$(printf '%s' \"$src\" | md5sum | cut -c1-10); "
                 + "cand=\"$dir/wallpaper-$id-" + pct + ".jpg\"; "
                 + "if [ -f \"$cand\" ]; then out=\"$cand\"; "
                 + "elif command -v magick >/dev/null 2>&1 && magick \"$src\" -modulate " + pct + " -quality 92 \"$cand\"; then out=\"$cand\"; "
                 + "elif command -v convert >/dev/null 2>&1 && convert \"$src\" -modulate " + pct + " -quality 92 \"$cand\"; then out=\"$cand\"; fi; "
                 + "[ \"$out\" = \"$cand\" ] && touch \"$cand\"; "
                 + "ls -t \"$dir\"/wallpaper-*.jpg 2>/dev/null | tail -n +13 | xargs -r rm -f; "
        }
        // The Atmosphere wallpaper shows it (keeps the weather on it). Only when no desktop uses the
        // Atmosphere wallpaper is Plasma's own tool used - it switches the wallpaper type to
        // "Image", so never call it just because the wallpaper hasn't said hello yet (at login the
        // widget starts a few seconds before the wallpaper).
        cmd += "printf '%s' \"$out\" > \"${XDG_RUNTIME_DIR:-/tmp}/atmosphere-dynamic-image\"; "
        if (!wallpaperPluginActive)
            cmd += "grep -q 'wallpaperplugin=org.mooheda.atmosphere.wallpaper' \"${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc\" 2>/dev/null "
                 + "|| plasma-apply-wallpaperimage \"$out\" >/dev/null 2>&1; "
        cmd += ": # atmosphere-wallpaper"
        executable.exec(cmd)
    }

    Timer {
        id: wallpaperTimer
        interval: 60000              // cheap: only applies when period / image / shade changes
        running: main.wallpaperOn
        repeat: true
        triggeredOnStart: true
        onTriggered: main.updateDynamicWallpaper()
    }
    onWallpaperOnChanged: {
        lastWallpaperKey = ""
        if (!wallpaperOn)             // the Atmosphere wallpaper goes back to its own picture
            executable.exec(": > \"${XDG_RUNTIME_DIR:-/tmp}/atmosphere-dynamic-image\" # atmosphere-wallpaper-off")
    }
    onWallpaperPluginActiveChanged: lastWallpaperKey = ""

    // Daily weather-notes reminder and precipitation transition logger.
    // Transition times are detection times based on the provider's update cadence,
    // not guaranteed exact physical onset times.
    function localDateKey(date) {
        return date.getFullYear() + "-" + (date.getMonth() + 1 < 10 ? "0" : "") + (date.getMonth() + 1) + "-" + (date.getDate() < 10 ? "0" : "") + date.getDate()
    }

    function currentDiaryWeather() {
        var temperature = currentWeatherModel ? Number(currentWeatherModel.temperature) : NaN
        var humidity = currentWeatherModel ? Number(currentWeatherModel.humidity) : NaN
        var dewPoint = "N/A"
        var dampLevel = "N/A"
        if (isFinite(temperature) && isFinite(humidity) && humidity > 0 && humidity <= 100) {
            var gamma = Math.log(humidity / 100) + (17.62 * temperature) / (243.12 + temperature)
            dewPoint = (243.12 * gamma / (17.62 - gamma)).toFixed(1)
            dampLevel = humidity >= 90 ? "Very high" : humidity >= 80 ? "High" : humidity >= 65 ? "Moderate" : "Low"
        }
        var condition = currentWeatherModel && currentPlace
            ? WeatherMap.getWeatherDescription(currentWeatherModel.iconName, currentPlace.providerId)
            : ""
        if (!condition || condition.indexOf("Unknown") === 0)
            condition = "Condition unavailable (code " + (currentWeatherModel ? currentWeatherModel.iconName : "N/A") + ")"
        return {
            temperature: currentWeatherModel ? currentWeatherModel.temperature : "N/A",
            humidity: currentWeatherModel ? currentWeatherModel.humidity : "N/A",
            pressureHpa: currentWeatherModel ? currentWeatherModel.pressureHpa : "N/A",
            condition: condition,
            dewPoint: dewPoint,
            dampLevel: dampLevel,
            roomTemperature: roomOk ? roomReading.temperature : undefined,
            roomHumidity: roomOk ? roomReading.humidity : undefined
        }
    }

    function checkPrecipitationTransition(now) {
        // Off = no rain/snow tracking at all
        if (!diaryLoggingEnabled || !diaryAutoWeatherEvents) return
        if (!currentWeatherModel || !executable) return
        var state = checkIsSnowing() ? "snow" : (checkIsRaining() ? "rain" : "dry")
        var previous = precipitationLastState
        if (previous === "unknown" || previous === "") {
            precipitationLastState = state
            plasmoid.configuration.precipitationLastState = state
            return
        }
        if (state === previous) return
        var eventText = "Weather transition detected: "
        if (state === "rain") eventText += "RAIN STARTED"
        else if (state === "snow") eventText += "SNOW STARTED"
        else if (previous === "rain") eventText += "RAIN STOPPED"
        else if (previous === "snow") eventText += "SNOW STOPPED"
        else eventText += "Precipitation changed (" + previous + " to " + state + ")"
        var eventData = currentDiaryWeather()
        eventData.eventTimestamp = now.toLocaleString()
        Diary.appendWeather(eventData, eventText + " (detected " + now.toLocaleTimeString() + ")", executable,
                            plasmoid.configuration.logPath, plasmoid.configuration.diaryLayoutType)
        precipitationLastState = state
        plasmoid.configuration.precipitationLastState = state
    }

    Timer {
        id: diaryAndPrecipitationTimer
        interval: 30000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            var now = new Date()
            main.weatherUpdated()   // day/night follows the clock between weather updates
            if (!currentWeatherModel || currentWeatherModel.temperature === -9999) return
            main.checkPrecipitationTransition(now)
            var today = main.localDateKey(now)
            var dueMinutes = main.diaryAutoPopupHour * 60 + main.diaryAutoPopupMinute
            var currentMinutes = now.getHours() * 60 + now.getMinutes()
            if (main.diaryAutoPopupEnabled && main.diaryLoggingEnabled &&
                    currentMinutes >= dueMinutes && main.lastAutoPopupDate !== today) {
                main.lastAutoPopupDate = today
                plasmoid.configuration.lastAutoPopupDate = today
                diaryDialog.showDiaryEntryDialog(main.currentDiaryWeather())
            }
        }
    }

    // ORIGINAL TIMER:
    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: {
            var now = dateNow()
            updateLastReloadedText()

            if (loadingData.loadingDatainProgress) {
                if (now > (loadingData.lastloadingStartTime + loadingData.loadingDataTimeoutMs)) {
                    loadingData.failedAttemptCount++
                    let retryTime = Math.min(loadingData.failedAttemptCount, 30) * 30
                    loadingData.loadingDatainProgress = false
                    loadingData.lastloadingSuccessTime = 0
                    currentPlace.nextReload = now + (retryTime * 1000)
                    loadingDataComplete = true
                }
            } else {
                if (now > currentPlace.nextReload) {
                    loadDataFromInternet()
                }
            }
        }
    }

    // Right-click menu on the panel widget
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Add a weather notation")
            icon.name: "document-edit"
            onTriggered: {
                // Use the same shared weather snapshot as the scheduled reminder.
                // This avoids scope-dependent calls and the old "Current weather" fallback.
                diaryDialog.showDiaryEntryDialog(main.currentDiaryWeather())
            }
        },
        PlasmaCore.Action {
            text: i18n("My forecast for tomorrow")
            icon.name: "games-hint"
            onTriggered: main.openMyForecast()
        },
        PlasmaCore.Action {
            text: i18n("Show notation log")
            icon.name: "document-open"
            onTriggered: {
                if (typeof Diary !== "undefined" && Diary.openLogFile) {
                    Diary.openLogFile(
                        plasmoid.configuration.logPath,
                        plasmoid.configuration.diaryEditorType,
                        plasmoid.configuration.diaryCustomEditor,
                        executable
                    )
                }
            }
        },
        PlasmaCore.Action {
            text: i18n("Auto-log rain/snow to diary")
            icon.name: "weather-showers-scattered-day"
            checkable: true
            checked: main.diaryAutoWeatherEvents
            enabled: main.diaryLoggingEnabled
            onTriggered: {
                plasmoid.configuration.diaryAutoWeatherEvents = !main.diaryAutoWeatherEvents
            }
        },
        PlasmaCore.Action {
            isSeparator: true
        },
        // previews are started from Settings > Desktop Effects > Force effect; this stops one from
        // the menu, and only shows while one is running
        PlasmaCore.Action {
            text: i18n("Stop effect test")
            icon.name: "process-stop"
            visible: testEffectMode !== "none"
            onTriggered: plasmoid.configuration.testEffectMode = "none"
        },
        PlasmaCore.Action {
            isSeparator: true
        },
        PlasmaCore.Action {
            text: desktopAtmosphereOn
                  ? i18n("Disable desktop atmosphere")
                  : i18n("Enable desktop atmosphere")
            icon.name: "preferences-desktop-wallpaper"
            onTriggered: {
                plasmoid.configuration.desktopAtmosphereEnabled = !desktopAtmosphereOn
            }
        },
        PlasmaCore.Action {
            text: plasmoid.configuration.glassModeEnabled === true
                  ? i18n("Wet glass: ON (tap for streak rain)")
                  : i18n("Turn desktop into wet glass")
            icon.name: "weather-showers"
            enabled: desktopAtmosphereOn
            onTriggered: {
                plasmoid.configuration.glassModeEnabled =
                    !(plasmoid.configuration.glassModeEnabled === true)
                // Ensure rain preview so glass is visible if weather is dry
                if (plasmoid.configuration.glassModeEnabled === true
                    && plasmoid.configuration.testEffectMode === "none")
                    plasmoid.configuration.testEffectMode = "rain"
            }
        },
        PlasmaCore.Action {
            text: plasmoid.configuration.hideEffectsOnExcluded !== false
                  ? i18n("Exclude list: ON (edit in settings)")
                  : i18n("Exclude list: OFF (edit in settings)")
            icon.name: "window"
            onTriggered: {
                plasmoid.configuration.hideEffectsOnExcluded =
                    !(plasmoid.configuration.hideEffectsOnExcluded !== false)
            }
        }
    ]

}
