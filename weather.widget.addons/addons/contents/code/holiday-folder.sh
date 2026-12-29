#!/bin/sh
# X-Seti - Dec 2026 - Atmosphere: your own holiday pictures
#   holiday-folder.sh make      make the folders, with a note and examples to start from
#   holiday-folder.sh list      print the pictures there are: folder/file, one a line
# Kept outside the widget, so an update or reinstall never touches it.
D="${XDG_DATA_HOME:-$HOME/.local/share}/atmosphere/holidays"
HERE="$(cd "$(dirname "$0")" && pwd)"
case "$1" in
make)
    for h in christmas lunar valentine patrick holi easter eid halloween diwali hanukkah mydates any examples; do mkdir -p "$D/$h"; done
    cp -n "$HERE/../ui/effects/holidays/"*.svg "$D/examples/" 2>/dev/null
    [ -f "$D/README.txt" ] || cat > "$D/README.txt" <<'EOF'
Your own holiday pictures for Atmosphere
========================================

Put pictures in the folder of the holiday they are for, then choose
Settings > Seasonal Holidays > Style: My own pictures.

  christmas  lunar (Chinese New Year)  valentine  patrick  holi  easter
  eid  halloween  diwali  hanukkah
  mydates    your own dates (birthdays ...)
  any        used for every holiday whose own folder is empty

Pictures
  - PNG, SVG or WebP, with a see-through background
  - square is best: 512 x 512
  - let the shape fill the picture and touch the top in the middle: the string is tied there
  - as many as you like; they take turns, in name order (01-star.png, 02-bell.png ...)
  - one whose name starts with "fall" is only used for the shapes that drift down

The little lights find the edge of your picture by themselves: they need the see-through background.
"examples" has Atmosphere's own drawings to copy and change (Inkscape opens them). Nothing in there is shown.
New or changed pictures show up within a minute.
EOF
    printf '%s\n' "$D"
    ;;
list)
    [ -d "$D" ] && cd "$D" && printf '%s\n' "$D" && find . -mindepth 2 -maxdepth 2 -type f \( -iname '*.png' -o -iname '*.svg' -o -iname '*.webp' \) ! -path './examples/*' -printf '%P %T@\n' | sort
    ;;
esac
