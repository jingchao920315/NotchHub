<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**專為瀏海螢幕 MacBook 打造的原生選單列狀態聚合與 AI 程式設計額度工作台**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)

[简体中文](README.md) · **繁體中文** · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

[介面預覽](#screenshots) · [核心特色](#features) · [安裝指南](#installation) · [常見問題](#faq) · [Star History](#star-history)

</div>

---

## 為什麼需要 NotchHub？

具備瀏海的 MacBook 選單列空間極為有限，多安裝幾個常用工具圖示便容易被瀏海遮蔽。**NotchHub** 採用原生 **Swift 6 + SwiftUI + AppKit** 開發，無任何外部第三方套件依賴，平時駐留僅約 **0.2% CPU**，將高頻系統狀態、硬體遙測、系統快捷控制以及 **AI 程式設計工具 5 小時 / 週額度** 整合進單一緊湊圖示與 `424×620` 工作台。

---

<a id="screenshots"></a>
## 介面預覽

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="概覽工作台" /><br/>
      <sub><b>概覽</b>：算力即時折線 · AI 額度條 · 2 欄快捷控制與螢幕恆亮定時</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="效能圓餅圖" /><br/>
      <sub><b>效能</b>：CPU P/E 核心與 GPU 圓餅圖 · 三段式記憶體結構 · 行程管理</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="AI 額度詳情" /><br/>
      <sub><b>AI 額度</b>：5h / 週額度 · 耗盡預測 · 24 小時消耗長條圖</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="裝置與電源" /><br/>
      <sub><b>裝置</b>：電池功耗與健康度 · Wi‑Fi / VPN · AirPods 三段電量與音訊</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="原生 macOS 設定中心" /><br/>
  <sub><b>設定中心</b>：頂部淺/深色選單列即時預覽 · 3 種主圖示樣式 · 5 套低飽和主題色盤</sub>
</p>

---

<a id="features"></a>
## 核心特色

- **三種選單列主圖示樣式 + 自訂擴充條**
  - **經典緊湊三合一**（預設）：頂部電量圓弧 + 中央 Wi‑Fi/耳機訊號（深色模式高對比配色）+ 底部音量微條。
  - **現代膠囊**：圓角膠囊整合電量豎條、百分比、狀態符號與 AI 額度指示圓點。
  - **電量 + AI 雙環**：外環顯示即時系統電量，內環對應目前最高活躍 AI 工具的 5 小時額度。
  - 支援自由編排多個擴充條（單行 / 雙行 / 上大下小 / 上小下大）及 23 種系統與 AI Token，設定支援 JSON 匯入與匯出。

- **AI 程式設計工具 5h / 週額度與 Token 統計**
  - 原生支援 **Antigravity**、**Codex CLI** 與 **Claude Code**。
  - 即時追蹤 **5 小時額度**、**週額度**、重置倒數、近 30 分鐘消耗速率與預估耗盡時間、24 小時分布與依模型/專案費用估算。
  - 採用零配置逐位元組串流掃描與檔案 `mtime+size` 增量快取，數百份工作階段記錄僅需數秒完成掃描。

- **符合 macOS HIG 的 4 分頁 Bento 工作台**
  - **概覽**：CPU/GPU 即時折線、記憶體與儲存空間進度、AI 額度摘要、2 欄快捷控制膠囊（內建 **螢幕恆亮 30m / 1h / 2h / 永久** 定時條）。
  - **效能**：CPU `P核 / E核` 實心圓餅圖、GPU `算圖器 / 分塊器 / 共享顯存` 實心圓餅圖、三段式記憶體結構條、60 秒高耗電行程排行（懸停可一鍵結束或強制結束）。
  - **AI 額度**：今日/本週總覽、三工具分段看板、24 小時長條圖與模型分布。
  - **裝置**：電池電壓/電流/溫度/循環次數/健康度/系統功耗、Wi‑Fi 與 TUN/VPN 通道狀態、藍牙與 AirPods 三段電量、雙通道音訊控制台。
  - 支援 **釘選置頂（Pin）** 停駐於副螢幕長期監看。

- **5 套 Linear / Raycast / Nord 低飽和主題色盤**
  - 內建 **Linear 暮藍**（預設）、**香檳暖金**、**鼠尾草綠**、**北歐冰藍**、**極簡石墨**，搭配分層深曜石/瓷白毛玻璃表面。

- **瀏海防遮蔽偵測 & 智慧通知**
  - 自動偵測 `NSScreen.auxiliaryTopRightArea` 剩餘空間並在擁擠時提醒；支援 CPU 高溫、嚴重記憶體壓力、低磁碟空間、藍牙低電量及 AI 額度達閾值 / 重置通知。

### AI 資料來源與隱私說明

> **本機優先原則**：所有解析均在 **本機離線執行**，僅讀取 `model`、`timestamp`、`usage`、`rate_limits` 等統計中繼資料，**絕不讀取或儲存任何對話內容與程式碼**。

| 工具 | 本機資料路徑 | 額度計算方式 | 說明 |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5h 工作階段區塊 + 滾動 7 天（Free / Pro / Ultra 估算） | 略過 `transcript_full.jsonl` 與 `scratch/`，含 Gemini / Claude 模型等值費用 |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **官方原值**（讀取 `rate_limits.primary/secondary`） | 自動拆分 `cached_input_tokens` 避免重複計算 |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | 5h 區塊本機估算（Pro / Max 5x / Max 20x） | 對串流同 `message.id` 保留最大 token 值；可於設定選用鑰匙圈 OAuth 官方介面（預設關閉） |

---

<a id="installation"></a>
## 安裝指南

### 方式一：直接下載 DMG 安裝檔（推薦）

1. 前往 [**Releases 頁面**](https://github.com/jingchao920315/NotchHub/releases) 下載最新的 `NotchHub-<version>-arm64.dmg`（或 `.zip`）。
2. 開啟 DMG，將 `NotchHub.app` 拖入 `Applications`（應用程式）資料夾。
3. **首次啟動放行（未公證開源軟體說明）**：
   本專案為開源免費自簽應用，若首次開啟出現「無法驗證開發者」或「已損毀」，請於終端機執行：
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   或前往 **系統設定 → 隱私權與安全性** 點擊 **「強制打開」**。

### 方式二：從原始碼編譯

前置需求：macOS 14.0+ (`Apple Silicon arm64`)、Xcode 16+ / Swift 6+、[XcodeGen](https://github.com/yonaskolb/XcodeGen)。

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

# 執行單元測試
cd Packages/NotchKit && swift test && cd ../..

# 建置 Release 版 .app、.dmg 與 .zip（輸出至 dist/）
./scripts/build-release.sh
```

---

## 快捷鍵與權限說明

| 快捷鍵 | 作用域 | 功能 |
| :--- | :--- | :--- |
| `⌥⌘S` | 全域（可於設定關閉） | 呼出 / 收合 NotchHub 工作台 |
| `⌘1` ~ `⌘4` | 工作台開啟時 | 切換 **概覽 / 效能 / AI 額度 / 裝置** 分頁 |
| `⌘R` | 工作台開啟時 | 立即重新整理全部系統與 AI 用量資料 |
| `⌘,` | 工作台開啟時 | 開啟設定視窗 |
| `Esc` | 工作台開啟時 | 收合工作台（含置頂狀態） |

NotchHub 僅在使用對應功能時請求最小系統權限（皆可略過）：
- **定位權限**：僅用於讀取目前連線的 Wi‑Fi SSID（macOS 14+ 系統限制）。
- **藍牙權限**：用於讀取已配對藍牙周邊與耳機電量。
- **自動化權限（System Events）**：僅於點擊「深色模式」快捷開關時使用。
- **管理員授權**：僅於主動點擊「闔蓋不休眠」「低電量/高電量模式」時透過系統對話框呼叫 `pmset`。

---

<a id="faq"></a>
## 常見問題（FAQ）

<details>
<summary><b>首次開啟提示「已損毀」或「無法驗證開發者」怎麼辦？</b></summary>
<br/>
NotchHub 為開源專案，採用本機 Ad-hoc 簽章打包，尚未進行付費 Apple 公證。拖入 `/Applications` 後於終端機執行 `xattr -cr /Applications/NotchHub.app` 即可正常開啟。
</details>

<details>
<summary><b>AI 額度統計會上傳對話內容或程式碼嗎？</b></summary>
<br/>
不會。所有記錄解析皆於本機離線進行，僅萃取時間戳、模型名稱、Token 用量與 `rate_limits` 欄位，不會讀取或傳送任何對話正文。
</details>

<details>
<summary><b>為何讀取 Wi‑Fi 名稱需要定位權限？</b></summary>
<br/>
自 macOS 14 起，Apple 將 `CoreWLAN` 的 `SSID()` 納入定位權限保護。即使不授權，NotchHub 依然可顯示連線狀態與即時網速，僅隱藏 SSID 名稱。
</details>

<details>
<summary><b>是否支援 Intel Mac 或較舊版 macOS？</b></summary>
<br/>
目前預先編譯的 Release 僅提供 **Apple Silicon (`arm64`)** 與 **macOS 14.0+** 版本。
</details>

---

## 參與貢獻

歡迎提交 Issue 或 Pull Request：
- 貢獻指南：[CONTRIBUTING.md](CONTRIBUTING.md)
- 更新日誌：[CHANGELOG.md](CHANGELOG.md)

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

## 開源授權與致謝

- 本專案採用 [**Apache License 2.0**](LICENSE) 授權，附加聲明請見 [NOTICE](NOTICE)。
- 靈感致謝：[Status Trio](https://github.com/lingyired/status-trio)（Apache-2.0）、[ccusage](https://github.com/ryoppippi/ccusage)，以及 Linear / Raycast / Nord 視覺設計規範。
