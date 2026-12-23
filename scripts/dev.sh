#!/bin/bash
# Opens the app and hot-reloads Sources/UI and Sources/Core on save. Sources/App and Resources changes relaunch it.
cd "$(dirname "$0")/.." || exit 1
OUT="$PWD/.build/dev"
APP="$OUT/Mashinarium.app"
BIN="$APP/Contents/MacOS/Mashinarium"
FLAGS=(-swift-version 5 -target "$(uname -m)-apple-macosx14.0")
rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS"
cat > "$APP/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>dev.mashinarium.app</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleName</key><string>Mashinarium</string>
<key>CFBundleExecutable</key><string>Mashinarium</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P

stamp() { find "$@" -type f ! -name .DS_Store -exec stat -f '%N %Fm' {} + | sort | md5; }
stop_app() { [ -n "$PID" ] && kill "$PID" 2>/dev/null && wait "$PID" 2>/dev/null; PID=; }
trap 'stop_app; exit' INT TERM

build_app() {
  plutil -lint -s Resources/*.lproj/*.strings &&
  mkdir -p "$APP/Contents/Resources" && cp -R Resources/ "$APP/Contents/Resources/" &&
  swiftc "${FLAGS[@]}" -o "$BIN" Sources/App/*.swift
}
# A fresh module name per build keeps Swift from mixing old and new view types.
N=0
build_ui() {
  N=$((N + 1))
  local name="UI_$N"
  swiftc "${FLAGS[@]}" -emit-library -module-name "$name" \
    -o "$OUT/$name.dylib" $(find Sources/UI Sources/Core -name "*.swift") &&
  printf %s "$name.dylib" > "$OUT/current.tmp" && mv "$OUT/current.tmp" "$OUT/current" &&
  echo "[$(date +%T)] UI ready: $name"
}
launch() { "$BIN" & PID=$!; echo "[$(date +%T)] app started, pid $PID"; }

base=$(stamp Sources/App Resources); ui=$(stamp Sources/UI Sources/Core)
build_app && build_ui && launch || echo "BUILD FAILED, waiting for changes"
while sleep 0.4; do
  if [ -n "$PID" ] && ! kill -0 "$PID" 2>/dev/null; then echo "app closed"; exit 0; fi
  b=$(stamp Sources/App Resources); u=$(stamp Sources/UI Sources/Core)
  if [ "$b" != "$base" ]; then
    base=$b; ui=$u
    if build_app && build_ui; then stop_app; launch; RELAUNCH=; else RELAUNCH=1; echo "BUILD FAILED, keeping the open version"; fi
  elif [ "$u" != "$ui" ]; then
    ui=$u
    if ! build_ui; then echo "BUILD FAILED, keeping the open version"
    elif [ -n "$RELAUNCH" ]; then stop_app; launch; RELAUNCH=; fi # an earlier app change is still waiting
  fi
done
