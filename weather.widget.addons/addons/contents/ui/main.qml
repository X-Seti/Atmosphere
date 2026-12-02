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
import "../code/timezoneData.js" as TZ
import "../code/diary.js" as Diary
import "../code/dailyState.js" as State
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

    function updateCompactItem(){
        let icon = currentWeatherModel.iconName
        iconNameStr = (icon > 0) ? IconTools.getIconCode(icon, currentPlace.providerId, currentWeatherModel.isDay) : '\uf07b'
        temperatureStr = currentWeatherModel.temperature !== 9999 ? UnitUtils.getTemperatureNumberExt(currentWeatherModel.temperature, temperatureType) : '--'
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

    function refreshTooltipSubText() {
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
            subText += "<tr><td>&nbsp;</td><td></td></tr>"
        }
        subText += "<tr>"
        let tzName = "GMT"
        if (timezoneType === 0) tzName = getLocalTimeZone()
        if (timezoneType === 1) tzName = "GMT"
        if (timezoneType === 2) tzName = currentPlace.timezoneShortName
        subText += "<td><font size=\"4\"><font style=\"font-family: weathericons\">\uf051</font>&nbsp;" + currentWeatherModel.sunRiseTime + " " + tzName + "&nbsp;&nbsp;&nbsp;</font></td>"
        subText += "</tr>"
        subText += "<tr>"
        subText += "<td><font size=\"4\"><font style=\"font-family: weathericons\">\uf052</font>&nbsp;" + currentWeatherModel.sunSetTime + " " + tzName + "</font></td>"
        subText += "</tr>"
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
    }

    // ---- Living desktop atmosphere ----
    property bool weatherEffectsOn: plasmoid.configuration.weatherEffectsEnabled === true
    property bool particleEffectsOn: plasmoid.configuration.particleEffectsEnabled !== false
    property bool desktopAtmosphereOn: plasmoid.configuration.desktopAtmosphereEnabled !== false

    // none | rain | snow | clear | night  (from Desktop Effects config)
    property string testEffectMode: plasmoid.configuration.testEffectMode || "none"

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

    function testIs(list) { return list.indexOf(testEffectMode) >= 0 }
    property bool isRaining: testIs(["rain", "thunder", "warning"]) || (testEffectMode === "none" && effectNow.kind === "rain")
    property bool isSnowing: testIs(["snow", "icicles", "windy"]) || (testEffectMode === "none" && effectNow.kind === "snow")
    property bool isClearSky: testIs(["clear", "sunrise", "sunset", "moon", "summernight", "spring"])
                              || (testEffectMode === "none" && effectNow.clear)
    property bool isDaytime: { weatherTick
                               return testIs(["night", "moon", "summernight"]) ? false
                                    : testIs(["clear", "sunrise", "sunset", "spring", "autumn", "fog", "frost", "overcast"]) ? true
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
            var cmd = "d=\"${XDG_RUNTIME_DIR:-/tmp}\"; "
            if (json !== main.lastWeatherJson || now - main.lastWeatherWrite > 30000) {
                // numbers, booleans and plain words (season) only - no single quotes to escape
                var withTime = json.replace(/^\{/, "{\"t\":" + Math.floor(now / 1000) + ",")
                cmd += "printf '%s' '" + withTime + "' > \"$d/atmosphere-weather.json.tmp\" && "
                     + "mv -f \"$d/atmosphere-weather.json.tmp\" \"$d/atmosphere-weather.json\"; "
                main.lastWeatherJson = json
                main.lastWeatherWrite = now
            }
            cmd += "cat \"$d/atmosphere-wallpaper.json\" 2>/dev/null # atmosphere-share"
            weatherShare.connectSource(cmd)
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

    // Snow that settles on windows, panels and the screen bottom (a layer above windows)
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
        windOn: cfgOn("windBlowEnabled")
        shadowsWanted: weatherEffectsOn && desktopAtmosphereOn && main.wallpaperPluginActive
                       && cfgOn("windowShadowsEnabled") && main.isClearSky && main.isDaytime
    }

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
    onIsRainingChanged: updateRainSound()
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
        return Math.min(1, d * 1.4)                              // a broad dark spell around midnight
    }
    property real nightDepth: { weatherTick
                                return testIs(["night", "moon"]) ? 1.0
                                     : testEffectMode === "summernight" ? 0.8
                                     : testIs(["clear", "sunrise", "sunset", "spring", "autumn", "fog", "frost", "overcast"]) ? 0.0
                                     : nightDepthAt(new Date()) }

    // ---- everything else the sky / air / season / window effects need, in one object ----
    // (passed to the overlay and the window layer, and sent to the Atmosphere wallpaper)
    function placeLatitude() {
        var id = currentPlace && currentPlace.identifier ? String(currentPlace.identifier) : ""
        var m = id.match(/lat(?:itude)?=(-?[0-9.]+)/)
        return m ? Number(m[1]) : 52                      // OpenWeatherMap ids: assume the north
    }
    function cfgOn(key) { return plasmoid.configuration[key] !== false }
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
            severe: e.severe === true || wind >= 17.2,                       // or a gale
            rainSoon: near.kind !== "none" && e.kind === "none",
            soonKind: near.kind,
            dayProgress: dayP < 0 ? -1 : Math.round(dayP * 1000) / 1000,
            nightProgress: dayP < 0 ? Math.round(Math.min(1, into / nightLen) * 1000) / 1000 : -1,
            sunGlow: Math.round(Math.max(0, 1 - Math.min(Math.abs(t - sun.rise), Math.abs(t - sun.set)) / 40) * 100) / 100,
            moonPhase: Math.round(WeatherMap.moonPhase(now) * 1000) / 1000,
            season: WeatherMap.season(now, placeLatitude()),
            frostSpeed: 1, iceSpeed: 1
        }
        if (m !== "none") { o.fog = false; o.thunder = false; o.severe = false; o.rainSoon = false; o.sunGlow = 0 }
        if (m === "fog") { o.fog = true; o.cloudiness = 90 }
        else if (m === "frost") { o.temperature = -6; o.frostSpeed = 20 }
        else if (m === "thunder") { o.thunder = true; o.cloudiness = 95 }
        else if (m === "sunrise") { o.dayProgress = 0.04; o.nightProgress = -1; o.sunGlow = 1; o.cloudiness = 10 }
        else if (m === "sunset") { o.dayProgress = 0.96; o.nightProgress = -1; o.sunGlow = 1; o.cloudiness = 10 }
        else if (m === "clear") { o.dayProgress = 0.5; o.nightProgress = -1; o.cloudiness = 0 }
        else if (m === "overcast") { o.cloudiness = 100 }
        else if (m === "night" || m === "moon") { o.dayProgress = -1; o.nightProgress = 0.5; o.cloudiness = 0 }
        else if (m === "autumn") { o.season = "autumn"; o.windSpeed = Math.max(o.windSpeed, 5) }
        else if (m === "spring") { o.season = "spring"; o.cloudiness = 20; o.dayProgress = 0.4; o.nightProgress = -1 }
        else if (m === "summernight") { o.season = "summer"; o.temperature = 18; o.dayProgress = -1; o.nightProgress = 0.3; o.cloudiness = 10 }
        else if (m === "warning") { o.severe = true }
        else if (m === "raincoming") { o.rainSoon = true }
        else if (m === "icicles") { o.temperature = -5; o.iceSpeed = 20 }
        else if (m === "windy") { o.windSpeed = 16 }
        else if (m === "rain" || m === "snow") { o.iceSpeed = 10 }      // puddles / drifts quicker
        o.switches = {
            fogOn: cfgOn("fogEnabled"), frostOn: cfgOn("frostEnabled"), lightningOn: cfgOn("lightningEnabled"),
            sunOn: cfgOn("sunEffectsEnabled"), skyTintOn: cfgOn("skyTintEnabled"), seasonOn: cfgOn("seasonalEnabled"),
            moonOn: cfgOn("moonStarsEnabled"), warningOn: cfgOn("warningGlowEnabled"), rainSoonOn: cfgOn("rainSoonEnabled"),
            musicOn: cfgOn("musicReactEnabled"), shadowsOn: cfgOn("windowShadowsEnabled")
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
        if (wallpaperPluginActive)       // the Atmosphere wallpaper shows it (keeps the rain on it)
            cmd += "printf '%s' \"$out\" > \"${XDG_RUNTIME_DIR:-/tmp}/atmosphere-dynamic-image\" # atmosphere-wallpaper"
        else
            cmd += "plasma-apply-wallpaperimage \"$out\" >/dev/null 2>&1 # atmosphere-wallpaper"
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
            dampLevel: dampLevel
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
        PlasmaCore.Action {
            text: testEffectMode === "rain" ? i18n("Stop test: Rain") : i18n("Preview: Rain")
            icon.name: "weather-showers-scattered"
            onTriggered: {
                plasmoid.configuration.testEffectMode =
                    (plasmoid.configuration.testEffectMode === "rain") ? "none" : "rain"
            }
        },
        PlasmaCore.Action {
            text: testEffectMode === "snow" ? i18n("Stop test: Snow") : i18n("Preview: Snow")
            icon.name: "weather-snow"
            onTriggered: {
                plasmoid.configuration.testEffectMode =
                    (plasmoid.configuration.testEffectMode === "snow") ? "none" : "snow"
            }
        },
        PlasmaCore.Action {
            text: testEffectMode === "clear" ? i18n("Stop test: Sunshine") : i18n("Preview: Sunshine")
            icon.name: "weather-clear"
            onTriggered: {
                plasmoid.configuration.testEffectMode =
                    (plasmoid.configuration.testEffectMode === "clear") ? "none" : "clear"
            }
        },
        PlasmaCore.Action {
            text: testEffectMode === "night" ? i18n("Stop test: Night dim") : i18n("Preview: Night dim")
            icon.name: "weather-clear-night"
            onTriggered: {
                plasmoid.configuration.testEffectMode =
                    (plasmoid.configuration.testEffectMode === "night") ? "none" : "night"
            }
        },
        PlasmaCore.Action {
            text: i18n("Stop all previews")
            icon.name: "process-stop"
            enabled: testEffectMode !== "none"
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
