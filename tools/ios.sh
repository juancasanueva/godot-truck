#!/bin/bash
#
# ios.sh — make the Xcode project of Runaway Rind for iPhone and iPad.
#
# Builds the committed state of HEAD in a checkout of its own, exports it with
# the iOS preset, and corrects what Godot leaves in the project. Signing,
# running on a device and uploading are up to Xcode. Needs no credentials.
#
# Usage:
#   tools/ios.sh
#
# Environment:
#   GODOT   Godot editor, default /Applications/Godot.app/Contents/MacOS/Godot
#
# Output:
#   build/ios/RunawayRind.xcodeproj. It replaces the one from before, together
#   with everything that was changed in it by hand, but only once every step
#   has passed.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=tools/build.sh
. "$ROOT/tools/build.sh"
OUT="$BUILD/export-ios"
NAME=RunawayRind
XCODE="$OUT/xcode"
RESULT="$BUILD/ios"

if [ $# -gt 0 ]; then
	sed -n '3,/^$/p' "$0" | sed 's/^# \{0,1\}//'
	case "$1" in -h | --help) exit 0 ;; *) exit 1 ;; esac
fi

read_versions
prepare
rm -rf "$OUT"
mkdir -p "$XCODE"
export_build "iOS" "$XCODE/$NAME.ipa" "$XCODE/$NAME.xcodeproj/project.pbxproj"

echo "==> check the pack"
check_pack "$XCODE/$NAME.pck"

echo "==> correct the project"
PLIST="$XCODE/$NAME/$NAME-Info.plist"
PROJECT="$XCODE/$NAME.xcodeproj/project.pbxproj"
# Reasons for using the camera and such, which the game does not. Apple turns
# down an empty reason.
for key in NSCameraUsageDescription NSMicrophoneUsageDescription NSPhotoLibraryUsageDescription; do
	if value="$(/usr/libexec/PlistBuddy -c "Print :$key" "$PLIST" 2>/dev/null)"; then
		[ -z "$value" ] || fail "$key has a text, so something wants to use it"
		/usr/libexec/PlistBuddy -c "Delete :$key" "$PLIST"
	fi
done
# The bridging header is empty, and there are no App Intents to look for.
sed -i '' -E \
	-e 's|^([[:space:]]*SWIFT_OBJC_BRIDGING_HEADER = ).*;|\1"";|' \
	-e '/LM_SKIP_METADATA_EXTRACTION/d' \
	-e 's|^([[:space:]]*)(INFOPLIST_FILE = .*;)$|\1\2\
\1LM_SKIP_METADATA_EXTRACTION = YES;|' "$PROJECT"
plutil -lint -s "$PROJECT" "$PLIST" || fail "the project was damaged; see $XCODE"
[ "$(grep -c 'LM_SKIP_METADATA_EXTRACTION = YES' "$PROJECT")" -eq 2 ] || fail "the project is not made as expected; see $PROJECT"

# Automatic signing takes no other identity. Xcode changes it by itself for the App Store.
! grep 'CODE_SIGN_IDENTITY = ' "$PROJECT" | grep -qv '"Apple Development"' || fail "Xcode will refuse the signing identity; see $PROJECT"

rm -rf "$RESULT"
mv "$XCODE" "$RESULT"
echo "==> done: $RESULT/$NAME.xcodeproj"
