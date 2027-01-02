# catalog

[Back to Artery](../../README.md) · [Architecture](../../docs/architecture.md)

Read-only macOS audio discovery written in Blood with zero package dependencies. Lists apps connected to Core Audio alongside audio input and output devices by binding `CoreAudio`, `CoreFoundation`, `proc_pidpath`, and AppKit’s `NSWorkspace`.

```blood
fn refresh() -> Vec<catalog.App> needs { catalog.Native } { catalog.apps() }

pub fn main() {
    provide { catalog.Native } { let _ = refresh() }
}
```

Add `Dep { name: "catalog", allow_ffi: true }` in your `package.blood` to allow the macOS framework bindings. In Blood 0.0.30, a caller without its own `ffi` declaration can `provide { catalog.Native }` in `main` or a test. Helper functions declare `needs { catalog.Native }`. Nothing in `catalog` raises an error — values macOS refuses or omits read back as empty, zero, or `false`.

## API

| Function | Signature | Behavior |
| --- | --- | --- |
| `apps` | `apps() -> Vec<App>` | Apps currently running audio output (including silence), sorted by name; excludes calling app |
| `open_apps` | `open_apps() -> Vec<App>` | Same as `apps()`, plus ordinary open apps connected to Core Audio while paused |
| `outputs` / `inputs` | `outputs() -> Vec<Device>`<br>`inputs() -> Vec<Device>` | Alive, visible devices with a stream in that direction, in Core Audio order |
| `playback_object` | `playback_object(pid: u32) -> Option<u32>` | Core Audio process object ID for one running output PID (skips host grouping; never falls back) |
| `Survey.read` | `catalog.Survey.read() -> Inventory` | Background-safe snapshot (`{ outputs, apps }`) of owned values; wire with `provide { catalog.Live }` and `needs { catalog.Survey }` |

### Data types

- **`App`**: Persistent host identifier (`id: str` — bundle ID, or `path:` plus optional `@name` disambiguator), display `name: str`, host `pid: i32`, ascending Core Audio process object IDs (`processes: Vec<u32>`, including idle helpers), and `playing: bool` (`true` while any client stream runs, including silence). Note `App.pid` is `i32` while `playback_object` takes `u32`.
- **`Device`**: Transient Core Audio object `id: u32`, persistent `uid: str`, display `name: str`, `is_default: bool`, rounded nominal sample `rate: u32` (`0` if unavailable), and `kind: Kind` (`.Physical`, `.Virtual`, or `.Aggregate`).

Persist `App.id` and `Device.uid` across launches — never PIDs or Core Audio object IDs. When `App.processes` changes, update an active tap description in place or rebuild if Core Audio refuses.

## Process grouping

1. A process with a Dock icon stands as its own app.
2. A helper inside an app bundle belongs to the outermost app (except nested apps inside `Applications/`, such as Simulator in Xcode).
3. A helper outside the bundle belongs to the running app whose bundle ID it extends.
4. A shared WebKit or Quick Look service belongs to the app macOS names it after (e.g., `"Safari Graphics and Media"`); ambiguous matches remain separate.

The calling process, helpers in its bundle, other copies sharing its bundle ID, private aggregates, and tap-carrying aggregates are excluded.

## Platform & operational notes

- **Platform:** Targets macOS 15+ on Apple silicon (Core Audio process lists require macOS 14.2+; if unavailable, `apps()` returns empty).
- **Permissions:** Read-only discovery requires no macOS permissions. Installing a process tap later requires System Audio Recording; opening an input stream requires Microphone access.
- **Granularity:** Core Audio reports whole processes, so browser tabs cannot be split, and FaceTime or similar calls may appear under a shared system audio service.
- **Run loop & threading:** `NSWorkspace` refreshes its running-application list on the main run loop; CLI loops without one fall back to executable-path attribution for newly launched helpers. A full four-call poll takes ~40 ms — poll off the main thread via `catalog.Survey` (timed by Artery’s `make check-catalog` without logging names) and never call from a real-time audio callback.
