#!/usr/bin/env bash
set -euo pipefail
ref=$1
output=$2
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/game"
git archive "$ref" | tar -x -C "$work/game"
# CI uses the same Windows settings even for tags that only shipped a Web preset.
cp .github/windows.cfg "$work/game/export_presets.cfg"
cd "$work"

download() {
  curl -fsSL --retry 3 "https://github.com/godotengine/godot/releases/download/4.8-stable/$1" -o "$1"
  echo "$2  $1" | sha256sum --check
}

editor=Godot_v4.8-stable_linux.x86_64
templates=Godot_v4.8-stable_export_templates.tpz
download "$editor.zip" df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
unzip -q "$editor.zip" "$editor"
chmod +x "$editor"
download "$templates" b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78
export XDG_DATA_HOME="$work/data"
dest="$XDG_DATA_HOME/godot/export_templates/4.8.stable"
mkdir -p "$dest"
unzip -qj "$templates" templates/windows_release_x86_64.exe templates/version.txt -d "$dest"

cd game
godot() {
  timeout 180 "$work/$editor" --headless "$@" 2>&1 | tee "$work/godot.log"
  if grep -q 'ERROR:' "$work/godot.log"; then exit 1; fi
}
godot --import
for test in tests/*_test.gd; do
  godot --script "res://$test"
done
godot --export-release "Windows Desktop" "$output"
test -s "$output"
test ! -e "${output%.exe}.pck"
file "$output" | grep 'PE32+.*x86-64'
# Godot appends the GDPC magic to the embedded pack.
test "$(tail -c 4 "$output")" = GDPC
# Inspect Windows resources separately from the embedded game pack.
objcopy -O binary --only-section=.rsrc "$output" "$work/icons.bin"
godot --script res://tools/check_icon.gd -- "$work/icons.bin"
sha256sum "$output"
