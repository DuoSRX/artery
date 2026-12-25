# Inside Artery

All first-party executable code is Blood, including the audio callback, menu bar host, drawing code, WAV writer and diagnostic helper. Blood's foreign function interface calls the macOS frameworks, the Objective-C runtime and system libraries directly. The build uses Apple's packaging and signing tools. FFmpeg is optional and only used to encode the repository artwork and video.

## From the dial to the speakers

1. [The desktop host](../packages/desk/) translates AppKit events and optional Carbon shortcuts into small value types. The main thread owns [the model](../app/model.blood), settings, selection and both views. No keyboard event tap is required.
2. [The catalog](../packages/catalog/) groups related Core Audio processes under one app. The mixer remembers the app identifier and device UID across launches. Live targets also include the current PID, process object IDs, device object ID and sample rate. A [background worker](../app/scans.blood) handles periodic scans and returns copied values. The control loop discards stale results and defers updates during a gesture. The initial scan, Enable and manual Refresh still run synchronously to establish current device and process identities.
3. [The control loop](../app/runtime.blood) reconciles the target list in [the engine](../app/engine.blood). A separate worker opens sessions. An answer must still match the pending ticket. Artery closes stale answers after bypass or a route change.
4. The first session for a running app meters without suppressing normal playback. Once the engine observes a nonzero signal it can open a private playback tap and a private aggregate containing the selected output. The tap mutes the original while active. A fresh playback session starts at zero until the control thread accepts it and publishes the current gain.
5. [The real-time callback](../packages/transport/render.blood) reads the tap, copies the pre-fader signal to a single-producer, single-consumer ring, and applies a per-frame gain ramp of about 10 ms to the listening output. It publishes peak levels and counters using atomics. It does no heap allocation, blocking I/O, drawing or file work.
6. [Balance](../packages/balance/) transforms the chosen side of the mix around a center detent. [Mixer](../packages/mixer/) combines that value with routing, app mute, solo, master gain and the output’s fader and mute. Gain edits update an existing session in place.

### Optional chat detector

[Chat ducking](../app/ducking.blood) reads the largest absolute input sample since the last poll using a single-reader atomic exchange. The callback tracks that value separately from the decaying display meters and the recording ring. The first read on a newly selected handle discards any earlier audio. While armed, the loop targets a wait of at most 20 ms, even with both views closed. A blocked main thread can delay a change.

A peak of 0.025 (about −32 dBFS) triggers the usual 10 ms gain ramp. The [envelope](../packages/balance/duck.blood) holds the selected attenuation for 350 ms after the last hit, then returns to unity over 500 ms. Only the listening gain for other, non-exempt apps changes. The detector requires an existing audible chat route. It stays off in on-demand mode.

### Why some apps are Direct

In the default mode a playing app can drive a meter even when its listening level is unchanged. **Process on demand** lets macOS play the app directly when it follows the system output at full gain, its own fader is at 100%, and it isn't preparing or contributing to a take. Lift briefly reaching unity on a lower fader keeps the existing tap. A paused chat app that has already played keeps its place in the mix. A new process must establish participation again.

An explicit device pin, a disconnected listening route or a gain change requires a tap. The app shows **Direct** when no such processing is needed. A per-app bypass instead opts that app out of Artery entirely. A system privacy indicator can remain while another tap is active.

### Listening gain

The app fader and balance mode produce a value between zero and one. Artery multiplies it by the scene’s master and the device’s level. App mute, a disconnected route, master mute, device mute or another app being soloed sets the result to zero. Hardware volume is untouched.

Each listening route has its own aggregate. The final sum is performed by macOS. Individual gains are capped at unity. There is no shared master limiter. The default device buffer size is left alone. One 512-frame block at 48 kHz spans about 10.7 ms, which is only part of the end-to-end latency.

### Headsets with inputs

[Transport](../packages/transport/coreaudio.blood) rechecks the output’s input streams and their buffer counts (including multi-channel non-interleaved streams) when the aggregate comes online. It expects the device inputs first and the tap last. It rejects hardware input terminals (microphones, line, digital, HDMI and DisplayPort) in the tap slot and asks Core Audio to disable all hardware inputs for this callback. When hardware inputs are present it reads that setting back and checks each flag before starting audio. If it cannot verify the mask, the session fails at the input step. An unexpected additional input during a callback produces silence and a fault. The stream-order assumption still needs testing with real duplex devices.

## Changes during playback

When only a helper list changes, Artery asks Core Audio to update the tap description in place. Otherwise, for the same running app, it keeps a working session until a replacement has a successful callback. The new route starts muted. While both devices are in play the old route may become quieter, but never louder. Its level is capped by its last applied gain and both device gains. A parked tap for a recording-only source therefore stays silent even if its new destination is at full volume. The engine discards overlapping recording samples, stops the previous session and ramps the replacement to the current level.

The current process must earn its own signal check after a restart or bypass. If a device disappears, playback can revert to macOS. Brief callback faults are counted in a health window. The engine observes both handles, even during retry delays. Failed openings retry after two, four and six seconds. A stalled old callback or the final failed attempt retires the outgoing handle. Refreshing devices retries a failed or silent route manually. A lost listening path clears its own solo or balance offset without waiting for unrelated apps to connect.

A paused app with an active attenuation, mute or routing choice keeps its session while its audio client remains connected. This can keep a device awake. The large ring is freed during ordinary shutdown. A 512-byte control block remains for each installed callback so a stale handle or delayed callback stays harmless. If an in-flight callback never returns, its ring is retained for safety.

## Recording

[The recorder](../app/record.blood) offers live sources and Direct apps that have played during this process lifetime. The list is fixed when the sheet opens. Selecting Direct apps prepares their taps. Canceling the sheet releases unneeded taps. Every selected source has to be live before the user can confirm. A relaunch requires another decision.

The listening output and recording send each have their own gain. App mute affects both. Recording cables use the pre-fader input peak and the send gain. Before a take, the recording meter shows the largest individual send. During a take, it shows the peak of the summed stereo samples sent to the WAV writer.

The control loop and a [recording worker](../app/tape_worker.blood) take turns draining common blocks of stereo samples from rings of 65,536 frames per source. A channel with one slot transfers exclusive ownership of the take while the app draws and waits for events. The worker checks every 16 ms during a take and sleeps between takes. It can continue writing during a long title-bar drag. Only the control loop can change the selected inputs, update send levels, open or close the file and stop taps. [Archive](../packages/archive/) queues file writes asynchronously, creates new files exclusively, and switches to RF64 above the RIFF size limit. The file contains the stereo sum and can hold samples above full scale. Leave headroom when monitoring the result.

All contributing sessions must have the same nominal sample rate. There is no drift compensation between independently clocked devices. A handoff can leave a short discontinuity. A dropped block, stalled source, rate change or failed write can stop the take. Artery tries to finalize the partial file. A long window drag can still delay controls, source discovery and route changes. A prolonged stall while the control loop owns the take, such as a device operation, can still overrun a ring.

## Drawing and interaction

[Paint](../packages/paint/) draws labels, app icons, SF Symbols and shapes into Core Graphics bitmaps. The dial, [glass vials](../app/vials.blood), [faders](../app/faders.blood), [liquid cables](../packages/liquid/) and [project banner](../app/cover.blood) are procedural. Both views stop drawing when liquid, meters and faders settle. A cable change, a new peak or an input event wakes them. A silent recording only needs to redraw its timer once per second. Reading and writing audio runs independently of this drawing schedule. A hidden view does no frame rendering. Reduce motion freezes decorative animation and lowers the meter refresh rate.

The mixer anchors to the menu bar button’s screen rectangle once AppKit has placed it. The two windows have independent pin preferences. [Shortcut editing](../app/shortcuts.blood) temporarily releases Artery’s registered combinations while it listens for a key in the focused window. A registration conflict restores the last working map or disables global shortcuts. The app keeps its bindings and scene faders in [versioned settings](../packages/mixer/).

Views are fixed size and custom drawn. Keyboard navigation covers the common controls, but individual controls still need accessibility elements for VoiceOver. App grouping cannot split browser tabs. An app that uses a shared audio service can appear under that service's name.

## Validation

Run `make verify-offline` for the full app check. It runs lint, dev and release tests, then builds and runs the tests and the standalone app’s offscreen checks with the address, undefined behavior and thread sanitizers. It stages these executables in a temporary directory and leaves `dist/` untouched. The thread sanitizer cannot see every access made by external atomic library calls. The separate virtual output workspace has its [own checks](../experiments/virtual-output/README.md#run-it).

To run individual checks, use the repository root with Blood on your path.

```sh
make test
make smoke
blood lint
blood test
blood test --release --asan
blood test --release --ubsan
blood test --release --tsan
```

The tests use offline sample buffers, synthetic input, temporary files and fake services. The smoke check dispatches events to both real renderers, sends a synthetic inventory through the scan worker, passes an invalid request through the audio worker and hands an empty take to the recording worker. It never opens an audio session. A separate test pauses the control loop for 1.65 seconds and checks every frame of the resulting synthetic stereo WAV. Run `make check-catalog` to time 32 real, read-only background scans without printing names. Run `make devices` for a read-only inventory of local audio apps and devices.

### Packages and artwork

`make package` signs a clean bundle, unpacks its ZIP, checks both arm64 executables against the build and runs the extracted app’s offscreen smoke test. The verified copy and an Applications shortcut go into the compressed DMG. The build signs and verifies that image and checks both files against `dist/SHA256SUMS`. It never submits a build to Apple or uploads it. Run `(cd dist && shasum -a 256 -c SHA256SUMS)` to check the archives again.

`make shots` produces PNGs in `.build/shots/` and `make cover` renders the banner. `make showcase` uses the real input and drawing paths with scripted gestures and synthetic levels to create `dist/Artery-demo.mp4`. `make media` regenerates the banner, screenshots, silent video, animated WebP and reduced-motion still with FFmpeg’s x264 and WebP encoders. These targets use sample apps and no personal data.

### Optional live checks

`make verify-source` starts [a silent helper](../tools/silence/) with a private pipe. `make verify-tap` additionally runs [the tap diagnostic](../app/diagnostic.blood) inside the signed app bundle. Quit any running copy first. The probe checks its own child's Core Audio object, never accepts a caller-supplied PID and has no fallback to other apps. It measures callback progress, ring delivery, faults, dropped frames, visibility in the output list and overlap during replacement. It reports whether an in-place update was accepted.

`make verify-sustained` extends the same diagnostic for 60 seconds with the successor at zero gain. It renders an animated demo patchbay offscreen, verifies the child identity each second, checks every sample for silence and reports the count of audio frames and callbacks. It fails on any ring overflow, callback fault, unexpected input, long stall, fewer than 1,200 rendered frames or a frame count more than 1% from the nominal clock. This measures delivery across the run. Round-trip latency and the delay of individual callbacks require separate measurements.

The offline callback tests feed stereo samples directly to the same Blood function at 44.1, 48 and 96 kHz with 64, 128, 256 and 512 frames per block. They check both channels throughout a 10 ms fade in each direction and confirm the raw send is unchanged.

The [virtual output experiment](../experiments/virtual-output/README.md) has its own workspace and offline test host. It is excluded from this app, its test suite and both packages. Timing and the privacy indicator with an installed driver are unverified.

### Remaining listening checks

These require an intentional live session. The silent diagnostic cannot establish any of them.

- Confirm that denied access leaves ordinary playback intact and a fresh grant yields nonzero meters.
- At a low device volume, compare left, center and right in both modes. Check that a quiet app returning from a pause stays attenuated and that changing routes while muted produces no burst.
- Check latency and left/right playback on built-in, USB and Bluetooth outputs. Exercise sleep, wake, device loss and a headset changing sample rates. Verify driver-specific input ordering on devices that also include a microphone.
- Check a short, explicitly approved recording against the selected send levels. Verify that app mute silences the send and that master mute and solo only affect monitoring. Check long recordings for drift before relying on them.
