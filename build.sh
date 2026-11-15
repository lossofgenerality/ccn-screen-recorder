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

# --- Version stamping (single source of truth: VERSION file + Git) ---
VERSION="$(grep -v '^[[:space:]]*#' VERSION 2>/dev/null | head -1 | tr -d '[:space:]')"
VERSION="${VERSION:-0.0.0}"
if git rev-parse --git-dir >/dev/null 2>&1; then
  BUILD="$(git rev-list --count HEAD)"                       # commit count → build number
  COMMIT="$(git rev-parse --short HEAD)"
  git diff --quiet HEAD -- . 2>/dev/null || COMMIT="${COMMIT}-dirty"
else
  BUILD="$(date +%Y%m%d%H%M)"                                # no Git yet → timestamp
  COMMIT="local"
fi
PLIST="$APP/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$PLIST"
plutil -replace CFBundleVersion            -string "$BUILD"   "$PLIST"
plutil -replace CCNGitCommit               -string "$COMMIT"  "$PLIST"
echo "Version: $VERSION (build $BUILD, $COMMIT)"
cp Resources/AppIcon.icns Resources/CCNLogo.png "$APP/Contents/Resources/"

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
