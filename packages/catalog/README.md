# catalog

Lists the apps playing audio on this Mac, and its input and output devices. Every call is read-only. All source is Blood, with no package dependencies. It binds Core Audio, Core Foundation, `proc_pidpath` and AppKit's `NSWorkspace`.

```blood
fn refresh() -> Vec<catalog.App> needs { catalog.Native } { catalog.apps() }

pub fn main() {
    provide { catalog.Native } { let _ = refresh() }
}
```

Depend on it with `Dep { name: "catalog", allow_ffi: true }`. Without `allow_ffi` the build fails, because its frameworks are not linked.

Callers need `needs { catalog.Native }`. Blood 0.0.19 lets only `main`, a test, an `@export` or a `@c_fn` provide native services, so the catalog cannot hide them. Nothing here `fails`. A value macOS will not return reads as empty, zero or false.

## API

| Function | Returns |
| --- | --- |
| `apps()` | Apps running output now, sorted by name |
| `open_apps()` | The same, plus ordinary open apps connected to Core Audio but paused |
| `outputs()`, `inputs()` | Devices with a stream in that direction, in Core Audio order |
| `playback_object(pid)` | Core Audio process object ID for a single running output `pid`, or `.None` |

Two fields go beyond the original request. Both have defaults, so existing struct literals still compile.

- `App.playing` says whether any of the app's processes is running output. A stream of silence counts.
- `Device.kind` is `.Physical`, `.Virtual` or `.Aggregate`.

`App.processes` holds Core Audio object IDs for the host and its helpers, idle ones included. Update a tap in place when the list changes, or rebuild it if Core Audio refuses. Save `App.id` and `Device.uid`, never PIDs or object IDs.

## Grouping

1. A process with a Dock icon is its own app.
2. A helper inside an app bundle belongs to the outermost app. An app in another's `Applications` folder, such as Simulator in Xcode, stands alone.
3. A helper elsewhere belongs to the running app whose bundle ID it extends.
4. A shared WebKit or Quick Look service belongs to the app macOS names it after, such as "Safari Graphics and Media". An ambiguous match stays separate.

The calling process, everything in its bundle and other copies with its ID are left out. So are private aggregates, which macOS shows only to the process that made them, and aggregates that carry taps.

## Limits

- No grant is needed. Tapping an app later needs the system audio recording permission, and opening an input needs the microphone permission.
- Core Audio reports whole processes. Tabs in one browser cannot be separated.
- FaceTime and similar calls may play through a system service, which then appears under its own name.
- Tested only on macOS 27.2.1 with Apple Silicon. Where Core Audio has no process list, `apps()` comes back empty.
- `NSWorkspace` refreshes its app list while the main run loop runs. A command-line loop without one can attribute a newly launched app's helpers by path alone.
- Calling all four functions took about 40 ms on the test Mac. Call them off the main thread when polling, and never from an audio callback.
- For background work, provide `catalog.Live` and call `catalog.Survey.read()` from a task with `needs { catalog.Survey }`. It returns the outputs and open audio apps together. The values own their strings and arrays, and the native objects stay inside the call. Artery’s `make check-catalog` times this path without logging app or device names.
