<!-- © Computational Classnotes · CC BY-NC-SA 4.0 -->
# Changelog

All notable changes to Screen Recorder. Versions follow [Semantic Versioning](https://semver.org/): MAJOR.MINOR.PATCH.
The current version is stored in the `VERSION` file. Each release is tagged in Git as `vX.Y.Z`.

## [1.1.0] — 2026-11-15
### Added
- Optional **USB microphone**: "Also record microphone" switch and mic picker (external mics are preferred, ↻ rescans). The mic is saved as its own audio track.
- `NSMicrophoneUsageDescription` (the mic is only used when switched on).
- Stable code signing in `build.sh` ("CCN Code Signing" / "Apple Development") so permissions survive rebuilds.
- Version string shown in the window footer and About panel. `build.sh` fills it in from `VERSION` and Git.
- CCN copyright header on every source file, plus `LICENSE.md`.

### Fixed
- Swift 6 concurrency warnings in `Recorder.swift` (`NSLock` used in async code, non-Sendable capture).

## [1.0.0] — 2026-11-15
### Added
- Screen recording with ScreenCaptureKit and **internal system audio only** (no microphone).
- Area selection overlay on all displays (drag · Return = whole screen · Esc = cancel), plus a red frame while recording.
- 30/60 fps, HEVC `.mov` output to `~/Movies/Screen Recorder/`.
- CCN logo, app icon, About panel with production credits.
