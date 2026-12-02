#!/bin/zsh
# Builds release binary and assembles an app bundle (ad-hoc signed).
# Usage: build-app.sh [output.app]   (default dist/Fylladio.app; tests use .build/test/Fylladio.app so a running copy is never replaced)
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --product Fylladio
APP=${1:-dist/Fylladio.app}
mkdir -p "$(dirname "$APP")"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Fylladio "$APP/Contents/MacOS/Fylladio"
cp Resources/Info.plist "$APP/Contents/Info.plist"
# Build stamp shown in About: local time and commit (+ if the working tree had uncommitted changes).
COMMIT=$(git rev-parse --short HEAD 2>/dev/null || echo none)
[[ -n "$(git status --porcelain 2>/dev/null)" ]] && COMMIT="$COMMIT+"
/usr/libexec/PlistBuddy -c "Add :FylladioBuildTime string $(date '+%Y-%m-%d %H:%M')" -c "Add :FylladioCommit string $COMMIT" "$APP/Contents/Info.plist"
cp Resources/Fylladio.icns "$APP/Contents/Resources/"   # fails the build if the icon is missing
codesign --force --sign - "$APP"
echo "Built $APP"
