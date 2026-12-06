// Belongs in ..contents/ui/config/ConfigEffects.qml
/*
 * X-Seti - Jan 25 2025 - Addons for Weather Widget Plus (Credit - Martin Kotelnik)
 *
 * This program is free software; you can redistribute it and/or modify it under the terms of the GNU
 * General Public License as published by the Free Software Foundation; either version 2 of the
 * License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without
 * even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */

import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Dialogs
import QtQuick.Layouts 1.15
import org.kde.kirigami 2.5 as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_weatherEffectsEnabled: weatherEffectsCheckBox.checked
    property alias cfg_particleEffectsEnabled: particleEffectsCheckBox.checked
    property alias cfg_desktopAtmosphereEnabled: desktopAtmosphereCheckBox.checked
    property alias cfg_glassModeEnabled: glassModeCheckBox.checked
    property alias cfg_snowSettleEnabled: snowSettleCheckBox.checked
    property alias cfg_cloudsEnabled: cloudsEnabledBox.checked
    property alias cfg_cloudShadowsEnabled: cloudShadowsEnabledBox.checked
    property alias cfg_meteorsEnabled: meteorsEnabledBox.checked
    property alias cfg_rainbowEnabled: rainbowEnabledBox.checked
    property alias cfg_planetsEnabled: planetsEnabledBox.checked
    property alias cfg_auroraEnabled: auroraEnabledBox.checked
    property alias cfg_eclipsesEnabled: eclipsesEnabledBox.checked
    property alias cfg_hailSleetEnabled: hailSleetEnabledBox.checked
    property alias cfg_heatShimmerEnabled: heatShimmerEnabledBox.checked
    property alias cfg_dewEnabled: dewEnabledBox.checked
    property alias cfg_steamEnabled: steamEnabledBox.checked
    property alias cfg_birdsEnabled: birdsEnabledBox.checked
    property alias cfg_batsEnabled: batsEnabledBox.checked
    property alias cfg_insectsEnabled: insectsEnabledBox.checked
    property alias cfg_fireworksEnabled: fireworksEnabledBox.checked
    property alias cfg_holidayEnabled: holidayEnabledBox.checked
    property alias cfg_idleWetEnabled: idleWetBox.checked
    property alias cfg_idleWetMinutes: idleWetMinutesBox.value
    property alias cfg_idleSeeThrough: idleSeeThroughBox.checked
    property alias cfg_fogEnabled: fogEnabledBox.checked
    property alias cfg_frostEnabled: frostEnabledBox.checked
    property alias cfg_lightningEnabled: lightningEnabledBox.checked
    property alias cfg_sunEffectsEnabled: sunEffectsEnabledBox.checked
    property alias cfg_skyTintEnabled: skyTintEnabledBox.checked
    property alias cfg_moonStarsEnabled: moonStarsEnabledBox.checked
    property alias cfg_seasonalEnabled: seasonalEnabledBox.checked
    property alias cfg_warningGlowEnabled: warningGlowEnabledBox.checked
    property alias cfg_rainSoonEnabled: rainSoonEnabledBox.checked
    property alias cfg_windBlowEnabled: windBlowEnabledBox.checked
    property alias cfg_windowDripsEnabled: windowDripsEnabledBox.checked
    property alias cfg_iciclesEnabled: iciclesEnabledBox.checked
    property alias cfg_puddlesEnabled: puddlesEnabledBox.checked
    property alias cfg_windowShadowsEnabled: windowShadowsEnabledBox.checked
    property alias cfg_musicReactEnabled: musicReactEnabledBox.checked
    property alias cfg_notifyEnabled: notifyEnabledBox.checked
    property alias cfg_notifyRainSoon: notifyRainSoonBox.checked
    property alias cfg_notifySevere: notifySevereBox.checked
    property alias cfg_notifyFreezing: notifyFreezingBox.checked
    property alias cfg_notifyFog: notifyFogBox.checked
    property int cfg_glassFrost
    property int cfg_dropBrightness
    property int cfg_dropContrast
    property alias cfg_excludeApps: excludeAppsField.text
    property alias cfg_hideEffectsOnExcluded: hideExcludedCheckBox.checked
    property alias cfg_hideEffectsOnFullscreen: hideFullscreenCheckBox.checked
    property string cfg_testEffectMode: "none"
    property alias cfg_testDaylight: testDaylightBox.checked
    property int cfg_testDensity
    property string cfg_leafSet: "auto"
    property int cfg_cloudDensity
    property int cfg_skyHorizon
    property int cfg_rainbowWidth
    property int cfg_rainbowSize
    property int cfg_rainbowAcross
    property int cfg_rainbowHeight
    property alias cfg_rainbowFixed: rainbowFixedBox.checked
    property int cfg_skyTop
    property int cfg_sunSize
    property int cfg_moonSize
    property string cfg_cloudColour: "natural"
    property int cfg_fireflyCount
    property alias cfg_windGustsEnabled: windGustsBox.checked
    property int cfg_warnWidth
    property int cfg_warnStrength
    property string cfg_warnColour: "red"
    property alias cfg_warnPulse: warnPulseBox.checked
    property int cfg_nightDarkness
    property int cfg_nightColourFade
    property int cfg_nightBlur
    property int cfg_nightIconDim
    property string cfg_nightCurve: "dusk"
    property alias cfg_moonlightEnabled: moonlightBox.checked
    property alias cfg_soundEffectsEnabled: soundEffectsCheckBox.checked
    property alias cfg_wallpaperEffectsEnabled: wallpaperEffectsCheckBox.checked
    property alias cfg_feelsLikeTooltipEnabled: feelsLikeTooltipCheckBox.checked
    
    // Wallpaper paths
    property alias cfg_wallpaperMorning: wallpaperMorningField.text
    property alias cfg_wallpaperAfternoon: wallpaperAfternoonField.text
    property alias cfg_wallpaperEvening: wallpaperEveningField.text
    property alias cfg_wallpaperNight: wallpaperNightField.text
    
    property alias cfg_useSunriseSunset: useSunriseSunsetCheckBox.checked

    property int currentWallpaperSelection: 0


    property int cfg_sunGlowStrength
    property alias cfg_depthEnabled: depthEnabledBox.checked
    property int cfg_depthAmount
    property int cfg_sunRayStrength
    property int cfg_moonHaloStrength
    property int cfg_fogDensity
    property int cfg_lightningStrength
    property int cfg_rainAmount
    property int cfg_rainSpeed
    property int cfg_snowSpeed
    property int cfg_snowAmount
    property int cfg_auroraStrength
    property int cfg_meteorAmount
    property int cfg_steamAmount

    // the page is split into tabs, one per group of effects; each tab is its own form, shown
    // when its tab is picked (all are built, so every setting is saved whichever tab you're on)
    // ten tabs in two rows of five, so they all fit without scrolling
    header: Control {
        id: effectTabs
        property int currentIndex: 0
        topPadding: Kirigami.Units.smallSpacing
        leftPadding: Kirigami.Units.smallSpacing
        rightPadding: Kirigami.Units.smallSpacing
        contentItem: GridLayout {
            columns: 5
            rowSpacing: 0
            columnSpacing: 0
            Repeater {
                model: ["General", "Rain && glass", "Snow && ice", "Sun && moon", "Night sky",
                        "Clouds && fog", "Storms", "Wildlife && seasons", "Holidays", "Wallpapers && alerts"]
                TabButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1           // equal widths across the row
                    text: modelData
                    checkable: true
                    checked: effectTabs.currentIndex === index
                    onClicked: effectTabs.currentIndex = index
                }
            }
        }
    }

    ColumnLayout {
    Kirigami.FormLayout {
        // ---- General ----
        Layout.fillWidth: true
        visible: effectTabs.currentIndex === 0

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Effects"
        }

        // === MASTER ENABLE ===
        CheckBox {
            id: weatherEffectsCheckBox
            text: "Enable all weather effects"
            Kirigami.FormData.label: "Weather Effects:"
        }

        Label {
            text: "Master toggle for atmospheric effects (desktop overlay, particles, sounds, wallpapers)"
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        CheckBox {
            id: particleEffectsCheckBox
            text: "Enable rain and snow particles"
            Kirigami.FormData.label: "Particles:"
            enabled: weatherEffectsCheckBox.checked
        }

        Label {
            text: "Animated rain and snow driven by weather (or test mode above)"
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        CheckBox {
            id: depthEnabledBox
            Kirigami.FormData.label: "Depth:"
            text: "Near things larger and faster, far things smaller, slower and fainter"
            enabled: particleEffectsCheckBox.checked
        }
        RowLayout {
            Kirigami.FormData.label: "Depth strength:"
            enabled: depthEnabledBox.checked && depthEnabledBox.enabled
            Slider {
                id: depthAmountSlider
                from: 20; to: 100; stepSize: 5
                value: cfg_depthAmount
                onMoved: cfg_depthAmount = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: depthAmountSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "leaves, petals, snow, rain, wind-blown bits, fireflies"; opacity: 0.6 }
        }

        CheckBox {
            id: desktopAtmosphereCheckBox
            text: "Full desktop atmosphere (rain, snow, wind, sun, night dim)"
            Kirigami.FormData.label: "Desktop:"
            enabled: weatherEffectsCheckBox.checked
        }

        Label {
            text: "Draw effects across the whole screen (under windows when supported)."
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Exclude apps / windows"
        }

        CheckBox {
            id: hideExcludedCheckBox
            text: "Hide effects while an excluded app is focused"
            Kirigami.FormData.label: "Auto-hide:"
            enabled: weatherEffectsCheckBox.checked && desktopAtmosphereCheckBox.checked
        }

        CheckBox {
            id: hideFullscreenCheckBox
            text: "Hide effects while a fullscreen app is focused (videos, games)"
            enabled: weatherEffectsCheckBox.checked && desktopAtmosphereCheckBox.checked
        }

        TextArea {
            id: excludeAppsField
            Kirigami.FormData.label: "Exclude list:"
            placeholderText: "One app per line or comma-separated:\nvlc\nmpv\nsteam\nzoom"
            enabled: weatherEffectsCheckBox.checked && desktopAtmosphereCheckBox.checked
            Layout.fillWidth: true
            implicitHeight: 90
            wrapMode: TextEdit.Wrap
        }

        Label {
            text: "Matches part of the active window's app id / class (case-insensitive). Examples: vlc, mpv, firefox, steam, obs, zoom, teams. Works on Wayland and X11 through KWin (needs python-dbus and python-gobject)."
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        Label {
            text: "Tip: with effects on, run  cat $XDG_RUNTIME_DIR/atmosphere-window.json  in a terminal, then click the app within a second - \"class\" is the name to add."
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "When you're away" }

        CheckBox {
            id: idleWetBox
            text: "Rain and snow cover everything when the computer is left alone"
            Kirigami.FormData.label: "Idle:"
            enabled: weatherEffectsCheckBox.checked && desktopAtmosphereCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "After:"
            enabled: idleWetBox.checked && idleWetBox.enabled
            SpinBox { id: idleWetMinutesBox; from: 1; to: 60 }
            Label { text: idleWetMinutesBox.value === 1 ? "minute" : "minutes" }
        }

        CheckBox {
            id: idleSeeThroughBox
            text: "See your windows through the wet glass"
            enabled: idleWetBox.checked && idleWetBox.enabled
        }

        Label {
            text: "Only while it rains or snows. Windows, icons and panels get covered too; move the mouse and it goes at once. Not shown during fullscreen apps, excluded apps, or videos and calls that keep the screen awake. \"See through\" takes a screenshot with Spectacle when you go idle (kept in memory, deleted afterwards); without it the drops are drawn straight over the windows."
            wrapMode: Text.Wrap
            Layout.fillWidth: true
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Test preview"
        }

        ComboBox {
            id: testEffectModeCombo
            Kirigami.FormData.label: "Force effect:"
            enabled: weatherEffectsCheckBox.checked
            textRole: "text"
            valueRole: "value"
            model: [
                { text: "Off — use live weather", value: "none" },
                { text: "Test rain", value: "rain" },
                { text: "Test snow", value: "snow" },
                { text: "Test sunshine (day)", value: "clear" },
                { text: "Test night dimming", value: "night" },
                { text: "Test fog", value: "fog" },
                { text: "Test frost", value: "frost" },
                { text: "Test thunderstorm", value: "thunder" },
                { text: "Test sunrise", value: "sunrise" },
                { text: "Test sunset", value: "sunset" },
                { text: "Test overcast", value: "overcast" },
                { text: "Test moon and stars", value: "moon" },
                { text: "Test autumn leaves", value: "autumn" },
                { text: "Test spring petals", value: "spring" },
                { text: "Test summer night (fireflies)", value: "summernight" },
                { text: "Test severe-weather glow", value: "warning" },
                { text: "Test rain coming", value: "raincoming" },
                { text: "Test icicles", value: "icicles" },
                { text: "Test windy snow", value: "windy" },
                { text: "Test idle wet screen (10 s idle)", value: "idle" },
                { text: "Test drifting clouds", value: "clouds" },
                { text: "Test shooting stars", value: "meteors" },
                { text: "Test rainbow", value: "rainbow" },
                { text: "Test planets", value: "planets" },
                { text: "Test aurora", value: "aurora" },
                { text: "Test hail", value: "hail" },
                { text: "Test sleet", value: "sleet" },
                { text: "Test freezing rain", value: "freezing" },
                { text: "Test heat shimmer", value: "heat" },
                { text: "Test morning dew", value: "dew" },
                { text: "Test steam after rain", value: "steam" },
                { text: "Test birds at dusk", value: "birds" },
                { text: "Test starling murmuration", value: "murmuration" },
                { text: "Test bats", value: "bats" },
                { text: "Test butterflies and bees", value: "butterflies" },
                { text: "Test depth (near leaves larger, far ones smaller)", value: "depth" },
                { text: "Test fireworks", value: "fireworks" },
                { text: "Test Halloween", value: "halloween" },
                { text: "Test Christmas", value: "christmas" },
                { text: "Test solar eclipse", value: "solareclipse" },
                { text: "Test lunar eclipse", value: "lunareclipse" }
            ]
            Component.onCompleted: {
                var v = cfg_testEffectMode || "none"
                for (var j = 0; j < model.length; j++) {
                    if (model[j].value === v) {
                        currentIndex = j
                        break
                    }
                }
            }
            onActivated: cfg_testEffectMode = currentValue
        }

        CheckBox {
            id: testDaylightBox
            text: "Preview in daylight (except the night previews)"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "Preview amount:"
            enabled: weatherEffectsCheckBox.checked
            Slider {
                id: testDensitySlider
                from: 25; to: 400; stepSize: 25
                value: cfg_testDensity
                onMoved: cfg_testDensity = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: testDensitySlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "how many drops, flakes, leaves, petals, hail and butterflies"; opacity: 0.6 }
        }

        Label {
            text: "Preview an effect on the desktop without waiting for real weather. Set back to Off when finished. Preview amount only applies while previewing - handy for fuller screenshots."
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }
    }

    Kirigami.FormLayout {
        // ---- Rain & glass ----
        Layout.fillWidth: true
        visible: effectTabs.currentIndex === 1

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Rain on the glass"
        }

        CheckBox {
            id: glassModeCheckBox
            text: "Turn desktop into wet glass"
            Kirigami.FormData.label: "Glass rain:"
            enabled: weatherEffectsCheckBox.checked && desktopAtmosphereCheckBox.checked
        }

        Label {
            text: "Rain beads on a glass pane with reflections and run-down rivulets. When off, uses streak (outdoor) rain instead."
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        RowLayout {
            Kirigami.FormData.label: "Frost:"
            enabled: glassModeCheckBox.checked && glassModeCheckBox.enabled
            Slider {
                id: frostSlider
                from: 0
                to: 100
                stepSize: 5
                value: cfg_glassFrost
                onMoved: cfg_glassFrost = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label {
                text: frostSlider.value + "%"
                Layout.minimumWidth: Kirigami.Units.gridUnit * 2
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Drop brightness:"
            enabled: weatherEffectsCheckBox.checked && desktopAtmosphereCheckBox.checked
            Slider {
                id: dropBrightnessSlider
                from: -50
                to: 50
                stepSize: 5
                value: cfg_dropBrightness
                onMoved: cfg_dropBrightness = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label {
                text: (dropBrightnessSlider.value > 0 ? "+" : "") + dropBrightnessSlider.value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 2
            }
            ToolButton {
                icon.name: "edit-undo"
                visible: cfg_dropBrightness !== 0
                onClicked: cfg_dropBrightness = 0
                ToolTip.text: "Reset"
                ToolTip.visible: hovered
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Drop contrast:"
            enabled: weatherEffectsCheckBox.checked && desktopAtmosphereCheckBox.checked
            Slider {
                id: dropContrastSlider
                from: -50
                to: 50
                stepSize: 5
                value: cfg_dropContrast
                onMoved: cfg_dropContrast = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label {
                text: (dropContrastSlider.value > 0 ? "+" : "") + dropContrastSlider.value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 2
            }
            ToolButton {
                icon.name: "edit-undo"
                visible: cfg_dropContrast !== 0
                onClicked: cfg_dropContrast = 0
                ToolTip.text: "Reset"
                ToolTip.visible: hovered
            }
        }

        Label {
            text: "Frost needs the Atmosphere wallpaper (the overlay window can't see behind it). Drop brightness and contrast work in both."
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        RowLayout {
            Kirigami.FormData.label: "Rain amount:"
            enabled: particleEffectsCheckBox.checked && particleEffectsCheckBox.enabled
            Slider {
                id: rainAmountSlider
                from: 25; to: 200; stepSize: 5
                value: cfg_rainAmount
                onMoved: cfg_rainAmount = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: rainAmountSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "how many drops at once"; opacity: 0.6 }
        }
        RowLayout {
            Kirigami.FormData.label: "Rain speed:"
            enabled: particleEffectsCheckBox.checked && particleEffectsCheckBox.enabled
            Slider {
                id: rainSpeedSlider
                from: 25; to: 250; stepSize: 5
                value: cfg_rainSpeed
                onMoved: cfg_rainSpeed = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: rainSpeedSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "how fast the drops fall"; opacity: 0.6 }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Drips and puddles"
        }

        CheckBox {
            id: windowDripsEnabledBox
            text: "Water drips from the bottoms of windows after rain"
            Kirigami.FormData.label: "Drips:"
            enabled: weatherEffectsCheckBox.checked
        }

        CheckBox {
            id: puddlesEnabledBox
            text: "Puddles with ripples along the bottom of the screen"
            Kirigami.FormData.label: "Puddles:"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Rain on the way"
        }

        CheckBox {
            id: rainSoonEnabledBox
            text: "Faint mist when rain or snow is on its way"
            Kirigami.FormData.label: "Rain coming:"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Hail, sleet, freezing rain"
        }

        CheckBox {
            id: hailSleetEnabledBox
            text: "Bouncing hail, wet sleet, and clear ice glazing the edges in freezing rain"
            Kirigami.FormData.label: "Hail, sleet, ice:"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Window shadows"
        }

        CheckBox {
            id: windowShadowsEnabledBox
            text: "Windows cast shadows on the wallpaper in sunshine (wallpaper plugin)"
            Kirigami.FormData.label: "Shadows:"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Music"
        }

        CheckBox {
            id: musicReactEnabledBox
            text: "Rain on glass pulses with the bass when Global Player is playing"
            Kirigami.FormData.label: "Music:"
            enabled: weatherEffectsCheckBox.checked
        }
    }

    Kirigami.FormLayout {
        // ---- Snow & ice ----
        Layout.fillWidth: true
        visible: effectTabs.currentIndex === 2

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Snow"
        }

        CheckBox {
            id: snowSettleCheckBox
            text: "Snow settles on windows, panels and the bottom of the screen"
            Kirigami.FormData.label: "Settling snow:"
            enabled: weatherEffectsCheckBox.checked && particleEffectsCheckBox.checked
        }

        Label {
            text: "Snow builds up on the tops of windows you can see, the top of a bottom panel, or along the bottom of the screen. Moving a window knocks its snow off; it melts when the snow stops. Desktop icons can't hold snow (Plasma doesn't say where they are)."
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        RowLayout {
            Kirigami.FormData.label: "Snow amount:"
            enabled: particleEffectsCheckBox.checked && particleEffectsCheckBox.enabled
            Slider {
                id: snowAmountSlider
                from: 25; to: 200; stepSize: 5
                value: cfg_snowAmount
                onMoved: cfg_snowAmount = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: snowAmountSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "how many flakes at once"; opacity: 0.6 }
        }
        RowLayout {
            Kirigami.FormData.label: "Snow speed:"
            enabled: particleEffectsCheckBox.checked && particleEffectsCheckBox.enabled
            Slider {
                id: snowSpeedSlider
                from: 25; to: 250; stepSize: 5
                value: cfg_snowSpeed
                onMoved: cfg_snowSpeed = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: snowSpeedSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "how fast the flakes fall"; opacity: 0.6 }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Frost and icicles"
        }

        CheckBox {
            id: frostEnabledBox
            text: "Frost creeps in from the screen edges when it's freezing"
            Kirigami.FormData.label: "Frosted edges:"
            enabled: weatherEffectsCheckBox.checked
        }

        CheckBox {
            id: iciclesEnabledBox
            text: "Icicles grow under windows when it freezes after rain/snow"
            Kirigami.FormData.label: "Icicles:"
            enabled: weatherEffectsCheckBox.checked
        }
    }

    Kirigami.FormLayout {
        // ---- Sun & moon ----
        Layout.fillWidth: true
        visible: effectTabs.currentIndex === 3

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Sun"
        }

        CheckBox {
            id: sunEffectsEnabledBox
            text: "Sun beams, sunrise / sunset glow"
            Kirigami.FormData.label: "Sun:"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "Glow:"
            enabled: sunEffectsEnabledBox.checked && sunEffectsEnabledBox.enabled
            Slider {
                id: sunGlowStrengthSlider
                from: 0; to: 200; stepSize: 10
                value: cfg_sunGlowStrength
                onMoved: cfg_sunGlowStrength = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: sunGlowStrengthSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "brightness of the sun's glow"; opacity: 0.6 }
        }

        RowLayout {
            Kirigami.FormData.label: "Sun rays:"
            enabled: sunEffectsEnabledBox.checked && sunEffectsEnabledBox.enabled
            Slider {
                id: sunRayStrengthSlider
                from: 0; to: 200; stepSize: 10
                value: cfg_sunRayStrength
                onMoved: cfg_sunRayStrength = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: sunRayStrengthSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "soft shafts of light"; opacity: 0.6 }
        }

        RowLayout {
            Kirigami.FormData.label: "Sun size:"
            enabled: weatherEffectsCheckBox.checked
            Slider {
                id: sunSizeSlider
                from: 50; to: 250; stepSize: 10
                value: cfg_sunSize
                onMoved: cfg_sunSize = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: sunSizeSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: ""; opacity: 0.6 }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Moon"
        }

        CheckBox {
            id: moonStarsEnabledBox
            text: "Moon (real phase) and stars on clear nights"
            Kirigami.FormData.label: "Night sky:"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "Halo:"
            enabled: moonStarsEnabledBox.checked && moonStarsEnabledBox.enabled
            Slider {
                id: moonHaloStrengthSlider
                from: 0; to: 200; stepSize: 10
                value: cfg_moonHaloStrength
                onMoved: cfg_moonHaloStrength = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: moonHaloStrengthSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "and the coloured ring through thin cloud"; opacity: 0.6 }
        }

        RowLayout {
            Kirigami.FormData.label: "Moon size:"
            enabled: weatherEffectsCheckBox.checked
            Slider {
                id: moonSizeSlider
                from: 50; to: 250; stepSize: 10
                value: cfg_moonSize
                onMoved: cfg_moonSize = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: moonSizeSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: ""; opacity: 0.6 }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Where the sky sits"
        }

        Label {
            Kirigami.FormData.label: "Sun and moon:"
            text: "Where the sky sits on your wallpaper. The sun and moon rise from the horizon line\nand climb towards the overhead point; move the horizon up if they sit too low."
            opacity: 0.7
        }

        RowLayout {
            Kirigami.FormData.label: "Horizon line:"
            enabled: weatherEffectsCheckBox.checked
            Slider {
                id: skyHorizonSlider
                from: 30; to: 95; stepSize: 1
                value: cfg_skyHorizon
                onMoved: cfg_skyHorizon = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: skyHorizonSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "down from the top of the screen"; opacity: 0.6 }
        }

        RowLayout {
            Kirigami.FormData.label: "Overhead:"
            enabled: weatherEffectsCheckBox.checked
            Slider {
                id: skyTopSlider
                from: 0; to: 50; stepSize: 1
                value: cfg_skyTop
                onMoved: cfg_skyTop = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: skyTopSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "down from the top (straight up in the sky)"; opacity: 0.6 }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Rainbow"
        }

        CheckBox {
            id: rainbowEnabledBox
            text: "A rainbow opposite a low sun, after or in light rain"
            Kirigami.FormData.label: "Rainbow:"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "Rainbow width:"
            enabled: rainbowEnabledBox.checked && rainbowEnabledBox.enabled
            Slider {
                id: rainbowWidthSlider
                from: 50; to: 300; stepSize: 10
                value: cfg_rainbowWidth
                onMoved: cfg_rainbowWidth = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: rainbowWidthSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "100% is a real rainbow's width"; opacity: 0.6 }
        }

        RowLayout {
            Kirigami.FormData.label: "Rainbow size:"
            enabled: rainbowEnabledBox.checked && rainbowEnabledBox.enabled
            Slider {
                id: rainbowSizeSlider
                from: 40; to: 200; stepSize: 5
                value: cfg_rainbowSize
                onMoved: cfg_rainbowSize = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: rainbowSizeSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "how big the whole bow is"; opacity: 0.6 }
        }

        CheckBox {
            id: rainbowFixedBox
            Kirigami.FormData.label: "Rainbow position:"
            text: "Place it myself (otherwise it's opposite the sun, as a real one is)"
            enabled: rainbowEnabledBox.checked && rainbowEnabledBox.enabled
        }

        RowLayout {
            Kirigami.FormData.label: "Across:"
            enabled: rainbowEnabledBox.checked && rainbowEnabledBox.enabled && rainbowFixedBox.checked
            Slider {
                id: rainbowAcrossSlider
                from: 0; to: 100; stepSize: 1
                value: cfg_rainbowAcross
                onMoved: cfg_rainbowAcross = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: rainbowAcrossSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "left to right"; opacity: 0.6 }
        }

        RowLayout {
            Kirigami.FormData.label: "Centre height:"
            enabled: rainbowEnabledBox.checked && rainbowEnabledBox.enabled && rainbowFixedBox.checked
            Slider {
                id: rainbowHeightSlider
                from: 30; to: 160; stepSize: 1
                value: cfg_rainbowHeight
                onMoved: cfg_rainbowHeight = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: rainbowHeightSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "down the screen; over 100% gives a lower, flatter arc"; opacity: 0.6 }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Eclipses"
        }

        CheckBox {
            id: eclipsesEnabledBox
            text: "Solar and lunar eclipses as they happen where you are"
            Kirigami.FormData.label: "Eclipses:"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Heat shimmer"
        }

        CheckBox {
            id: heatShimmerEnabledBox
            text: "Heat shimmer low on the wallpaper on hot days (28 C+)"
            Kirigami.FormData.label: "Heat shimmer:"
            enabled: weatherEffectsCheckBox.checked
        }
    }

    Kirigami.FormLayout {
        // ---- Night sky ----
        Layout.fillWidth: true
        visible: effectTabs.currentIndex === 4

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Night"
        }

        RowLayout {
            Kirigami.FormData.label: "Darkness:"
            enabled: weatherEffectsCheckBox.checked
            Slider {
                id: nightDarkSlider
                from: 0; to: 95; stepSize: 5
                value: cfg_nightDarkness
                onMoved: cfg_nightDarkness = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: nightDarkSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
        }

        RowLayout {
            Kirigami.FormData.label: "Colour fades:"
            enabled: weatherEffectsCheckBox.checked
            Slider {
                id: nightColourSlider
                from: 0; to: 100; stepSize: 5
                value: cfg_nightColourFade
                onMoved: cfg_nightColourFade = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: nightColourSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
        }

        RowLayout {
            Kirigami.FormData.label: "Wallpaper blur:"
            enabled: weatherEffectsCheckBox.checked
            Slider {
                id: nightBlurSlider
                from: 0; to: 100; stepSize: 5
                value: cfg_nightBlur
                onMoved: cfg_nightBlur = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: nightBlurSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
        }

        RowLayout {
            Kirigami.FormData.label: "Icons dimmed:"
            enabled: weatherEffectsCheckBox.checked
            Slider {
                id: nightIconSlider
                from: 0; to: 80; stepSize: 5
                value: cfg_nightIconDim
                onMoved: cfg_nightIconDim = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: nightIconSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
        }

        ComboBox {
            id: nightCurveCombo
            Kirigami.FormData.label: "Gets dark:"
            enabled: weatherEffectsCheckBox.checked
            textRole: "text"
            valueRole: "value"
            model: [
                { text: "After sunset, like real twilight (about an hour)", value: "dusk" },
                { text: "Gradually, darkest around midnight", value: "midnight" }
            ]
            Component.onCompleted: currentIndex = (cfg_nightCurve === "midnight") ? 1 : 0
            onActivated: cfg_nightCurve = currentValue
        }

        CheckBox {
            id: moonlightBox
            text: "A bright moon on a clear night lightens it a little"
            enabled: weatherEffectsCheckBox.checked
        }

        Label {
            text: "With the Atmosphere wallpaper the night can be close to black, the picture goes soft (blur), and colour fades towards black and white with a faint blue-grey cast - at night you can't see colour. Icons dim a little; windows and panels don't. Over windows (the overlay without the wallpaper) it stays lighter so you can still work. \"Test night dimming\" shows it."
            wrapMode: Text.Wrap
            Layout.fillWidth: true
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Shooting stars"
        }

        CheckBox {
            id: meteorsEnabledBox
            text: "Shooting stars on dark clear nights, many more during meteor showers"
            Kirigami.FormData.label: "Shooting stars:"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "How many:"
            enabled: meteorsEnabledBox.checked && meteorsEnabledBox.enabled
            Slider {
                id: meteorAmountSlider
                from: 25; to: 300; stepSize: 25
                value: cfg_meteorAmount
                onMoved: cfg_meteorAmount = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: meteorAmountSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "of the usual rate (showers bring many more)"; opacity: 0.6 }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Planets"
        }

        CheckBox {
            id: planetsEnabledBox
            text: "Venus, Mars, Jupiter and Saturn where they really are"
            Kirigami.FormData.label: "Planets:"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Aurora"
        }

        CheckBox {
            id: auroraEnabledBox
            text: "Aurora when a geomagnetic storm reaches your latitude (live NOAA data)"
            Kirigami.FormData.label: "Aurora:"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "Brightness:"
            enabled: auroraEnabledBox.checked && auroraEnabledBox.enabled
            Slider {
                id: auroraStrengthSlider
                from: 25; to: 200; stepSize: 5
                value: cfg_auroraStrength
                onMoved: cfg_auroraStrength = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: auroraStrengthSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "when the northern lights are out"; opacity: 0.6 }
        }
    }

    Kirigami.FormLayout {
        // ---- Clouds & fog ----
        Layout.fillWidth: true
        visible: effectTabs.currentIndex === 5

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Clouds"
        }

        CheckBox {
            id: cloudsEnabledBox
            text: "Clouds drift across with the wind, as much as the forecast cover"
            Kirigami.FormData.label: "Clouds:"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "Cloud density:"
            enabled: cloudsEnabledBox.checked && cloudsEnabledBox.enabled
            Slider {
                id: cloudDensitySlider
                from: 20; to: 100; stepSize: 5
                value: cfg_cloudDensity
                onMoved: cfg_cloudDensity = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: cloudDensitySlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
        }

        ComboBox {
            id: cloudColourCombo
            Kirigami.FormData.label: "Cloud colour:"
            enabled: cloudsEnabledBox.checked && cloudsEnabledBox.enabled
            textRole: "text"
            valueRole: "value"
            model: [
                { text: "Natural - lit by the sun and moon, golden at sunrise and sunset", value: "natural" },
                { text: "White", value: "white" },
                { text: "Grey", value: "grey" },
                { text: "Dark (stormy)", value: "storm" }
            ]
            Component.onCompleted: {
                for (var j = 0; j < model.length; j++)
                    if (model[j].value === (cfg_cloudColour || "natural")) { currentIndex = j; break }
            }
            onActivated: cfg_cloudColour = currentValue
        }

        CheckBox {
            id: cloudShadowsEnabledBox
            text: "Cloud shadows pass over the wallpaper in sunshine (wallpaper)"
            Kirigami.FormData.label: "Cloud shadows:"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Overcast"
        }

        CheckBox {
            id: skyTintEnabledBox
            text: "Overcast days look grey and dim"
            Kirigami.FormData.label: "Overcast:"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Fog"
        }

        CheckBox {
            id: fogEnabledBox
            text: "Fog drifting across the desktop"
            Kirigami.FormData.label: "Fog:"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "Fog thickness:"
            enabled: fogEnabledBox.checked && fogEnabledBox.enabled
            Slider {
                id: fogDensitySlider
                from: 25; to: 200; stepSize: 5
                value: cfg_fogDensity
                onMoved: cfg_fogDensity = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: fogDensitySlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: ""; opacity: 0.6 }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Dew and steam"
        }

        CheckBox {
            id: dewEnabledBox
            text: "Morning dew on the glass after a clear, damp night"
            Kirigami.FormData.label: "Dew:"
            enabled: weatherEffectsCheckBox.checked
        }

        CheckBox {
            id: steamEnabledBox
            text: "Steam rising when the sun comes out after rain"
            Kirigami.FormData.label: "Steam:"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "Steam amount:"
            enabled: steamEnabledBox.checked && steamEnabledBox.enabled
            Slider {
                id: steamAmountSlider
                from: 25; to: 200; stepSize: 5
                value: cfg_steamAmount
                onMoved: cfg_steamAmount = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: steamAmountSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: ""; opacity: 0.6 }
        }
    }

    Kirigami.FormLayout {
        // ---- Storms ----
        Layout.fillWidth: true
        visible: effectTabs.currentIndex === 6

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Lightning"
        }

        CheckBox {
            id: lightningEnabledBox
            text: "Lightning flashes in thunderstorms"
            Kirigami.FormData.label: "Lightning:"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "Brightness:"
            enabled: lightningEnabledBox.checked && lightningEnabledBox.enabled
            Slider {
                id: lightningStrengthSlider
                from: 25; to: 150; stepSize: 5
                value: cfg_lightningStrength
                onMoved: cfg_lightningStrength = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: lightningStrengthSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
            Label { text: "bolt and flash"; opacity: 0.6 }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Wind"
        }

        CheckBox {
            id: windBlowEnabledBox
            text: "Strong wind blows snow off windows and rain sideways"
            Kirigami.FormData.label: "Wind:"
            enabled: weatherEffectsCheckBox.checked
        }

        CheckBox {
            id: windGustsBox
            text: "A breeze blows dust, seed fluff, twigs and leaves across (no rain or snow)"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Severe weather glow"
        }

        CheckBox {
            id: warningGlowEnabledBox
            text: "Red edge glow for severe weather"
            Kirigami.FormData.label: "Warnings:"
            enabled: weatherEffectsCheckBox.checked
        }

        RowLayout {
            Kirigami.FormData.label: "Glow width:"
            enabled: warningGlowEnabledBox.checked && warningGlowEnabledBox.enabled
            Slider {
                id: warnWidthSlider
                from: 10; to: 300; stepSize: 10
                value: cfg_warnWidth
                onMoved: cfg_warnWidth = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: warnWidthSlider.value + " px"; Layout.minimumWidth: Kirigami.Units.gridUnit * 3 }
        }

        RowLayout {
            Kirigami.FormData.label: "Glow strength:"
            enabled: warningGlowEnabledBox.checked && warningGlowEnabledBox.enabled
            Slider {
                id: warnStrengthSlider
                from: 10; to: 100; stepSize: 5
                value: cfg_warnStrength
                onMoved: cfg_warnStrength = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: warnStrengthSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 3 }
        }

        RowLayout {
            Kirigami.FormData.label: "Glow colour:"
            enabled: warningGlowEnabledBox.checked && warningGlowEnabledBox.enabled
            ComboBox {
                id: warnColourCombo
                textRole: "text"
                valueRole: "value"
                model: [ { text: "Red", value: "red" }, { text: "Amber", value: "amber" }, { text: "Yellow", value: "yellow" } ]
                Component.onCompleted: {
                    for (var j = 0; j < model.length; j++)
                        if (model[j].value === (cfg_warnColour || "red")) { currentIndex = j; break }
                }
                onActivated: cfg_warnColour = currentValue
            }
            CheckBox { id: warnPulseBox; text: "Pulse" }
        }
    }

    Kirigami.FormLayout {
        // ---- Wildlife & seasons ----
        Layout.fillWidth: true
        visible: effectTabs.currentIndex === 7

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Seasons"
        }

        CheckBox {
            id: seasonalEnabledBox
            text: "Autumn leaves, spring petals, summer-night fireflies"
            Kirigami.FormData.label: "Seasons:"
            enabled: weatherEffectsCheckBox.checked
        }

        ComboBox {
            id: leafSetCombo
            Kirigami.FormData.label: "Autumn leaves:"
            enabled: seasonalEnabledBox.checked && seasonalEnabledBox.enabled
            textRole: "text"
            valueRole: "value"
            model: [
                { text: "From your location", value: "auto" },
                { text: "UK and Europe (oak, sycamore, horse chestnut, beech, birch ...)", value: "uk" },
                { text: "USA (red oak, maples, sweetgum, tulip tree, sassafras ...)", value: "us" },
                { text: "Canada (sugar and red maple, aspen, paper birch ...)", value: "ca" }
            ]
            Component.onCompleted: {
                for (var j = 0; j < model.length; j++)
                    if (model[j].value === (cfg_leafSet || "auto")) { currentIndex = j; break }
            }
            onActivated: cfg_leafSet = currentValue
        }

        RowLayout {
            Kirigami.FormData.label: "Fireflies:"
            enabled: seasonalEnabledBox.checked && seasonalEnabledBox.enabled
            Slider {
                id: fireflySlider
                from: 5; to: 120; stepSize: 5
                value: cfg_fireflyCount
                onMoved: cfg_fireflyCount = value
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
            }
            Label { text: fireflySlider.value; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Birds"
        }

        CheckBox {
            id: birdsEnabledBox
            text: "Bird flocks at dawn and dusk, winter murmurations, summer swifts"
            Kirigami.FormData.label: "Birds:"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Bats"
        }

        CheckBox {
            id: batsEnabledBox
            text: "Bats at dusk on warm evenings"
            Kirigami.FormData.label: "Bats:"
            enabled: weatherEffectsCheckBox.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Butterflies and bees"
        }

        CheckBox {
            id: insectsEnabledBox
            text: "Butterflies and bees on warm sunny days"
            Kirigami.FormData.label: "Butterflies, bees:"
            enabled: weatherEffectsCheckBox.checked
        }
    }

    Kirigami.FormLayout {
        // ---- Holidays ----
        Layout.fillWidth: true
        visible: effectTabs.currentIndex === 8

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Celebrations"
        }

        CheckBox {
            id: fireworksEnabledBox
            text: "Fireworks on Bonfire Night, New Year, July 4th (US), Canada Day (CA)"
            Kirigami.FormData.label: "Fireworks:"
            enabled: weatherEffectsCheckBox.checked
        }

        CheckBox {
            id: holidayEnabledBox
            text: "Halloween evening glow; Christmas fairy lights and a sleigh on Christmas Eve"
            Kirigami.FormData.label: "Holidays:"
            enabled: weatherEffectsCheckBox.checked
        }
    }

    Kirigami.FormLayout {
        // ---- Wallpapers & alerts ----
        Layout.fillWidth: true
        visible: effectTabs.currentIndex === 9

        // not an Item: the layout ignores it (the page holds one content item)
        FileDialog {
            id: wallpaperDialog
            title: "Choose wallpaper image"
            fileMode: FileDialog.OpenFile
            nameFilters: ["Image files (*.jpg *.jpeg *.png *.webp)", "All files (*)"]

            onAccepted: {
                var path = selectedFile.toString()
                path = path.replace(/^file:\/\//, "")
            
                switch(currentWallpaperSelection) {
                    case 0: wallpaperMorningField.text = path; break
                    case 1: wallpaperAfternoonField.text = path; break
                    case 2: wallpaperEveningField.text = path; break
                    case 3: wallpaperNightField.text = path; break
                }
            }
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Notifications" }

        CheckBox {
            id: notifyEnabledBox
            text: "Show a notification popup for weather changes"
            Kirigami.FormData.label: "Notify:"
        }

        CheckBox { id: notifyRainSoonBox; text: "Rain or snow is coming"; enabled: notifyEnabledBox.checked }

        CheckBox { id: notifySevereBox; text: "Severe weather (thunder, storms, gales)"; enabled: notifyEnabledBox.checked }

        CheckBox { id: notifyFreezingBox; text: "It drops below freezing"; enabled: notifyEnabledBox.checked }

        CheckBox { id: notifyFogBox; text: "Fog"; enabled: notifyEnabledBox.checked }

        Label {
            text: "One popup when each starts (not again for 3 hours). Uses the normal Plasma notifications, so Do Not Disturb applies."
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Audio and tooltip"
        }

        CheckBox {
            id: soundEffectsCheckBox
            text: "Enable weather sounds"
            Kirigami.FormData.label: "Sounds:"
            // Disabled until sound files ship (contents/sounds/) - see TODO.md
            enabled: false
        }

        Label {
            text: "Ambient rain/wind sounds when conditions match - coming in a later version"
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        CheckBox {
            id: feelsLikeTooltipCheckBox
            text: "Show Feels Like temperature on hover"
            Kirigami.FormData.label: "Tooltip:"
            // a tooltip line, not a desktop effect - works with effects off
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Dynamic Wallpapers"
        }

        // === WALLPAPER EFFECTS ===
        CheckBox {
            id: wallpaperEffectsCheckBox
            text: "Enable dynamic wallpaper changes"
            Kirigami.FormData.label: "Wallpapers:"
            enabled: weatherEffectsCheckBox.checked
        }

        Label {
            text: "Automatically change wallpaper based on time of day and weather conditions"
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        CheckBox {
            id: useSunriseSunsetCheckBox
            text: "Use sunrise/sunset times (when available)"
            Kirigami.FormData.label: "Timing:"
            enabled: wallpaperEffectsCheckBox.checked && weatherEffectsCheckBox.checked
        }

        Label {
            text: "Use actual sunrise/sunset from weather data instead of fixed times"
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Wallpaper Images"
        }

        // === MORNING WALLPAPER ===
        TextField {
            id: wallpaperMorningField
            placeholderText: "/path/to/morning-wallpaper.jpg"
            Kirigami.FormData.label: "Morning:"
            enabled: wallpaperEffectsCheckBox.checked && weatherEffectsCheckBox.checked
        }

        Button {
            text: "Browse…"
            icon.name: "document-open"
            onClicked: {
                currentWallpaperSelection = 0
                wallpaperDialog.open()
            }
            enabled: wallpaperEffectsCheckBox.checked && weatherEffectsCheckBox.checked
        }

        // === AFTERNOON WALLPAPER ===
        TextField {
            id: wallpaperAfternoonField
            placeholderText: "/path/to/afternoon-wallpaper.jpg"
            Kirigami.FormData.label: "Afternoon:"
            enabled: wallpaperEffectsCheckBox.checked && weatherEffectsCheckBox.checked
        }

        Button {
            text: "Browse…"
            icon.name: "document-open"
            onClicked: {
                currentWallpaperSelection = 1
                wallpaperDialog.open()
            }
            enabled: wallpaperEffectsCheckBox.checked && weatherEffectsCheckBox.checked
        }

        // === EVENING WALLPAPER ===
        TextField {
            id: wallpaperEveningField
            placeholderText: "/path/to/evening-wallpaper.jpg"
            Kirigami.FormData.label: "Evening:"
            enabled: wallpaperEffectsCheckBox.checked && weatherEffectsCheckBox.checked
        }

        Button {
            text: "Browse…"
            icon.name: "document-open"
            onClicked: {
                currentWallpaperSelection = 2
                wallpaperDialog.open()
            }
            enabled: wallpaperEffectsCheckBox.checked && weatherEffectsCheckBox.checked
        }

        // === NIGHT WALLPAPER ===
        TextField {
            id: wallpaperNightField
            placeholderText: "/path/to/night-wallpaper.jpg"
            Kirigami.FormData.label: "Night:"
            enabled: wallpaperEffectsCheckBox.checked && weatherEffectsCheckBox.checked
        }

        Button {
            text: "Browse…"
            icon.name: "document-open"
            onClicked: {
                currentWallpaperSelection = 3
                wallpaperDialog.open()
            }
            enabled: wallpaperEffectsCheckBox.checked && weatherEffectsCheckBox.checked
        }

        Label {
            text: "Leave wallpaper paths empty to disable automatic wallpaper changes\nWallpapers will be brightness-adjusted based on time and weather"
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }
    }

    }
}