# Changelog

## [Unreleased]

## [0.3.0] - 2027-01-02

### Added

- Route an app to up to 16 outputs at once from the patchbay or the mixer. Each app still contributes one recording send and the chat detector uses one input.
- Adjust Low, Mid and High by ±12 dB per app and turn on Voice Clarity, with lock-free 10 ms EQ crossfades across callbacks. Recordings stay pre-EQ.
- Scroll over the menu bar icon to adjust chat balance (sharing the center detent and ignoring momentum), or hold Option or Shift to adjust master volume. Right-click or Control-click apps and patchbay outputs for quick actions.
- Follow the first-run routing card, pin or hide apps across launches, and search by name in either view.
- Read held peaks and latched full-scale warnings on the vials. Artery follows macOS Reduce Motion, Reduce Transparency and Increase Contrast across views and the shortcut overlay.

### Changed

- Upgraded both Blood workspaces from 0.0.19 to 0.0.30.
- Split the Core Audio bindings, app audio engine and vial renderer into smaller modules.

### Fixed

- Core Audio property listeners flag device and stream changes. Artery silences invalid layouts and reopens affected routes when AirPods or other Bluetooth headsets switch sample rates.
- Preserved active recordings and live meters across output changes (switching to a same-rate sibling route when available), reset retry backoff on app relaunch, surfaced hidden app failures, reset search on close, and aligned VoiceOver slider geometry in the Outputs sheet.

## [0.2.0] - 2026-12-25

### Added

- Added Launch at login and a manual GitHub Releases update check to Settings → General.
- Exposed mixer, patchbay and sheet controls to VoiceOver.
- Added Homebrew cask installation and automated cask updates on release.
- Extended the separate [virtual output experiment](experiments/virtual-output/) with Mach IPC, owner checks, crash recovery, route crossfades and a Core Audio playback companion with offline verification.

### Changed

- Improved disk image label contrast in light and dark appearances.
- Re-enabled CI on pushes to `main` and pull requests.

## [0.1.1] - 2026-12-25

### Changed

- Styled the macOS disk image with a Retina background, a custom volume icon and a preset Finder layout.

## [0.1.0] - 2026-12-25

### Added

- Released the menu bar mixer and patchbay for Apple silicon Macs running macOS 15 or later. Core Audio process taps support per-app volume, mute, solo, bypass, output selection and optional on-demand processing.
- Added Headset and Lift chat balance, automatic chat ducking, per-output levels and four saved scenes.
- Added independent recording sends and stereo 32-bit float WAV recording with RF64 support.
- Added keyboard controls, configurable global shortcuts and a simulated preview.
- Published DMG and ZIP packages with SHA-256 checksums.

[Unreleased]: https://github.com/DuoSRX/artery/compare/v0.3.0...HEAD
[0.3.0]: https://github.com/DuoSRX/artery/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/DuoSRX/artery/compare/v0.1.1...v0.2.0
[0.1.1]: https://github.com/DuoSRX/artery/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/DuoSRX/artery/releases/tag/v0.1.0
