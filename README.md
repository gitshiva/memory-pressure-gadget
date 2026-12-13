# Memory Pressure Gadget

A lightweight macOS 26+ Menu Bar utility and companion CLI for monitoring system memory pressure in real time.

## Features

- **Menu Bar App (`MemoryPressureGadget`)**:
  - Configurable status bar indicator: **Percentage** (e.g., `9%`), **Traffic Light** dot (green / yellow / red), or **Both**.
  - Click popover with kernel memory pressure state (`Normal` / `Warn` / `Critical`), live history chart, and memory/swap breakdown.
  - Configurable refresh interval from **1s to 60s**, plus instant wakeup on kernel memory pressure transitions.
  - Optional Launch at Login when running from a bundled `.app`.
- **Companion CLI (`memory-pressure-gadget`)**:
  - Prints current memory pressure and RAM/Swap breakdown (`--json`, `--watch [seconds]`, `--open`).

## Requirements

- macOS 26.0 or newer
- Swift 6.2+ toolchain (Command Line Tools or Xcode)

## Development

Run tests:

```bash
swift test
```

Run the Menu Bar app directly:

```bash
swift run MemoryPressureGadget
```

Run the companion CLI:

```bash
swift run memory-pressure-gadget
swift run memory-pressure-gadget --json
swift run memory-pressure-gadget --watch 2
```

## Packaging `.app` Bundle

```bash
chmod +x scripts/build-app.sh
./scripts/build-app.sh
```

This creates `dist/MemoryPressureGadget.app` and `dist/MemoryPressureGadget-0.1.0-macos.zip` along with its SHA-256 checksum.

## Homebrew Tap Templates

- **Cask** (GUI menu bar app + embedded CLI binary): [memory-pressure-gadget.rb](Packaging/Homebrew/Casks/memory-pressure-gadget.rb)
- **Formula** (companion CLI binary): [memory-pressure-gadget.rb](Packaging/Homebrew/Formula/memory-pressure-gadget.rb)

After cutting a release tag `v0.1.0` on GitHub and replacing the `REPLACE_WITH_*` SHA-256 placeholders, users can install via your tap:

```bash
brew install --cask gitshiva/tap/memory-pressure-gadget
# or CLI only:
brew install gitshiva/tap/memory-pressure-gadget
```

The current GUI app is not Developer ID-signed or notarized, so macOS may report it as damaged on first launch. If you trust the release, remove its quarantine attribute and open it:

```bash
xattr -dr com.apple.quarantine /Applications/MemoryPressureGadget.app
open /Applications/MemoryPressureGadget.app
```

This bypasses Gatekeeper's quarantine check for this app. If you installed it somewhere other than `/Applications`, use that path instead. The CLI-only formula is unaffected.

To uninstall:

```bash
brew uninstall --cask memory-pressure-gadget
# or
brew uninstall memory-pressure-gadget
```
