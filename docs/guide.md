# Mixing with Artery

[Back to Artery](../README.md) · [Chat balance](#chat-balance) · [Routing](#routing) · [Recording](#recording) · [Keyboard](#keyboard) · [Audio access](#when-artery-listens)

## Your first mix

1. Start with your speakers or headphones at low volume. Open **Artery** and play audio in your game and voice app. For a tour with simulated apps, run `make demo` instead.
2. Click the slashed drop in the menu bar. **Bypassed** means macOS is handling playback. Click **Bypassed**, then **Enable**. Allow system audio recording if macOS asks.
3. Choose Discord or another app to the left of the dial. Wait for sound from that app. Set comfortable levels for each app using the red faders.
4. Turn left for more chat or right for more game. Double-click the dial, click its readout or press **0** to restore the original mix.

The drop shows a slash when bypassed and turns red while writing a recording. **⌘B** bypasses an enabled mixer, ends the take and releases its taps. Closing a view leaves mixing and recording running. **⌘Q** quits.

> [!WARNING]
> Artery can allow the first sound through at the original volume before it takes control. Playback can also return to the system if an output goes missing or a tap fails. For guaranteed silence, use the source app’s mute or the physical output control.

## Chat balance

By default, the center detent is neutral. Drag the dial, scroll over it or use **←** and **→**. Scroll momentum stops at center so you can find it without looking. The dial leaves your saved faders alone.

| Mode | Left toward chat | Right toward everything else |
| --- | --- | --- |
| **Headset** | Turns down other apps | Turns down chat |
| **Lift** | Raises chat by up to 6 dB | Raises other apps by up to 6 dB |

In **Headset**, a game at 60% plays at 30% when you turn halfway toward chat. Discord keeps its own level. **Lift** can raise an app only as far as 100%, so leave room on its fader. Both examples are before master and output volume.

Click an app’s icon, name or vial for **Use as chat**, **Exclude from balance**, **Recording level** and **Bypass this app**. Excluding music from balance leaves it at the same level while you turn the dial. Bypassing it lets macOS play it directly, outside Artery’s master, solo, outputs and recording.

### Chat ducking

Want the game to dip when a friend talks? Choose **Settings → Audio → Chat ducking**. Click the value to cycle through **Off**, **−6 dB**, **−12 dB** and **−18 dB**. The arrow keys work too. Each scene starts with ducking off and remembers its own setting.

Leave the dial centered. Any sound from the chat app can trigger ducking, including a notification. Artery listens to the app’s output and never opens your microphone. The game stays lower across short pauses, then returns smoothly. A 60% game fader at −12 dB plays at about 15%. Chat, apps excluded from balance and your recording sends keep their levels.

<p align="center">
  <img src="duck-settings.webp" alt="Audio settings with chat ducking set to minus 12 decibels" width="325">
  <img src="duck.webp" alt="With the dial centered Discord stays at 80 percent and Game drops from 60 to 15 percent" width="325">
</p>

Click the badge above the dial to change the depth. **Auto** means ready, **Ducking** means active and **Duck paused** means the detector is off. Turning the dial, soloing an app, muting chat or using **Process on demand** pauses it. Check that your chat app is playing through a live, audible route.

## Routing

Click **Open patchbay** or press **Tab**. Select an app to light up just its paths. Drag a cable to a device or click the source and then the destination. Repeat to disconnect. A source can feed one listening device and the independent **Recording** destination.

![The mixer dial and patchbay with the selected game’s headphone and recording paths highlighted](overview.webp)

- **Follow system default** keeps the main route with macOS. Click the device name above the master fader to change it.
- **Follow main output** returns an app to that main route. Choose an individual output to keep the app on one device instead.
- **Outputs** adjusts all Artery routes going to each device. The patchbay has the same control on each device card. Neither changes hardware volume. A 60% app at 80% master on 50% headphones plays at 24% with the dial centered.
- **Keep on top** uses separate pins in the mixer footer and patchbay toolbar. The mixer pin keeps it open across app switches. When the patchbay is still open, clicking the menu bar drop brings it forward. Close the patchbay or choose **Mixer** to return.
- **Scenes** save separate mixes for Gaming, Everyday, Focus and Studio. Each remembers the chat app, mode, master, app faders, bypasses, routes, device volumes and sends. Switching scenes resets the dial, solo and master mute.

<p>
  <img src="outputs.webp" alt="Output faders with the MacBook Pro muted and AirPods set to 81%" width="325">
  <img src="record.webp" alt="Preview recording sheet with three apps marked for recording" width="325">
</p>

## Recording

In either view, click **Record**, review the apps and click **Start recording**. Use the timer in either view to stop. **Settings → General → Show recordings** opens `~/Music/Artery/`. Preview's **Apply sends** changes the sample mix only.

Connecting a cable to **Recording** preselects that app for the next take. The sheet lets you change the selection. A **Starting** row needs a live signal before recording can begin. Uncheck it to proceed without that source. The confirmed list stays fixed. An app that launches later cannot join the recording automatically.

| Control | Listening | WAV |
| --- | --- | --- |
| Per-app mute | Silences the app | Silences the app |
| App fader, balance, solo, master and output faders | Changes the mix | Unchanged |
| Disconnect listening | Silences a managed route | Send remains active |
| Recording level | Unchanged | Changes that app’s contribution |
| Bypass Artery | Returns playback to macOS | Stops the take |

The vials on apps show listening peaks. The **Recording** vial shows the strongest individual send before you start, then the peak of the actual stereo sum. The file is a two-channel 32-bit float WAV. Takes with the same timestamp get a numbered suffix, so earlier recordings stay intact. There’s no mic track. Sources must share a sample rate. An app restart, lost samples or a failed write can end the take early. [Recording limits](architecture.md#recording)

## Keyboard

Press **?** in either view for a quick reference. The same **?** button appears at the top of Settings. These keys work while Artery has focus.

Open the gear in either view or press **⌘,**. **General** includes pins, tooltips and reduced motion. **Audio** sets the fader step to 1%, 2%, 5% or 10%. Scroll over a fader to change it, or over the names to move through a list.

| In the active window | Action |
| --- | --- |
| **↑** / **↓** | Select an app or menu row |
| **−** / **+** | Adjust the selected app |
| **M** / **S** | Toggle mute or solo |
| **Return** | Choose the selected app’s output |
| **I** | Open the selected app’s options. In Recording level, use **←** or **→** to adjust the send. |
| **O** | Open Output volumes. Use **↑** and **↓** to select, **←** and **→** to adjust, and **M** to mute. |
| **C** | Choose the chat app |
| **←** / **→** / **0** | Favor chat, favor other apps or center |
| **Tab** | Switch views or switch Settings tabs |
| **⌘R** | Review apps to record or stop the current take |
| **Space** or **Return** in Record | Toggle the highlighted source |
| **⌘Return** in Record | Confirm the selection once all chosen sources are ready |
| **Esc** | Cancel the current sheet or close the view |

**Settings → Shortcuts** can register ten actions while another app has focus. Choose a preset or click a binding and press a key with Control, Option or Command. Escape cancels and Delete clears it. Key labels use US physical positions. Enable **Global shortcuts** when ready. The optional volume overlay shows changes while the mixer is hidden. If a combination is taken, Artery tries to restore your previous bindings.

<p>
  <img src="key-guide.webp" alt="Keyboard controls for the active mixer and patchbay" width="325">
  <img src="keys.webp" alt="Global shortcuts editor showing the J, K and L preset" width="325">
</p>

## When Artery listens

Every launch starts bypassed. Enabling Artery allows it to open a Core Audio tap for an app, even while the mixer is hidden. The [macOS privacy indicator](https://support.apple.com/en-ca/guide/mac-help/mchl50f94f8f/27/mac/27) can appear during live mixing. The WAV writer starts only after your confirmation.

**Settings → Audio → Process on demand** lets unchanged apps play through macOS. **Direct** means there’s no active Artery tap or live meter for that app. This works when the app follows the system output at 100%, with neutral listening gain and no active recording request. An explicit route, a change in gain, mute or selection for a recording can open a tap. A saved send alone does not. The first adjustment can take longer in this mode. Leave it off for continuous meters while apps play.

<p>
  <img src="access.webp" alt="Before enabling the mixer, Artery explains when macOS shows the privacy indicator" width="325">
  <img src="warning.webp" alt="A No signal tooltip on Discord explains how to check audio access" width="325">
</p>

### If a vial stays empty

Hover over an amber label for the reason or click it to open help and **Refresh**.

| Label | What to check |
| --- | --- |
| **No signal** | Play sound in the app. If it stays silent, check system audio recording access under **System Settings → Privacy & Security** and refresh. Silence and denied access can look identical. |
| **No output** | Reconnect the saved device or choose another. |
| **Stalled** | The audio callback stopped making progress. Check the device and refresh. |
| **Tap error** | Click for the failed step, then retry or bypass the app. |

Settings live in `~/Library/Application Support/Artery/mix.json`. An unreadable file is left alone. Rebuilding with an ad hoc signature can cause macOS to ask for permission again.
