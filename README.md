# ghistx-ui

A native macOS app for visualizing shell command history recorded by [ghistx](https://github.com/mwirges/ghistx).

![App Icon](Resources/AppIcon.svg)

## Features

- **History** — Browse all commands newest-first with live search and a "Hide Claude" toggle to filter out commands recorded via Claude Code
- **Directories** — See which directories you work in most and drill into commands run there
- **Analytics** — Five-tab stats dashboard:
  - *Overview* — total/unique command counts, avg per day, 24-hour activity chart
  - *Commands* — top programs by frequency (bar chart)
  - *Categories* — vcs, build, cloud, containers, system, network, editor, shell (colored bar chart)
  - *Directories* — top 10 working directories ranked by activity
  - *Activity* — GitHub-style 52-week contribution heatmap with per-day tooltips

## Requirements

- macOS 14+
- [ghistx](https://github.com/mwirges/ghistx) — the database recorder (`~/.histx.db`)
- Xcode Command Line Tools (`xcode-select --install`)

## Build

```
make app
```

This compiles the Swift source, renders `AppIcon.svg` into a full `.icns` (via NSImage + iconutil), and packages everything into `GhistxUI.app`.

```
make install   # copies GhistxUI.app to /Applications
make clean     # removes GhistxUI.app and .build/
```

## Run

Double-click `GhistxUI.app`, or:

```
swift run
```

The app opens `~/.histx.db` by default. Use **File → Open…** (or the toolbar button) to point it at a different database file.

> **First launch note:** the app is ad-hoc signed, not notarized. On first open, right-click → Open to bypass the Gatekeeper prompt.

## Project layout

```
Sources/GhistxUI/
  GhistxApp.swift              # @main entry point
  Models/
    Command.swift              # data types + helpers (base64, categories, relative time)
    DatabaseManager.swift      # SQLite reader, in-memory filter, stats computation
  Views/
    ContentView.swift          # NavigationSplitView + toolbar
    HistoryView.swift          # command list with search
    DirectoryView.swift        # directory browser
    AnalyticsView.swift        # 5-tab analytics (Charts framework + custom heatmap)
Resources/
  AppIcon.svg                  # source icon (ghost in deerstalker hat)
  Info.plist                   # app bundle metadata
Scripts/
  make_icon.swift              # SVG → iconset → .icns via NSImage
```

## Database

Reads `~/.histx.db` (SQLite, read-only). Schema compatibility with both the original C `histx` and `ghistx`.

| Table | Purpose |
|-------|---------|
| `cmdraw` | commands — `hash`, `ts` (ms), `cmd` (base64), `cwd` (base64) |
| `cmdmeta` | metadata — `key='source'`, `value='claude'` for Claude Code commands |
| `cmdan` | annotations — `type=1` marks a command as pruned (hidden) |
