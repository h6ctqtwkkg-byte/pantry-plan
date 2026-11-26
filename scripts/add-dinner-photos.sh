#!/bin/bash
# Adds real dinner photos to the iPhone app as built-in images.
#
# Usage: scripts/add-dinner-photos.sh <folder>
#   The folder holds one photo per dinner, named by the dinner's id, for example
#   fajitas.jpg, beef-tacos.heic, tuna-melts.png. The script lists ids still missing photos.
#
# Each photo is checked against the pilot's dinner ids, converted to JPEG, scaled to 1200 px on its
# long side, and written to ios/PantryPlan/Assets.xcassets/dinner-<id>.imageset. Existing photos for the
# same dinner are replaced. Nothing is uploaded anywhere; it only changes files in this project.
set -euo pipefail
SRC=$(cd -- "${1:?Give the folder that holds the photos}" && pwd -P)
cd "$(dirname "$0")/.."
ASSETS="ios/PantryPlan/Assets.xcassets"
IDS=$(
  sed -nE 's/^[[:space:]]*recipe\("([a-z0-9-]+)",.*/\1/p' ios/PantryPlan/Core/SundayPilot.swift
  sed -nE 's/^[[:space:]]*\.init\("([a-z0-9-]+)",.*/\1/p' ios/PantryPlan/Core/ExtraSampleDinners.swift
)
staging=$(mktemp -d "${TMPDIR:-/tmp}/pantry-plan-dinner-photos.XXXXXXXX")
trap 'rm -rf -- "$staging"' EXIT

added=0; skipped=0
shopt -s nullglob nocaseglob
for photo in "$SRC"/*.{jpg,jpeg,heic,png}; do
  name=$(basename "$photo"); id="${name%.*}"; id="${id#dinner-}"; id=$(echo "$id" | tr '[:upper:]' '[:lower:]')
  if ! grep -Fqx -- "$id" <<< "$IDS"; then
    echo "skipped $name: no dinner with the id \"$id\""; skipped=$((skipped + 1)); continue
  fi
  if ! sips -s format jpeg -s formatOptions 82 -Z 1200 "$photo" --out "$staging/dinner-$id.jpg" >/dev/null; then
    echo "skipped $name: could not convert the photo"; skipped=$((skipped + 1)); continue
  fi
  cat > "$staging/Contents.json" <<JSON
{
  "images" : [ { "filename" : "dinner-$id.jpg", "idiom" : "universal" } ],
  "info" : { "author" : "xcode", "version" : 1 }
}
JSON
  set_dir="$ASSETS/dinner-$id.imageset"
  mkdir -p "$set_dir"
  mv "$staging/dinner-$id.jpg" "$staging/Contents.json" "$set_dir/"
  echo "added $id"; added=$((added + 1))
done
echo "$added added, $skipped skipped. Missing dinners keep their drawing."
for id in $IDS; do [ -d "$ASSETS/dinner-$id.imageset" ] || echo "  still needs a photo: $id"; done
