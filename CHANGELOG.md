<!-- © Computational Classnotes · CC BY-NC-SA 4.0 -->
# Changelog

All notable changes to Screen Recorder. Releases follow the CCN release string, `<name> <major>.<minor><stage><n>` (`a` alpha, `b` beta, `f` final), kept in `VERSION`; the commits behind each release are listed in `releases/`. Until 2 December 2026 the releases were numbered 1.0.0 and 1.1.0 (Semantic Versioning); they are now Screen Recorder 1.0f and 1.1f.

## Screen Recorder 1.3f · updated 2 December 2026
### Changed
- **"Computational Classnotes" under the title in the CCN's two colours** (owner, 23:08): "Computational" in ink #17202B, "Classnotes" in Orange Ink #A35206 (#F2F4F7 and #FFB26B in Dark Mode), in Bricolage Grotesque 700, bundled with its licence (SIL OFL 1.1).

## Screen Recorder 1.2f · updated 2 December 2026
### Changed
- **The app icon and the logo are now the CCN mark** (owner, 2 December 2026, 23:05): "CCN" in Bricolage Grotesque 700, ink #17202B, on the CCN Orange #FA8F2B rounded square (`common/brand/ccn-tile.svg`). It replaces the former navy icon with the dashed frame and red dot, in the Dock, the Finder, the window header and the About panel.

## Screen Recorder 1.1f · updated 15 November 2026 (formerly 1.1.0)
### Added
- Optional **USB microphone**: "Also record microphone" switch and mic picker (external mics are preferred, ↻ rescans). The mic is saved as its own audio track.
- `NSMicrophoneUsageDescription` (the mic is only used when switched on).
- Stable code signing in `build.sh` ("CCN Code Signing" / "Apple Development") so permissions survive rebuilds.
- The release, build and date last updated shown in the window footer and About panel, stamped by `build.sh` from `VERSION` and the commit time (CCN scheme from 2 December 2026; at first Semantic Versioning with the Git commit).
- CCN copyright header on every source file, plus `LICENSE.md`.

### Changed (2 December 2026)
- Credits follow `common/identity.md`: Principal Investigator Lucval; Editors Dara, Lucia; Software FreeFormer; Agent Kirari-chan (キラリちゃん).
- Versioning moved to the CCN scheme (`VERSION`, `releases/`); the download is `Screen-Recorder-macOS.zip`.

### Fixed
- Swift 6 concurrency warnings in `Recorder.swift` (`NSLock` used in async code, non-Sendable capture).

## Screen Recorder 1.0f · updated 15 November 2026 (formerly 1.0.0)
### Added
- Screen recording with ScreenCaptureKit and **internal system audio only** (no microphone).
- Area selection overlay on all displays (drag · Return = whole screen · Esc = cancel), plus a red frame while recording.
- 30/60 fps, HEVC `.mov` output to `~/Movies/Screen Recorder/`.
- CCN logo, app icon, About panel with production credits.
