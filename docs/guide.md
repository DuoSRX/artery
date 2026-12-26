# Mixing with Artery

[Back to Artery](../README.md) · [First mix](#your-first-mix) · [Chat balance](#chat-balance) · [Routing](#routing) · [Recording](#recording) · [Keyboard](#keyboard) · [Audio access](#when-artery-listens) · [Troubleshooting](#troubleshooting)

## Your first mix

1. Start with your speakers or headphones at low volume, launch **Artery** (or run `make demo` from [Try it](../README.md#try-it) for simulated apps), and play audio in your game and voice app.
2. Click the slashed drop in the menu bar to open the mixer. **Bypassed** means macOS is handling playback directly. Click the **Bypassed** switch in the header, then confirm **Enable** in the access sheet (allow System Audio Recording if macOS prompts).
3. Choose Discord or another chat app to the left of the dial, wait for sound from that app, and set comfortable baseline levels with the red faders.
4. Turn left for more chat or right for more game. Double-click the dial, click its readout, or press **0** to return to your saved mix.

The menu bar drop shows a slash when bypassed and turns red while recording. **⌘B** bypasses an enabled mixer, stops any active take, and releases its taps (re-enable from the mixer header). Closing a view leaves mixing and recording running; **⌘Q** quits.

> [!WARNING]
> When an app starts playing, Artery passes its audio untouched until a live tap signal is confirmed (so denied permissions never silence an app). If one output disappears, the other connected outputs keep playing. Playback returns to macOS when no working tap remains. Use the source app’s mute or physical volume control when you need guaranteed silence.

## Chat balance

The center detent is neutral. Drag the dial, scroll over it (scroll momentum stops at center so you can find it without looking), or press **←** and **→**. Turning the dial leaves your saved faders untouched.

| Mode | Left toward chat | Right toward everything else |
| --- | --- | --- |
| **Headset** | Attenuates other apps | Attenuates chat |
| **Lift** | Boosts chat by up to +6 dB | Boosts other apps by up to +6 dB |

In **Headset**, a game at 60% plays at 30% halfway toward chat while Discord keeps its level. **Lift** caps each app at 100%, so leave headroom on its fader (a favored app already at 100% displays `100% cap`). Both modes apply before master and output volume.

Click an app’s icon, name, or visible vial to open its menu: **Use as chat**, **Exclude from balance**, **Send to recording**, **Recording level…**, **Bypass this app**, **EQ / Tone…**, and **Reset this app**. (Vials are hidden when an app is `Direct`, `Opening`, `Exempt`, `Bypassed`, or showing an amber error badge.) Excluding music keeps its level fixed as you turn the dial; bypassing an app hands it completely back to macOS outside Artery’s master, solo, outputs, and recording.

### Tone

**EQ / Tone…** adjusts Low, Mid, and High by up to 12 dB in either direction. **Voice Clarity** cuts rumble below 100 Hz and lifts vocal presence around 3 kHz. Both affect playback only. An amber dot on the app icon marks active tone settings. Use **Reset** to clear just the tone settings.

In the tone sheet, use ↑ and ↓ to select a band, ← and → to adjust in 1 dB steps, Space to toggle Voice Clarity, R to reset, and Return to close.

### Chat ducking

**Chat ducking** (**Settings → Audio → Chat ducking**) automatically lowers other balanced apps whenever your chat app outputs sound. Click the value or use arrow keys to cycle **Off**, **−6 dB**, **−12 dB**, and **−18 dB**. Each scene starts with ducking off and saves its own depth.

Leave the dial centered for ducking to engage. Any audio from the chat app — including notifications — triggers the detector; Artery monitors app output only and never opens your microphone. Other balanced apps stay lowered across brief pauses and recover smoothly (a 60% game fader at −12 dB drops to about 15%). Chat, apps excluded from balance, and recording sends keep their levels.

| | |
| :---: | :---: |
| <img src="duck-settings.webp" alt="Audio settings with chat ducking set to minus 12 decibels" width="325"> | <img src="duck.webp" alt="With the dial centered Discord stays at 80 percent and Game drops from 60 to 15 percent" width="325"> |
| <sub>Configure per-scene ducking depth in **Settings → Audio**.</sub> | <sub>Centered dial ducking Game from 60% to 15% while Discord speaks.</sub> |

Click the badge above the dial to cycle depths: **`Auto −12 dB`** (armed at the selected depth), **`Ducking −12 dB`** (actively lowering other apps), or **`Duck paused`** (detector inactive). Turning the dial, soloing an app, muting master, silencing all of the chat app’s listening outputs, or enabling **Process on demand** pauses ducking. Verify that your chat app is playing through a live, audible route.

## Routing

Click **Open patchbay** or press **Tab**. Select an app to highlight its paths. Drag a cable to a device — or click the source socket, then the destination — and repeat to disconnect. Each app can play on up to 16 devices at once. Removing the last listening cable disconnects playback and leaves the independent **Recording** send intact.

In the mixer, click the output name on an app row. Toggle devices by clicking them or using the arrow keys and Space. Checkmarks show the active connections. Press Escape or click outside to close. If the app follows the main output, adding another device pins both devices. Choose **Follow main output** to clear the pins. Devices have independent clocks and latency, so playback can be offset between speakers.

<p align="center">
  <img src="overview.webp" alt="The mixer dial and patchbay with the selected game’s headphone and recording paths highlighted" width="960"><br>
  <sub>Mixer and patchbay showing the selected game routed to Headphones and Recording.</sub>
</p>

- **Follow system default** tracks macOS’s default output. Click the device name above the master fader to change the main route.
- **Follow main output** tracks the main route. Pins remember each device by its persistent UID, including while it is unplugged.
- **Outputs** controls software volume and mute for every Artery route feeding each device (also available on each patchbay device card) without changing hardware volume. A 60% app at 80% master on 50% headphones plays at 24% with the dial centered.
- **Keep on top** uses separate pin toggles in the mixer footer and patchbay toolbar. Pinning the mixer keeps it open across app switches; when the patchbay is open, clicking the menu bar drop brings it forward.
- **Scenes** (**Gaming**, **Everyday**, **Focus**, **Studio**) each store their own chat app, balance mode, ducking depth, master level, per-app faders/tone/mutes/exclusions/bypasses/routes/sends, and per-output levels/mutes. Switching scenes resets the temporary dial offset, solo, and master mute. Use **Settings → General → Reset this scene…** to restore the active scene to defaults.

<p align="center">
  <img src="outputs.webp" alt="Output faders with the MacBook Pro muted and AirPods set to 81%" width="325"><br>
  <sub>Per-device software volume and mute in the **Outputs** popover.</sub>
</p>

## Recording

Click **Record** (or press **⌘R**) in either view, review the source list, and click **Start recording** (or press **⌘Return**). Stop from the timer in either view or press **⌘R** again. **Settings → General → Show recordings** opens `~/Music/Artery/`. In Preview mode, **Apply sends** updates the sample mix without writing files.

Connecting a cable to **Recording** preselects that app for the next take, and the sheet lets you adjust the selection before starting. Any **Starting** row must deliver live audio before confirmation is enabled — uncheck it if you want to record without it. Once confirmed, the source list is locked for the take; apps launched afterward never join automatically.

<p align="center">
  <img src="record.webp" alt="Preview recording sheet with three apps marked for recording" width="325"><br>
  <sub>Review and confirm active recording sources before a take begins.</sub>
</p>

| Control | Listening | WAV |
| --- | --- | --- |
| Per-app mute | Silences the app | Silences the app |
| App fader, balance, solo, master, and output faders | Changes the mix | Unchanged |
| Disconnect listening | Silences a managed route | Send stays active |
| Recording level | Unchanged | Scales that app’s send |
| Bypass Artery | Returns playback to macOS | Stops and saves partial take |

- **Format & path:** Stereo 32-bit float WAV (automatically upgrades to RF64 above 4 GB) saved to `~/Music/Artery/Artery YYYY-MM-DD HH.MM.SS.wav`, with `(2)` suffixes on timestamp collisions so earlier takes are never overwritten. Float samples can exceed 0 dBFS without hard clipping; leave headroom when playing back.
- **Meters:** App vials show the highest post-fader peak across listening outputs. The **Recording** vial shows the hottest individual send before a take, then switches to the summed stereo WAV peak during recording.
- **Scope:** Each selected app contributes once, even when it plays on several devices. Recordings exclude microphone inputs and playback EQ.
- **Limits:** All selected sources must share a nominal sample rate. If a recorded app restarts, drops frames, hits a callback fault or short output buffer, stalls for 1.3 s, or encounters a disk error, Artery stops the take and finalizes the partial WAV. See [Recording internals](architecture.md#recording).

## Keyboard

Press **?** in either view (or click **?** in Settings) for the in-app key reference. Open Settings from the gear button or press **⌘,** (`General` holds pins, tooltips, reduced motion, Launch at login, recordings folder, scene reset, and Check for updates; `Audio` sets the 1% / 2% / 5% / 10% fader step, ducking, and on-demand processing). Scroll over any fader to adjust it, or over lists to scroll.

| Context | Key | Action |
| --- | --- | --- |
| **Views & balance** | **Tab** | Switch between Mixer and Patchbay |
| | **←** / **→** / **0** | Favor chat, favor other apps, or center the dial |
| | **C** / **O** | Open Chat app picker or Output volumes |
| | **⌘,** / **?** | Open Settings or Keyboard controls |
| **Selected app** | **↑** / **↓** | Select an app (or move menu highlight) |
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
| **No signal** | Make sure the app is actively playing audio. If it stays silent, open **System Settings → Privacy & Security → System Audio Recording** and verify Artery is allowed, then click **Refresh**. After rebuilding an ad-hoc local build, macOS may still show Artery enabled while feeding silence to the new binary signature — toggle Artery off and back on (or run `tccutil reset AudioCapture com.duosrx.artery`), then relaunch. |
| **Partial** | One route is unavailable. Other live outputs keep playing. Reconnect the missing device or review this app’s outputs. |
| **No output** | Reconnect the pinned audio device or choose another destination. |
| **Stalled** | The Core Audio callback stopped advancing. Check the output device and click **Refresh**. |
| **Tap error** | Click the badge to see the failing step, then retry or bypass the app. |

### App grouping limits

- **Browser tabs:** Core Audio exposes whole processes, not individual tabs, so all tabs in one browser share a single fader.
- **Calls & system services:** FaceTime and similar apps may play through a shared macOS audio service and appear under that service’s name.

### Settings file

Preferences and scenes are stored in `~/Library/Application Support/Artery/mix.json`. If the file is corrupt or from a newer schema, Artery runs on defaults without overwriting your existing file.
