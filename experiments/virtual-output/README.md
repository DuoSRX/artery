# Virtual output experiment

[Back to Artery](../../README.md) · [Architecture](../../docs/architecture.md) · [Run it](#run-it) · [Status](#what-works) · [Benchmarks & drift](#benchmarks--clock-drift)

An experimental Core Audio `AudioServerPlugIn` (`.driver`) and companion playback engine written in Blood. The driver exposes one stereo virtual output device while keeping each connected client’s audio isolated in shared memory with per-app gain, mute, and click-free route crossfading.

It explores the virtual-device alternative to Core Audio process taps raised in [a FineTune discussion](https://github.com/ronitsingh10/FineTune/issues/468#issuecomment-7839657131) — namely whether an on-demand virtual device with shared-memory transport avoids the macOS recording indicator and lowers latency compared to taps.

> [!NOTE]
> **Not installed in `/Library/Audio/Plug-Ins/HAL`.** Everything here runs safely out of `.build/` without touching `coreaudiod`. Installing into `/Library/Audio/Plug-Ins/HAL` still requires admin rights, signing, notarization, and live hardware validation.

## Run it

**Requirements:** Apple silicon · macOS 15 or later · Xcode Command Line Tools · Blood 0.0.23.

```sh
cd experiments/virtual-output
make test       # blood check, then blood test in dev and release (39 tests)
make rehearse   # build .build/ArteryVirtualOutput.driver and exercise it over Mach IPC
make companion  # build .build/companion and run offline AudioBufferList playback verification
make bench      # measure per-block callback and mixing compute
make drift      # simulate five minutes across two skewed 48 kHz output clocks
make play-test  # opt-in live speaker test: stream a quiet 440 Hz tone through driver -> Mach -> Core Audio
make clean
```

This directory is an independent Blood workspace excluded from Artery’s app, test suite, and release packages (`blood check` and `blood test` work directly here too). There is no install target — keep the `.driver` bundle in `.build/`; copying it into `/Library/Audio/Plug-Ins/HAL` is what would load it into macOS.

Expected `make rehearse` output:

```text
loaded through CFPlugIn, driver interface found
visible device ID before showing: 0, after: 2
three synthetic 0.8 tones, 94 cycles of 512 frames
  route 0, nobody: peak 0%
  route 1, music at half and game muted: peak 40%
  route 2, call at full: peak 80%
device hidden and driver released, rehearsal passed
```

## What works

- **Loadable `CFPlugIn` bundle:** `CFPlugIn` discovers the factory in a `.driver` bundle by Apple’s plug-in type and returns the full `AudioServerPlugInDriverInterface` vtable; both `rehearsal` and `companion` drive calls through that table.
- **Sandboxed Mach IPC (`AudioServerPlugIn_MachServices`):** `driver/Info.plist` declares `com.duosrx.artery.virtual-output.companion`. On attach (`bootstrap_look_up` in live mode or direct Mach port in rehearsal/tests), the driver creates a read-only Mach memory entry (`mach_make_memory_entry_64`, `VM_PROT_READ`) and sends it over `mach_msg` (`MACH_MSG_PORT_DESCRIPTOR`) to the companion.
- **Automatic companion crash recovery (`MACH_NOTIFY_DEAD_NAME`):** A dedicated driver watchdog thread watches the companion’s Mach send right via `mach_port_request_notification`. If the companion exits or crashes unexpectedly, XNU delivers `MACH_NOTIFY_DEAD_NAME` and the driver immediately hides the virtual device (`IS_SHOWN = 0`), releases ownership, and sends `PropertiesChanged` to the host so audio is never stranded on a silent device.
- **Owner PID property access control:** Showing the device or attaching over Mach binds `OWNER_PID` to the companion’s PID. Subsequent `SetPropertyData` mutations on `SHOWN`, `CLIENT_GAIN`, `CLIENT_MUTED`, and `CLIENT_ROUTE` from any other PID are rejected with `UNSUPPORTED` until the companion hides cleanly or disconnects.
- **Per-client audio with click-free route crossfading:** Requests `ProcessOutput` (carrying a client ID) so each app’s samples are handled individually before mixing, with 10 ms (`480`-frame) gain/mute ramps, new-client fade-ins, and constant-sum 10 ms linear crossfades when switching `CLIENT_ROUTE`.
- **Expanded shared-memory route board:** Supports 32 concurrent client lanes and 64 remembered app strips in a single pointer-free 4.03 MiB shared block (`BOARD_BYTES = 4,227,072`). Lock-free writer handoffs and timeline generation checks keep readers safe over a separate read-only mapping.
- **Companion Core Audio output player (`companion`):** Reads summed routes through the shared zero-allocation `driver.follow_route` cubic resampler directly inside an `AudioDeviceIOProc` (`@budget(max_heap_allocs: 0)`), supporting interleaved (mono, stereo, >2-channel) and non-interleaved planar float `AudioBufferList`s, plus default-output device query/restore helpers and HAL plug-in lookup.

The 39 unit and integration tests cover C struct layouts (Core Audio HAL, Mach messages, and `AudioBufferList`), 47 HAL properties, Mach read-only memory-entry delivery, `MACH_NOTIFY_DEAD_NAME` crash auto-hide, owner PID rejection, constant-sum route crossfades, clock restarts, timeline gaps, ring wraps, rejected inputs, zero Blood heap allocations on both IO paths, and concurrent reader/IO-thread races. All 39 pass under debug, release, `--asan`, `--ubsan`, and `--tsan`.

Compare struct layouts against your local SDK with:

```sh
echo '#include <CoreAudio/AudioServerPlugIn.h>' |
  xcrun clang -x c -fsyntax-only -Xclang -fdump-record-layouts-complete - | grep -A 60 AudioServerPlugIn
```

## Remaining for production HAL deployment

- **System LaunchDaemon / `SMAppService.daemon` registration:** Inside macOS, `coreaudiod` runs in the system bootstrap domain (`_coreaudiod`), so a live companion must register `com.duosrx.artery.virtual-output.companion` in the system domain (e.g., via `SMAppService.daemon`) to bridge the read-only Mach port into the user-session Artery app.
- **Live `coreaudiod` qualification:** Real `coreaudiod` loading, macOS privacy-indicator verification, multi-sample-rate negotiation (currently fixed 48 kHz stereo), and signing/notarizing the `.driver` bundle inside a `.pkg` installer remain to be exercised on a dedicated test Mac or VM.
- **Real-time entry-point trap guard:** In Blood 0.0.23, the driver’s `cdylib` entry wrappers return `0` on a trap and skip `defer`. All lock-holding paths are kept bounds-checked and panic-free, and the first call on a new OS thread initializes Blood thread-local state once.

## Benchmarks & clock drift

### Per-block compute (`make bench`)

Loads the compiled `.driver` bundle in-process, attaches over Mach IPC, warms up for 32 blocks across six block sizes (`64`, `128`, `256`, `512`, `1,024`, `4,096` stereo frames), and times 2,000 passes through three clients and two route mixes (~1.0 µs p50 at 64 frames, ~6.0 µs p50 at 512 frames on Apple silicon). This measures pure callback + mixing CPU cost — excluding HAL scheduling and hardware buffering.

### Dual-clock drift simulation (`make drift`)

Feeds three clients through the plug-in in 128-frame writes while the [simulated companion](rehearsal/drift.blood) reads a read-only mapping for two 256-frame outputs skewed +180 ppm fast and −240 ppm slow (with random read delays up to 384 frames and sample-by-sample waveform verification).

Over five simulated minutes at 48 kHz, uncorrected clocks would diverge by 6,048 frames (126 ms). Observed queued-frame bounds before each output read:

| Target reserve | Faster output (+180 ppm) | Slower output (−240 ppm) |
| --- | --- | --- |
| 512 frames (10.7 ms) | 378–768 | 506–1,022 |
| 1,536 frames (32.0 ms) | 1,402–1,792 | 1,530–2,046 |

The shared [route follower](driver/follower.blood) steers each output cursor independently with smoothed speed adjustments capped at ±0.15%, shared-phase 4-point cubic interpolation across stereo channels, clock-generation restart detection, silence on underrun/invalidation, and a 128-frame fade-in on recovery.

## Live testing precautions

Test on a spare Mac or VM first and prepare a recovery path before installing any HAL plug-in:

1. Apple’s HAL guide ([Creating an Audio Server Driver Plug-in](https://developer.apple.com/documentation/coreaudio/creating-an-audio-server-driver-plug-in)) installs bundles in `/Library/Audio/Plug-Ins/HAL` (requiring admin rights and a reboot); distributing to other Macs also requires [signing and notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
2. Save the user’s prior default output (`companion.default_output_device()`) and restore it (`companion.set_default_output_device()`) before hiding the virtual device or after a crash.
3. To recover manually, switch to another output, remove the `.driver` bundle, and reboot (or restart `coreaudiod` as in [BlackHole’s uninstall steps](https://github.com/ExistentialAudio/BlackHole#uninstallation-instructions), which interrupts all system audio).

Artery’s shipping backend uses [Core Audio process taps](https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps) (no driver install required) and remains the default. For mature GPL-licensed virtual audio drivers to study or compare against, see [BlackHole](https://github.com/ExistentialAudio/BlackHole) and [Background Music](https://github.com/kyleneideck/BackgroundMusic) — none of their code or Apple’s sample code is used here.

## Files

| File | Contents |
| --- | --- |
| [`driver/plugin.blood`](driver/plugin.blood) | Factory, vtable, clock, owner PID enforcement, and IO entry points |
| [`driver/ipc.blood`](driver/ipc.blood) | Sandboxed Mach service lookup, read-only memory-entry delivery, and `MACH_NOTIFY_DEAD_NAME` crash watchdog |
| [`driver/board.blood`](driver/board.blood) | Per-app strips (64), per-client lanes (32), 10 ms route crossfades, and companion mixer |
| [`driver/follower.blood`](driver/follower.blood) | Shared zero-alloc drift-compensated cubic-interpolating route reader |
| [`driver/properties.blood`](driver/properties.blood) | Plug-in, device, and stream properties |
| [`driver/abi.blood`](driver/abi.blood) | C struct layouts and constants |
| [`companion/render.blood`](companion/render.blood) | Zero-alloc Core Audio `AudioBufferList` output renderer (interleaved & planar) |
| [`companion/device.blood`](companion/device.blood) | Core Audio `OutputPlayer`, default-output save/restore, and HAL plug-in lookup |
| [`companion/main.blood`](companion/main.blood) | Companion CLI (`--status`, `--dry-run`, `--play-test`) |
| [`rehearsal/host.blood`](rehearsal/host.blood) | Synthetic `AudioServerPlugInHost` |
| [`rehearsal/main.blood`](rehearsal/main.blood) | Bundle loader and Mach IPC rehearsal runner |
| [`rehearsal/drift.blood`](rehearsal/drift.blood) | Five-minute dual-clock drift simulation |
| [`rehearsal/mapping.blood`](rehearsal/mapping.blood) | Read-only Mach shared-memory mapping helper |
| [`rehearsal/timing.blood`](rehearsal/timing.blood) | Per-block callback and mix benchmark |
| [`driver/driver_tests.blood`](driver/driver_tests.blood), [`rehearsal/rehearsal_tests.blood`](rehearsal/rehearsal_tests.blood), [`rehearsal/follower_tests.blood`](rehearsal/follower_tests.blood), [`companion/companion_tests.blood`](companion/companion_tests.blood) | Offline layout, Mach IPC, crash recovery, crossfade, follower, and Core Audio renderer tests |
