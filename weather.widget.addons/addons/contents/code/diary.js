// Belongs in ...contents/code/diary.js - Weather diary logging functions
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
 * along with this program.  If not, see <http: //www.gnu.org/licenses/>.
 */
.pragma library

// Helper function to get short day name
function getShortDay(date) {
    var days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    return days[date.getDay()]
}

// Helper function to get full day name
function getFullDay(date) {
    var days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    return days[date.getDay()]
}

// Helper function to get short month name
function getShortMonth(date) {
    var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    return months[date.getMonth()]
}

// Helper function to get full month name
function getFullMonth(date) {
    var months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    return months[date.getMonth()]
}

// Helper function to pad numbers
function pad(num) {
    return (num < 10 ? "0" : "") + num
}

// Quote text for the shell (single quotes, safe for any content)
function shQuote(text) {
    return "'" + String(text).replace(/'/g, "'\\''") + "'"
}

// Quote a file path for the shell, keeping ~ and $HOME working (they don't expand
// inside single quotes)
function shPath(path) {
    var p = String(path)
    if (p === "~" || p === "$HOME") return '"$HOME"'
    if (p.indexOf("~/") === 0) return '"$HOME"/' + shQuote(p.substring(2))
    if (p.indexOf("$HOME/") === 0) return '"$HOME"/' + shQuote(p.substring(6))
    return shQuote(p)
}

function openLogFile(logPath, editorType, customEditor, executable) {
    if (!executable) {
        console.error("diary.js: openLogFile - executable is null!")
        return
    }

    var filePath = logPath
    if (!filePath || filePath === "" || filePath === "/tmp") {
        filePath = "$HOME/weather_diary.txt"
    }

    var editor = "kate"

    if (editorType === 1)      editor = "pluma"
        else if (editorType === 2) editor = customEditor

            // short wait so a "Save & open" entry is in the file before the editor reads it
            var cmd = "(sleep 0.5; " + editor + " " + shPath(filePath) + ") &"
            console.log("Opening diary log:", cmd)

            try {
                executable.exec(cmd)
                console.log("diary.js: Opened log file in " + editor)
            } catch (e) {
                console.error("diary.js: Error opening log file:", e.message)
            }
}

function appendWeather(weatherData, notes, executable, logPath, layoutType) {
    console.log("diary.js: Weather:", JSON.stringify(weatherData))
    console.log("diary.js: appendWeather called")
    console.log("diary.js: logPath =", logPath)
    console.log("diary.js: notes =", notes)
    console.log("diary.js: weatherData =", JSON.stringify(weatherData))
    console.log("Layout:", layoutType)

    if (!executable) {
        console.error("diary.js: executable is null!")
        return
    }

    // Determine file path
    var filePath = logPath
    if (!filePath || filePath === "" || filePath === "/tmp") {
        filePath = "$HOME/weather_diary.txt"
    }

    console.log("diary.js: Writing to:", filePath)


    // Get current date/time
    var now = new Date()
    var day = now.getDate()
    var year = now.getFullYear()
    var hours = pad(now.getHours())
    var minutes = pad(now.getMinutes())

    // Format date strings for different layouts
    var dateShort = getShortDay(now) + ", " + day + " " + getShortMonth(now) + " " + year
    var dateFull = getFullDay(now) + ", " + day + " " + getFullMonth(now) + " " + year
    var dateAlt = getShortDay(now) + ", " + getFullMonth(now) + " " + day + ", " + year

    // Get weather condition - handle if missing or empty
    var condition = weatherData.condition || ""
    var hasCondition = condition && condition.trim() !== ""

    // Estimate dew point and damp-air category from temperature + relative humidity.
    // This is a weather indicator, not a measurement of damp inside the home.
    var tempC = Number(weatherData.temperature)
    var humidity = Number(weatherData.humidity)
    var dewPointText = ""
    var dampText = ""
    if (isFinite(tempC) && isFinite(humidity) && humidity > 0 && humidity <= 100) {
        var gamma = Math.log(humidity / 100) + (17.62 * tempC) / (243.12 + tempC)
        var dewPoint = (243.12 * gamma) / (17.62 - gamma)
        dewPointText = dewPoint.toFixed(1) + "°C"
        dampText = humidity >= 90 ? "Very high" : humidity >= 80 ? "High" : humidity >= 65 ? "Moderate" : "Low"
    }

    // Indoors, from the room sensor (if there is one)
    var roomText = ""
    if (weatherData.roomTemperature !== undefined && isFinite(Number(weatherData.roomTemperature))) {
        roomText = Number(weatherData.roomTemperature).toFixed(1) + "°C"
        if (weatherData.roomHumidity !== undefined) roomText += ", humidity " + Math.round(weatherData.roomHumidity) + "%"
    }

    // Build entry based on layout type
    var entry = ""

    if (layoutType === 0) {
        // LEGACY FORMAT - Original style
        entry = "\n" + dateShort + " - " + hours + ":" + minutes + "\n"
        if (hasCondition) {
            entry += "Weather: " + condition + "\n"
        }
        entry += "Temperature: " + weatherData.temperature + "°\n"
        entry += "Humidity: " + weatherData.humidity + "%\n"
        if (dewPointText) entry += "Dew point: " + dewPointText + "\nDamp-air level: " + dampText + "\n"
        entry += "Pressure: " + weatherData.pressureHpa + " hPa\n"
        if (roomText) entry += "Room: " + roomText + "\n"
        if (notes && notes.trim() !== "") {
            entry += "\nNotes: " + notes.trim() + "\n"
        }

    } else if (layoutType === 1) {
        // COMPACT FORMAT - Single line
        entry = dateShort + " - " + hours + ":" + minutes + "\n"
        if (hasCondition) {
            entry += " - Weather: " + condition
        }
        entry += "\n"
        entry += "Temperature: " + weatherData.temperature + "° - Humidity: " + weatherData.humidity + "% - " + (dewPointText ? "Dew point: " + dewPointText + " - Damp-air level: " + dampText + " - " : "") + "Pressure: " + weatherData.pressureHpa + " hPa" + (roomText ? " - Room: " + roomText : "") + "\n"
        if (notes && notes.trim() !== "") {
            entry += "\nNotes: " + notes.trim() + "\n"
        }

    } else if (layoutType === 2) {
        // DETAILED FORMAT - Full day name
        entry = dateFull + " - " + hours + ":" + minutes + "\n"
        if (hasCondition) {
            entry += " - Weather: " + condition
        }
        entry += "\n"
        entry += "Temperature: " + weatherData.temperature + "° - Humidity: " + weatherData.humidity + "% - " + (dewPointText ? "Dew point: " + dewPointText + " - Damp-air level: " + dampText + " - " : "") + "Pressure: " + weatherData.pressureHpa + " hPa" + (roomText ? " - Room: " + roomText : "") + "\n"
        if (notes && notes.trim() !== "") {
            entry += "\nNotes: " + notes.trim() + "\n"
        }

    } else if (layoutType === 3) {
        // MARKDOWN FORMAT - Bullet points
        entry = "\n" + dateShort + " " + hours + ":" + minutes + "\n"
        if (hasCondition) {
            entry += "* Weather: " + condition + "\n"
        }
        entry += "* Temperature: " + weatherData.temperature + "°\n"
        entry += "* Humidity: " + weatherData.humidity + "%\n"
        if (dewPointText) entry += "* Dew point: " + dewPointText + "\n* Damp-air level: " + dampText + "\n"
        entry += "* Pressure: " + weatherData.pressureHpa + " hPa\n"
        if (roomText) entry += "* Room: " + roomText + "\n"
        if (notes && notes.trim() !== "") {
            entry += "\nNotes: " + notes.trim() + "\n"
        }

    } else {
        // ALTERNATIVE DATE FORMAT - Month name first
        entry = "\n" + dateAlt + " - " + hours + ":" + minutes + "\n"
        if (hasCondition) {
            entry += "Weather: " + condition + "\n"
        }
        entry += "Temperature: " + weatherData.temperature + "°\n"
        entry += "Humidity: " + weatherData.humidity + "%\n"
        if (dewPointText) entry += "Dew point: " + dewPointText + "\nDamp-air level: " + dampText + "\n"
        entry += "Pressure: " + weatherData.pressureHpa + " hPa\n"
        if (roomText) entry += "Room: " + roomText + "\n"
        if (notes && notes.trim() !== "") {
            entry += "\nNotes: " + notes.trim() + "\n"
        }
    }

    console.log("diary.js: Entry to write:", entry)

    // One command, so the folder and header always exist before the entry is added.
    // APPEND ONLY - never overwrites: the header is written only when the file is new.
    var header = "# Weather Diary Log\n# Created: " + new Date().toISOString() + "\n\n"
    var cmd = "f=" + shPath(filePath) + "; mkdir -p \"$(dirname \"$f\")\" && "
            + "{ [ -f \"$f\" ] || printf '%s' " + shQuote(header) + " > \"$f\"; } && "
            + "printf '%s\\n' " + shQuote(entry) + " >> \"$f\""
    console.log("diary.js: Executing APPEND command (>>)")
    console.log("diary.js: This will NEVER overwrite existing log entries")

    try {
        executable.exec(cmd)
        console.log("diary.js: Entry appended successfully to log file")
        console.log("diary.js: Your previous entries are safe and preserved")
    } catch (e) {
        console.error("diary.js: Error executing command:", e.message)
    }
}
