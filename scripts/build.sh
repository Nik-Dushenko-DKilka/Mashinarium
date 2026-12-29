#!/bin/bash
# Builds the finished app, which needs nothing beside it. Option:
#   FOLDER   also put the app there, for example ~/Desktop
cd "$(dirname "$0")/.." || exit 1
set -e
OUT="$PWD/.build/release"
APP="$OUT/Mashinarium.app"
rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$OUT/AppIcon.iconset"

plutil -lint -s Resources/*.lproj/*.strings
cp -R Resources/ "$APP/Contents/Resources/"
swiftc -O -swift-version 5 -target "$(uname -m)-apple-macosx14.0" -D STANDALONE -module-name Mashinarium \
  -o "$APP/Contents/MacOS/Mashinarium" $(find Sources -name '*.swift')
swift scripts/icon.swift "$OUT/AppIcon.iconset"
iconutil -c icns -o "$APP/Contents/Resources/AppIcon.icns" "$OUT/AppIcon.iconset"

cat > "$APP/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>io.github.nik-dushenko-dkilka.mashinarium</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleName</key><string>Mashinarium</string>
<key>CFBundleExecutable</key><string>Mashinarium</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"

if [ -n "$1" ]; then
  TARGET="$1/Mashinarium.app"
  rm -rf "$TARGET.new"
  ditto "$APP" "$TARGET.new" && rm -rf "$TARGET" && mv "$TARGET.new" "$TARGET"
  APP="$TARGET"
fi
echo "✔ $APP"
