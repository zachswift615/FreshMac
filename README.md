# FreshMac

A native macOS storage and cleanup utility built with SwiftUI. It shows what's
using disk space and helps reclaim it. The app is organized into five tabs.

## Tabs

**Dashboard** — A system overview: computer name, chip, macOS version, memory,
CPU load, uptime, model, and a storage bar showing free/used/total space. Also
has a card that links into the Cleanup tab.

**Applications** — Lists installed applications with search and sort (by name,
size, or last used). Each app can be uninstalled along with its associated files.

**Cleanup** — Scans for space that can be safely reclaimed and groups the results
by source:

- **Developer build artifacts** — regenerable directories in your projects
  (`node_modules`, Rust/Swift/Xcode build output, Python virtualenvs, package
  caches, etc.), detected by directory name plus marker files (e.g. `Cargo.toml`
  for a Rust `target/`, `pyvenv.cfg` for a virtualenv).
- **Application caches** — one bucket per app from `~/Library/Caches`.
- **Logs** — one bucket per source from `~/Library/Logs`.
- **Trash** — current Trash contents (opt-in, since emptying is permanent).

Results stream in as they're found, each item shows its path and a note on why
it's safe to remove, and selected items are moved to the Trash (recoverable).
Emptying the Trash is the only permanent action and is not selected by default.

**Storage** — A navigable browser of your home folder. Drill into folders via
breadcrumbs, see items sized with proportional bars, switch to a flat "Largest
Files" view, and act on any item: Reveal in Finder, Copy Path, or Move to Trash.
Revealing uses Finder's file selection, so it never triggers "can't open file"
dialogs.

**Performance** — Live system statistics and top processes by resource usage.

## Building and running

Requires macOS 13+ and a Swift toolchain.

```sh
cd FreshMac
./run.sh
```

`run.sh` builds the package, copies the binary into `FreshMac.app`, and launches
it. You can also run `swift build` / `swift run` directly from the `FreshMac`
directory.

## Project layout

- `FreshMac/App` — SwiftUI views and view models
- `FreshMac/Core` — scanners, cleaners, and system monitors
- `FreshMac/Models` — shared data types
- `FreshMac/Helper` — privileged helper tool
