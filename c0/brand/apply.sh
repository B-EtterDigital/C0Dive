#!/bin/sh
# Puts the C0dive name into a build tree. Usage: c0/brand/apply.sh <tree>
# It runs on a copy of the branch, so no brand line is patch debt and none can conflict on a pull.
# It stops when an expected string is gone, or when upstream shows its name in a new visible place.
set -eu
tree=${1:?usage: apply.sh <tree>}
cd "$tree"
[ ! -e .git ] || { echo "refusing to brand a git checkout; pass an exported copy" >&2; exit 2; }

brand() { # <file> <expected number of lines>
  found=$(grep -c 'DeskDive' "$1" || true)
  if [ "$found" -ne "$2" ]; then
    echo "brand: $1 has $found lines with the upstream name, expected $2. Read them, then update this script." >&2
    exit 1
  fi
  sed -i 's/DeskDive/C0dive/g' "$1"
}

brand src/i18n/catalog.rs 28
brand src/ui_copy.rs 1

# One visible line each, next to names the program looks itself up by (window classes), which must stay.
line() { # <file> <old> <new>
  grep -qF "$2" "$1" || { echo "brand: '$2' is gone from $1" >&2; exit 1; }
  OLD="$2" NEW="$3" awk '{ i = index($0, ENVIRON["OLD"]); if (i) $0 = substr($0, 1, i - 1) ENVIRON["NEW"] substr($0, i + length(ENVIRON["OLD"])); print }' "$1" > "$1.c0" && mv "$1.c0" "$1"
  grep -qF "$3" "$1" || { echo "brand: '$3' did not land in $1" >&2; exit 1; }
}
line src/tray/linux.rs 'format!("DeskDive ·' 'format!("C0dive ·'
line src/desktop/macos.rs 'for the app running DeskDive in' 'for the app running C0dive in'
line build.rs 'VALUE \"FileDescription\", \"DeskDive\\0\"' 'VALUE \"FileDescription\", \"C0dive, based on DeskDive\\0\"'
# The card asks a person, not an engineer (English and German; the other languages keep upstream's words).
line src/i18n/catalog.rs '"Click ({button} x{count})"' '"Click on"'
line src/i18n/catalog.rs '"Klick ({button} x{count})"' '"Klick auf"'
line src/i18n/catalog.rs '"Click Confirm physically"' '"Click Confirm yourself"'
line src/i18n/catalog.rs '"Bestätigen physisch anklicken"' '"Klick selbst auf Bestätigen"'
echo "branded $tree"
