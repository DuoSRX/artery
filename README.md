![Artery — A macOS audio mixer written in Blood](docs/cover.png)

Turn one dial to hear your friends over the game. Turn it the other way for the last round. Double-click the dial to return to center and get your exact mix back.

[Try it](#try-it) · [Mixer guide](docs/guide.md) · [How it works](docs/architecture.md) · [Virtual output experiment](experiments/virtual-output/README.md)

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/overview.webp">
  <img alt="Artery’s menu bar mixer and patchbay. The balance dial favors Discord, a Spotify cable moves from the display to headphones, and the headphone level changes." src="docs/preview.webp" width="1184">
</picture>

*The two views share one mix. This 12-second loop shows them side by side using simulated audio.* [Still image](docs/overview.webp)

## Try it

Apple silicon · macOS 15 or later · Xcode Command Line Tools · [Blood](https://blood-lang.org/) 0.0.19

Run `make demo` for an interactive tour. Try dragging the dial, press **Tab** to open the patchbay, then pull a cable from an app to a device. Press **?** for keyboard controls. Preview uses sample apps and leaves audio, settings and global shortcuts alone.

Quit Preview with **⌘Q**. Run `make run` for the real menu bar app. It starts **Bypassed**. Click the slashed drop, then **Bypassed → Enable** when you want to let Artery mix app audio. macOS may ask for system audio recording access.

> [!IMPORTANT]
> This is an early build. Test at low hardware volume. An app’s first sound can play at its original volume while Artery checks the signal. Bypassing, quitting, losing a device or a failed tap can also restore normal playback. A saved mute cannot guarantee silence.

## One mix, two views

| In the menu bar | In the patchbay |
| --- | --- |
| Choose a chat app and balance it against everything else. | Trace the selected app’s glowing path to its output. |
| Adjust apps, solo one or bypass it entirely. | Drag a cable to move an app or disconnect its listening route. |
| Control each device’s software volume in **Outputs**. | Adjust a device directly on its card. |
| Choose which apps to record and stop with the timer. | Set the recording sends independently of what you hear. |

**Gaming tip** — Open **Settings → Shortcuts** and enable global shortcuts. With the J/K/L preset, **⌃⌥⌘J** favors chat, **⌃⌥⌘K** centers the dial and **⌃⌥⌘L** favors the game. You can rebind all ten actions.

For a hands-free mix, turn on [Chat ducking](docs/guide.md#chat-ducking) in **Settings → Audio**. Other apps dip while your chat app makes sound. Turning the dial takes over immediately.

### What the purple dot means

Artery uses macOS process taps to listen to individual apps. The system can show a [purple privacy indicator](https://support.apple.com/en-ca/guide/mac-help/mchl50f94f8f/27/mac/27) while mixing. Only **Start recording** writes a WAV. **Settings → Audio → Process on demand** leaves unchanged apps with macOS until they need processing. [See which controls need audio access](docs/guide.md#when-artery-listens).

## Build

All app code is Blood, from the [Core Audio callback](packages/transport/render.blood) to the [glass meters](app/vials.blood) and [liquid faders](app/faders.blood). The app calls macOS frameworks directly. It requires no driver or third-party runtime. The Makefile finds `blood` on your path or in `~/.blood/bin`.

```sh
make test            # Check the workspace and run release tests
make smoke           # Render both views and exercise all three workers offscreen
make verify-offline  # Run the full suite and the app under three sanitizers
make build           # Build and verify dist/Artery.app
make package         # Verify the ZIP and DMG, then write dist/SHA256SUMS
make media           # Rebuild this page’s visuals and a silent MP4 with FFmpeg
```

Local builds are ad hoc signed and unnotarized. For an existing signing identity, use `make SIGN_IDENTITY="your signing identity" package`. Packaging stays on this Mac. [Validation and known limits](docs/architecture.md#validation) · [MIT license](LICENSE)
