#!/bin/bash
# Adds real dinner photos to the iPhone app as built-in images.
#
# Usage: scripts/add-dinner-photos.sh <folder>
#   The folder holds one photo per dinner, named by the dinner's id, for example
#   fajitas.jpg, beef-tacos.heic, turkey-chili.png. The ids are listed in research/PHOTO-PLAN-2026-11-19.md.
#
# Each photo is checked against the pilot's dinner ids, converted to JPEG, scaled to 1200 px on its
# long side, and written to ios/PantryPlan/Assets.xcassets/dinner-<id>.imageset. Existing photos for the
# same dinner are replaced. Nothing is uploaded anywhere; it only changes files in this project.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC="${1:?Give the folder that holds the photos}"
ASSETS="ios/PantryPlan/Assets.xcassets"
IDS=$(grep -oE 'recipe\("[a-z-]+"' ios/PantryPlan/Core/SundayPilot.swift | sed -E 's/recipe\("//; s/"//')

added=0; skipped=0
shopt -s nullglob nocaseglob
for photo in "$SRC"/*.{jpg,jpeg,heic,png}; do
  name=$(basename "$photo"); id="${name%.*}"; id="${id#dinner-}"; id=$(echo "$id" | tr '[:upper:]' '[:lower:]')
  if ! echo "$IDS" | grep -qx "$id"; then
    echo "skipped $name: no dinner with the id \"$id\""; skipped=$((skipped + 1)); continue
  fi
  set_dir="$ASSETS/dinner-$id.imageset"
  rm -rf "$set_dir"; mkdir -p "$set_dir"
  sips -s format jpeg -s formatOptions 82 -Z 1200 "$photo" --out "$set_dir/dinner-$id.jpg" >/dev/null
  cat > "$set_dir/Contents.json" <<JSON
{
  "images" : [ { "filename" : "dinner-$id.jpg", "idiom" : "universal" } ],
  "info" : { "author" : "xcode", "version" : 1 }
}
JSON
  echo "added $id"; added=$((added + 1))
done
echo "$added added, $skipped skipped. Missing dinners keep their drawing."
for id in $IDS; do [ -d "$ASSETS/dinner-$id.imageset" ] || echo "  still needs a photo: $id"; done
