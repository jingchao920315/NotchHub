<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**Native macOS Menu Bar Telemetry & AI Coding Quota Workbench for Notched MacBooks**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/en-us/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)

[简体中文](README.md) · **English**

</div>

---

## Overview

On notched MacBooks, menu bar space is tightly constrained. **NotchHub** is a native **Swift 6 + SwiftUI + AppKit** menu bar utility (zero external SPM dependencies, ~0.2% idle CPU) that consolidates essential hardware telemetry, quick system controls, and **AI coding assistant 5-hour / weekly quota tracking** into a compact menu bar indicator and a clean `424×620` macOS HIG workbench.

---

## Screenshots

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="Overview Workbench" /><br/>
      <sub><b>Overview</b>: Live CPU/GPU Sparkline · AI Quota Pulse · Quick Controls & Keep-Awake Timer</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="Performance Pie Charts" /><br/>
      <sub><b>Performance</b>: Solid Pie Charts for CPU P/E & GPU · 3-Segment RAM Bar · Top Processes</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="AI Quota Analytics" /><br/>
      <sub><b>AI Quota</b>: 5h & Weekly Windows · Burn Rate & Exhaustion · 24h Hourly Bar Chart</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="Devices & Power" /><br/>
      <sub><b>Devices</b>: Battery Telemetry · Wi‑Fi / VPN Tunnel · AirPods L/R/Case & Audio</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="macOS Settings Center" /><br/>
  <sub><b>Settings</b>: Live Menu Bar Preview · 3 Icon Styles Gallery · 5 Muted Color Themes</sub>
</p>

---

## Features

- **3 Menu Bar Icon Styles + Custom Token Strips**
  - **Classic Compact** (default): Top battery arc + center Wi‑Fi/AirPods icon (high-contrast dark-mode palette) + bottom volume bar.
  - **Modern Capsule**: Rounded pill combining battery bar, percentage, status glyph, and AI quota indicator dot.
  - **Dual Ring**: Outer ring for Mac battery + inner ring for the highest active AI 5-hour quota.
  - Build custom status bar strips (single-line, double-line, top-large, bottom-large) with 23 system & AI tokens, plus JSON import/export.

- **AI Coding Quota & Token Analytics**
  - Tracks **Antigravity**, **Codex CLI**, and **Claude Code** locally.
  - Displays **5-hour window**, **weekly quota**, reset countdowns, 30-minute burn rate, estimated exhaustion, 24-hour hourly bars, and per-model/project cost estimates.
  - Built with zero-allocation byte scanning and incremental `mtime + size` file caching.

- **4-Tab Bento Workbench (macOS HIG)**
  - **Overview**: CPU/GPU sparkline card, RAM/SSD linear bars, AI quota summary, and 2-column quick actions with inline Keep-Awake timer (`30m` / `1h` / `2h` / `Always`).
  - **Performance**: Solid pie charts for CPU P/E cores and GPU Renderer/Tiler/Shared Memory, 3-segment RAM breakdown bar, and 60s sliding-window top energy consumers (hover to quit / force-quit).
  - **AI Quota**: Daily/weekly totals, provider segmented switcher, 24h chart, and model/project breakdowns.
  - **Devices**: Battery power draw, health, cycle count, Wi‑Fi & TUN/VPN tunnel detection, Bluetooth & AirPods L/R/Case levels, and dual-channel CoreAudio controls.
  - Supports **Pin-on-Top** mode so the workbench stays open on secondary displays.

- **5 Curated Muted Palettes**
  - Choose from **Linear Indigo** (default), **Champagne Gold**, **Sage Emerald**, **Nord Frost**, and **Minimal Slate** over layered dark/light HUD surfaces.

- **Notch Guard & Threshold Alerts**
  - Monitors `NSScreen.auxiliaryTopRightArea` for menu bar crowding and sends local notifications for high CPU temperature, critical memory pressure, low disk space, low Bluetooth battery, and AI quota thresholds/resets.

---

## AI Data Sources & Privacy

> **Local-first by design**: NotchHub parses only metadata (`model`, `timestamp`, `usage`, `rate_limits`) locally. It **never** reads or stores conversation text or source code.

| Provider | Local Source | Quota Method | Notes |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5h session blocks + rolling 7d (Free / Pro / Ultra) | Skips `transcript_full.jsonl` and `scratch/` |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **Official** (`rate_limits.primary/secondary`) | Splits `cached_input_tokens` to prevent double counting |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | 5h block estimation (Pro / Max 5x / Max 20x) | Deduplicates streaming `message.id` by max tokens; optional OAuth endpoint disabled by default |

---

## Installation

### Option 1: Download DMG (Recommended)

1. Download `NotchHub-<version>-arm64.dmg` from [**Releases**](https://github.com/jingchao920315/NotchHub/releases).
2. Open the DMG and drag `NotchHub.app` into `Applications`.
3. **First-launch Gatekeeper clearance (unnotarized open-source build)**:
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   Or click **Open Anyway** in **System Settings → Privacy & Security**.

### Option 2: Build from Source

Requirements: macOS 14.0+ (Apple Silicon), Xcode 16+ / Swift 6+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

# Run unit tests
cd Packages/NotchKit && swift test && cd ../..

# Build Release .app, .dmg, and .zip into dist/
./scripts/build-release.sh
```

---

## Shortcuts

| Shortcut | Scope | Action |
| :--- | :--- | :--- |
| `⌥⌘S` | Global (configurable) | Toggle NotchHub workbench |
| `⌘1` – `⌘4` | Workbench open | Switch between Overview / Performance / AI Quota / Devices |
| `⌘R` | Workbench open | Refresh all metrics now |
| `⌘,` | Workbench open | Open Settings |
| `Esc` | Workbench open | Dismiss workbench |

---

## License & Attribution

- Licensed under the [**Apache License 2.0**](LICENSE). See [NOTICE](NOTICE) for attribution details.
- Inspired by [Status Trio](https://github.com/lingyired/status-trio) (Apache-2.0), [ccusage](https://github.com/ryoppippi/ccusage), and Linear / Raycast / Nord visual design systems.
