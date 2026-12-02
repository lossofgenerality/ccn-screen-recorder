#!/bin/bash
# © Computational Classnotes · CC BY-NC-SA 4.0
# Builds Screen Recorder.app — requires Xcode 16+ (or 26) command line tools.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Screen Recorder.app"
ARCH="$(uname -m)"
SDK="$(xcrun --sdk macosx --show-sdk-path)"

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

xcrun swiftc -O -parse-as-library \
  -sdk "$SDK" -target "${ARCH}-apple-macos15.0" \
  Sources/ScreenRecorder/*.swift \
  -o "$APP/Contents/MacOS/ScreenRecorder"

cp Info.plist "$APP/Contents/Info.plist"

# --- Release and build stamping (GitHub ccn-hoshino-and-colleagues, common/working-practice.md) ---
# The release string comes from VERSION; the build is the UTC time of the commit, YYYY.MM.DD-HHMM
# (the time of building when there is no Git copy or there are uncommitted changes). No Git commit strings.
RELEASE="$(grep -v '^[[:space:]]*#' VERSION 2>/dev/null | grep -v '^[[:space:]]*$' | head -1 | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
RELEASE="${RELEASE:-Screen Recorder unreleased}"
if git rev-parse --git-dir >/dev/null 2>&1 && git diff --quiet HEAD -- . 2>/dev/null; then
  STAMP="$(TZ=UTC git log -1 --date=format-local:'%Y %m %d %H %M' --format=%cd)"
else
  STAMP="$(date -u +'%Y %m %d %H %M')"
fi
read -r Y M D h m <<< "$STAMP"
BUILD="$Y.$M.$D-$h$m"
MONTHS=(January February March April May June July August September October November December)
UPDATED="$((10#$D)) ${MONTHS[$((10#$M - 1))]} $Y, $h:$m UTC"
SHORT="$(echo "$RELEASE" | grep -oE '[0-9]+\.[0-9]+' | head -1)"
PLIST="$APP/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "${SHORT:-0.0}"   "$PLIST"
plutil -replace CFBundleVersion            -string "$Y.$M.$D.$h$m"   "$PLIST"
plutil -replace CCNRelease                 -string "$RELEASE"        "$PLIST"
plutil -replace CCNBuild                   -string "$BUILD"          "$PLIST"
plutil -replace CCNUpdated                 -string "$UPDATED"        "$PLIST"
echo "Release: $RELEASE · build $BUILD · updated $UPDATED"
cp Resources/AppIcon.icns Resources/CCNLogo.png Resources/BricolageGrotesque-Bold.ttf Resources/BricolageGrotesque-OFL.txt "$APP/Contents/Resources/"

# Signing: use a stable identity if one exists, so macOS keeps the
# Screen Recording / Microphone permissions across rebuilds.
# Create one once: Keychain Access → Certificate Assistant → Create a Certificate…
#   Name: "CCN Code Signing", Identity Type: Self Signed Root, Certificate Type: Code Signing
IDENTITY="${SIGN_IDENTITY:-}"
if [ -z "$IDENTITY" ]; then
  for name in "CCN Code Signing" "Apple Development"; do
    if security find-identity -v -p codesigning | grep -q "$name"; then IDENTITY="$name"; break; fi
  done
fi
if [ -n "$IDENTITY" ]; then
  echo "Signing with: $IDENTITY"
  codesign --force --deep --sign "$IDENTITY" "$APP"
else
  echo "Signing ad-hoc (permissions must be re-granted after each rebuild)"
  codesign --force --deep --sign - "$APP"
fi

echo "Built: $APP"
echo "Run:   open \"$APP\""
