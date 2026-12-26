# Mixing with Artery

[Back to Artery](../README.md) · [First mix](#your-first-mix) · [Apps](#finding-apps) · [Chat balance](#chat-balance) · [EQ](#tone) · [Routing](#routing) · [Recording](#recording) · [Settings](#settings-and-accessibility) · [Keyboard](#keyboard) · [Troubleshooting](#troubleshooting)

This guide follows `main`. See the [changelog](../CHANGELOG.md) for features available in each release.

## Your first mix

1. Start with your speakers or headphones at low volume, launch **Artery** (or run `make demo` from [Try it](../README.md#try-it) for simulated apps), and play audio in your game and voice app.
2. Click the slashed drop in the menu bar. The first-run card walks you through setup. Click **Bypassed** in the header, confirm **Enable**, then allow System Audio Recording if macOS prompts. To explore first, click **Dismiss** on the card. Playback stays with macOS until you enable routing.
3. Choose Discord or another chat app to the left of the dial, wait for sound from that app, and set comfortable baseline levels with the red faders.
4. Turn left for more chat or right for more game. Double-click the dial, click its readout, or press **0** to return to your saved mix.

The menu bar drop shows a slash when bypassed and turns red while recording. While enabled, **scroll over the drop** to nudge Chat Balance, or **Option-scroll** or **Shift-scroll** to adjust Master, even with both views closed.

Closing a view leaves mixing and recording running. **⌘B** stops a take, releases the taps and bypasses the mixer. Re-enable from the header. **⌘Q** quits.

> [!WARNING]
> When an app starts playing, Artery passes its audio untouched until a live tap signal is confirmed (so denied permissions never silence an app). If one output disappears, the other connected outputs keep playing. Playback returns to macOS when no working tap remains. Use the source app’s mute or physical volume control when you need guaranteed silence.

## Finding apps

Right-click or Control-click an app row in the mixer or an app node in the patchbay. In the mixer you can also click the app’s name, icon or vial. In either view, select the app and press **I** to open the same menu.

- **Pin to top** puts pinned apps first, most recent pin first. Choose **Unpin** to return an app to its normal position.
- **Hide from mixer** removes the app from both views. Click **Show** beside the hidden count to restore all currently active hidden apps. Pins and hidden apps persist across scenes and launches. Neither changes playback, chat balance or recording sends.
- **Search** with **/** or the magnifying glass. Type part of an app name to filter as you type. **Return** keeps the filter while you use keyboard controls. **Esc** or the clear button restores the list.

The same app menu lets you **Use as chat**, adjust **Recording level…**, or **Exclude from balance** to keep a fader steady as the dial turns. **Bypass this app** hands playback to macOS and takes the app out of Artery’s mix and recording. Choose **Resume mixing this app** to bring it back.

## Chat balance

The center detent is neutral. Drag the dial, scroll over it (scroll momentum stops at center so you can find it without looking), or press **←** and **→**. Turning the dial leaves your saved faders untouched.

| Mode | Left toward chat | Right toward everything else |
| --- | --- | --- |
| **Headset** | Attenuates other apps | Attenuates chat |
| **Lift** | Boosts chat by up to +6 dB | Boosts other apps by up to +6 dB |

In **Headset**, a game at 60% plays at 30% halfway toward chat while Discord keeps its level. **Lift** caps each app at 100%, so leave headroom on its fader (a favored app already at 100% displays `100% cap`). Both modes apply before master and output volume.

## Tone

Right-click an app and choose **EQ / Tone…**. Adjust **Low**, **Mid** and **High** from −12 to +12 dB each. Toggle **Voice Clarity** to cut rumble below 100 Hz and boost speech around 3 kHz. An amber dot on the app icon marks active tone settings. **Reset** clears just that app’s tone settings.

All of the app’s listening outputs use the same tone settings. **Recordings stay pre-EQ**, so you can make a call clearer in your headphones without changing the WAV.

<p align="center">
  <img src="tone.webp" alt="Discord’s Tone sheet with Voice Clarity on, Low at −3 dB, Mid at +4 dB and High at 0 dB" width="325"><br>
  <sub>Voice Clarity and a custom three-band EQ for Discord.</sub>
</p>

In the tone sheet, use ↑ and ↓ to select a band, ← and → to adjust in 1 dB steps, Space to toggle Voice Clarity, R to reset, and Return to close.

## Chat ducking

**Chat ducking** (**Settings → Audio → Chat ducking**) automatically lowers other balanced apps whenever your chat app outputs sound. Click the value or use arrow keys to cycle **Off**, **−6 dB**, **−12 dB**, and **−18 dB**. Each scene starts with ducking off and saves its own depth.

Leave the dial centered for ducking to engage. Any audio from the chat app — including notifications — triggers the detector; Artery monitors app output only and never opens your microphone. Other balanced apps stay lowered across brief pauses and recover smoothly (a 60% game fader at −12 dB drops to about 15%). Chat, apps excluded from balance, and recording sends keep their levels.

| | |
| :---: | :---: |
| <img src="duck-settings.webp" alt="Audio settings with chat ducking set to minus 12 decibels" width="325"> | <img src="duck.webp" alt="With the dial centered Discord stays at 80 percent and Game drops from 60 to 15 percent" width="325"> |
| <sub>Configure per-scene ducking depth in **Settings → Audio**.</sub> | <sub>Centered dial ducking Game from 60% to 15% while Discord speaks.</sub> |

Click the badge above the dial to cycle depths: **`Auto −12 dB`** (armed at the selected depth), **`Ducking −12 dB`** (actively lowering other apps), or **`Duck paused`** (detector inactive). Turning the dial, soloing an app, muting master, silencing all of the chat app’s listening outputs, or enabling **Process on demand** pauses ducking. Verify that your chat app is playing through a live, audible route.

## Routing

Play one app on up to 16 physical outputs at once. For example, to hear a game on headphones and speakers together, keep its headphone route and add the speakers.

- **Patchbay** — Click **Open patchbay** or press **Tab**. Drag from the app socket to each device, or click the source socket and then the destination. Repeat a connection to remove just that cable.
- **Mixer** — Click the output name on the app row. Click each device to toggle its checkmark, or use the arrow keys and **Space**. Press **Esc** when finished.

Adding a second device to an app following the main output pins both devices. Select **Follow main output** to clear those pins. Removing the last listening cable leaves the **Recording** send intact. Stop a take before editing routes. Devices have independent clocks and latency, so speakers may sound slightly out of sync.

<p align="center">
  <img src="multi.webp" alt="Patchbay with three highlighted cables from Game to AirPods Pro, MacBook Pro and Recording" width="716"><br>
  <sub>Game plays on AirPods Pro and MacBook Pro speakers and sends one copy to Recording.</sub>
</p>

- **Follow system default** tracks macOS’s default output. Click the device name above the master fader to change the main route.
- **Follow main output** tracks the main route. Pins remember each device by its persistent UID, including while it is unplugged.
- **Outputs** controls software volume and mute for every Artery route feeding each device. A 60% app at 80% master on 50% headphones plays at 24% with the dial centered. Right-click or Control-click a patchbay output node to mute it, set it as the main output or reset its volume.
- **Keep on top** uses separate pin toggles in the mixer footer and patchbay toolbar. Pinning the mixer keeps it open across app switches; when the patchbay is open, clicking the menu bar drop brings it forward.
- **Scenes** (**Gaming**, **Everyday**, **Focus**, **Studio**) each store their own chat app, balance mode, ducking depth, master level, per-app faders/tone/mutes/exclusions/bypasses/routes/sends, and per-output levels/mutes. Switching scenes resets the temporary dial offset, solo, and master mute. Use **Settings → General → Reset this scene…** to restore the active scene to defaults.

<p align="center">
  <img src="outputs.webp" alt="Output faders with the MacBook Pro muted and AirPods set to 81%" width="325"><br>
  <sub>Per-device software volume and mute in the **Outputs** popover.</sub>
</p>

### Reading the vials

An app’s vial shows its loudest listening output after EQ and gain, before the EQ limiter. The **Recording** vial shows the hottest individual send before a take and the summed stereo peak during a take.

The ivory **peak-hold** marker stays at a recent high for 0.9 seconds before falling. A red **clip** band on the right end marks full scale (0 dBFS) for 1.75 seconds. Lower the app fader or EQ for a hot listening signal, or lower **Recording level…** for a hot send. With Reduce Motion, the vials show current levels without the timed holds.

## Recording

Click **Record** (or press **⌘R**) in either view, review the source list, and click **Start recording** (or press **⌘Return**). Stop from the timer in either view or press **⌘R** again. **Settings → General → Show recordings** opens `~/Music/Artery/`. In Preview mode, **Apply sends** updates the sample mix without writing files.

Choose **Send to recording** in the app menu or connect a cable to **Recording** to preselect the app for the next take. You can change the selection in the sheet. Any **Starting** row must deliver live audio before confirmation is enabled. Uncheck it to record without it. Once confirmed, the source list is locked for the take.

<p align="center">
  <img src="record.webp" alt="Preview recording sheet with three apps marked for recording" width="325"><br>
  <sub>Review and confirm active recording sources before a take begins.</sub>
</p>

| Control | Listening | WAV |
| --- | --- | --- |
| Per-app mute | Silences the app | Silences the app |
| EQ, Voice Clarity, app fader, balance, solo, master and output faders | Changes the mix | Unchanged |
| Disconnect listening | Silences a managed route | Send stays active |
| Recording level | Unchanged | Scales that app’s send |
| Bypass Artery | Returns playback to macOS | Stops and saves partial take |

- **Format & path:** Stereo 32-bit float WAV (automatically upgrades to RF64 above 4 GB) saved to `~/Music/Artery/Artery YYYY-MM-DD HH.MM.SS.wav`, with `(2)` suffixes on timestamp collisions so earlier takes are never overwritten. Float samples can exceed 0 dBFS without hard clipping; leave headroom when playing back.
- **Scope:** Each selected app contributes once, even when it plays on several devices. Recordings exclude microphone inputs and playback EQ.
- **Limits:** All selected sources must share a nominal sample rate. If a recorded app restarts, drops frames, hits a callback fault or short output buffer, stalls for 1.3 s, or encounters a disk error, Artery stops the take and finalizes the partial WAV. See [Recording internals](architecture.md#recording).

## Settings and accessibility

Click the gear or press **⌘,** in either view.

- **General** lets you keep each window on top, reduce motion, show tooltips, launch at login, open the recordings folder, reset the current scene and check GitHub Releases for updates.
- **Audio** sets the volume step (1%, 2%, 5% or 10%), [on-demand processing](#when-artery-listens) and [chat ducking](#chat-ducking). Use **Refresh audio devices** to rescan and retry failed routes.
- **Shortcuts** lets you configure [global shortcuts](#global-shortcuts).

<p align="center">
  <img src="options.webp" alt="Settings on the General tab with window pins, Reduce motion, tooltips, Launch at login and scene controls" width="325"><br>
  <sub>Open Settings → General from the mixer or the patchbay.</sub>
</p>

Artery follows **System Settings → Accessibility → Display**. **Reduce Motion** pauses decorative animation and slows meter updates. You can also enable it for Artery alone in General. **Reduce Transparency** makes panels and menus more opaque. **Increase Contrast** brightens secondary text and strengthens borders. VoiceOver can navigate controls in both views and their sheets.

## Keyboard

Press **?** in either view or click **?** in Settings for the in-app key reference. Scroll over a fader to adjust it or over the rest of a list to scroll.

| Context | Key | Action |
| --- | --- | --- |
| **Views & balance** | **Tab** | Switch between Mixer and Patchbay |
| | **←** / **→** / **0** | Favor chat, favor other apps, or center the dial |
| | **C** / **O** | Open Chat app picker or Output volumes |
| | **⌘,** / **?** | Open Settings or Keyboard controls |
| **Selected app** | **↑** / **↓** | Select an app (or move menu highlight) |
| | **/** | Search apps by name |
| | **−** / **+** | Adjust the selected app’s fader |
| | **M** / **S** | Toggle mute or solo |
| | **Return** / **I** | Choose the app’s output, or open App options |
| **Recording & window** | **⌘R** | Open Record sheet, or stop an active recording |
| | **⌘B** | Bypass an enabled mixer (one-way; stops takes and releases taps) |
| | **⌘W** / **Esc** | Dismiss the open sheet/popover, or close the active view |
| | **⌘Q** | Quit Artery |
| **Inside sheets** | **Space** / **Return** (Record) | Toggle the highlighted recording source |
| | **⌘Return** / **⌘Pad ↩** (Record) | Start recording once all selected sources are live |
| | **←** / **→** or **−** / **+** (`I` send, `O` outputs) | Adjust level (`↑`/`↓` select and `M` mute in `O`; **Return** closes) |
| | **Tab** / **Shift+Tab** (Settings) | Cycle Settings tabs forward or backward |
| | **Tab** or **⌘,** (inside `?` guide) | Jump straight to **Settings → Shortcuts** |

### Global shortcuts

**Settings → Shortcuts** registers up to ten system-wide actions that work while other apps have focus: **Favor chat**, **Center balance**, **Favor other apps**, **Show or hide mixer**, **Master volume down/up**, **Mute master**, **Selected app down/up**, and **Mute selected app**.

- Choose a balance preset (**J K L**, **← ↑ →**, or **1 2 3**) to set the three balance shortcuts without altering your custom volume or mixer bindings.
- Click any action to rebind: include **⌃ Control**, **⌥ Option**, or **⌘ Command** (optionally add **⇧ Shift**). Press **Esc** to cancel or **Delete** to clear. Labels reflect US physical key positions.
- Local and system chords (`⌘Q`, `⌘W`, `⌘B`, `⌘R`, `⌘,`, `⌘↩`, `⌘Pad ↩`, `⌘⇥`, `⇧⌘⇥`, `⌘Space`) are reserved.
- Turn on **Global shortcuts** when ready, and optionally enable **Show volume overlay** to see adjustments while the mixer is hidden. If macOS rejects a shortcut already claimed by another app, Artery rolls back to your previous working bindings (or turns global shortcuts off if rollback fails).

| | |
| :---: | :---: |
| <img src="key-guide.webp" alt="Keyboard controls for the active mixer and patchbay" width="325"> | <img src="keys.webp" alt="Global shortcuts editor showing the J, K and L preset" width="325"> |
| <sub>In-app **Keyboard controls** reference (`?`).</sub> | <sub>**Settings → Shortcuts** with balance presets and 10 bindable actions.</sub> |

## When Artery listens

Every launch starts bypassed. Enabling Artery allows it to attach Core Audio process taps to playing apps even while the mixer window is closed. macOS may show its [purple privacy indicator](https://support.apple.com/en-ca/guide/mac-help/mchl50f94f8f/27/mac/27) whenever any tap is open; disk recording still starts only after you confirm **Start recording**.

**Settings → Audio → Process on demand** leaves unchanged apps with macOS so no tap or live meter runs for them (**Direct**). An app stays **Direct** while it follows the default output at 100% with neutral listening gain and no active recording request. Pinning an output, adjusting EQ, enabling Voice Clarity, changing gain, muting, or opening the Record sheet attaches a tap (a saved recording send alone does not). The first adjustment in this mode can take slightly longer; leave it off for continuous meters while apps play.

| | |
| :---: | :---: |
| <img src="access.webp" alt="Before enabling the mixer, Artery explains when macOS shows the privacy indicator" width="325"> | <img src="warning.webp" alt="A No signal tooltip on Discord explains how to check audio access" width="325"> |
| <sub>Access confirmation shown before enabling live mixing.</sub> | <sub>Hover or click an amber badge for diagnostics and **Refresh**.</sub> |

## Troubleshooting

### If a vial stays empty

Hover over an amber badge for details, or click it to open help and **Refresh**.

| Label | What to check |
| --- | --- |
| **No signal** | Play audible material, then [check audio recording permission](#how-do-i-reset-system-audio-recording-permission). |
| **Partial** | One route is unavailable. Other live outputs keep playing. Reconnect the missing device or review this app’s outputs. |
| **No output** | Reconnect the pinned audio device or choose another destination. |
| **Stalled** | The Core Audio callback stopped advancing. Check the output device and click **Refresh**. |
| **Tap error** | Click the badge to see the failing step, then retry or bypass the app. |

### How do I reset System Audio Recording permission?

1. Quit Artery. In **System Settings → Privacy & Security → Screen & System Audio Recording**, look under **System Audio Recording Only** and enable Artery. If it already appears enabled after a local rebuild, toggle it off and on.
2. If access still fails, quit Artery and reset only its audio capture permission in Terminal.

   ```sh
   tccutil reset AudioCapture com.duosrx.artery
   ```

3. Relaunch Artery, play audio, click **Bypassed** → **Enable**, and allow recording when prompted. Click **Refresh** on the warning sheet if needed.

### Why do AirPods sound different during calls?

When a call app opens the headset microphone, [Bluetooth can switch to hands-free mode](https://support.apple.com/en-ca/102217) (HFP). The sample rate can drop and playback may sound thinner. To keep higher-quality playback, choose the Mac’s built-in microphone in the call app or close apps using the headset mic.

Artery detects the format change, silences the affected route and reopens it after checking the new stream layout and rate. A brief gap is normal. If it stays silent, use **Settings → Audio → Refresh audio devices**. A take can end early if a recorded source loses its route and no other live route matches the recording rate.

### Why is an app missing or still playing through macOS?

- **Hidden or filtered** — Clear search with **Esc** and click **Show** beside the hidden count.
- **Silent** — Start playback. An app without a Core Audio output client may be absent. A paused app can remain visible. Artery waits for a nonzero tap signal before taking over a new process.
- **Protected** — DRM-protected media can yield silence, and some system processes protected by System Integrity Protection (SIP) may be unavailable to taps. Artery leaves inaccessible audio with macOS. Keep SIP enabled.
- **Direct or bypassed** — Check [Process on demand](#when-artery-listens), the app’s bypass setting and the mixer header.
- **Grouped audio** — Browser tabs share a fader. FaceTime and similar apps may appear under the name of a shared macOS audio service.

### How do I uninstall Artery?

1. Turn off **Settings → General → Launch at login**, then quit with **⌘Q**. If Artery still appears under **System Settings → General → Login Items & Extensions**, remove it from **Open at Login**.
2. For a Homebrew install, run `brew uninstall --cask artery`. For a manual install, move **Artery.app** from Applications to the Trash.
3. To remove saved scenes and preferences, delete `~/Library/Application Support/Artery/mix.json`. Recordings are separate in `~/Music/Artery/`. Keep any takes you want.

If you’re troubleshooting settings, back up `mix.json` first. A corrupt file or newer schema makes Artery run on defaults without overwriting the file.
