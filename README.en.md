<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**Native macOS Menu Bar & Dock Telemetry, Desktop Widgets, and AI Coding Quota Workbench for Notched MacBooks**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)
[![Website](https://img.shields.io/badge/Website-notchhub.jclab.asia-6366F1?style=flat-square)](https://notchhub.jclab.asia/en/)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · **English** · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

[Website](https://notchhub.jclab.asia/en/) · [Screenshots](#screenshots) · [Features](#features) · [Installation & Updates](#installation) · [Privacy](#privacy) · [FAQ](#faq) · [Star History](#star-history)

</div>

---

## Overview

On notched MacBooks, menu bar space is tightly constrained. **NotchHub** is a native **Swift 6 + SwiftUI + AppKit + WidgetKit** utility (zero external SPM dependencies, ~0.2% idle CPU) that consolidates essential hardware telemetry, native desktop widgets, quick system controls, and **AI coding assistant 5-hour / weekly quota tracking** into a live indicator you can place in the **menu bar or Dock**, paired with a clean `424×620` macOS HIG workbench, smart battery-aware sampling, built-in updates, and opt-in anonymous telemetry.

---

<a id="screenshots"></a>
## Screenshots

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="Overview Workbench" /><br/>
      <sub><b>Overview</b>: Live CPU/GPU Sparkline · AI Quota Pills · Quick Controls & Keep-Awake Timer</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="Performance Arc Gauges" /><br/>
      <sub><b>Performance</b>: 240° Open-Arc CPU P/E & GPU Gauges · Per-Core Bars · Top Processes</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="AI Quota Analytics" /><br/>
      <sub><b>AI Quota</b>: 5h & Weekly Windows · Burn Rate & Exhaustion · 24h Hourly Bar Chart</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="Devices & Power" /><br/>
      <sub><b>Devices</b>: Battery Telemetry · Wi‑Fi / VPN Tunnel · IOKit Bluetooth/AirPods & Audio</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/widgets-dock.png" width="780" alt="Live Dock Icon & macOS Desktop Widgets" /><br/>
  <sub><b>Desktop Widgets & Dock Icon</b>: 4 Native WidgetKit Desktop Widgets (native grid alignment & repulsion) + Live Dock Squircle Icon</sub>
</p>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="macOS Settings Center" /><br/>
  <sub><b>Settings</b>: Fixed Titleless Toolbar · Live Menu Bar Preview · Placement, Sampling & Update Center</sub>
</p>

---

<a id="features"></a>
## Features

- **Menu Bar & Dock Dual Placement + Custom Token Strips**
  - Choose **Menu Bar Only**, **Dock Only** (frees up both sides of the notch), or **Both**.
  - Native squircle **live Dock icon** with system/dark/light appearance, alert badge, right-click quick actions, and adaptive top/bottom popover tails (compatible with auto-hidden Dock).
  - 3 core menu bar styles (**Classic Compact**, **Modern Capsule**, **Dual Ring**); custom strips stay off by default to keep the menu bar clean, and can be built anytime in the interactive editor with preset templates and 30+ system & AI tokens (drag reordering + JSON import/export).

- **4 Official macOS WidgetKit Desktop Widgets**
  - Includes **Device Battery Rings (2×2)**, **AI Quota Dashboard (2×2)**, **System Performance Rings (2×2)**, and **All-in-One Dashboard (4×2)**.
  - Built as a native `WidgetKit` extension (`NotchHubWidgets.appex`) supporting native macOS selection outlines, grid alignment, repulsion with Calendar/Batteries widgets, an interactive 3-step setup guide, and one-click widget registration refresh.

- **10 AI Coding Agent Quotas & Token Analytics**
  - Enables **Antigravity**, **Codex CLI**, and **Claude Code** by default, plus optional monitoring (off by default) for **OpenClaw / Zhipu**, **Qwen Code**, **Kimi Code**, **Trae / MarsCode**, **CodeBuddy**, **Qoder**, and **OpenCode** with built-in model cost tables (including DeepSeek, Qwen, Kimi, GLM, Doubao, MiniMax).
  - Displays pill-style **5-hour window**, **weekly quota**, reset countdowns, 30-minute burn rate, estimated exhaustion, 24h hourly charts, and horizontal mouse-wheel / drag scrolling across the agent switcher bar.

- **240° Open-Arc Performance Workbench & Hardware Telemetry**
  - **Performance**: 240° open-arc gauges and per-core P/E activity bars for CPU and GPU Renderer/Tiler/Shared Memory, 3-segment RAM breakdown bar, and 60s sliding-window top energy consumers.
  - **Devices**: Multi-source IOKit (`Accessory Source`) + HID + Bluetooth report battery readings (matching macOS native Batteries widget and AirPods L/R/Case split rings), Wi‑Fi/VPN detection, dual-channel CoreAudio, and Keep-Awake timers (`30m` / `1h` / `2h` / `Always`) & Clamshell No-Sleep.

- **Foolproof Energy-Aware Sampling, In-App Updates & Opt-In Telemetry**
  - **Foolproof Sampling Profiles**: **Accurate**, **Balanced (Recommended)**, **Performance**, **Power Saver**, and constrained **Custom** mode (`idle >= active` enforced), plus automatic battery/Low Power Mode step-down and idle process-scan skipping.
  - **Built-In Update Checker & Installer**: Checks for updates automatically or manually, shows a top banner in the workbench, streams downloads with live progress, verifies `SHA256`, and atomically replaces `/Applications/NotchHub.app` while preserving `config.json`.
  - **Privacy-First Telemetry**: Telemetry is **off by default** (explicit onboarding choice, stays off on upgrades, disabled on Debug builds), pseudonymous via server-side `HMAC-SHA256`, and never stores raw IPs. See [docs/privacy-telemetry.md](docs/privacy-telemetry.md).

### AI Data Sources & Privacy

> **Local-first by design**: NotchHub parses only metadata (`model`, `timestamp`, `usage`, `rate_limits`) locally. It **never** reads or stores conversation text or source code.

| Provider | Local Source | Quota Method | Notes |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5h session blocks + rolling 7d (Free / Pro / Ultra) | Enabled by default; skips `transcript_full.jsonl` and `scratch/` |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **Official** (`rate_limits.primary/secondary`) | Enabled by default; splits `cached_input_tokens` |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | 5h block estimation (Pro / Max 5x / Max 20x) | Enabled by default; deduplicates `message.id` (OAuth off by default) |
| **OpenClaw / Qwen / Kimi / Trae / CodeBuddy / Qoder / OpenCode** | `~/.openclaw`, `~/.qwen`, `~/.kimi*`, `~/.trae`, `~/.codebuddy`, `~/.qoder`, `~/.local/share/opencode` | 5h blocks + rolling 7d (Standard / Pro / Max) | Off by default in Settings → AI Quota; includes DeepSeek/Qwen/Kimi/GLM cost rates |

---

<a id="installation"></a>
## Installation & Updates

### Option 1: Download Latest Release (`v1.1.0`, Recommended)

1. Download **`NotchHub-1.1.0-arm64.dmg`** (or `.zip`) from [**GitHub Releases**](https://github.com/jingchao920315/NotchHub/releases/latest).
2. Open the DMG and drag `NotchHub.app` into `Applications`.
3. **First-launch Gatekeeper clearance (unnotarized open-source build)**:
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   Or click **Open Anyway** in **System Settings → Privacy & Security**.
4. **Future updates**: Click **Check for Updates…** in the menu bar / Dock context menu, workbench banner, or **Settings → Monitoring, Alerts & General → Software Update** for SHA256-verified in-app upgrading.

### Option 2: Build from Source

Requirements: macOS 14.0+ (`Apple Silicon arm64`), Xcode 16+ / Swift 6+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

# Run unit tests
cd Packages/NotchKit && swift test && cd ../..

# Build Release .app, .dmg, and .zip into dist/
./scripts/build-release.sh 1.1.0
```

---

## Shortcuts & Permissions

| Shortcut | Scope | Action |
| :--- | :--- | :--- |
| `⌥⌘S` | Global (configurable) | Toggle NotchHub workbench |
| `⌘1` – `⌘4` | Workbench open | Switch between Overview / Performance / AI Quota / Devices |
| `⌘R` | Workbench open | Refresh all metrics now |
| `⌘,` | Workbench open | Open Settings |
| `Esc` | Workbench open | Dismiss workbench |

NotchHub requests minimal permissions only when you use the corresponding feature (all optional):
- **Location**: Only for reading the current Wi‑Fi SSID (macOS 14+ requirement).
- **Bluetooth**: Reading paired Bluetooth accessories & AirPods battery levels.
- **Automation (`System Events`)**: Only when toggling Dark Mode.
- **Administrator prompt**: Only when triggering Clamshell No-Sleep or Power Mode changes via `pmset`.

---

## Architecture

```mermaid
flowchart LR
    subgraph App["NotchHub.app (SwiftUI + AppKit)"]
        Bar["StatusItem & Dock<br/>Menu Bar + Live Dock Icon"]
        Panel["PanelController<br/>Adaptive Bubble + Update Banner"]
        Settings["SettingsView<br/>Titleless Bar + Sampling Guardrails"]
        Ext["NotchHubWidgets.appex<br/>4 Official WidgetKit Widgets"]
    end
    subgraph Kit["NotchKit (Zero-Dependency SPM)"]
        Sys["SystemKit<br/>IOKit / CoreWLAN / CoreAudio"]
        AI["AIUsageKit<br/>Antigravity / Codex / Claude Parsers"]
        Core["CoreModel<br/>MetricsStore / Telemetry / Updater"]
        WShared["WidgetShared<br/>Cross-Process Snapshot & Views"]
    end
    Sys & AI --> Core --> Bar & Panel & Settings
    Core --> WShared --> Ext
```

---

<a id="privacy"></a>
## Privacy

NotchHub reads system telemetry and AI usage logs **locally on your Mac** and never reads or uploads conversation bodies, source code, accounts, or Wi‑Fi passwords. Anonymous usage statistics are **opt-in and off by default**: new installs choose in the onboarding guide (closing the guide leaves the choice undecided for the next launch), upgrades from earlier versions stay off, and reopening the onboarding guide from **Settings** never turns telemetry on. Sent pings include only a random install ID, app/macOS versions, languages, and icon location (server-side `HMAC-SHA256` pseudonymized, no IPs persisted). Full contract: [**Telemetry and Privacy**](docs/privacy-telemetry.md).

---

<a id="faq"></a>
## FAQ

<details>
<summary><b>macOS says "NotchHub is damaged" or "developer cannot be verified" on first launch</b></summary>
<br/>
Release builds are self-signed without paid Apple notarization. After moving `NotchHub.app` to `/Applications`, clear the quarantine attribute once:

```bash
xattr -cr /Applications/NotchHub.app
```

Or approve it under **System Settings → Privacy & Security → Open Anyway**.
</details>

<details>
<summary><b>How do I add the native macOS desktop widgets?</b></summary>
<br/>
Right-click anywhere on your macOS Desktop → **Edit Widgets…** → search `NotchHub`, and drag any of the 4 widgets onto your desktop. They align and repel naturally alongside Apple's Calendar and Batteries widgets.
</details>

<details>
<summary><b>Is anonymous telemetry enabled by default?</b></summary>
<br/>
**No.** Anonymous telemetry is opt-in and off by default on fresh installs, remains off when upgrading from earlier builds, and is disabled in Debug builds. Details are documented in [docs/privacy-telemetry.md](docs/privacy-telemetry.md).
</details>

<details>
<summary><b>Does AI quota tracking read or upload my prompts or source code?</b></summary>
<br/>
No. Parsing happens 100% locally and extracts only metadata fields (`model`, `timestamp`, `usage`, `rate_limits`). Conversation bodies and source code are never read or persisted.
</details>

<details>
<summary><b>Are Intel Macs or older macOS versions supported?</b></summary>
<br/>
Prebuilt Releases target **Apple Silicon (`arm64`)** and **macOS 14.0+** only. Intel users can adjust `project.yml` locally if they wish to experiment with a custom build.
</details>

---

## Contributing

Issues and Pull Requests are welcome!
- Contributing Guide: [CONTRIBUTING.md](CONTRIBUTING.md)
- Release History: [CHANGELOG.md](CHANGELOG.md)
- Privacy & Telemetry Contract: [docs/privacy-telemetry.md](docs/privacy-telemetry.md)

---

<a id="star-history"></a>
## Star History

<a href="https://www.star-history.com/#jingchao920315/NotchHub&type=date&legend=top-left">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=jingchao920315/NotchHub&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=jingchao920315/NotchHub&type=Date" />
    <img alt="Star History Chart" src="https://api.star-history.com/svg?repos=jingchao920315/NotchHub&type=Date" />
  </picture>
</a>

---

## License

- Licensed under the [**Apache License 2.0**](LICENSE). See [NOTICE](NOTICE) for attribution details.
