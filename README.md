![Artery · A macOS audio mixer written in Blood](docs/cover.png)

Artery puts a game/chat dial in your Mac’s menu bar. Turn it left to hear your friends over the game, right to hear the game over chat, or click the center detent to restore your mix.

[Try it](#try-it) · [Controls](#make-a-mix) · [Recording](#record) · [Under the hood](docs/architecture.md) · [Build](#development)

![Artery's chat balance dial and patchbay. Turning toward Discord lowers the game and music, then Spotify moves from the display to the headphones.](docs/preview.webp)

*Both views shown together with simulated levels. The running app switches between them.*

## Try it

You'll need an Apple silicon Mac with macOS 15 or later, Apple's command line tools and Blood 0.0.19. The Makefile looks for `blood` on your path, then in `~/.blood/bin`. All packages are in this repository.

```sh
make demo
```

The interactive preview uses sample apps. It doesn't open audio devices, register global shortcuts, record or touch your settings. Quit with **⌘Q** before switching modes.

```sh
make run
```

This builds and opens `dist/Artery.app`. Click the menu bar drop to show or hide the mixer. If you left the patchbay open, clicking the drop brings that window to the front. Close the patchbay or click **Mixer** to return to the compact view. Every launch starts with playback under macOS control. The switch reads **Bypassed** and the menu bar drop has a slash. Click that switch and confirm **Enable** to let Artery open per-app audio taps. macOS may request permission to record system audio.

**Early build. Keep your listening volume low while testing.** Artery waits for a real signal before taking over an app. First sounds can play at the original volume, even for a saved mute. Bypass, quitting, route loss or a tap failure can restore normal macOS playback. The mixer isn't a hearing protection device or a privacy mute.

### Fewer audio taps

Enable **Settings → Audio → Process on demand** to let unchanged apps play directly through macOS. **Direct** means the app follows the system output at full gain, with no meter or active Artery tap. Explicit routes, volume changes, mute, solo, balance and selected recording sources can require taps. Saved sends only need a tap when selected for a take. Canceling a take or restoring a direct mix releases those taps again. The purple indicator can remain while any capture is active. Leave this setting off for continuous meters and faster response.

## Make a mix

- **Balance.** Choose Discord or another app on the left. Turn left for chat, right for everything else. Drag, scroll, or press **←** and **→**. Double-click the knob, click the readout or press **0** to return to center. Your faders stay where you set them.
- **Headset** turns the opposite side down. At halfway toward chat, a game set to 60% plays at 30% before the master. **Lift** raises the favored side by up to 6 dB, capped at the app's original level. Leave some fader headroom to hear it.
- **Apps.** Click a name or icon to choose the chat app, exclude an app from balance, or set its recording send. **S** solos the selected app and **M** mutes it. The top fader controls all listening routes without changing hardware volume.
- **Bypass this app.** Click an app’s name and select **Bypass this app** to leave its playback with macOS. It ignores Artery’s master, solo, balance, output routes and recording until you click **Resume mixing**. Each scene remembers the choice. **Exclude from balance** only exempts that app from the dial.
- **Scroll.** Scroll directly over a slider to adjust it. Scroll over the names or icons to move through a list. The **+** and **−** keys change the selected app by the same step.
- **Output volumes.** Open **Outputs** in either view or use the faders and speaker buttons on the patchbay’s device cards. Each device has its own listening level and mute in each scene. They affect all apps Artery routes to that device, leaving hardware volume and recording sends unchanged. Click the device name on the mixer to change the main route.
- **Patchbay.** Press **Tab** or click **Open patchbay**. Drag a source to an output or select the two in sequence. Repeat to disconnect. Each app has one listening destination and an optional recording send. Use its output menu to follow the main output again.
- **Keep on top.** Click the pin in the mixer footer or patchbay toolbar. Each window remembers its own setting. A pinned mixer stays open when you switch apps. Press Escape or click the menu bar drop to dismiss it.
- **Scenes.** Gaming, Everyday, Focus and Studio remember separate mixes. Balance position, solo, master mute, recording and live sessions reset on launch. Scenes and preferences are stored in `~/Library/Application Support/Artery/mix.json`.
- **Settings.** Use the gear in either view or **⌘,**. General manages the two pins, motion and tooltips. Audio sets the volume step to 1%, 2%, 5% or 10%. Use **Tab** to switch pages, arrow keys to select an action and **Escape** to close.
- **Shortcuts.** Open **Settings → Shortcuts**. Click any of the ten actions and press a key with Control, Option or Command. Escape cancels and Delete clears. Turn on **Global shortcuts** to use them while gaming. The J/K/L, arrow and number presets assign ⌃⌥⌘ combinations for chat, center and other apps. You can also bind show/hide mixer, master or selected-app volume and mute. The optional overlay works while the mixer is hidden. Key labels use US physical positions.

## Record

Click **Record** in the mixer or patchbay. Select the active apps you want, check their send levels and click **Start recording**. Connecting apps to **Recording** in the patchbay preselects them. Click the timer in either view to stop. **Show recordings** opens `~/Music/Artery/`.

The recorder writes a stereo, 32-bit float WAV with independent send levels. Per-app mute affects both listening and recording. The listening faders, master, solo and chat balance leave the recording alone. Inputs must share a sample rate. A lost feed or disk error can end the take early. Artery doesn't capture a microphone, install an audio driver or create a virtual streaming device.

## If an app stays quiet

Play audio in that app. A clock means Artery is waiting for a usable signal. Hover the amber warning in either view to see the reason, or click it for help and **Refresh**. **No signal** can simply mean the app is quiet. **No output** means its device is unavailable. Check system audio recording access for Artery in **System Settings → Privacy & Security**, then refresh the audio devices or relaunch. Silence and denied access can look identical to Core Audio.

The switch shows the current state. Click **Enabled** or press **⌘B** to bypass the mixer and release its taps. macOS shows a [purple privacy dot](https://support.apple.com/en-ca/guide/mac-help/mchl50f94f8f/27/mac/27) when it detects system audio capture. The dot can appear during live mixing. The drop turns red only while Artery is writing a WAV. Escape closes the current view and leaves the mixer running. **⌘Q** quits.

Local builds use an ad hoc signature and aren't notarized. macOS can ask for access again after recompilation. To use an existing signing identity, run `make clean` followed by `make SIGN_IDENTITY="your signing identity" build`.

## Development

```sh
make build          # Build and verify the signed app
make package        # Create dist/Artery-macOS-arm64.zip
make test           # Check the workspace and run release tests
make smoke          # Exercise both views and the worker offscreen
make shots          # Render sample PNGs into .build/shots
make cover          # Render the project banner with Artery’s own materials
make showcase       # Encode a silent demo in dist/ with FFmpeg
make devices        # Print the local app and device inventory, without taps
make verify-source  # Start and identify a dedicated silent playback helper
make verify-tap     # Opt-in Core Audio test. May trigger the permission prompt
make verify-sustained  # Same test plus one minute under rendering load
```

The tap diagnostic targets only its own silent helper. It checks callbacks, routing setup and a live handoff. Silence can't demonstrate capture permission, audible gain, latency or click-free playback. See [how Artery works and what remains to test](docs/architecture.md).
