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


    Kirigami.FormLayout {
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
                { text: "Test windy snow", value: "windy" }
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

        Label {
            text: "Preview an effect on the desktop without waiting for real weather. Set back to Off when finished."
            wrapMode: Text.Wrap
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Visual Effects"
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


        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "More effects" }
        CheckBox {
            id: fogEnabledBox
            text: "Fog drifting across the desktop"
            Kirigami.FormData.label: "Fog:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: frostEnabledBox
            text: "Frost creeps in from the screen edges when it's freezing"
            Kirigami.FormData.label: "Frosted edges:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: lightningEnabledBox
            text: "Lightning flashes in thunderstorms"
            Kirigami.FormData.label: "Lightning:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: sunEffectsEnabledBox
            text: "Sun beams, sunrise / sunset glow"
            Kirigami.FormData.label: "Sun:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: skyTintEnabledBox
            text: "Overcast days look grey and dim"
            Kirigami.FormData.label: "Overcast:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: moonStarsEnabledBox
            text: "Moon (real phase) and stars on clear nights"
            Kirigami.FormData.label: "Night sky:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: seasonalEnabledBox
            text: "Autumn leaves, spring petals, summer-night fireflies"
            Kirigami.FormData.label: "Seasons:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: warningGlowEnabledBox
            text: "Red edge glow for severe weather"
            Kirigami.FormData.label: "Warnings:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: rainSoonEnabledBox
            text: "Faint mist when rain or snow is on its way"
            Kirigami.FormData.label: "Rain coming:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: windBlowEnabledBox
            text: "Strong wind blows snow off windows and rain sideways"
            Kirigami.FormData.label: "Wind:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: windowDripsEnabledBox
            text: "Water drips from the bottoms of windows after rain"
            Kirigami.FormData.label: "Drips:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: iciclesEnabledBox
            text: "Icicles grow under windows when it freezes after rain/snow"
            Kirigami.FormData.label: "Icicles:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: puddlesEnabledBox
            text: "Puddles with ripples along the bottom of the screen"
            Kirigami.FormData.label: "Puddles:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: windowShadowsEnabledBox
            text: "Windows cast shadows on the wallpaper in sunshine (wallpaper plugin)"
            Kirigami.FormData.label: "Shadows:"
            enabled: weatherEffectsCheckBox.checked
        }
        CheckBox {
            id: musicReactEnabledBox
            text: "Rain on glass pulses with the bass when Global Player is playing"
            Kirigami.FormData.label: "Music:"
            enabled: weatherEffectsCheckBox.checked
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
