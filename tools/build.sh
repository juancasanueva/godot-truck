# shellcheck shell=bash
#
# build.sh — what release.sh and ios.sh have in common: the export templates, a
# clean checkout of HEAD with its imported assets, and the export itself. It is
# read by those two and does nothing by itself.
#
# Everything is in build/, which git ignores. The checkout, its imported assets
# and the export templates stay there, so only the first run takes long (about
# 20 minutes of import and a 1.3 GB download).

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
BUILD="$ROOT/build"
SRC="$BUILD/src"
# Files the game reads as they are. Godot only packs them because the export
# presets name them, and a build without them starts but is broken. Keep this
# list the same as include_filter in export_presets.cfg.
RAW=(LICENSE view/fonts/OFL.txt scenery/mountains/massif.bin)
# The export templates that are kept.
TEMPLATES=(macos.zip ios.zip linux_debug.x86_64 linux_release.x86_64
	windows_debug_x86_64.exe windows_debug_x86_64_console.exe
	windows_release_x86_64.exe windows_release_x86_64_console.exe icudt_godot.dat)

fail() {
	echo "error: $*" >&2
	exit 1
}

# Godot with a home of its own, away from the settings and saves of the user.
godot() {
	HOME="$BUILD/home" "$GODOT" --headless "$@"
}

# Whether every template is there. version.txt goes last, and marks the folder
# as complete.
has_templates() {
	local name
	for name in version.txt "${TEMPLATES[@]}"; do
		[ -f "$1/$name" ] || return 1
	done
}

# Downloads the official export templates once and checks them.
fetch_templates() {
	local dir="$1" url="https://github.com/godotengine/godot-builds/releases/download/$2"
	local name="Godot_v$2_export_templates.tpz"
	has_templates "$dir" && return
	echo "==> download export templates $2"
	mkdir -p "$BUILD/download" "$dir"
	rm -f "$dir/version.txt"
	(
		cd "$BUILD/download"
		curl -fsSL -o SHA512-SUMS.txt "$url/SHA512-SUMS.txt"
		grep " $name\$" SHA512-SUMS.txt >wanted.txt
		# A download that was cut off goes on where it stopped.
		shasum -a 512 -c wanted.txt 2>/dev/null || {
			curl -fL --progress-bar -C - -o "$name" "$url/$name" || exit 1
			# A damaged file has to go, or the next run would only resume it.
			shasum -a 512 -c wanted.txt || { rm -f "$name"; false; }
		}
	) || fail "the export templates could not be downloaded or are damaged; see $BUILD/download"
	unzip -qoj "$BUILD/download/$name" "${TEMPLATES[@]/#/templates/}" -d "$dir"
	unzip -qoj "$BUILD/download/$name" 'templates/version.txt' -d "$dir"
	rm "$BUILD/download/$name"
}

# Reads COMMIT, VERSION, ENGINE and RELEASE from HEAD and from Godot.
read_versions() {
	[ -x "$GODOT" ] || fail "Godot not found at $GODOT; set GODOT"
	[ -z "$(git -C "$ROOT" status --porcelain)" ] || echo "note: changes that are not committed are left out" >&2
	COMMIT="$(git -C "$ROOT" rev-parse HEAD)"
	VERSION="$(git -C "$ROOT" show HEAD:project.godot | sed -n 's/^config\/version="\(.*\)"$/\1/p')"
	[ -n "$VERSION" ] || fail "project.godot has no config/version"
	# 4.8.stable.official.6b1d9928d -> 4.8.stable, and 4.8-stable for downloads.
	ENGINE="$("$GODOT" --version | sed 's/\.official.*//')"
	RELEASE="${ENGINE%.*}-${ENGINE##*.}"
}

# A clean checkout of HEAD in $SRC, with everything imported.
prepare() {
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
}

# export_build <preset> <target> [what has to be there afterwards]
export_build() {
	local preset="$1" target="$2"
	echo "==> export $preset"
	mkdir -p "$(dirname "$target")"
	godot --path "$SRC" --export-release "$preset" "$target" >"$OUT/$preset.log" 2>&1 ||
		fail "the export failed; see $OUT/$preset.log"
	[ -e "${3:-$target}" ] || fail "the export wrote nothing; see $OUT/$preset.log"
}

# Whether a pack holds the files that the game reads as they are.
check_pack() {
	cat >"$OUT/look.gd" <<'GD'
extends SceneTree
func _init() -> void:
	for path in OS.get_cmdline_user_args():
		print("packed ", FileAccess.get_sha256("res://" + path), "  ", path)
	quit()
GD
	(cd "$SRC" && shasum -a 256 "${RAW[@]}" | sed 's/^/packed /') >"$OUT/wanted.txt"
	(cd "$OUT" && godot --main-pack "$1" -s "$OUT/look.gd" -- "${RAW[@]}") >"$OUT/look.log" 2>&1 ||
		fail "the pack could not be opened; see $OUT/look.log"
	grep '^packed ' "$OUT/look.log" >"$OUT/packed.txt" || fail "the pack could not be read; see $OUT/look.log"
	diff "$OUT/wanted.txt" "$OUT/packed.txt" || fail "files are missing in the pack; see include_filter in export_presets.cfg"
}
