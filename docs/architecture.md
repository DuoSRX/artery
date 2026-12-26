# Inside Artery

[Back to Artery](../README.md) · [User guide](guide.md) · [Workspace](#workspace) · [Signal flow](#from-the-dial-to-the-speakers) · [Recording](#recording) · [Validation](#validation)

Artery is written in Blood 0.0.23 and binds macOS frameworks (`CoreAudio`, `AudioToolbox`, `CoreGraphics`, `CoreText`, `AppKit`, `Carbon`, `libSystem`) directly through Blood’s FFI — no virtual audio driver, Objective-C wrapper library, or third-party runtime.

## Workspace

Both the app and the [virtual output experiment](../experiments/virtual-output/) pin Blood 0.0.23. Run [`./scripts/install-blood.sh`](../scripts/install-blood.sh) to install the pinned release. CI and release jobs cache only the toolchain.

Blood stores workspace data under `~/.cache/blood/v1/ws/` by default. If Blood warns about an old `.blood/` directory, move it aside in the affected workspace. Leave `BLOOD_DB` unset for automatic workspace separation, or point it to a distinct directory outside the checkout for each workspace. `make clean` leaves the compiler cache intact.

| Member | Responsibility |
| --- | --- |
| [`app/`](../app/) | Menu bar mixer & patchbay UI, model state, control loop, background workers, and live tap diagnostics |
| [`packages/transport/`](../packages/transport/) | Core Audio process taps, private aggregates, duplex input verification, and real-time IOProc callback |
| [`packages/catalog/`](../packages/catalog/README.md) | Read-only Core Audio + `NSWorkspace` app/device discovery and process grouping |
| [`packages/archive/`](../packages/archive/) | Asynchronous stereo 32-bit float WAV / RF64 writer (`aio_write`, exclusive file creation) |
| [`packages/balance/`](../packages/balance/) | Center-detent balance curves (`Headset` / `Lift`) and chat-ducking envelope |
| [`packages/mixer/`](../packages/mixer/) | Scenes, routing rules, gain math, shortcut validation, and versioned `mix.json` persistence |
| [`packages/desk/`](../packages/desk/) | Native AppKit menu bar host, windows, event dispatch, `performKeyEquivalent:` forwarding, and Carbon global hotkeys |
| [`packages/paint/`](../packages/paint/) | Core Graphics bitmap canvas, Core Text layout, SF Symbols, app icon cache, and PNG export |
| [`packages/liquid/`](../packages/liquid/) | Procedural liquid cables, gravity droplets, and metaball rendering |
| [`tools/silence/`](../tools/silence/) | Isolated silent audio producer (`ArteryProbe`) for `make verify-source` and `make verify-tap` |

### Threads & ownership

- **Main thread ([`app/runtime.blood`](../app/runtime.blood)):** Owns [`Model`](../app/model.blood), settings, views, input handling, and all `Tape` open/close/route mutations.
- **Scan worker ([`app/scans.blood`](../app/scans.blood)):** Runs periodic `catalog.Survey.read()` polls off the main thread and returns owned snapshots.
- **Audio worker ([`app/audio_jobs.blood`](../app/audio_jobs.blood)):** Opens Core Audio taps and private aggregates asynchronously against monotonic ticket IDs so slow HAL operations never block the UI.
- **Tape worker ([`app/tape_worker.blood`](../app/tape_worker.blood)):** Shares exclusive ownership of the active `Tape` with the main thread via a single-slot channel, draining rings every 16 ms during takes so AppKit tracking loops don’t starve recording I/O.
- **Core Audio IOProc ([`packages/transport/render.blood`](../packages/transport/render.blood)):** Real-time audio thread with a zero-heap-allocation budget (`@budget(max_heap_allocs: 0)`), no locks, and no blocking I/O.

## From the dial to the speakers

1. **Event host ([`packages/desk/`](../packages/desk/)):** Translates AppKit mouse/key events and optional Carbon hotkeys into small value types (no keyboard event tap required). Because borderless/menu-less views don’t route Command chords to `keyDown:`, the view intercepts local Command equivalents (`⌘B`, `⌘W`, `⌘R`, `⌘,`, `⌘↩`) in `performKeyEquivalent:`.
2. **Discovery ([`packages/catalog/`](../packages/catalog/README.md), [`app/scans.blood`](../app/scans.blood)):** Groups related Core Audio processes under one app while keeping persistent app IDs and device UIDs separate from live PIDs, object IDs, and sample rates. Initial startup, Enable, and manual Refresh scan synchronously; background polling runs in the scan worker. Core Audio [listeners](../packages/transport/coreaudio_listeners.blood) flag topology changes for an immediate rescan and silence affected sessions when streams, availability or sample rate change. The control loop discards stale surveys and confirms an empty output list before removing routes.
3. **Reconciliation ([`app/audio_reconcile.blood`](../app/audio_reconcile.blood)):** Matches sessions by app ID and output UID and dispatches session-open jobs to the audio worker tagged with a monotonic ticket. If a bypass, scene switch, or route change invalidates a ticket while Core Audio is constructing the aggregate, the control thread closes the late handle on arrival.
4. **Signal verification & playback tap:** A newly seen app starts on a non-muting meter tap. Only after the engine observes a nonzero sample does it open a private muting playback tap and private output aggregate. Each new playback session starts at zero gain until accepted by the control thread.
5. **Real-time callback ([`packages/transport/render.blood`](../packages/transport/render.blood)):** Copies unfiltered input into a single-producer, single-consumer ring. Playback applies optional [EQ](../packages/transport/eq.blood), a ~10 ms gain ramp and a soft knee for filtered audio. Peak metering precedes limiting. A sequence counter protects the atomic coefficients. If an update overlaps the read, the callback keeps its last complete copy for this buffer.
6. **Gain updates ([`packages/balance/`](../packages/balance/), [`packages/mixer/`](../packages/mixer/)):** Combines balance mode, chat ducking, app fader, mute, solo, master, and per-output level/mute into a `[0, 1]` gain written in place to the session’s atomic control block.

### Optional chat detector

[Chat ducking](../app/ducking.blood) polls the largest absolute input sample since the previous tick via a single-reader atomic exchange — separate from the decaying display meters and the recording ring — discarding earlier audio on the first read of a newly selected handle. While armed, the control loop wakes at least every 20 ms even when both windows are closed (a blocked main thread can still delay reaction).

A peak of `0.025` (about −32 dBFS) triggers the standard 10 ms gain ramp. The [envelope](../packages/balance/duck.blood) holds attenuation for 350 ms after the last hit and releases smoothly over 500 ms. Only other non-exempt listening routes change; recording sends stay untouched, and the detector stays off in on-demand mode.

### On-demand tap reconciliation

See [When Artery listens](guide.md#when-artery-listens) for the user-facing rules of **Process on demand** (`Direct`). At the engine layer:

- If **Lift** temporarily pushes a sub-100% fader to unity, the existing tap stays attached rather than flapping to `Direct`.
- A paused chat app that already played keeps its slot in the mix; a relaunched process must re-verify nonzero audio before re-entering managed playback.

### Listening gain & duplex headsets

Each app can pin up to 16 outputs. Each route uses its own private Core Audio aggregate and gain. macOS performs the final sum across aggregates. Removing one route keeps its siblings running. Individual gains are capped at unity with no shared master limiter, and hardware volume and device buffer sizes are left untouched (one 512-frame block at 48 kHz spans ~10.7 ms, which is only part of end-to-end latency).

When an aggregate comes online, [`packages/transport/coreaudio_probe.blood`](../packages/transport/coreaudio_probe.blood) inspects the output device’s input streams and buffer layout (including multi-channel non-interleaved streams). It expects hardware inputs before the tap, rejects hardware input terminals (microphones, line, digital/SPDIF, HDMI, DisplayPort) in the tap slot, asks Core Audio to disable all hardware inputs for the callback, and reads back every enable flag before starting audio. If the mask cannot be verified, session setup fails at the input step; any unexpected extra input during a callback outputs silence and increments `faults`. Stream-order assumptions still need verification on real duplex hardware.

## Changes during playback

- **Helper process changes:** When only an app’s helper list changes, Artery updates the tap description in place.
- **Route handoffs:** For a running app moving outputs, Artery keeps the working session alive until the replacement completes a live callback. The replacement starts muted, and while both routes overlap the outgoing route can only get quieter (capped by its last applied gain and both device gains, so a recording-only parked tap never leaks audio onto a new output). Once the replacement is live, the engine discards overlapping recording samples, closes the old session, and ramps the replacement to target gain.
- **Restarts, faults & retries:** After an app restarts or leaves bypass, Artery re-verifies nonzero audio on a non-muting meter tap before suppressing system playback. Brief callback faults are tracked in a sliding health window; failed opens retry after 2, 4, and 6 seconds. A stalled old callback or exhausted retries retire the outgoing handle, and a lost listening path clears its own solo or balance offset immediately.
- **Lifetime & safety:** A paused app with active attenuation, mute, or pinning keeps its session while its Core Audio client remains connected (which can keep an output awake). Normal teardown frees the 65,536-frame ring while retaining a 1,024-byte control block per installed callback so late callbacks remain harmless; if an in-flight callback never returns on teardown, its ring is retained rather than freed underneath it.

## Recording

[`app/record.blood`](../app/record.blood) locks the confirmed source list at start and selects one raw ring per app. It keeps the same ring while available and discards the queued prefix on a same-rate failover. It prepares taps for selected `Direct` apps while the sheet is open and releases them on cancel.

- **Ownership & I/O:** The main thread and [`app/tape_worker.blood`](../app/tape_worker.blood) trade exclusive ownership of the active `Tape` through a 1-slot channel. While the UI draws or waits on events, the worker wakes every 16 ms to drain aligned blocks from each source’s 65,536-frame ring and sleeps between takes. Only the main thread opens/closes files, changes sends, or tears down taps. [`packages/archive/`](../packages/archive/) writes asynchronously with `aio_write`, creates files exclusively, and promotes the WAV header to RF64 past 4 GB.
- **Clocking:** Core Audio drift-corrects each tap (`drift = 1`) into its own output aggregate, but the recorder sums rings across sessions without cross-aggregate resampling. All recorded sources must therefore share a nominal sample rate, and routes playing through independently clocked devices can drift over long takes.
- **Interruption & recovery:** Any ring overflow (`dropped`), callback fault or short output buffer (`faults`), sample-rate change, 1.3 s source progress stall, or disk write error aborts the take and finalizes the partial WAV. Route handoffs discard overlapping ring prefixes and can leave a short splice.
- **Main-thread stalls:** `tape_worker` continues draining during long AppKit tracking loops (such as window drags), though controls, discovery, and route edits wait until control returns; a multi-second stall while the main thread itself holds the `Tape` slot can still overflow a ring.

## Drawing and interaction

[`packages/paint/`](../packages/paint/) draws text, app icons, SF Symbols, and shapes into Core Graphics bitmaps; the dial, [glass vials](../app/vials.blood), [faders](../app/faders.blood), [liquid cables](../packages/liquid/), and [banner](../app/cover.blood) are procedural. Both views stop rendering once liquid motion, meters, and faders settle — waking only on cable changes, audio peaks, input events, or a 1 Hz recording timer tick. Hidden views render zero frames, and **Reduce motion** freezes decorative motion while lowering meter refresh rate. Audio capture and WAV writing run independently of the frame loop.

The mixer anchors to the menu bar button’s screen rectangle once AppKit lays it out, and both windows persist independent pin flags. [Shortcut editing](../app/shortcuts.blood) temporarily unregisters Artery’s Carbon hotkeys while listening for a new chord and restores the last working map (or disables global shortcuts) on registration conflict. Views are fixed-size and custom-drawn, and publish `NSAccessibilityElement` trees ([`packages/desk/accessibility.blood`](../packages/desk/accessibility.blood), [`app/accessibility.blood`](../app/accessibility.blood)) so VoiceOver can navigate and adjust controls alongside keyboard navigation.

## Validation

Run `make verify-offline` for the complete offline regression suite (lint, debug + release tests, plus ASan, UBSan, and TSan release tests and sanitized `--smoke` runs staged in a temporary directory without touching `dist/`). Note that TSan cannot inspect memory ordering inside external `libSystem` atomic calls.

| Target | What it does |
| --- | --- |
| `make check` | Type-check the Blood workspace |
| `make test` | `blood check` + release unit/property tests |
| `make smoke` | Build `dist/Artery.app` and run offscreen renderer + 3-worker smoke checks |
| `make verify-offline` | Full lint, debug/release tests, and ASan/UBSan/TSan tests + `--smoke` |
| `make build` | Build and ad-hoc sign `dist/Artery.app` |
| `make package` | Build ZIP & compressed DMG, verify extracted `arm64` binaries + `--smoke`, sign, and write/check `dist/SHA256SUMS` |
| `make check-catalog` | Time 32 real read-only background catalog scans without logging app or device names |
| `make devices` | Print a read-only inventory of local audio apps and devices |
| `make verify-source` | Launch [`tools/silence/`](../tools/silence/) (`ArteryProbe`) over a private pipe |
| `make verify-tap` | Run [`app/diagnostic.blood`](../app/diagnostic.blood) inside the signed bundle (may prompt for audio capture permission) |
| `make verify-sustained` | 60-second soak of `verify-tap` with offscreen animation, verifying frame counts (within 1%), zero faults/drops, and silence |
| `make cover` / `make shots` | Render `docs/cover.png` or `.build/shots/*.png` from synthetic state |
| `make showcase` / `make media` | Encode `dist/Artery-demo.mp4` and refresh all `docs/*.webp` visuals (requires FFmpeg) |
| `make clean` | Remove `.build/` and packaged `dist/` artifacts |

- **Offline test coverage:** Unit tests use synthetic buffers, fake services, and temporary files. Callback tests exercise `render` directly at 44.1, 48, and 96 kHz across 64–512 frame blocks (verifying 10 ms stereo ramps and unchanged pre-fader sends). A worker test stalls the control loop until the worker reads at least 79,200 frames (1.65 s at 48 kHz), then verifies every frame of the resulting stereo WAV.
- **Local signing, notarization & packaging:** Local builds default to ad-hoc signing (`SIGN_IDENTITY=-`). Passing a Developer ID identity enables hardened runtime (`--options runtime --timestamp`); [`scripts/package.sh`](../scripts/package.sh) also supports notarizing and stapling both `Artery.app` (inside the ZIP) and `Artery-macOS-arm64.dmg`:
  ```sh
  make SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
       NOTARIZE=1 NOTARY_KEYCHAIN_PROFILE="artery-notary" package
  ```
  Re-verify checksums anytime with `(cd dist && shasum -a 256 -c SHA256SUMS)`.
- **Automated CI & GitHub Releases:** [`.github/workflows/ci.yml`](../.github/workflows/ci.yml) runs `make verify-offline` and the virtual-output suite on `macos-26` on every push to `main` and pull request. [`.github/workflows/release.yml`](../.github/workflows/release.yml) builds and publishes `Artery-macOS-arm64.dmg`, `Artery-macOS-arm64.zip`, and `SHA256SUMS` on `v*` tags (or manual dispatch), and updates `Casks/artery.rb` in `DuoSRX/homebrew-tap` when `HOMEBREW_TAP_TOKEN` is set. Without Apple secrets it publishes ad-hoc releases with quarantine instructions; once `MACOS_CERTIFICATE_P12` (base64 `.p12`), `MACOS_CERTIFICATE_PASSWORD`, `MACOS_SIGN_IDENTITY`, `NOTARY_KEY_ID`, `NOTARY_ISSUER_ID`, and `NOTARY_PRIVATE_KEY` (App Store Connect `.p8`) are set in repository secrets, it automatically signs, notarizes, and staples every release.
- **Live tap diagnostics:** Quit any running copy of Artery before running `make verify-tap` or `make verify-sustained`. The diagnostic targets only its own `ArteryProbe` child process — never a caller-supplied PID or another app.
- **Virtual output experiment:** [`experiments/virtual-output/`](../experiments/virtual-output/README.md) is an isolated Blood workspace excluded from Artery’s app, tests, and packages, with its [own test and rehearsal targets](../experiments/virtual-output/README.md#run-it).

<details>
<summary>Manual hardware listening checks (not covered by offline or silent diagnostics)</summary>

- Confirm denied audio capture permission leaves normal playback intact and a fresh grant produces live meters.
- At low hardware volume, compare left, center, and right in both `Headset` and `Lift` modes; verify a quiet app resuming from pause stays attenuated and switching routes while muted produces no burst.
- Check latency and stereo playback across built-in, USB, and Bluetooth outputs, exercising sleep/wake, device disconnect, sample-rate changes, and stream ordering on real duplex headsets with microphones.
- Verify a short approved recording against selected send levels (app mute silences the send; master mute and solo affect monitoring only) and check long multi-device recordings for clock drift.

</details>
