#!/bin/bash
#
# release-macos.sh — sign, notarize, staple, package and verify a macOS build
# of Runaway Rind exported from Godot.
#
# Godot exports the app with an ad-hoc signature, which Gatekeeper rejects.
# This script turns an exported folder into a release zip that opens without
# warnings. It never touches the input folder, never publishes anything and
# never creates or edits a keychain: uploading the zip stays a separate step.
#
# Usage:
#   tools/release-macos.sh <export-dir>
#
#   <export-dir> holds exactly one .app plus any companion files
#   (Controls.md, LICENSE.txt, Godot-LICENSE.txt, ...). Its whole content
#   becomes the root of the release zip.
#
# Environment:
#   VERSION          release version, e.g. 1.0.0. Must match the app's
#                    CFBundleShortVersionString.                      (required)
#   ASC_KEY_PATH     App Store Connect API key (.p8) path             (required)
#   ASC_KEY_ID       App Store Connect API key id                     (required)
#   ASC_ISSUER_ID    App Store Connect issuer id                      (required)
#   SIGN_IDENTITY    codesign identity, default
#                    "Developer ID Application: Juan Casanueva (Z3S5JK8E38)"
#   ENTITLEMENTS     optional entitlements plist for the app. Re-signing
#                    drops any entitlements the export carried, so set
#                    this if the app needs them.
#   OUT_DIR          output directory, default build/macos at the repo
#                    root (git-ignored). A relative OUT_DIR is taken from
#                    the current directory. It is checked before any work
#                    starts, and only a fully verified zip is ever written
#                    there.
#
# Output:
#   $OUT_DIR/Runaway-Rind-v<VERSION>-macos-<arch>.zip
#   and its SHA-256 line, printed last, ready for SHA256SUMS.txt.

set -euo pipefail

PRODUCT="Runaway-Rind"
SIGN_IDENTITY="${SIGN_IDENTITY:-Developer ID Application: Juan Casanueva (Z3S5JK8E38)}"
OUT_DIR="${OUT_DIR:-$(cd "$(dirname "$0")/.." && pwd)/build/macos}"

fail() {
	echo "error: $*" >&2
	exit 1
}

# Prints the header comment: everything from line 3 up to the first blank
# line. Keep the header one contiguous comment block starting at line 3.
usage() {
	sed -n '3,/^$/p' "$0" | sed 's/^# \{0,1\}//'
}

require_env() {
	local name
	for name in "$@"; do
		[ -n "${!name:-}" ] || fail "$name is not set"
	done
}

plist_value() {
	/usr/libexec/PlistBuddy -c "Print :$2" "$1/Contents/Info.plist" 2>/dev/null || true
}

is_macho() {
	file -b "$1" | grep -q '^Mach-O'
}

# Fails unless OUT_DIR is, or can be created as, a writable directory.
# Nothing is created here, so a run that fails later leaves no empty folder.
check_out_dir() {
	local dir="$1"
	if [ -e "$dir" ]; then
		[ -d "$dir" ] && [ -w "$dir" ] || fail "OUT_DIR is not a writable directory: $dir"
		return
	fi
	while [ ! -e "$dir" ]; do
		dir="$(dirname "$dir")"
	done
	[ -d "$dir" ] && [ -w "$dir" ] || fail "cannot create OUT_DIR inside $dir"
}

# --- inputs ---------------------------------------------------------------

if [ $# -ne 1 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
	usage
	[ $# -eq 1 ] && exit 0
	exit 1
fi

INPUT="$1"
[ -d "$INPUT" ] || fail "export folder not found: $INPUT"
require_env VERSION ASC_KEY_PATH ASC_KEY_ID ASC_ISSUER_ID
[ -f "$ASC_KEY_PATH" ] || fail "ASC_KEY_PATH does not point to a file"
if [ -n "${ENTITLEMENTS:-}" ]; then
	[ -f "$ENTITLEMENTS" ] || fail "ENTITLEMENTS does not point to a file"
fi
case "$OUT_DIR" in
/*) ;;
*) OUT_DIR="$PWD/$OUT_DIR" ;;
esac
check_out_dir "$OUT_DIR"

apps=()
while IFS= read -r -d '' app; do
	apps+=("$app")
done < <(find "$INPUT" -mindepth 1 -maxdepth 1 -name '*.app' -type d -print0)
[ ${#apps[@]} -eq 1 ] || fail "expected exactly one .app in $INPUT, found ${#apps[@]}"
APP_NAME="$(basename "${apps[0]}")"

bundle_version="$(plist_value "${apps[0]}" CFBundleShortVersionString)"
[ "$bundle_version" = "$VERSION" ] ||
	fail "VERSION is $VERSION but the app reports ${bundle_version:-no version}"

executable="$(plist_value "${apps[0]}" CFBundleExecutable)"
[ -n "$executable" ] || fail "the app's Info.plist has no CFBundleExecutable"
archs="$(lipo -archs "${apps[0]}/Contents/MacOS/$executable" 2>/dev/null)" ||
	fail "cannot read the architectures of Contents/MacOS/$executable (missing or not Mach-O)"
case "$archs" in
arm64) ARCH="arm64" ;;
x86_64) ARCH="x86_64" ;;
*arm64*x86_64* | *x86_64*arm64*) ARCH="universal" ;;
*) fail "unexpected architectures: $archs" ;;
esac

ZIP_NAME="$PRODUCT-v$VERSION-macos-$ARCH.zip"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/release-macos.XXXXXX")"
# KEEP_WORK=1 keeps $WORK on exit, when it holds the only copy of an app that
# Apple has accepted or may still accept.
KEEP_WORK=""
trap '[ -n "$KEEP_WORK" ] || rm -rf "$WORK"' EXIT

# The zip is built and verified inside $WORK and only moved to $OUT_DIR once
# every check passed, so this run never writes an unverified zip there.
ZIP="$WORK/$ZIP_NAME"
STAGE="$WORK/stage"
APP="$STAGE/$APP_NAME"
ditto "$INPUT" "$STAGE"
# Finder metadata must not ship in the zip, and is dropped before signing so
# the signature seals exactly the files that are shipped.
find "$STAGE" -name .DS_Store -type f -delete

# --- sign -----------------------------------------------------------------

echo "==> sign ($ARCH, $SIGN_IDENTITY)"
sign_flags=(--force --options runtime --timestamp --sign "$SIGN_IDENTITY")

# Nested code (GDExtension libraries, frameworks) is signed before the app.
if [ -d "$APP/Contents/Frameworks" ]; then
	while IFS= read -r -d '' nested; do
		if is_macho "$nested"; then
			codesign "${sign_flags[@]}" "$nested"
		fi
	done < <(find "$APP/Contents/Frameworks" -type f -print0)
fi

app_flags=("${sign_flags[@]}")
if [ -n "${ENTITLEMENTS:-}" ]; then
	app_flags+=(--entitlements "$ENTITLEMENTS")
fi
codesign "${app_flags[@]}" "$APP"
codesign --verify --strict --deep "$APP"

# --- notarize -------------------------------------------------------------

echo "==> notarize"
UPLOAD="$WORK/notarize-upload.zip"
ditto -c -k --keepParent "$APP" "$UPLOAD"

# `|| true` rather than discarding the output: on a non-zero exit (a --wait
# timeout, a rejection) notarytool still prints the JSON with the submission
# id, which the diagnostics below need.
response="$(xcrun notarytool submit "$UPLOAD" \
	--key "$ASC_KEY_PATH" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID" \
	--wait --timeout 30m --output-format json)" || true
printf '%s\n' "$response"
status="$(printf '%s' "$response" | plutil -extract status raw -o - - 2>/dev/null || true)"
submission="$(printf '%s' "$response" | plutil -extract id raw -o - - 2>/dev/null || true)"

if [ "$status" != "Accepted" ]; then
	if [ -n "$submission" ]; then
		case "$status" in Invalid | Rejected) ;; *) KEEP_WORK=1 ;; esac
		# Literal variable names on purpose: never print the key path or ids.
		# shellcheck disable=SC2016
		creds='--key "$ASC_KEY_PATH" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID"'
		{
			echo "submission id: $submission"
			echo "check status with: xcrun notarytool info $submission $creds"
			echo "read the log with: xcrun notarytool log $submission $creds"
			if [ "$status" = "Invalid" ] || [ "$status" = "Rejected" ]; then
				echo "The signed app is not kept: rerun this script for a new release zip."
			else
				# Still in progress, or the connection was lost: Apple may accept it yet.
				echo "The signed app is kept at $APP"
				echo "Once Apple accepts it: xcrun stapler staple \"$APP\", then zip $STAGE with"
				echo "ditto -c -k --norsrc --noextattr --noacl"
			fi
		} >&2
		xcrun notarytool log "$submission" \
			--key "$ASC_KEY_PATH" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID" >&2 || true
	fi
	fail "notarization did not succeed (status: ${status:-unknown})"
fi

# --- staple and package ---------------------------------------------------

echo "==> staple"
# The ticket can take a moment to reach Apple's servers.
for attempt in 1 2 3 4; do
	xcrun stapler staple "$APP" && break
	if [ "$attempt" = 4 ]; then
		KEEP_WORK=1
		fail "the ticket could not be stapled; the notarized app is kept at $APP"
	fi
	sleep $((attempt * 10))
done

echo "==> package"
ditto -c -k --norsrc --noextattr --noacl "$STAGE" "$ZIP"

# --- verify the zip before moving it to OUT_DIR ---------------------------

echo "==> verify"
CHECK="$WORK/check"
ditto -x -k "$ZIP" "$CHECK"
codesign --verify --strict --deep "$CHECK/$APP_NAME"
xcrun stapler validate "$CHECK/$APP_NAME" >/dev/null
assessment="$(spctl -a -vv -t exec "$CHECK/$APP_NAME" 2>&1)" ||
	fail "Gatekeeper rejected the packaged app: $assessment"
printf '%s\n' "$assessment" | grep -q 'source=Notarized Developer ID' ||
	fail "the packaged app is not reported as notarized: $assessment"
printf '%s\n' "$assessment"

if ! { mkdir -p "$OUT_DIR" && mv -f "$ZIP" "$OUT_DIR/$ZIP_NAME"; }; then
	KEEP_WORK=1
	fail "could not write to $OUT_DIR; the verified zip is kept at $ZIP"
fi

echo "==> done"
(cd "$OUT_DIR" && shasum -a 256 "$ZIP_NAME")
