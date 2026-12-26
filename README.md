<p align="center">
  <img src="docs/cover.png" alt="Artery — A macOS audio mixer written in Blood" width="1184">
</p>

<p align="center">
  <strong>Per-app audio mixer and chat-balance dial for macOS, built directly on Core Audio process taps — no virtual driver required.</strong><br>
  Turn left to hear your friends over the game, turn right for the clutch, or double-click the dial to snap back to your saved mix.
</p>

<p align="center">
  <a href="#try-it">Try it</a> ·
  <a href="docs/guide.md">User guide</a> ·
  <a href="docs/architecture.md">Architecture</a> ·
  <a href="experiments/virtual-output/README.md">Virtual output experiment</a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/overview.webp">
    <img alt="Artery’s menu bar mixer and patchbay. The balance dial favors Discord, a Spotify cable moves from the display to headphones, and the headphone level changes." src="docs/preview.webp" width="1184">
  </picture><br>
  <sub>Menu bar mixer and patchbay sharing one live mix (12-second loop using simulated audio · <a href="docs/overview.webp">still image</a>).</sub>
</p>

## Try it

**Install with Homebrew** (macOS 15+ · Apple silicon):

```sh
brew install --cask duosrx/tap/artery
```

Or download `Artery-macOS-arm64.dmg` from [GitHub Releases](https://github.com/DuoSRX/artery/releases) and drag **Artery** to **Applications**.

**Or build from source:** Apple silicon · macOS 15 or later · Xcode Command Line Tools · [Blood](https://blood-lang.org/) 0.0.23 (`Makefile` looks for `blood` on `PATH`, in `~/.blood/bin`, or via `BLOOD=/path/to/blood`).

```sh
./scripts/install-blood.sh  # Install the pinned compiler and set it as the default in ~/.blood
make demo    # Interactive preview with sample apps (touches no audio, settings, or shortcuts)
make run     # Build and launch the live menu bar app
make build   # Build and ad-hoc sign dist/Artery.app
make test    # Check the workspace and run release tests
```

In Preview (`make demo`), drag the dial, press **Tab** to open the patchbay, drag a cable from an app to a device, and press **?** for keyboard controls. Quit with **⌘Q**.

The live app (`make run`) always launches **Bypassed**. Click the slashed drop in the menu bar to open the mixer, then click **Bypassed** in the header and confirm **Enable** when you want Artery to route app audio. macOS will prompt for System Audio Recording access on first enable.

> [!IMPORTANT]
> Early build — test at low hardware volume. When an app starts playing, Artery passes its audio untouched until a live tap signal is confirmed (so denied permissions never black-hole an app). Bypassing, quitting, losing a device, or a failed tap also reverts playback to macOS; use the source app’s mute or physical volume when you need guaranteed silence.

## One mix, two views

| Menu bar mixer | Patchbay |
| --- | --- |
| Pick a chat app and balance it against everything else with one dial (`Headset` or `Lift` mode). | Trace the selected app’s glowing cables to its listening output and recording send. |
| Set per-app faders, mute, solo, exclude music from balance, or bypass an app back to macOS. | Drag cables to reroute an app or disconnect its listening path while keeping recording active. |
| Adjust software gain and mute per output device in **Outputs** across four saved **Scenes**. | Control each output’s level and mute directly on its rack card. |
| Review active sources, start a 32-bit float stereo WAV take, and stop from the timer. | Adjust recording send levels independently of listening faders, master, and output volumes. |

- **Hands-free mixing:** Enable [Chat ducking](docs/guide.md#chat-ducking) (**Settings → Audio**) to lower other apps automatically when your chat app makes sound; turning the dial overrides it immediately.
- **Global shortcuts:** Enable [Global shortcuts](docs/guide.md#global-shortcuts) (**Settings → Shortcuts**) to balance chat/game (`⌃⌥⌘J` / `⌃⌥⌘K` / `⌃⌥⌘L` by default) or adjust master and app volume from inside fullscreen apps.

## Audio access & privacy

Artery uses macOS Core Audio process taps rather than a kernel extension or virtual audio device. While any tap is active, macOS may show its [purple privacy indicator](https://support.apple.com/en-ca/guide/mac-help/mchl50f94f8f/27/mac/27) in the menu bar. Nothing is written to disk unless you explicitly confirm **Start recording**. To leave unchanged apps with macOS until they need processing, enable **Settings → Audio → Process on demand** ([details](docs/guide.md#when-artery-listens)).

## Built in Blood

All first-party executable code is written in Blood — from the [Core Audio callback](packages/transport/render.blood) to the [glass meters](app/vials.blood) and [liquid faders](app/faders.blood) — calling macOS frameworks directly with no third-party runtime. Local builds are ad-hoc signed and unnotarized.

See [Inside Artery](docs/architecture.md) for the workspace map, real-time audio architecture, sanitizer verification (`make verify-offline`), and local ZIP/DMG packaging (`make package`).

[MIT License](LICENSE)
