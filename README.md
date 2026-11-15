<!-- © Computational Classnotes · CC BY-NC-SA 4.0 -->
*© Computational Classnotes · CC BY-NC-SA 4.0*

# Screen Recorder (macOS 15+ / Tahoe 26)

A small native screen recorder that records **internal system audio only**. The audio comes straight from the OS mixer through ScreenCaptureKit, not from the microphone, so there is no room echo or "second-hand" sound. It also has a drag-to-select overlay for choosing the recording area.


## Build & run

```bash
cd ScreenRecorder
./build.sh
open "build/Screen Recorder.app"
```

You need the Xcode command-line tools (`xcode-select --install`) or the full Xcode. Another option is to open `Package.swift` in Xcode and run it from there.

## First launch: permission

macOS asks for **Screen & System Audio Recording** permission. Grant it in *System Settings → Privacy & Security → Screen & System Audio Recording*, then **quit and relaunch** the app. The app's **Permissions…** button opens that settings pane.

> The app is ad-hoc signed, so each rebuild looks like a new app to macOS and you may need to toggle the permission again after rebuilding.

## Using it

1. Click **Select Area…**. A dimmed overlay appears on every display.
   * Drag to draw a rectangle (its size is shown in points).
   * **Return** selects the whole screen under the cursor. **Esc** cancels.
2. Choose 30 or 60 fps.
3. Click **Start Recording** (or press ⇧⌘R). A red frame marks the area being recorded. The frame and the app's own window are excluded from the video.
4. Click **Stop Recording**. The `.mov` file (HEVC video plus 48 kHz stereo system audio) is saved to `~/Movies/Screen Recorder/` and shown in Finder.

You can also stop with macOS's own screen-sharing control in the menu bar. The file is still finalised and saved.

## Using a USB microphone (optional)

System audio is always recorded internally. To add your voice as well:

1. Plug in the USB mic, then switch on **Also record microphone**.
2. Pick the mic from the list. External/USB mics are chosen first; click ↻ to rescan after plugging one in.
3. The first time, macOS asks for **Microphone** permission.

The microphone is saved as its own audio track alongside the system-audio track. When the switch is off, the mic is never opened.

## How the audio stays internal

In `Recorder.swift`:

| Setting | Effect |
|---|---|
| `capturesAudio = true` | Captures what the Mac is playing, taken digitally from the OS |
| `captureMicrophone = false` | The microphone is never opened (unless you switch the mic option on) |
| `excludesCurrentProcessAudio = true` | This app's own sounds are left out |

The microphone is only opened when you switch it on yourself.

## Files

| File | Purpose |
|---|---|
| `Sources/ScreenRecorder/Recorder.swift` | ScreenCaptureKit stream with `sourceRect` cropping, system-audio settings, `SCRecordingOutput` file writer |
| `Sources/ScreenRecorder/AreaSelector.swift` | Multi-display selection overlay and the red recording frame |
| `Sources/ScreenRecorder/App.swift` | SwiftUI control panel and app state |
| `Info.plist`, `build.sh`, `Package.swift` | App bundle and build |

## Versioning

- The version is stored in **`VERSION`** (Semantic Versioning, e.g. `1.1.0`). It's the only place to change it.
- `build.sh` copies it into the app as `CFBundleShortVersionString`. It sets the build number (`CFBundleVersion`) to the Git commit count and records the short commit hash (`CCNGitCommit`, with `-dirty` if there are uncommitted changes). If there's no Git repository, it uses a timestamp and `local`.
- The app shows the full string in the window footer and the About panel, e.g. `v1.1.0 (build 12, a1b2c3d)`.
- `CHANGELOG.md` lists what changed in each version.

**Making a release**

```bash
echo "1.2.0" > VERSION                 # bump: PATCH = fix, MINOR = feature, MAJOR = breaking
# add a "## [1.2.0]" section to CHANGELOG.md
git add -A && git commit -m "Release 1.2.0"
git tag -a v1.2.0 -m "Screen Recorder 1.2.0"
git push && git push --tags            # GitHub then lists it under Releases
./build.sh                              # the app now reports v1.2.0 (build N, <commit>)
```

When you upload through the GitHub website instead, make the release on the repository's **Releases → Draft a new release** page with the tag `v1.2.0`.

## Branding

`Resources/ccn-logo.svg` is the CCN app icon source. `build.sh` copies `AppIcon.icns` (the Dock/Finder icon) and `CCNLogo.png` (the logo in the window header and the About panel) into the app bundle. **Screen Recorder → About Screen Recorder** (or a click on the logo) shows the production-team credits and the copyright line.
