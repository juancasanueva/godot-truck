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
# Everything goes to build/, see tools/build.sh.
#
# Output:
#   build/v<VERSION>/ with the packages and SHA256SUMS.txt, or
#   build/v<VERSION>-unsigned/ with --unsigned. It replaces an earlier build of
#   the same version, but only once every step has passed. The version comes
#   from config/version in project.godot.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=tools/build.sh
. "$ROOT/tools/build.sh"
OUT="$BUILD/export"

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
if [ -n "$SIGNED" ]; then
	for name in ASC_KEY_PATH ASC_KEY_ID ASC_ISSUER_ID; do
		[ -n "${!name:-}" ] || fail "$name is not set; use --unsigned to build without the Mac package"
	done
	[ -f "$ASC_KEY_PATH" ] || fail "ASC_KEY_PATH does not point to a file"
fi

read_versions
RESULT="$BUILD/v$VERSION"
# A trial build never takes the place of a signed one.
[ -n "$SIGNED" ] || RESULT="$RESULT-unsigned"
# The packages are made here, and replace those in RESULT at the very end.
PACKAGES="$OUT/packages"

prepare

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
check_pack "$PACK"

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
