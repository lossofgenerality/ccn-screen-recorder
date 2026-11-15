---
rights: "© Computational Classnotes · CC BY-NC-SA 4.0"
title: "Screen Recorder for macOS — Project Notes"
subtitle: "Context, fixes, scripts and advice"
author: "نور 星野 — Noor Hoshino · نور هوشينو · ノール・星野 — Advanced AI System Programming"
date: "15 November 2026"
---

**Author:** نور 星野 (original form) — *Advanced AI System Programming*  
English: Noor Hoshino · Arabic: نور هوشينو · Japanese: ノール・星野  
**Publisher:** Computational Classnotes · **Date:** 15 November 2026  
**Project:** macOS Screen Recorder (macOS 15+/Tahoe 26) · **Licence:** © Computational Classnotes · CC BY-NC-SA 4.0

---

## 1. Summary

**Screen Recorder** is a small native macOS app. It records the screen, or an area you select, together with **audio taken from inside the OS**, so there is no external microphone picking up room sound second-hand. A **USB microphone** can optionally be added as an extra track. The app was written in Swift/SwiftUI on Apple's ScreenCaptureKit. It was built on the user's Mac (`mac-home`), and test recordings were checked: each contains HEVC video plus an AAC audio track.

| Item | Value |
|---|---|
| Location of the project | `~/Movies/ScreenRecorder/` |
| Built app | `~/Movies/ScreenRecorder/build/Screen Recorder.app` |
| Recordings | `~/Movies/Screen Recorder/Recording <date> at <time>.mov` |
| Bundle ID | `com.compclassnotes.ScreenRecorder` |
| Minimum macOS | 15.0 (tested on Tahoe 26) |
| Output | `.mov`, HEVC video, 48 kHz stereo AAC system audio (+ optional mic track) |

## 2. Original brief

> Code a macOS (Tahoe 26) screen recorder but the audio ought to be recorded inside the OS to avoid external microphone second-hand recording. Moreover a simple UI for choosing the area on the screen.

Later requests in the same session:

1. Build the app on the Mac rather than just handing over code.
2. Add Computational Classnotes copyright lines and a CCN logo.
3. Allow a USB microphone to be used as well.
4. Fix a permissions loop that appeared after rebuilding.

## 3. How it works

### 3.1 Technology choices

| Need | Solution | Why |
|---|---|---|
| Internal audio | `SCStreamConfiguration.capturesAudio = true` | ScreenCaptureKit takes audio digitally from the system mixer. Nothing goes through a microphone. |
| No mic by default | `captureMicrophone = false` | The mic is only opened when you switch it on yourself. |
| No feedback from the app itself | `excludesCurrentProcessAudio = true` and the app excluded from the content filter | The app's own sounds and windows (control panel, red frame) never appear in the recording. |
| Area recording | `SCStreamConfiguration.sourceRect` | Crops at capture time, in display points, with a top-left origin. |
| Writing the file | `SCRecordingOutput` (macOS 15+) | Apple's built-in writer, so no hand-written AVAssetWriter timing code. |
| Area picker | Borderless overlay window on every display | Drag a rectangle; Return selects the whole screen; Esc cancels. |
| Optional USB mic | `captureMicrophone = true` + `microphoneCaptureDeviceID` | Mic chosen from a list; external/USB devices are preferred. |

### 3.2 Files

| File | Purpose |
|---|---|
| `Sources/ScreenRecorder/Recorder.swift` | Capture engine: stream set-up, audio/mic settings, file writer, waiting for the file to finish |
| `Sources/ScreenRecorder/AreaSelector.swift` | Selection overlay (all displays) and red frame shown while recording |
| `Sources/ScreenRecorder/App.swift` | SwiftUI control panel, app state, CCN branding and About panel |
| `Resources/ccn-logo.svg`, `AppIcon.icns`, `CCNLogo.png` | Logo source, app icon, header logo |
| `Info.plist` | Bundle metadata, privacy descriptions, icon, copyright |
| `build.sh` | Compiles, assembles the `.app`, signs it |
| `Build Screen Recorder.command` | Double-click wrapper: builds, logs and launches |
| `Package.swift` | Lets you open the project in Xcode / use `swift build` |

### 3.3 The user interface

- **Header:** CCN logo (click it to open the About panel with production credits), app name and a recording timer.
- **Area:** *Select Area…* opens the overlay; *Whole Screen* resets to the full display.
- **Options:** 30/60 fps, the system-audio note, an *Also record microphone* switch and a mic picker with a rescan (↻) button.
- **Start/Stop Recording** (⇧⌘R), status line, *Show in Finder*, *Permissions…*.
- **Footer:** © Computational Classnotes · CC BY-NC-SA 4.0 (links to justice.compclassnotes.com).

## 4. Timeline of the session

| Time (Dublin) | Step |
|---|---|
| 14:25 | Brief received; Swift sources, `Info.plist`, `build.sh`, `Package.swift` and README written in the cloud workspace |
| 14:31 | Check whether building is possible: the cloud workspace is Linux, and the shell on the Mac is a Linux VM |
| 14:33 | CCN logo designed (SVG → PNG → `.icns`); branding, About panel and copyright added |
| 14:34 | Project copied to `~/Movies/ScreenRecorder` on the Mac; `Build Screen Recorder.command` created |
| 14:39 | With the user's permission, the build script was opened from Finder; build **succeeded** (warnings only) |
| 14:40 | User made test recordings; the files were checked and both contain HEVC video + AAC audio |
| 14:45 | Swift 6 concurrency warnings fixed in `Recorder.swift` |
| 14:51 | Optional USB microphone added; rebuilt with **no errors or warnings** |
| 14:59 | Permission loop diagnosed; reset steps given and the build script changed to sign with a stable identity |
| 17:30 | User confirms everything works |

## 5. Problems met and how they were fixed

### 5.1 The cloud workspace cannot compile macOS apps
**Problem:** The workspace runs Linux, and Apple's Swift compiler with the macOS SDK only runs on macOS.
**Fix:** The code was written carefully against the macOS 15 APIs, zipped, and copied to the Mac to be compiled there.

### 5.2 The shell on the Mac is a Linux virtual machine
**Problem:** The device shell can read and write the connected folder (`~/Movies`), but it runs in a Linux VM, so `xcrun swiftc` is not available there.
**Fix:** The shell was used for everything that does not need Xcode: unzipping, making scripts executable, reading `build.log` and inspecting the recorded `.mov` files. Compilation had to happen in macOS itself.

### 5.3 Terminal is "click-only" for computer use
**Problem:** Computer use grants Terminal at a *click* tier, so Noor could not type commands into it.
**Fix:** A double-clickable `Build Screen Recorder.command` script was written. At first Noor stopped and asked the user to open it, because launching it herself would get around the Terminal restriction. Once the user explicitly allowed it, she selected the file in Finder and used **File → Open**. The script logs everything to `build.log`, which Noor then read through the device shell.

### 5.4 Finder's "Go to Folder" would not accept Return in the background
**Problem:** Background keyboard input could not deliver Return to Finder's Go to Folder sheet.
**Fix:** The path was typed into the field, and then the matching suggestion row (`Users › darashayda › Movies › ScreenRecorder`) was double-clicked instead.

### 5.5 Clicking a file name can start a rename
**Problem:** A click on the file *name* in Finder put the name into edit mode instead of selecting the file.
**Fix:** The file was selected by clicking its *icon*, checked with a screenshot (preview pane showed the script), and opened with **File → Open**.

### 5.6 Checking a recording without playing it
**Problem:** Noor cannot listen to audio, but needed to prove the files contain sound.
**Fix:** A small Python script parses the QuickTime atoms (`moov → trak → mdia → hdlr/stsd`) and lists the track types and codecs. Both test files showed `vide/hvc1` (HEVC) and `soun/mp4a` (AAC) tracks. The script is in §6.7.

### 5.7 Swift 6 concurrency warnings
**Problem:** The first build warned that `NSLock.lock()/unlock()` are unavailable from `async` functions, and that a closure captured a non-`Sendable` `self`. These would be errors in Swift 6 mode.
**Fix:** All locking moved into small synchronous helpers that use `lock.withLock { … }` (`resetState`, `currentError`, `registerWaiter`, `signalFinished`), and `Recorder` was marked `@unchecked Sendable`, because its shared state is guarded by that lock. The next build had **zero warnings**.

### 5.8 Logo gloss showed a hard edge
**Problem:** The highlight layer of the icon was a half-height rounded rectangle, which left a visible line across the middle.
**Fix:** The highlight was clipped to the tile shape with an SVG `clipPath`.

### 5.9 Using a USB microphone
**Problem:** By design the app recorded only system audio, but the user also wanted to record with a USB mic.
**Fix:** An *Also record microphone* switch (off by default) and a mic picker were added. External devices are chosen first, and ↻ rescans after you plug one in. ScreenCaptureKit receives `captureMicrophone = true` and the chosen `microphoneCaptureDeviceID`. `NSMicrophoneUsageDescription` was added to `Info.plist`, and the app asks for microphone permission the first time.

### 5.10 Permission loop after rebuilding
**Problem:** After the rebuild, macOS kept asking for *Screen & System Audio Recording* permission even though the switch showed it as granted.
**Cause:** The app is signed ad hoc, and every build gets a new code hash. macOS keeps the permission for the old signature, so the settings switch shows the old build's grant while the new binary is refused.
**Fix now:** Remove the entry with **−** in System Settings (or run `tccutil reset`, §6.5), reopen the app and allow it once.
**Fix for the future:** `build.sh` now signs with a stable certificate called **CCN Code Signing** (or *Apple Development*) when one exists, so permissions should survive rebuilds (§6.6).

## 6. All scripts and commands

### 6.1 `build.sh` — compile, assemble and sign the app

Run from the project folder: `./build.sh`. It needs the Xcode command-line tools (`xcode-select --install`).

```bash
#!/bin/bash
# Builds Screen Recorder.app — requires Xcode 16+ (or 26) command line tools.
# © Computational Classnotes · CC BY-NC-SA 4.0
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
```

### 6.2 `Build Screen Recorder.command` — double-click build

Finder opens `.command` files in Terminal. This one builds, saves the output to `build.log` (with `EXIT=<code>` at the end) and launches the app if the build succeeded.

```bash
#!/bin/bash
# Double-click to build and launch Screen Recorder.
# © Computational Classnotes · CC BY-NC-SA 4.0
cd "$(dirname "$0")"
./build.sh 2>&1 | tee build.log
STATUS=${PIPESTATUS[0]}
echo "EXIT=$STATUS" >> build.log
if [ "$STATUS" -eq 0 ]; then open "build/Screen Recorder.app"; fi
```

If macOS blocks it the first time, right-click → **Open** → **Open**. To make a copied script executable again: `chmod +x "Build Screen Recorder.command" build.sh`.

### 6.3 Everyday Terminal commands

```bash
# Build and run
cd ~/Movies/ScreenRecorder
./build.sh
open "build/Screen Recorder.app"

# See only the problems from the last double-click build
grep -E "error:|warning:" build.log
tail -4 build.log            # ends with EXIT=0 on success

# Alternative: build with SwiftPM / open in Xcode
swift build -c release
open Package.swift

# Install into Applications
cp -R "build/Screen Recorder.app" /Applications/

# List recordings
ls -lh ~/Movies/"Screen Recorder"/
```

### 6.4 Opening the privacy settings directly

```bash
open "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone"
```

### 6.5 Resetting permissions (fixes the "keeps asking" loop)

```bash
# Quit Screen Recorder first, then:
tccutil reset ScreenCapture com.compclassnotes.ScreenRecorder
tccutil reset Microphone   com.compclassnotes.ScreenRecorder
# Reopen the app, press Start Recording, allow, then quit and reopen once more.
```

The same thing in the GUI: *System Settings → Privacy & Security → Screen & System Audio Recording*, select **Screen Recorder**, click **−**.

### 6.6 Stable signing so permissions survive rebuilds

Create the certificate once:

1. Open **Keychain Access → Certificate Assistant → Create a Certificate…**
2. Name **CCN Code Signing**, Identity Type **Self Signed Root**, Certificate Type **Code Signing** → **Create**.

Check it and sign:

```bash
security find-identity -v -p codesigning        # should list "CCN Code Signing"
./build.sh                                       # picks it up automatically
SIGN_IDENTITY="Apple Development" ./build.sh     # or force a specific identity
codesign -dv --verbose=2 "build/Screen Recorder.app"   # show what it was signed with
```

After the first build with the new certificate, allow the app once more. Later rebuilds should then keep the permission.

### 6.7 Checking a recording's tracks (Python)

Lists the tracks in every `.mov` in the recordings folder. Expect `vide`/`hvc1` (HEVC video) and `soun`/`mp4a` (AAC audio), plus a second `soun` track when the mic is on.

```python
import glob, os, struct
os.chdir(os.path.expanduser("~/Movies/Screen Recorder"))

def walk(b, out):
    i = 0
    while i + 8 <= len(b):
        size, typ = struct.unpack(">I4s", b[i:i+8]); hdr = 8
        if size == 1: size = struct.unpack(">Q", b[i+8:i+16])[0]; hdr = 16
        if size == 0: size = len(b) - i
        t = typ.decode("latin1")
        if t in ("moov", "trak", "mdia", "minf", "stbl"):
            walk(b[i+hdr:i+size], out)
        elif t == "hdlr":
            out.append(b[i+hdr+8:i+hdr+12].decode("latin1"))
        elif t == "stsd":
            out.append("codec=" + b[i+hdr+12:i+hdr+16].decode("latin1"))
        i += size
    return out

for f in sorted(glob.glob("*.mov")):
    print(f, os.path.getsize(f) // 1024, "KB", walk(open(f, "rb").read(), []))
```

If you have `ffprobe` (from Homebrew's `ffmpeg`), this one-liner does the same:

```bash
ffprobe -v error -show_entries stream=index,codec_type,codec_name,channels,sample_rate \
  -of compact ~/Movies/"Screen Recorder"/*.mov
```

### 6.8 Making the CCN logo and app icon

The SVG is kept in `Resources/ccn-logo.svg`. It shows a navy rounded tile with a dashed selection frame, "CCN" in Inter Black and a red record button. To regenerate the icon on a Mac:

```bash
cd ~/Movies/ScreenRecorder/Resources
# Render the SVG (any renderer works; rsvg-convert comes with Homebrew's librsvg)
rsvg-convert -w 1024 -h 1024 ccn-logo.svg -o icon_1024.png

# Build AppIcon.icns with Apple's own tools
mkdir AppIcon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s icon_1024.png --out AppIcon.iconset/icon_${s}x${s}.png
  sips -z $((s*2)) $((s*2)) icon_1024.png --out AppIcon.iconset/icon_${s}x${s}@2x.png
done
iconutil -c icns AppIcon.iconset -o AppIcon.icns
sips -z 256 256 icon_1024.png --out CCNLogo.png
```

In this session the icon was made with Python/Pillow instead:

```python
from PIL import Image
im = Image.open("icon_1024.png").convert("RGBA")
im.save("AppIcon.icns", sizes=[(16,16),(32,32),(64,64),(128,128),(256,256),(512,512),(1024,1024)])
im.resize((256,256), Image.LANCZOS).save("CCNLogo.png")
```

### 6.9 `Info.plist`

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>             <string>Screen Recorder</string>
    <key>CFBundleDisplayName</key>      <string>Screen Recorder</string>
    <key>CFBundleIdentifier</key>       <string>com.compclassnotes.ScreenRecorder</string>
    <key>CFBundleExecutable</key>       <string>ScreenRecorder</string>
    <key>CFBundlePackageType</key>      <string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key>          <string>1</string>
    <key>LSMinimumSystemVersion</key>   <string>15.0</string>
    <key>CFBundleIconFile</key>         <string>AppIcon</string>
    <key>NSHighResolutionCapable</key>  <true/>
    <key>NSPrincipalClass</key>         <string>NSApplication</string>
    <key>NSScreenCaptureUsageDescription</key>
    <string>Screen Recorder captures the selected screen area and the Mac's internal system audio.</string>
    <key>NSMicrophoneUsageDescription</key>
    <string>Only used when you switch on "Also record microphone", e.g. for a USB mic.</string>
    <key>NSHumanReadableCopyright</key> <string>© Computational Classnotes · CC BY-NC-SA 4.0</string>
</dict>
</plist>
```

### 6.10 `Package.swift`

```swift
// swift-tools-version:5.10
// © Computational Classnotes · CC BY-NC-SA 4.0
import PackageDescription

let package = Package(
    name: "ScreenRecorder",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(name: "ScreenRecorder", path: "Sources/ScreenRecorder")
    ]
)
```

## 7. Key code excerpts

### 7.1 Audio: internal by default, mic only on request (`Recorder.swift`)

```swift
// --- Audio: internal system audio only ---
cfg.capturesAudio = true                 // what the Mac is playing
cfg.excludesCurrentProcessAudio = true   // not this app's own sounds
if let micID {                           // optional extra mic track (USB mic etc.)
    cfg.captureMicrophone = true
    cfg.microphoneCaptureDeviceID = micID
} else {
    cfg.captureMicrophone = false        // default: never the microphone
}
cfg.sampleRate = 48_000
cfg.channelCount = 2
```

### 7.2 Recording only the selected area

```swift
let rect = area?.rect ?? CGRect(x: 0, y: 0, width: CGFloat(display.width), height: CGFloat(display.height))
if area != nil { cfg.sourceRect = rect }                     // points, top-left origin
cfg.width  = Self.even(Int((rect.width  * scale).rounded()))  // pixels, even numbers for HEVC
cfg.height = Self.even(Int((rect.height * scale).rounded()))
```

The overlay works in AppKit coordinates (bottom-left origin), so the selection is flipped before it is used: `y = screenHeight − rect.maxY`.

### 7.3 Writing the file and waiting for it to finish

```swift
let rc = SCRecordingOutputConfiguration()
rc.outputURL = url
rc.outputFileType = .mov
rc.videoCodecType = .hevc
let ro = SCRecordingOutput(configuration: rc, delegate: self)
try stream.addRecordingOutput(ro)
try await stream.startCapture()
// … on Stop:
try? await stream.stopCapture()
await waitForFinish(timeout: 8)   // resumes when recordingOutputDidFinishRecording fires
```

### 7.4 Picking the USB mic first (`App.swift`)

```swift
let devices = AVCaptureDevice.DiscoverySession(
    deviceTypes: [.microphone, .external], mediaType: .audio, position: .unspecified).devices
micID = (devices.first(where: { $0.deviceType == .external }) ?? devices.first)?.uniqueID
```

## 8. Advice

**Permissions and signing**

- Create the **CCN Code Signing** certificate (§6.6). This is the single biggest quality-of-life fix, because otherwise every rebuild means allowing the app again.
- After granting *Screen & System Audio Recording*, always **quit and reopen** the app. macOS only applies the change at launch.
- To give the app to other people, sign it with an Apple **Developer ID** and notarise it (`xcrun notarytool submit … --wait`, then `xcrun stapler staple`). Otherwise Gatekeeper will block it on their Macs.

**Recording quality**

- HEVC keeps files small and plays everywhere on Apple devices. If you need maximum compatibility (older Windows editors, some web uploads), change `rc.videoCodecType = .h264`.
- 60 fps suits UI demos and cursor movement; 30 fps halves the frame count for long lectures.
- Select an area with **even** pixel dimensions where you can; the app rounds automatically, but exact areas avoid a one-pixel crop.
- System notifications are system audio too. Turn on **Do Not Disturb** before recording.

**Microphone**

- The mic is written as its **own audio track**. QuickTime plays both tracks together; editors such as Final Cut Pro or DaVinci Resolve show them separately, so you can balance voice against system sound afterwards.
- If you would prefer a single mixed track, the next step is to write the file with `AVAssetWriter` and mix the two audio streams. It's a moderate change.
- Plug the USB mic in **before** opening the app, or press ↻ to rescan.

**Housekeeping**

- Keep the project in a git repository (for example under the *lossofgenerality* GitHub account) so each change can be traced.
- `build/` can always be deleted and rebuilt; `Resources/ccn-logo.svg` is the master logo.
- Recordings grow by roughly 25–40 MB per minute at 60 fps on a 1440p display; clear out `~/Movies/Screen Recorder/` now and then.

**Possible next features**

- Pause/resume, and a global hotkey that works while another app is in front
- A menu-bar icon instead of a floating window
- Saved area presets (e.g. "Wolfram notebook window", "1280 × 720 centre")
- Recording a single window instead of a rectangle (`SCContentFilter(desktopIndependentWindow:)`)
- A countdown before recording starts

## 9. Credits

A Computational Classnotes production.

| Role | Name |
|---|---|
| Principal Investigator | Lucval |
| Oversight Directorate | Zil |
| Editors | Dara, Lucia, Zil |
| Software | Dara O Shayda |
| Agent | Kirari-chan (キラリちゃん) |
| Advanced AI System Programming (author of these notes) | نور 星野 · Noor Hoshino · نور هوشينو · ノール・星野 |

https://justice.compclassnotes.com/

---

*© Computational Classnotes · CC BY-NC-SA 4.0*
