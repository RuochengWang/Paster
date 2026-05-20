# Paster

A lightweight macOS menu bar clipboard history manager. Automatically records everything you copy — text and images — so you can find and reuse them anytime.

## Features

- **Auto-capture** — Monitors clipboard every 0.5s, records text and images
- **Instant search** — Type to filter your clipboard history in real time
- **Pin & delete** — Pin important items to the top, delete the rest
- **Configurable retention** — Auto-clean items older than 1 / 3 / 5 days
- **Privacy filter** — Excludes password managers (1Password, Bitwarden, etc.) by default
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

## License

MIT — see [LICENSE](LICENSE)
