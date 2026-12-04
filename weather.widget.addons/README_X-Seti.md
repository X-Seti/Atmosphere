# Atmosphere Weather - X-Seti (Mooheda)

See the main [README](../README.md) for features, install, update and uninstall, and
[TODO](../TODO.md) for what's still to do.

## Quick start

```bash
./install-addon.sh     # install / reinstall (backs up the current widget)
./update.sh            # after git pull or local edits
./verify-addon.sh      # check the install
./uninstall-addon.sh   # restore backup or remove
```

`addons/` is the complete widget (plugin id `org.mooheda.atmosphere`, "Atmosphere Weather").
It installs alongside any stock Weather Widget Plus; an older Atmosphere install under the old
id `weather.widget.plus` is moved over automatically (`migrate-old-id.sh`), keeping its settings.

## Stock widget note

The KDE Store version of Weather Widget Plus has two commented-out debug lines using ES6
backtick template literals that QML's parser rejects even in comments
(`Expected token ':' at main.qml:403`). The copy in `addons/` doesn't have them, so this only
matters if you run the stock widget on its own:

```bash
sed -i '/`.*\${.*}`/d' ~/.local/share/plasma/plasmoids/weather.widget.plus/contents/ui/main.qml
```

## Credits
Based on https://github.com/tully-t/weather-widget-plus and https://github.com/blackadderkate/weather-widget-2.
X-Seti (Mooheda) (2025-2026).
