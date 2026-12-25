# Virtual output experiment

A working piece of an audio driver, written entirely in Blood. It presents one stereo output device to a host and keeps the audio of every connected app separate, with its own gain, mute and route. All of it runs offline inside an ordinary process with made-up samples.

It explores the alternative to process taps raised in [a FineTune comment](https://github.com/ronitsingh10/FineTune/issues/468#issuecomment-7839657131). The author reports that a virtual device that exists only while the app runs, with samples passed through shared memory, shows no recording dot and adds less latency than taps. This experiment tests neither claim.

## Run it

You need macOS on Apple silicon, Xcode's command line tools and Blood 0.0.19.

```sh
cd experiments/virtual-output
make test       # blood check, then blood test in dev and release
make rehearse   # build the .driver bundle in .build and exercise it
make bench      # measure callbacks and mixing in this process
make drift      # simulate five minutes on two independent output clocks
make clean
```

`blood check` and `blood test` also work here without Make. This folder is its own workspace, so the main app never builds it. There is no install target. Leave the bundle in `.build`, because copying it into the system's plug-in folder is what would make it live.

The rehearsal ends like this.

```text
loaded through CFPlugIn, driver interface found
visible device ID before showing: 0, after: 2
three synthetic 0.8 tones, 94 cycles of 512 frames
  route 0, nobody: peak 0%
  route 1, music at half and game muted: peak 40%
  route 2, call at full: peak 80%
device hidden and driver released, rehearsal passed
```

### Measure the work per block

`make bench` loads the same plug-in in the rehearsal process. For six block sizes (64, 128, 256, 512, 1,024 and 4,096 stereo frames), it warms up for 32 blocks, then times 2,000 passes through three clients and two destination mixes. The two rightmost values are the median and 99th percentile of the combined time in nanoseconds. Each pass checks every resulting sample outside the timed interval.

This isolates compute cost. Device buffering, scheduling, interprocess transport, clock correction and actual speaker output are outside this test. It cannot establish end-to-end latency or whether a live device would meet its deadlines.

### Follow two output clocks

`make drift` sends three clients through the loaded plug-in. The [simulated companion](rehearsal/drift.blood) reads a second, read-only mapping. The producer writes 128 frames at a time. Two outputs request 256 frames each, one 180 parts per million fast and one 240 parts per million slow. The simulation delays some output requests by up to 384 frames and checks every stereo sample against the expected waveform. Nothing is sent to hardware.

Over five simulated minutes at 48 kHz, those rates would differ by 6,048 frames (126 ms) with no correction. These were the smallest and largest numbers of queued source frames seen just before each output read.

| Target reserve | Faster output | Slower output |
| --- | --- | --- |
| 512 frames (10.7 ms) | 378–768 | 506–1,022 |
| 1,536 frames (32 ms) | 1,402–1,792 | 1,530–2,046 |

The [reader](rehearsal/follower.blood) steers each cursor separately. It smooths changes to playback speed, limits correction to ±0.15%, and uses four-point cubic interpolation with the same fractional position on both channels. Only the simulated output clips at full scale. A clock generation distinguishes a restart even if the new clock reaches the same frame number. If the reader runs out of data, falls behind the retained history or sees the driver invalidate the board, it outputs silence. The caller must keep the read-only mapping alive until the reader has stopped. It fades back in over 128 frames after fresh data arrives.

The reserve is a buffering target. Real output latency also includes the system, transport and hardware. The shorter reserve can run dry when the next 256 frames are late. A [separate test](rehearsal/follower_tests.blood) forces this failure and checks recovery. This experiment only covers small differences between nominal 48 kHz clocks. It does not establish converter quality, synchronization between speakers or suitability for gaming.

## What works

- **A loadable plug-in.** CFPlugIn finds the factory in a real `.driver` bundle by Apple's plug-in type, and the factory returns the complete `AudioServerPlugInDriverInterface` table. The fake host makes every call through that table.
- **Per-client audio.** The driver asks for the `ProcessOutput` operation, which carries a client ID, and handles each client before any mixing. Gain changes and mutes glide over 10 ms, and new clients fade in.
- **Settings per app.** Custom properties take a bundle ID and a number. They can be set before the app connects and survive a reconnect. Tools without a bundle ID are known by process ID.
- **A board for a companion app.** Each client has a lane in one block of memory without pointers, addressed by device time. A reader sums the lanes of one route. The tests read it through a second mapping that is read-only and sits at another address.
- **Safe handoffs between clients.** A late writer holds its lane until it finishes. New clients skip busy slots. A clock restart clears the old timeline only when every writer has left. The reader checks the client and timeline again after copying each block of up to 128 frames and drops overwritten samples.
- **A device that comes and goes.** The device list is empty until a companion asks for the device, and the host is notified of both changes.

The tests also cover struct layouts, 47 properties, clock restarts, gaps, ring wraps, refused input and a reader racing an IO thread. They pass with the address and undefined behavior sanitizers, for example `blood test --release --asan`. The thread sanitizer reports nothing either, but it cannot see the atomics here, which are library calls. The lock-free reader rests on its ordering rules and two threaded tests. One test caps Blood heap allocations in the IO path at zero.

To compare the layouts with your own SDK, print Clang's view of Apple's header.

```sh
echo '#include <CoreAudio/AudioServerPlugIn.h>' |
  xcrun clang -x c -fsyntax-only -Xclang -fdump-record-layouts-complete - | grep -A 60 AudioServerPlugIn
```

## What is still unknown

- **Whether Core Audio accepts it.** `coreaudiod` has never loaded this driver. The fake host follows the header, and the real one may ask for more or call in another order.
- **The recording indicator and latency.** Both need a live installation and measurements.
- **Real-time safety.** The IO path takes no lock and does no blocking work of its own. Blood wraps every C entry point in a trap handler, and the first call on a new thread may set up thread storage. That needs measuring on a real IO thread.
- **Behavior after a bug.** The header that Blood 0.0.19 generates says a trapped call returns zero, which Core Audio reads as success. A trap also skips `defer`, so it can leave the settings lock or an audio lane held. No test triggers a trap, but a real driver needs an answer to this.

## What is missing

- **The link to a companion.** An export hands the board to the rehearsal. The host process is sandboxed, so a real driver would reach its companion through a Mach service listed under `AudioServerPlugIn_MachServices`, according to `AudioServerPlugIn.h` in the macOS SDK.
- **Playback.** A companion still has to play each route on a real device and validate clock correction against actual callback timing. Until it does, audio sent to this device is silent.
- **Crash recovery.** If the companion dies, the device stays visible and silent. The driver should notice the lost connection and hide the device by itself.
- **Access control.** Any process that can set a device property can change the mix.
- **Range.** The format is fixed at 48 kHz stereo, with room for 16 clients and 32 remembered apps. When the table fills up, new clients can reuse disconnected entries with default settings. If all 32 are still connected or customized, new identities are refused until a setting is cleared or the driver reloads. A route change is a hard switch without a crossfade.

## If this goes live

Use a spare Mac or a virtual machine first, and plan the way back before installing anything.

1. Apple's sample installs its bundle in `/Library/Audio/Plug-Ins/HAL` and asks for a reboot, as described in [Creating an Audio Server Driver Plug-in](https://developer.apple.com/documentation/coreaudio/creating-an-audio-server-driver-plug-in). That needs administrator rights, and a build for other people would also need [signing and notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
2. Remember the user's previous default output, and restore it before hiding the device and after a crash.
3. To recover, choose another output, delete the `.driver` bundle and restart. [BlackHole's instructions](https://github.com/ExistentialAudio/BlackHole#uninstallation-instructions) restart only `coreaudiod`, which interrupts all audio. Test this path with the companion missing and with a driver that fails to load.

Artery's current backend uses [process taps](https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps), which need no installed driver, and should stay the default. [BlackHole](https://github.com/ExistentialAudio/BlackHole) and [Background Music](https://github.com/kyleneideck/BackgroundMusic) are established virtual devices to study or compare with. Both are under GPL licenses, and none of their code or Apple's sample code is used here.

## Where things are

| File | Contents |
| --- | --- |
| [driver/plugin.blood](driver/plugin.blood) | Factory, function table, clock and IO entry points |
| [driver/board.blood](driver/board.blood) | Per-app strips, per-client lanes and the companion's mixer |
| [driver/properties.blood](driver/properties.blood) | Plug-in, device and stream properties |
| [driver/abi.blood](driver/abi.blood) | C layouts and constants |
| [rehearsal/host.blood](rehearsal/host.blood) | The fake host |
| [rehearsal/main.blood](rehearsal/main.blood) | The bundle rehearsal |
| [rehearsal/follower.blood](rehearsal/follower.blood) | Drift-compensated cubic-interpolating route reader |
| [rehearsal/drift.blood](rehearsal/drift.blood) | Five-minute dual-clock drift simulation |
| [rehearsal/mapping.blood](rehearsal/mapping.blood) | Read-only Mach shared-memory mapping helper |
| [rehearsal/timing.blood](rehearsal/timing.blood) | Per-block callback and mix benchmark |
| [driver/driver_tests.blood](driver/driver_tests.blood), [rehearsal/rehearsal_tests.blood](rehearsal/rehearsal_tests.blood), [rehearsal/follower_tests.blood](rehearsal/follower_tests.blood) | Offline layout, concurrency, property and follower tests |
