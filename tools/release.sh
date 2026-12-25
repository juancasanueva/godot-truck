#!/bin/bash
#
# release.sh — build the Linux, Windows and macOS packages of Runaway Rind.
#
# Builds the committed state of HEAD in a checkout of its own, so changes that
# are not committed never ship. The Mac app is signed and notarized by
# tools/release-macos.sh. Nothing is published: tagging and uploading stay
# separate steps.
#
# Usage:
#   tools/release.sh              all three packages
#   tools/release.sh --unsigned   without the Mac package, to try a build
#                                 without Apple credentials
#
# Environment:
#   GODOT            Godot editor, default
#                    /Applications/Godot.app/Contents/MacOS/Godot
#   ASC_KEY_PATH, ASC_KEY_ID, ASC_ISSUER_ID, SIGN_IDENTITY
#                    see tools/release-macos.sh. The first three are required
#                    unless --unsigned is given.
#
# Everything goes to build/, which git ignores. The checkout, its imported
# assets and the export templates stay there, so only the first run takes
# long (about 12 minutes of import and a 1.3 GB download).
#
# Output:
#   build/v<VERSION>/ with the packages and SHA256SUMS.txt, or
#   build/v<VERSION>-unsigned/ with --unsigned. It replaces an earlier build of
#   the same version, but only once every step has passed. The version comes
#   from config/version in project.godot.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
BUILD="$ROOT/build"
SRC="$BUILD/src"
OUT="$BUILD/export"
# Files the game reads as they are. Godot only packs them because the export
# presets name them, and a build without them starts but is broken. Keep this
# list the same as include_filter in export_presets.cfg.
RAW=(LICENSE view/fonts/OFL.txt scenery/mountains/massif.bin)

fail() {
	echo "error: $*" >&2
	exit 1
}

# Godot with a home of its own, away from the settings and saves of the user.
godot() {
	HOME="$BUILD/home" "$GODOT" --headless "$@"
}

# Downloads the official export templates once and checks them.
fetch_templates() {
	local dir="$1" url="https://github.com/godotengine/godot-builds/releases/download/$2"
	local name="Godot_v$2_export_templates.tpz"
	[ -f "$dir/version.txt" ] && return
	echo "==> download export templates $2"
	mkdir -p "$BUILD/download" "$dir"
	(
		cd "$BUILD/download"
		curl -fsSL -o SHA512-SUMS.txt "$url/SHA512-SUMS.txt"
		grep " $name\$" SHA512-SUMS.txt >wanted.txt
		# A download that was cut off goes on where it stopped.
		shasum -a 512 -c wanted.txt 2>/dev/null || {
			# 22 is an answer like "nothing left to send", which leaves the checksum to decide.
			curl -fL --progress-bar -C - -o "$name" "$url/$name" || [ $? -eq 22 ] || exit 1
			# A damaged file has to go, or the next run would only resume it.
			shasum -a 512 -c wanted.txt || { rm -f "$name"; false; }
		}
	) || fail "the export templates could not be downloaded or are damaged; see $BUILD/download"
	# version.txt goes last: it marks the folder as complete.
	unzip -qoj "$BUILD/download/$name" 'templates/macos.zip' 'templates/linux_*.x86_64' \
		'templates/windows_*_x86_64*.exe' 'templates/icudt_godot.dat' -d "$dir"
	unzip -qoj "$BUILD/download/$name" 'templates/version.txt' -d "$dir"
	rm "$BUILD/download/$name"
}

export_build() {
	local preset="$1" target="$2"
	echo "==> export $preset"
	mkdir -p "$(dirname "$target")"
	godot --path "$SRC" --export-release "$preset" "$target" >"$OUT/$preset.log" 2>&1 ||
		fail "the export failed; see $OUT/$preset.log"
	[ -e "$target" ] || fail "the export wrote nothing; see $OUT/$preset.log"
}

# --- inputs ---------------------------------------------------------------

SIGNED=1
[ $# -le 1 ] || fail "too many arguments; see --help"
case "${1:-}" in
"") ;;
--unsigned) SIGNED="" ;;
*)
	sed -n '3,/^$/p' "$0" | sed 's/^# \{0,1\}//'
	case "$1" in -h | --help) exit 0 ;; *) exit 1 ;; esac
	;;
esac
[ -x "$GODOT" ] || fail "Godot not found at $GODOT; set GODOT"
if [ -n "$SIGNED" ]; then
	for name in ASC_KEY_PATH ASC_KEY_ID ASC_ISSUER_ID; do
		[ -n "${!name:-}" ] || fail "$name is not set; use --unsigned to build without the Mac package"
	done
	[ -f "$ASC_KEY_PATH" ] || fail "ASC_KEY_PATH does not point to a file"
fi
[ -z "$(git -C "$ROOT" status --porcelain)" ] || echo "note: changes that are not committed are left out" >&2

COMMIT="$(git -C "$ROOT" rev-parse HEAD)"
VERSION="$(git -C "$ROOT" show HEAD:project.godot | sed -n 's/^config\/version="\(.*\)"$/\1/p')"
[ -n "$VERSION" ] || fail "project.godot has no config/version"
# 4.8.stable.official.6b1d9928d -> 4.8.stable, and 4.8-stable for downloads.
ENGINE="$("$GODOT" --version | sed 's/\.official.*//')"
RELEASE="${ENGINE%.*}-${ENGINE##*.}"
RESULT="$BUILD/v$VERSION"
# A trial build never takes the place of a signed one.
[ -n "$SIGNED" ] || RESULT="$RESULT-unsigned"
# The packages are made here, and replace those in RESULT at the very end.
PACKAGES="$OUT/packages"

# --- a clean checkout -----------------------------------------------------

echo "==> Runaway Rind $VERSION, commit ${COMMIT:0:7}, Godot $ENGINE"
mkdir -p "$BUILD"
# Keeps the editor from importing what is in here.
touch "$BUILD/.gdignore"
fetch_templates "$BUILD/home/Library/Application Support/Godot/export_templates/$ENGINE" "$RELEASE"
[ -d "$SRC/.git" ] || git clone -q --no-checkout "$ROOT" "$SRC"
git -C "$SRC" fetch -q origin "$COMMIT"
git -C "$SRC" checkout -q --force --detach "$COMMIT"
# Leaves .godot alone, because git ignores it: that is where the imports are.
git -C "$SRC" clean -qfd

echo "==> import"
godot --path "$SRC" --import >"$BUILD/import.log" 2>&1 || fail "the import failed; see $BUILD/import.log"
[ -z "$(git -C "$SRC" status --porcelain)" ] || fail "the import changed files in $SRC; commit them first"

# --- export ---------------------------------------------------------------

rm -rf "$OUT"
mkdir -p "$OUT/extra" "$PACKAGES"
LINUX="$OUT/linux/Runaway-Rind"
WINDOWS="$OUT/windows/Runaway-Rind"
MACOS="$OUT/macos"
export_build "Linux" "$LINUX/Runaway-Rind.x86_64"
export_build "Windows Desktop" "$WINDOWS/Runaway-Rind.exe"
[ -z "$SIGNED" ] || export_build "macOS" "$MACOS/Runaway Rind.app"

echo "==> check the pack"
PACK="$LINUX/Runaway-Rind.pck"
cmp "$PACK" "$WINDOWS/Runaway-Rind.pck" || fail "the Windows pack differs"
[ -z "$SIGNED" ] || cmp "$PACK" "$MACOS/Runaway Rind.app/Contents/Resources/Runaway Rind.pck" || fail "the Mac pack differs"
cat >"$OUT/look.gd" <<'GD'
extends SceneTree
func _init() -> void:
	for path in OS.get_cmdline_user_args():
		print("packed ", FileAccess.get_sha256("res://" + path), "  ", path)
	quit()
GD
(cd "$SRC" && shasum -a 256 "${RAW[@]}" | sed 's/^/packed /') >"$OUT/wanted.txt"
(cd "$OUT" && godot --main-pack "$PACK" -s "$OUT/look.gd" -- "${RAW[@]}") >"$OUT/look.log" 2>&1 ||
	fail "the pack could not be opened; see $OUT/look.log"
grep '^packed ' "$OUT/look.log" >"$OUT/packed.txt" || fail "the pack could not be read; see $OUT/look.log"
diff "$OUT/wanted.txt" "$OUT/packed.txt" || fail "files are missing in the pack; see include_filter in export_presets.cfg"

# --- package --------------------------------------------------------------

echo "==> package"
cp "$SRC/LICENSE" "$OUT/extra/LICENSE.txt"
cp "$SRC/view/fonts/OFL.txt" "$OUT/extra/Barlow-Condensed-OFL.txt"
for name in LICENSE COPYRIGHT; do
	curl -fsSL -o "$OUT/extra/Godot-$name.txt" "https://raw.githubusercontent.com/godotengine/godot/$RELEASE/$name.txt"
done
# The controls are the part of the README from its table to the first tips.
for mark in '^| | Keyboard' '^On your first drives'; do
	grep -q "$mark" "$SRC/README.md" || fail "README.md has no line with '$mark', which marks the controls"
done
{
	printf '# Runaway Rind\n\n'
	awk '/^\| \| Keyboard/ { on = 1 } /^On your first drives/ { on = 0 } on' "$SRC/README.md"
} >"$OUT/extra/Controls.md"

for dir in "$LINUX" "$WINDOWS" ${SIGNED:+"$MACOS"}; do
	cp "$OUT/extra/"* "$dir/"
done
COPYFILE_DISABLE=1 tar --no-xattrs --uid 0 --gid 0 --uname root --gname root -C "$OUT/linux" \
	-czf "$PACKAGES/Runaway-Rind-v$VERSION-linux-x86_64.tar.gz" Runaway-Rind
(cd "$OUT/windows" && zip -qrX "$PACKAGES/Runaway-Rind-v$VERSION-windows-x86_64.zip" Runaway-Rind)
if [ -n "$SIGNED" ]; then
	VERSION="$VERSION" OUT_DIR="$PACKAGES" "$ROOT/tools/release-macos.sh" "$MACOS"
fi

(cd "$PACKAGES" && shasum -a 256 Runaway-Rind-* >SHA256SUMS.txt && cat SHA256SUMS.txt)
rm -rf "$RESULT"
mv "$PACKAGES" "$RESULT"
echo "==> done: $RESULT"
