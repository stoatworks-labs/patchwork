#!/usr/bin/env bash
#
# Everything, in the order that fails fastest.
#
# The build is universal on purpose. An arm64-only bundle builds and tests
# perfectly well here and then fails to load in an Intel Resolume, and the
# build log calls it a success either way -- so the architecture is checked
# with lipo, never with the log.
#
#     tools/verify.sh [BUILD_DIR]
#
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="${1:-$REPO/build-verify}"

cd "$REPO"

step() { printf '\n\033[1m== %s\033[0m\n' "$1"; }
fail() { printf '\033[31mFAIL\033[0m %s\n' "$1"; exit 1; }

#---------------------------------------------------------------------------
# GLSL reserved words, declared as identifiers.
#
# glslc catches these, but glslc is optional -- so the trap most likely to be
# walked into gets its own grep that always runs. The list is GLSL 4.10's
# keywords reserved for future use (3.6) plus the ones already bitten:
# `packed` passed Apple's compiler and glslc and failed only Mesa (atrac);
# noise1..noise4 are built-ins a user function is silently shadowed by (dice).
#---------------------------------------------------------------------------
reserved_words() {
	local words="common partition active asm class union enum typedef template this resource goto inline noinline
	             public static extern external interface long short half fixed unsigned superp input output filter
	             sizeof cast namespace using packed sample patch layout flat smooth noperspective precise
	             noise1 noise2 noise3 noise4"
	local bad=0 word
	for word in $words; do
		if grep -nE "(float|int|uint|bool|vec[234]|ivec[234]|uvec[234]|mat[234])[[:space:]]+$word[[:space:]]*[;=,)(]" \
		            source/Shaders.cpp >/dev/null 2>&1; then
			printf '   "%s" is declared as an identifier and is a GLSL reserved word\n' "$word"
			bad=$(( bad + 1 ))
		fi
	done
	[ "$bad" -eq 0 ] && printf '   none of the reserved words is used as an identifier\n'
	return "$bad"
}

step "GLSL reserved words"
reserved_words || fail "a GLSL reserved word is used as an identifier"

#---------------------------------------------------------------------------
step "GLSL: no sin, cos, tan or atan"
#---------------------------------------------------------------------------
# GLSL 4.10 promises no accuracy for them, and Apple's software renderer's
# sin widened radar's beam by 3%. Nothing here needs one: the wall is integer
# arithmetic and hashes.
if grep -nE '(^|[^A-Za-z_])(sin|cos|tan|atan|asin|acos)[[:space:]]*\(' source/Shaders.cpp | grep -vE '^[0-9]+:[[:space:]]*//' ; then
	fail "an unbounded trig built-in is in the GLSL"
fi
echo "   none"

#---------------------------------------------------------------------------
step "GLSL: nothing WebGL2 lacks"
#---------------------------------------------------------------------------
# The browser demo runs these shaders unedited in WebGL2 (GLSL ES 3.00), and the
# kit's port() translates spellings, never maths. These built-ins arrived in
# GLSL 4.00 / ES 3.10 and compile everywhere here but there: findMSB was in the
# panel shader until 2026-10-06.
if grep -nE '(^|[^A-Za-z_])(findMSB|findLSB|bitCount|bitfieldExtract|bitfieldInsert|bitfieldReverse|uaddCarry|usubBorrow|umulExtended|imulExtended|frexp|ldexp|fma|textureGather|textureQueryLevels|packUnorm4x8|unpackUnorm4x8)[[:space:]]*\(' source/Shaders.cpp | grep -vE '^[0-9]+:[[:space:]]*//' ; then
	fail "a built-in GLSL ES 3.00 does not have is in the GLSL"
fi
echo "   none"

#---------------------------------------------------------------------------
step "Shaders"
#---------------------------------------------------------------------------
tools/glslc.sh || fail "a shader does not compile"

#---------------------------------------------------------------------------
step "Browser demo's shaders"
#---------------------------------------------------------------------------
# demo/shaders.js carries copies of source/Shaders.cpp's pieces and the order
# Assemble() joins them in. A copy that drifts still paints a plausible faulty
# wall, so the drift has to fail here instead: rerun
# `python3 demo/tools/check_shaders.py --write` after changing a shader.
if [[ -f demo/tools/check_shaders.py ]]; then
	log="$( mktemp )"
	if python3 demo/tools/check_shaders.py >"$log" 2>&1; then
		echo "   $( tail -1 "$log" )"
	else
		tail -14 "$log"
		fail "the demo's shaders have drifted from source/Shaders.cpp"
	fi
	rm -f "$log"
else
	echo "   skipped: no demo/"
fi

#---------------------------------------------------------------------------
step "Submodule"
#---------------------------------------------------------------------------
if [[ ! -f external/ffgl/CMakeLists.txt ]]; then
	fail "FFGL SDK missing -- run: git submodule update --init --recursive"
fi
pin="$(git -C external/ffgl rev-parse --short=7 HEAD)"
[[ "$pin" == "b1afaf9" ]] || fail "FFGL SDK at $pin, not the fleet's b1afaf9"
echo "ok   FFGL SDK pinned at $pin"

#---------------------------------------------------------------------------
step "Build (universal)"
#---------------------------------------------------------------------------
log="$( mktemp )"
cmake -B "$BUILD" -DCMAKE_BUILD_TYPE=Release >"$log" 2>&1 || { cat "$log"; fail "configure"; }
cmake --build "$BUILD" -j"$(sysctl -n hw.ncpu)" >"$log" 2>&1 || { tail -40 "$log"; fail "build"; }
# The SDK's own FFGLUtilities.cpp warns about RAND_MAX; anything else is ours.
if grep -E 'warning:' "$log" | grep -v 'external/ffgl' | grep -q .; then
	grep -E 'warning:' "$log" | grep -v 'external/ffgl' | sed 's/^/   /'
	fail "a warning in this repo's code"
fi
rm -f "$log"
echo "ok   built, no warnings outside the SDK"
PWTEST="$BUILD/pwtest"

#---------------------------------------------------------------------------
step "Bundle"
#---------------------------------------------------------------------------
bundle="$BUILD/Patchwork.bundle"
binary="$bundle/Contents/MacOS/Patchwork"
[[ -f "$binary" ]] || fail "no binary at $binary"

arches="$(lipo -archs "$binary")"
[[ "$arches" == *arm64* ]]  || fail "no arm64 slice (got: $arches)"
[[ "$arches" == *x86_64* ]] || fail "no x86_64 slice (got: $arches)"

# Captured, then matched from a herestring -- never `nm ... | grep -q`: under
# pipefail the grep's early exit SIGPIPEs nm and fails the pipeline.
symbols=$( nm -gU "$binary" 2>/dev/null || true )
grep -q '_plugMain' <<<"$symbols" || fail "plugMain not exported"
echo "ok   Patchwork: $arches, plugMain exported"

plist="$bundle/Contents/Info.plist"
[[ -f "$plist" ]] || fail "no Info.plist"
read_plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$plist" 2>/dev/null || true; }
declared="$( sed -n 's/^[[:space:]]*VERSION \([0-9.]*\)$/\1/p' CMakeLists.txt | head -1 )"
[[ "$( read_plist CFBundleIdentifier )" == "com.stoatworks.ffgl.patchwork" ]] || fail "bundle id is '$( read_plist CFBundleIdentifier )'"
[[ "$( read_plist CFBundleExecutable )" == "Patchwork" ]] || fail "CFBundleExecutable is wrong"
[[ "$( read_plist CFBundlePackageType )" == "BNDL" ]] || fail "CFBundlePackageType is not BNDL"
[[ "$( read_plist CFBundleVersion )" == "$declared" ]] || fail "plist version != CMakeLists $declared"
grep -q "versionFallback = \"v$declared\"" source/StoatworksAbout.h || fail "StoatworksAbout.h's versionFallback is not v$declared"
echo "ok   com.stoatworks.ffgl.patchwork, BNDL, v$declared -- plist, CMakeLists and About agree"

codesign --force --sign - --timestamp=none "$bundle" >/dev/null 2>&1 || fail "the bundle could not be ad-hoc signed"
codesign --verify --deep --strict "$bundle" >/dev/null 2>&1 || fail "the bundle's ad-hoc signature does not verify"
echo "ok   ad-hoc signed and verified"

# What a host reads: id, name, type. The FFGL name field is char[16] and not
# null-terminated, so only something reading it back as a host does notices a
# truncation.
OXBOW="${OXBOW:-$HOME/Projects/resolume/oxbow/build/oxbow}"
if [[ -x "$OXBOW" ]]; then
	probe="$( "$OXBOW" probe "$bundle" 2>&1 || true )"
	printf '%s\n' "$probe" | sed -n '1,3p' | sed 's/^/   /'
	grep -q "id:          PW01" <<<"$probe" || fail "oxbow did not read the id PW01"
	grep -q "name:        SW Patchwork\$" <<<"$probe" || fail "oxbow did not read the name 'SW Patchwork'"
	grep -q "type:        effect" <<<"$probe" || fail "oxbow did not read the type as effect"
	selftest="$( "$OXBOW" selftest "$bundle" 2>&1 || true )"
	grep -q "selftest:    PASS" <<<"$selftest" || { printf '%s\n' "$selftest" | tail -5; fail "oxbow selftest failed"; }
	echo "ok   a host reads SW Patchwork PW01 effect, and oxbow selftest renders 120 frames through it"
else
	echo "   skipped: no oxbow at $OXBOW (set OXBOW=...)"
fi

#---------------------------------------------------------------------------
step "Checks (this Mac's GPU, 1280x720 and 320x180)"
#---------------------------------------------------------------------------
# Every claim the README makes, in the order the README makes them. Each runs
# in a process of its own, which --construct needs: it times the FIRST
# constructor in the process.
CHECKS="identity tiles batches zebra chain repeat hold heat psu leds resize state construct"
for check in $CHECKS ring clock chain-law motion-law cues names; do
	if out=$( "$PWTEST" --$check 2>&1 ); then
		printf '   ok   pwtest --%s: %s checks\n' "$check" "$( printf '%s\n' "$out" | grep -c '^  ok' )"
	else
		printf '%s\n' "$out" | grep -E 'FAIL' | sed 's/^/      /'
		fail "pwtest --$check"
	fi
done

#---------------------------------------------------------------------------
step "Software renderer (CI's, at 320x180)"
#---------------------------------------------------------------------------
# The same checks on Apple's software renderer, which is what a GPU-less CI
# runner falls back to, and where a check that only holds on this GPU is found
# before CI finds it. Not --ring or --clock: the clock and the ring's keeping
# are the CPU's, and there they take 40 s each.
for check in $CHECKS; do
	if out=$( PWTEST_RENDERER=software "$PWTEST" --$check --size 320x180 2>&1 ); then
		printf '   ok   pwtest --%s (software): %s checks\n' "$check" "$( printf '%s\n' "$out" | grep -c '^  ok' )"
	else
		printf '%s\n' "$out" | grep -E 'FAIL' | sed 's/^/      /'
		fail "pwtest --$check on the software renderer -- run: PWTEST_RENDERER=software $PWTEST --$check --size 320x180"
	fi
done

#---------------------------------------------------------------------------
step "Resolume's clock: milliseconds, the unit undeclared, every instant drawn three times"
#---------------------------------------------------------------------------
# The checks with state across frames, again on the clock Resolume gives a
# plugin: SetTime in milliseconds from ~5e8, left to the plugin's vote, and
# each instant drawn for the preview, the output and a thumbnail. A plugin
# that counted draws as frames rippled a cut three hops a frame here and never
# showed a restarted supply's lit frame; one that stepped across the two
# clocks at the hand-over put a quarter second into the heat.
for check in chain repeat hold heat psu resize ring; do
	if out=$( "$PWTEST" --$check --ms --repeat 3 2>&1 ); then
		printf '   ok   pwtest --%s --ms --repeat 3: %s checks\n' "$check" "$( printf '%s\n' "$out" | grep -c '^  ok' )"
	else
		printf '%s\n' "$out" | grep -E 'FAIL' | sed 's/^/      /'
		fail "pwtest --$check --ms --repeat 3"
	fi
done

#---------------------------------------------------------------------------
step "Repeat draws: every instant once, then three times, byte for byte"
#---------------------------------------------------------------------------
# What the host shows must not depend on how many times it draws an instant:
# the moving card through the ring (Hop Delay, Lag), the frame counter
# (Garbage, Floating zebra), the state (Hiccup, heat), the repeat's phase and
# the hold, 40 frames each, once and with every frame drawn three times at the
# same host time, and once more on Resolume's clock with all of it at once.
repeat_out=$( mktemp -d )
repeat_bad=0
repeat_case() {
	local name="$1"; shift
	"$PWTEST" --film 40 --moving --size 320x180 "$@" --repeat 1 > "$repeat_out/once" 2>/dev/null || fail "--film --repeat 1 ($name)"
	"$PWTEST" --film 40 --moving --size 320x180 "$@" --repeat 3 > "$repeat_out/thrice" 2>/dev/null || fail "--film --repeat 3 ($name)"
	if cmp -s "$repeat_out/once" "$repeat_out/thrice"; then
		printf '   ok   %s\n' "$name"
	else
		# cmp exits 1 on a difference: under pipefail, kept out of set -e.
		cmp -l "$repeat_out/once" "$repeat_out/thrice" > "$repeat_out/diff" || true
		local first
		first=$( awk 'NR == 1 { print $1 }' "$repeat_out/diff" )
		printf '   FAIL %s: %s bytes differ, the first in frame %d\n' "$name" \
			"$( wc -l < "$repeat_out/diff" | tr -d ' ' )" $(( ( ${first:-1} - 1 ) / ( 320 * 180 * 4 ) ))
		repeat_bad=$(( repeat_bad + 1 ))
	fi
}
repeat_case "Hop Delay and Lag Tiles" --set "Hop Delay=0.5" --set "Lag Tiles=0.3" --set "Dropouts=0"
repeat_case "Garbage under a break, Floating zebra" --set "Chain Break=1" --set "Lost Signal=Garbage" --set "Zebra=1" --set "Zebra Mode=Floating"
repeat_case "Hiccup and heat" --set "PSU Limit=0.3" --set "PSU Mode=Hiccup" --set "Heat=1" --set "Heat Time=0.1"
repeat_case "the repeat scrolling" --set "Repeat Tiles=3" --set "Repeat Speed=0.8" --set "Repeat From=0.45"
repeat_case "dropouts under Hold" --set "Dropouts=0.3" --set "Dropout Time=0.2" --set "Lost Signal=Hold"
repeat_case "all of it, on Resolume's clock (--ms)" --ms --set "Hop Delay=0.5" --set "Lag Tiles=0.3" --set "PSU Limit=0.3" \
	--set "PSU Mode=Hiccup" --set "Heat=1" --set "Repeat Tiles=3" --set "Lost Signal=Garbage" --set "Chain Break=1" --set "Zebra Mode=Floating"
rm -rf "$repeat_out"
[[ "$repeat_bad" -eq 0 ]] || fail "$repeat_bad of 6 settings differ between one draw an instant and three"

#---------------------------------------------------------------------------
step "Offline (what CI runs)"
#---------------------------------------------------------------------------
"$PWTEST" --offline >/dev/null || fail "pwtest --offline"
echo "ok   pwtest --offline"

#---------------------------------------------------------------------------
step "Pipe"
#---------------------------------------------------------------------------
# The fleet's --pipe frame format, which the video renders through. Two and a
# half frames in must be exactly two out and a clean exit -- a partial frame is
# the end of the stream, never a frame -- --film N must be N frames, a cue
# naming no parameter and a --set that is not a number must be refused, and a
# reader that hangs up must end the run with exit 1, not SIGPIPE's silent 141.
frame=$(( 64 * 36 * 4 ))
raw=$( mktemp ); cues=$( mktemp ); out=$( mktemp )
head -c $(( frame * 5 / 2 )) /dev/zero > "$raw"
status=0
"$PWTEST" --pipe --size 64x36 < "$raw" > "$out" 2>/dev/null || status=$?
got=$( wc -c < "$out" | tr -d ' ' )
[[ "$status" -eq 0 && "$got" == "$(( frame * 2 ))" ]] \
	|| fail "2.5 frames in gave $got bytes out (want $(( frame * 2 ))), exit $status"
echo "ok   2.5 frames in, exactly 2 frames out, clean exit"
status=0
"$PWTEST" --film 3 --size 64x36 > "$out" 2>/dev/null || status=$?
got=$( wc -c < "$out" | tr -d ' ' )
[[ "$status" -eq 0 && "$got" == "$(( frame * 3 ))" ]] || fail "--film 3 gave $got bytes, exit $status"
echo "ok   --film 3 is exactly 3 frames, clean exit"
# Read from a file, not a pipe: a writer killed by SIGPIPE would fail the
# pipeline whatever pwtest did, and the refusal would pass for the wrong reason.
printf '0 No Such Control 0.5\n' > "$cues"
status=0
"$PWTEST" --pipe --size 64x36 --script "$cues" < "$raw" >/dev/null 2>&1 || status=$?
[[ "$status" -eq 2 ]] || fail "a cue naming no parameter gave exit $status, not 2"
status=0
"$PWTEST" --film 1 --size 64x36 --set "Lost Signal=Frozen" >/dev/null 2>&1 || status=$?
[[ "$status" -eq 2 ]] || fail "--set 'Lost Signal=Frozen' (no such option) gave exit $status, not 2"
status=0
"$PWTEST" --film 1 --size 64x36 --set "Lost Signal=Test Pattern" >/dev/null 2>&1 || status=$?
[[ "$status" -eq 0 ]] || fail "--set 'Lost Signal=Test Pattern' (an option by name) gave exit $status"
echo "ok   a cue naming no parameter and an option that does not exist are refused (exit 2); an option by name is taken"
head -c $(( frame * 20 )) /dev/zero > "$raw"
set +e
"$PWTEST" --pipe --size 64x36 < "$raw" 2>/dev/null | head -c 1 >/dev/null
s1=${PIPESTATUS[0]}
"$PWTEST" --film 20 --size 64x36 2>/dev/null | head -c 1 >/dev/null
s2=${PIPESTATUS[0]}
set -e
[[ "$s1" -eq 1 && "$s2" -eq 1 ]] || fail "a closed stdout gave exit $s1 (--pipe), $s2 (--film), not 1"
echo "ok   | head -c 1: exit 1 from --pipe and --film, not SIGPIPE's 141"
rm -f "$raw" "$cues" "$out"

#---------------------------------------------------------------------------
step "Negative controls"
#---------------------------------------------------------------------------
# Every check above, against a model that is deliberately wrong, required to
# FAIL. A check that cannot fail is not a check.
if out=$( "$PWTEST" --negative 2>&1 ); then
	printf '%s\n' "$out" | grep -E '^negative controls' | sed 's/^/   /'
else
	printf '%s\n' "$out" | grep -E 'PASSED against' | sed 's/^/      /'
	fail "a negative control went undetected"
fi

#---------------------------------------------------------------------------
step "Mutants"
#---------------------------------------------------------------------------
tools/mutate.sh | grep -E '^== mutant|^   (ok|FAIL)|^mutants' || fail "a mutant survived"

#---------------------------------------------------------------------------
step "Dead controls"
#---------------------------------------------------------------------------
# The only thing that catches a uniform whose name does not match the C++.
python3 tools/sweep.py --build "$BUILD" || fail "a dead control"

#---------------------------------------------------------------------------
step "Arena presets"
#---------------------------------------------------------------------------
# The XML compiled into both plugins (presets/arena/**.xml) must be what
# presets/arena.json says, built by the fleet kit in
# stoatworks-backend/resolume-presets. The kit lives outside this repo, so a
# machine without the backend checkout skips the check.
KIT="${ARENA_PRESETS_KIT:-$HOME/Projects/infrastructure/stoatworks-backend/resolume-presets/arena_presets.py}"
if [[ ! -f "$KIT" ]]; then
	printf '   skipped: no kit at %s -- presets/arena/**.xml is UNCHECKED\n' "$KIT"
elif python3 "$KIT" build . --check >/dev/null 2>&1; then
	printf '   ok   presets/arena/**.xml agrees with presets/arena.json\n'
else
	fail "presets/arena/**.xml is stale: run $KIT build ."
fi


#---------------------------------------------------------------------------
step "Cost"
#---------------------------------------------------------------------------
"$PWTEST" --bench

printf '\n\033[32mall green\033[0m\n'
