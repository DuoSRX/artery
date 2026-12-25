# Virtual output experiment

[Back to Artery](../../README.md) · [Architecture](../../docs/architecture.md) · [Run it](#run-it) · [Status](#what-works) · [Benchmarks & drift](#benchmarks--clock-drift)

An experimental Core Audio `AudioServerPlugIn` (`.driver`) written in Blood. It exposes one stereo virtual output device while keeping each connected client’s audio isolated in shared memory with per-app gain, mute, and routing.

It explores the virtual-device alternative to Core Audio process taps raised in [a FineTune discussion](https://github.com/ronitsingh10/FineTune/issues/468#issuecomment-7839657131) — namely whether an on-demand virtual device with shared-memory transport avoids the macOS recording indicator and lowers latency compared to taps.

> [!NOTE]
> **Offline prototype only.** Everything here runs in-process against a synthetic `CFPlugIn` host and generated waveforms. `coreaudiod` never loads this bundle, so live latency, real hardware deadlines, and macOS privacy-indicator behavior remain untested.

## Run it

**Requirements:** Apple silicon · macOS 15 or later · Xcode Command Line Tools · Blood 0.0.19.

```sh
cd experiments/virtual-output
make test       # blood check, then blood test in dev and release
make rehearse   # build .build/ArteryVirtualOutput.driver and exercise it in-process
make bench      # measure per-block callback and mixing compute
make drift      # simulate five minutes across two skewed 48 kHz output clocks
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

- **Loadable `CFPlugIn` bundle:** `CFPlugIn` discovers the factory in a `.driver` bundle by Apple’s plug-in type and returns the full `AudioServerPlugInDriverInterface` vtable; the rehearsal host drives every call through that table.
- **Per-client audio before mixing:** Requests `ProcessOutput` (which carries a client ID) so each app’s samples are handled individually before mixing, with 10 ms gain/mute ramps and new-client fade-ins.
- **Persistent per-app settings:** Custom properties accept a bundle ID (or PID for apps without one) and a value, apply before an app connects, and survive reconnects.
- **Shared-memory route board:** Each client writes to a pointer-free lane indexed by device time; the companion reader sums all lanes assigned to a route over a separate read-only memory mapping at a different virtual address.
- **Lock-free client handoffs & restarts:** Late writers hold their lane until finished, new clients skip busy slots, and clock restarts clear the timeline only after every writer drains. Readers re-check client identity and timeline generation after copying each ≤128-frame chunk and drop overwritten data.
- **On-demand visibility:** Reports zero devices until a companion enables the virtual device, notifying the host on show and hide.

The 35 unit and integration tests cover C struct layouts, 47 HAL properties, clock restarts, timeline gaps, ring wraps, rejected inputs, zero Blood heap allocations on the IO path, and concurrent reader/IO-thread races. All pass under `--asan`, `--ubsan`, and `--tsan` (note that TSan cannot observe ordering inside external `libSystem` atomic calls). Compare struct layouts against your local SDK with:

```sh
echo '#include <CoreAudio/AudioServerPlugIn.h>' |
  xcrun clang -x c -fsyntax-only -Xclang -fdump-record-layouts-complete - | grep -A 60 AudioServerPlugIn
```

## Open questions

- **Real `coreaudiod` acceptance:** `coreaudiod` has never loaded this plug-in and may query extra properties or invoke callbacks in orders the synthetic host does not exercise.
- **Privacy indicator & real-world latency:** Both require a live HAL installation and hardware measurement.
- **Real-time entry-point overhead:** The IO path allocates no heap memory and takes no locks, but Blood wraps C entry points in a trap handler whose first call on a new OS thread may initialize thread-local state.
- **Trap behavior:** Blood 0.0.19’s generated C entry wrappers return `0` (`kAudioHardwareNoError`) on a trap and skip `defer`, which could leave a settings lock or lane held. Production driver code needs an explicit safeguard here.

## Missing for live use

- **Sandboxed companion IPC:** Rehearsal receives the board pointer through a direct export. Inside sandboxed `coreaudiod`, the driver must reach its companion over a Mach service declared under `AudioServerPlugIn_MachServices` (per `AudioServerPlugIn.h`).
- **Real output playback:** A companion app must play each summed route to a real audio device and validate clock correction against real callback jitter; without one, audio sent to the virtual device is silent.
- **Companion crash recovery:** If the companion exits unexpectedly, the driver should detect the dead connection and hide the virtual device automatically instead of stranding audio on a silent output.
- **Property access control:** Currently any process allowed to set device properties can modify the mix.
- **Format & table limits:** Fixed 48 kHz stereo with 16 concurrent clients and 32 remembered app slots (disconnected default slots are reused, while 32 active or customized entries reject new identities until cleared or reloaded), and route switches currently cut without crossfading.

## Benchmarks & clock drift

### Per-block compute (`make bench`)

Loads the compiled `.driver` bundle in-process, warms up for 32 blocks across six block sizes (`64`, `128`, `256`, `512`, `1,024`, `4,096` stereo frames), and times 2,000 passes through three clients and two route mixes (reporting median and p99 combined nanoseconds while verifying every output sample outside the timed window). This measures pure callback + mixing CPU cost — excluding HAL scheduling, Mach IPC, and hardware buffering.

### Dual-clock drift simulation (`make drift`)

Feeds three clients through the plug-in in 128-frame writes while the [simulated companion](rehearsal/drift.blood) reads a read-only mapping for two 256-frame outputs skewed +180 ppm fast and −240 ppm slow (with random read delays up to 384 frames and sample-by-sample waveform verification).

Over five simulated minutes at 48 kHz, uncorrected clocks would diverge by 6,048 frames (126 ms). Observed queued-frame bounds before each output read:

| Target reserve | Faster output (+180 ppm) | Slower output (−240 ppm) |
| --- | --- | --- |
| 512 frames (10.7 ms) | 378–768 | 506–1,022 |
| 1,536 frames (32.0 ms) | 1,402–1,792 | 1,530–2,046 |

The [route follower](rehearsal/follower.blood) steers each output cursor independently with smoothed speed adjustments capped at ±0.15%, shared-phase 4-point cubic interpolation across stereo channels, clock-generation restart detection, silence on underrun/invalidation, and a 128-frame fade-in on recovery (underrun recovery is also explicitly forced in [`rehearsal/follower_tests.blood`](rehearsal/follower_tests.blood)). Callers must keep the read-only mapping alive until the reader stops. This validates bounded queue depth under small 48 kHz clock skew — not physical speaker sync or subjective resampler quality.

## Live testing precautions

Test on a spare Mac or VM first and prepare a recovery path before installing any HAL plug-in:

1. Apple’s HAL guide ([Creating an Audio Server Driver Plug-in](https://developer.apple.com/documentation/coreaudio/creating-an-audio-server-driver-plug-in)) installs bundles in `/Library/Audio/Plug-Ins/HAL` (requiring admin rights and a reboot); distributing to other Macs also requires [signing and notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
2. Save the user’s prior default output and restore it before hiding the virtual device or after a crash.
3. To recover manually, switch to another output, remove the `.driver` bundle, and reboot (or restart `coreaudiod` as in [BlackHole’s uninstall steps](https://github.com/ExistentialAudio/BlackHole#uninstallation-instructions), which interrupts all system audio).

Artery’s shipping backend uses [Core Audio process taps](https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps) (no driver install required) and remains the default. For mature GPL-licensed virtual audio drivers to study or compare against, see [BlackHole](https://github.com/ExistentialAudio/BlackHole) and [Background Music](https://github.com/kyleneideck/BackgroundMusic) — none of their code or Apple’s sample code is used here.

## Files

| File | Contents |
| --- | --- |
| [`driver/plugin.blood`](driver/plugin.blood) | Factory, vtable, clock, and IO entry points |
| [`driver/board.blood`](driver/board.blood) | Per-app strips, per-client lanes, and companion mixer |
| [`driver/properties.blood`](driver/properties.blood) | Plug-in, device, and stream properties |
| [`driver/abi.blood`](driver/abi.blood) | C struct layouts and constants |
| [`rehearsal/host.blood`](rehearsal/host.blood) | Synthetic `AudioServerPlugInHost` |
| [`rehearsal/main.blood`](rehearsal/main.blood) | Bundle loader and rehearsal runner |
| [`rehearsal/follower.blood`](rehearsal/follower.blood) | Drift-compensated cubic-interpolating route reader |
| [`rehearsal/drift.blood`](rehearsal/drift.blood) | Five-minute dual-clock drift simulation |
| [`rehearsal/mapping.blood`](rehearsal/mapping.blood) | Read-only Mach shared-memory mapping helper |
| [`rehearsal/timing.blood`](rehearsal/timing.blood) | Per-block callback and mix benchmark |
| [`driver/driver_tests.blood`](driver/driver_tests.blood), [`rehearsal/rehearsal_tests.blood`](rehearsal/rehearsal_tests.blood), [`rehearsal/follower_tests.blood`](rehearsal/follower_tests.blood) | Offline layout, concurrency, property, and follower tests |
