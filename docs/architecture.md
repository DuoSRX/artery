# Inside Artery

All first-party executable code is Blood, including the audio callback, menu bar host, drawing code, WAV writer and diagnostic helper. Blood's foreign function interface calls the macOS frameworks, the Objective-C runtime and system libraries directly. The build uses Apple's packaging and signing tools. FFmpeg is optional and only used to encode the documentation preview.

## From the dial to the speakers

1. [The desktop host](../packages/desk/) translates AppKit events and optional Carbon shortcuts into small value types. The main thread owns [the model](../app/model.blood), settings, selection and both views. No keyboard event tap is required.
2. [The catalog](../packages/catalog/) groups related Core Audio processes under one app. The mixer remembers the app identifier and device UID across launches. Live targets also include the current PID, process object IDs, device object ID and sample rate.
3. [The control loop](../app/runtime.blood) reconciles the target list in [the engine](../app/engine.blood). One worker opens sessions. An answer must still match the pending ticket. Artery closes stale answers after bypass or a route change.
4. The first session for a running app meters without suppressing normal playback. Once the engine observes a nonzero signal it can open a private playback tap and a private aggregate containing the selected output. The tap mutes the original while active. A fresh playback session starts at zero until the control thread accepts it and publishes the current gain.
5. [The real-time callback](../packages/transport/render.blood) reads the tap, copies the pre-fader signal to a single-producer, single-consumer ring, and applies a per-frame gain ramp of about 10 ms to the listening output. It publishes peak levels and counters using atomics. It does no heap allocation, blocking I/O, drawing or file work.
6. [Balance](../packages/balance/) transforms the chosen side of the mix around a center detent. [Mixer](../packages/mixer/) combines that value with routing, mute, solo and master gain. These controls update existing sessions without reopening taps.

Each listening route has its own aggregate. The final sum is performed by macOS. Individual gains are capped at unity. There is no shared master limiter. The default device buffer size is left alone. One 512-frame block at 48 kHz spans about 10.7 ms, which is only part of the end-to-end latency.

## Changes during playback

When only a helper list changes, Artery asks Core Audio to update the tap description in place. Otherwise, for the same running app, it keeps a working session until a replacement has a successful callback. The new route starts muted. The engine discards overlapping recording samples, stops the previous session and ramps the replacement to the current level.

The current process must earn its own signal check after a restart or bypass. If a device disappears, playback can revert to macOS. Brief callback faults are counted in a health window. Failed openings retry up to three times with increasing delays. Refreshing devices retries a failed or silent route manually.

A paused app with an active attenuation, mute or routing choice keeps its session while its audio client remains connected. This can keep a device awake. The large ring is freed during ordinary shutdown. A 512-byte control block remains for each installed callback so a stale handle or delayed callback stays harmless. If an in-flight callback never returns, its ring is retained for safety.

## Recording

[The recorder](../app/record.blood) takes only sources that were live and connected when the user reviewed the list. The confirmation freezes membership. A relaunch requires another decision. The listening output and recording send each have their own gain. App mute affects both.

The control loop drains common blocks of stereo samples from rings of 65,536 frames per source. [Archive](../packages/archive/) queues file writes asynchronously, creates new files exclusively, and switches to RF64 above the RIFF size limit. The file contains the stereo sum and can hold samples above full scale. Leave headroom when monitoring the result.

All contributing sessions must have the same nominal sample rate. There is no drift compensation between independently clocked devices. A handoff can leave a short discontinuity. A dropped block, stalled source, rate change or failed write can stop the take. Artery tries to finalize the partial file. Dragging the window for a long time can stall the control loop even while playback continues.

## Drawing and interaction

[Paint](../packages/paint/) draws labels, app icons, SF Symbols and shapes into Core Graphics bitmaps. The glass knobs, dial, logo and [liquid cables](../packages/liquid/) are procedural. The patchbay smooths meter levels and reuses its render buffers. A hidden panel does no frame rendering. Reduce motion freezes cable animation and lowers the meter refresh rate.

Views are fixed size and custom drawn. Keyboard navigation covers the common controls, but individual controls still need accessibility elements for VoiceOver. App grouping cannot split browser tabs. An app that uses a shared audio service can appear under that service's name.

## Validation

Run from the repository root with Blood on your path.

```sh
make test
make smoke
blood lint
blood test
blood test --release --asan
blood test --release --ubsan
blood test --release --tsan
```

The tests use offline sample buffers, synthetic input, temporary files and fake services. The smoke check dispatches events to both real renderers and passes an invalid request through both queues to test worker teardown without opening an audio session. To regenerate the animated README preview, run `make .build/preview.webp` with FFmpeg's x264 and WebP encoders available.

`make verify-source` starts [a silent helper](../tools/silence/) with a private pipe. `make verify-tap` additionally runs [the tap diagnostic](../app/diagnostic.blood) inside the signed app bundle. Quit any running copy first. The probe checks its own child's Core Audio object, never accepts a caller-supplied PID and has no fallback to other apps. It measures callback progress, ring delivery, faults, dropped frames, visibility in the output list and overlap during replacement. It reports whether an in-place update was accepted.

`make verify-sustained` extends the same diagnostic for 60 seconds with the successor at zero gain. It renders an animated demo patchbay offscreen, verifies the child identity each second, checks every sample for silence and reports the count of audio frames and callbacks. It fails on any ring overflow, callback fault, unexpected input, long stall or a frame count more than 1% from the nominal clock. This measures delivery across the run. Round-trip latency and the delay of individual callbacks require separate measurements.

The offline callback tests feed stereo samples directly to the same Blood function at 44.1, 48 and 96 kHz with 64, 128, 256 and 512 frames per block. They check both channels throughout a 10 ms fade in each direction and confirm the raw send is unchanged.

### Remaining listening checks

These require an intentional live session. The silent diagnostic cannot establish any of them.

- Confirm that denied access leaves ordinary playback intact and a fresh grant yields nonzero meters.
- At a low device volume, compare left, center and right in both modes. Check that a quiet app returning from a pause stays attenuated and that changing routes while muted produces no burst.
- Check latency and left/right playback on built-in, USB and Bluetooth outputs. Exercise sleep, wake, device loss and a headset changing sample rates. Verify driver-specific input ordering on devices that also include a microphone.
- Check a short, explicitly approved recording against the selected send levels. Verify that app mute silences the send and that master mute and solo only affect monitoring. Check long recordings for drift before relying on them.
