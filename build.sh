#!/usr/bin/env bash
# Compile Ristretto et assemble build/Ristretto.app
# Usage : ./build.sh            → construit l'app
#         ./build.sh --install  → construit puis installe dans /Applications et lance
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Ristretto.app"

FLAGS=(-c release)
if ! swift build "${FLAGS[@]}" 2>/dev/null; then
  # Le nouveau moteur de build (swift-build) peut échouer sur une installation
  # des Command Line Tools abîmée : on se rabat sur le moteur historique.
  echo "⚠︎ Échec du moteur de build par défaut, repli sur --build-system native"
  FLAGS+=(--build-system native)
  swift build "${FLAGS[@]}"
fi
BIN_DIR="$(swift build "${FLAGS[@]}" --show-bin-path 2>/dev/null)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Ristretto" "$APP/Contents/MacOS/Ristretto"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# Icône : PNG 1024 → .icns (régénérer le PNG avec Scripts/make-icon.swift)
ICONSET="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s Resources/AppIcon-1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) Resources/AppIcon-1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"
echo "✓ $APP"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x Ristretto || true
  rm -rf /Applications/Ristretto.app
  cp -R "$APP" /Applications/
  # Force Launch Services / Spotlight à relire l'icône
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/Ristretto.app
  touch /Applications/Ristretto.app
  open /Applications/Ristretto.app
  echo "✓ Installé dans /Applications et lancé"
fi
