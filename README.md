# Paster

A lightweight macOS menu bar clipboard history manager. Automatically records everything you copy — text and images — so you can find and reuse them anytime.

## Features

- **Auto-capture** — Monitors clipboard every 0.5s, records text and images
- **Instant search** — Type to filter your clipboard history in real time
- **Browse by type or app** — Switch between All, URLs, and By App; search an app name to jump to its records
- **Pin & delete** — Pin important items to the top, delete the rest
- **Configurable retention** — Auto-clean items older than 1 / 3 / 5 days
- **Privacy controls** — Choose which apps to exclude; the default list is empty
- **Launch at login** — Starts automatically, hides in the menu bar
- **Zero dependencies** — Built entirely with macOS native APIs

## Requirements

- macOS 14.0 (Sonoma) or later
- Apple Silicon or Intel

## Installation

### Download (Recommended)

Download the latest `.dmg` from the [Releases](https://github.com/RuochengWang/paster/releases) page, open it, and drag **Paster.app** to your `/Applications` folder.

### Build from Source

```bash
git clone https://github.com/RuochengWang/paster.git
cd Paster
open Paster.xcodeproj
# Product → Archive, or:
xcodebuild -project Paster.xcodeproj -scheme Paster -configuration Release build
```

## Usage

1. Launch Paster — it appears as a clipboard icon in the menu bar
2. Copy anything (Cmd+C) as you normally would
3. Click the menu bar icon to open the history panel
4. Click any item to copy it back to the clipboard
5. Use the search bar to find specific items
6. Click the pin icon to keep important items at the top
7. Use **URLs** to find copied web links, or **By App** to see history grouped by source application
8. Search for an app such as Safari and click its application entry to view all its records; **All apps** returns to the grouped list

Settings uses one continuous scroll area with a thin overlay scrollbar. Startup preferences appear before the searchable excluded-app list.

### Model checks

Run `swift test` for dependency-free classification, storage, isolated clipboard, settings, and hotkey regression tests. This package checks the core logic; run the macOS app from `Paster.xcodeproj`.

## Version 1.1.1

This update fixes overlapping URL and multiline records and improves scrolling across All, URLs, and By App.

See the [changelog](CHANGELOG.md) for the full list of changes in this release.

Text is stored as plain text, including its original whitespace. Selecting a record copies it to the clipboard and closes the panel; paste it in the target app as usual. Settings changes and Reset to Defaults are applied only after **Done**.

## License

MIT — see [LICENSE](LICENSE)
