#!/bin/bash
# Runs all tests and prints how much of the code they cover. Options:
#   --quality       also break the code on purpose, piece by piece, and count how many faults the tests notice
#   --filter NAME   run only the tests whose name contains NAME, without statistics
cd "$(dirname "$0")/.." || exit 1
ROOT="$PWD"
OUT="$ROOT/.build/test"
DEVELOPER=$(xcode-select -p)
if [ -d "$DEVELOPER/Platforms/MacOSX.platform" ]; then # full Xcode, as on GitHub
  FRAMEWORKS="$DEVELOPER/Platforms/MacOSX.platform/Developer/Library/Frameworks"
  LIBRARIES="$DEVELOPER/Platforms/MacOSX.platform/Developer/usr/lib"
else # Command Line Tools
  FRAMEWORKS="$DEVELOPER/Library/Developer/Frameworks"
  LIBRARIES="$DEVELOPER/Library/Developer/usr/lib"
fi
PLUGINS="$(dirname "$(xcrun -f swiftc)")/../lib/swift/host/plugins/testing"
FLAGS=(-swift-version 5 -target "$(uname -m)-apple-macosx14.0" -suppress-warnings)
APP="$OUT/Tests.app/Contents"

rm -rf "$OUT"
mkdir -p "$APP/MacOS" "$APP/Resources"
cp -R Resources/ "$APP/Resources/"

# main.swift only starts the app and cannot be linked into the tests.
SOURCES=$(find Sources -name '*.swift' ! -name main.swift | sort)
swiftc "${FLAGS[@]}" -Onone -enable-testing -profile-generate -profile-coverage-mapping \
  -emit-library -emit-module -module-name Mashinarium -emit-module-path "$OUT/Mashinarium.swiftmodule" \
  -o "$OUT/libMashinarium.dylib" -Xlinker -install_name -Xlinker @rpath/libMashinarium.dylib $SOURCES || exit 1
swiftc "${FLAGS[@]}" -parse-as-library -I "$OUT" -L "$OUT" -lMashinarium \
  -F "$FRAMEWORKS" -plugin-path "$PLUGINS" -Xlinker -rpath -Xlinker @executable_path/../../.. \
  -Xlinker -rpath -Xlinker "$FRAMEWORKS" -Xlinker -rpath -Xlinker "$LIBRARIES" \
  -o "$APP/MacOS/Tests" $(find Tests -name '*.swift') || exit 1
# A stand-in for a freshly built UI, which the app loads while it runs.
clang -dynamiclib -fobjc-arc -framework AppKit -o "$OUT/fixture.dylib" Tests/App/FakeUI.m || exit 1

# A throwaway home folder keeps real saved projects and caches out of reach.
export MASHINARIUM_ROOT="$ROOT" TZ=UTC
run() { # name, test options…
  local name="$1"; shift
  mkdir -p "$OUT/mashinarium-test-home-$name"
  CFFIXED_USER_HOME="$OUT/mashinarium-test-home-$name" LLVM_PROFILE_FILE="$OUT/$name.profraw" \
    "$APP/MacOS/Tests" --no-parallel "$@" -AppleLanguages '(en)' -AppleLocale en_US > "$OUT/$name.log" 2>&1 &&
    grep -q 'Test run with .* passed' "$OUT/$name.log" # a process that quits halfway also reports success
}
finish() { # name, result
  sed -i '' $'s/\x1b\\[[0-9;]*m//g' "$OUT/$1.log"
  [ "$2" -ne 0 ] && grep -vE '^(◇|✔|↳ T)' "$OUT/$1.log"
  grep 'Test run with' "$OUT/$1.log" || echo "The $1 tests stopped early, see $OUT/$1.log"
}
if [ "$1" = --filter ]; then run chosen --filter "$2"; RESULT=$?; finish chosen $RESULT; exit $RESULT; fi

# The slow suites open windows, so they run next to the others instead of after them.
SCREENS='NavigationTests|DiscoverViewTests|SearchViewTests|TileTests|ProjectViewTests|ImageViewerTests|AppInstallTests|ScanViewTests'
run screens --filter "$SCREENS" & SCREENS_PID=$!
run logic --skip "$SCREENS"; LOGIC=$?
wait $SCREENS_PID; UI=$?
finish logic $LOGIC; finish screens $UI
[ $LOGIC -eq 0 ] && [ $UI -eq 0 ] || exit 1

xcrun llvm-profdata merge -sparse "$OUT/logic.profraw" "$OUT/screens.profraw" -o "$OUT/tests.profdata" &&
xcrun llvm-cov export "$OUT/libMashinarium.dylib" -instr-profile "$OUT/tests.profdata" -summary-only > "$OUT/coverage.json" || exit 1
if [ "$1" = --quality ]; then python3 scripts/mutate.py "$OUT" "$SCREENS" || exit 1; fi
python3 scripts/report.py "$OUT"
