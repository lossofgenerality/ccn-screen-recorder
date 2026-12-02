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

Screen Recorder follows the CCN rules in GitHub ccn-hoshino-and-colleagues (`common/working-practice.md`: "release versions", "no version numbers in file names", "every asset shows when it was last updated").

1. **One release string for everything,** kept in **`VERSION`**: `<name> <major>.<minor><stage><n>`, where the stage is `a` for alpha, `b` for beta and `f` for the final release, each with its number except `f` (for example `Screen Recorder 1.2a1`, `1.2b1`, `1.2f`). The current release is **Screen Recorder 1.1f**. No Git commit strings appear in it.
2. **The build** is the UTC time of the commit, `YYYY.MM.DD-HHMM` (the time of building when the folder is not a Git copy or has uncommitted changes). `build.sh` stamps the release, the build and the date and time last updated into the app (`CCNRelease`, `CCNBuild`, `CCNUpdated`; `CFBundleShortVersionString` gets `<major>.<minor>`).
3. **The app shows them** in the window footer and the About panel, for example `Screen Recorder 1.1f · build 2026.12.02-1930 · updated 2 December 2026, 19:30 UTC`.
4. **No version numbers in file names:** files are updated in place and Git keeps the history. The release download is `Screen-Recorder-macOS.zip`.
5. **The commits behind each release** are listed in `releases/<release>.md` (for example `releases/Screen-Recorder-1.1f.md`), and `CHANGELOG.md` says what changed.

**Making a release**

```bash
# 1. set the new release string in VERSION, e.g. "Screen Recorder 1.2a1"
# 2. add its section to CHANGELOG.md and write releases/Screen-Recorder-1.2a1.md
git add -A && git commit -m "Screen Recorder 1.2a1"
git push                      # the Release workflow tags, builds and publishes it
./build.sh                    # a local build shows Screen Recorder 1.2a1 · build <UTC of the commit>
```

**Releases publish themselves.** When `VERSION` changes on `main`, the workflow `.github/workflows/release.yml` builds the app on a macOS machine, zips it as `Screen-Recorder-macOS.zip`, and publishes the release (tag `1.2a1`, title `Screen Recorder 1.2a1`, notes from `CHANGELOG.md`). It never publishes the same release twice, and can also be started by hand under **Actions → Release → Run workflow**. The app built there is signed ad hoc and is not notarised: the first time, right-click it, choose **Open**, then **Open** again.

## Branding

`Resources/ccn-logo.svg` is the CCN app icon source: the CCN tile (`common/brand/ccn-tile.svg`, since 1.2f). `build.sh` copies `AppIcon.icns` (the Dock/Finder icon) and `CCNLogo.png` (the logo in the window header and the About panel) into the app bundle. **Screen Recorder → About Screen Recorder** (or a click on the logo) shows the production-team credits and the copyright line.
