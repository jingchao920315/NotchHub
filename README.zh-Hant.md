<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**專為瀏海螢幕 MacBook 打造的原生選單列 / 程式塢狀態聚合、桌面小工具與 AI 程式設計額度工作台**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)
[![Website](https://img.shields.io/badge/Website-notchhub.jclab.asia-6366F1?style=flat-square)](https://notchhub.jclab.asia/)

[简体中文](README.md) · **繁體中文** · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

[官方網站](https://notchhub.jclab.asia/) · [介面預覽](#screenshots) · [核心特色](#features) · [安裝與升級](#installation) · [隱私與遙測](#privacy) · [常見問題](#faq) · [Star History](#star-history)

</div>

---

## 為什麼需要 NotchHub？

具備瀏海的 MacBook 選單列空間極為有限，多安裝幾個常用工具圖示便容易被瀏海遮蔽。**NotchHub** 採用原生 **Swift 6 + SwiftUI + AppKit + WidgetKit** 開發，無任何外部第三方套件依賴，平時駐留僅約 **0.2% CPU**，將高頻系統狀態、硬體遙測、原生桌面小工具、快捷控制以及 **AI 程式設計工具 5 小時 / 週額度** 整合進可自由安放於 **選單列或程式塢** 的即時圖示與 `424×620` 工作台，並支援線上檢查更新與隱私優先的匿名活躍統計。

---

<a id="screenshots"></a>
## 介面預覽

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="概覽工作台" /><br/>
      <sub><b>概覽</b>：算力即時折線 · AI 額度膠囊進度條 · 快捷控制與螢幕恆亮定時</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="效能 240° 弧形儀表板" /><br/>
      <sub><b>效能</b>：CPU P/E 核心與 GPU 240° 弧形儀表板 · 逐核長條圖 · 行程排行</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="AI 額度詳情" /><br/>
      <sub><b>AI 額度</b>：5h / 週額度膠囊 · 耗盡預測 · 24 小時消耗長條圖</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="裝置與電源" /><br/>
      <sub><b>裝置</b>：電池功耗與健康度 · Wi‑Fi / VPN · 多源藍牙/AirPods 電量與音訊</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/widgets-dock.png" width="780" alt="程式塢即時圖示與系統桌面小工具" /><br/>
  <sub><b>桌面小工具與程式塢</b>：4 款官方 WidgetKit 桌面小工具（支援原生長按/避讓）+ 程式塢即時動態圖示</sub>
</p>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="原生 macOS 設定中心" /><br/>
  <sub><b>設定中心</b>：固定無遮蔽頂欄 · 淺/深色選單列即時預覽 · 顯示位置與取樣防護</sub>
</p>

---

<a id="features"></a>
## 核心特色

- **選單列 & 程式塢雙棲顯示 + 自訂擴充條**
  - 支援 **僅選單列 / 僅程式塢 / 兩處同時**，選擇「僅程式塢」可徹底釋放瀏海兩側空間。
  - 原生程式塢 Squircle 即時圖示（跟隨系統 / 深色 / 淺色與告警角標），面板支援頂部與底部（含自動隱藏程式塢）氣泡箭頭。
  - 選單列主圖示提供 **經典緊湊三合一**、**現代膠囊** 與 **電量 + AI 雙環**；自訂擴充條預設精簡不佔空間，可在全新互動式編輯器中一鍵套用範本或自由編排 30+ 系統與 AI Token（支援拖曳排序與 JSON 匯入匯出）。

- **4 款 macOS 官方桌面小工具（WidgetKit Extension）**
  - 提供 **裝置電量圓環 (2×2)**、**AI 額度看板 (2×2)**、**系統效能圓環 (2×2)** 與 **全能聚合看板 (4×2)**，與系統原生「行事曆」「電池」小工具完全相容互斥讓位，內建 3 步加入導引與一鍵重新整理列表排障。

- **10 款 AI 程式設計工具 5h / 週額度與 Token 統計**
  - 預設開啟 **Antigravity**、**Codex CLI** 與 **Claude Code**，並支援依需求開啟 **OpenClaw / 智譜**、**Qwen Code**、**Kimi Code**、**Trae / MarsCode**、**CodeBuddy**、**Qoder** 與 **OpenCode**（含 DeepSeek、Qwen、Kimi、GLM、豆包、MiniMax 等模型費用估算），切換列支援滑鼠滾輪與拖曳橫向滑動。

- **240° 弧形硬體儀表板 & 快捷系統控制**
  - **效能**：CPU `P核/E核`（含逐核即時柱圖）與 GPU 240° 開放弧形儀表板、三段式記憶體結構條、60 秒高耗電行程排行。
  - **裝置**：融合 IOKit 附件電源 + HID + 系統藍牙電量（與系統小工具及 AirPods 左/右耳/充電盒電量一致）、Wi‑Fi/VPN、雙通道 CoreAudio 及螢幕恆亮（`30m`/`1h`/`2h`/`永久`）、闔蓋不休眠開關。

- **取樣防呆節能保護、線上更新與隱私匿名統計**
  - **取樣防呆**：內建 **準確優先 / 均衡模式（推薦）/ 效能優先 / 省電優先** 四檔預設與防呆自訂，拔除電源或低電量模式自動降頻並跳過背景行程掃描。
  - **版本檢查與一鍵升級**：支援自動與手動檢查更新，提供下載進度、強制 `SHA256` 校驗與原地替換升級（完整保留 `config.json`）。
  - **隱私優先匿名統計**：**預設關閉**（首次引導明確可選、舊版升級自動關閉、Debug 建置屏蔽），服務端以 `HMAC-SHA256` 假名化且不儲存 IP，詳見 [docs/privacy-telemetry.md](docs/privacy-telemetry.md)。

### AI 資料來源與隱私說明

> **本機優先原則**：所有解析均在 **本機離線執行**，僅讀取 `model`、`timestamp`、`usage`、`rate_limits` 等統計中繼資料，**絕不讀取或儲存任何對話內容與程式碼**。

| 工具 | 本機資料路徑 | 額度計算方式 | 說明 |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5h 工作階段區塊 + 滾動 7 天（Free / Pro / Ultra 估算） | 預設開啟；略過 `transcript_full.jsonl` 與 `scratch/` |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **官方原值**（讀取 `rate_limits.primary/secondary`） | 預設開啟；自動拆分 `cached_input_tokens` |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | 5h 區塊本機估算（Pro / Max 5x / Max 20x） | 預設開啟；同 `message.id` 去重（OAuth 預設關閉） |
| **OpenClaw / Qwen / Kimi / Trae / CodeBuddy / Qoder / OpenCode** | `~/.openclaw`、`~/.qwen`、`~/.kimi*`、`~/.trae`、`~/.codebuddy`、`~/.qoder`、`~/.local/share/opencode` | 5h 區塊 + 滾動 7 天（標準 / 專業 / 旗艦估算） | 預設關閉，可於設定「AI 額度」依需求開啟；內含 DeepSeek/Qwen/Kimi/GLM 費率 |

---

<a id="installation"></a>
## 安裝與升級指南

### 方式一：下載最新正式版（`v1.1.0`，推薦）

1. 前往 [**GitHub Releases 頁面**](https://github.com/jingchao920315/NotchHub/releases/latest) 下載最新的 `NotchHub-1.1.0-arm64.dmg`（或 `.zip`）。
2. 將 `NotchHub.app` 拖入 `Applications`（應用程式）資料夾。
3. **首次啟動放行（未公證開源軟體說明）**：
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   或前往 **系統設定 → 隱私權與安全性** 點擊 **「強制打開」**。
4. **後續升級**：透過面板頂部通知條、右鍵選單「檢查更新…」或 **設定 → 監控、告警與通用 → 軟體更新** 即可一鍵校驗升級。

### 方式二：從原始碼編譯

前置需求：macOS 14.0+ (`Apple Silicon arm64`)、Xcode 16+ / Swift 6+、[XcodeGen](https://github.com/yonaskolb/XcodeGen)。

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

cd Packages/NotchKit && swift test && cd ../..
./scripts/build-release.sh 1.1.0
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

<a id="privacy"></a>
## 隱私與匿名統計

NotchHub 在本機離線讀取系統與 AI 用量資訊，**絕不讀取或上傳任何對話內容、原始碼、帳號或 Wi‑Fi 密碼**；所有權限皆為可選。匿名使用統計**預設關閉**：全新安裝會於新手引導中由你明確選擇（直接關閉視窗將維持未決定並於下次再詢問），舊版升級預設關閉；可隨時在 **設定** 中調整或重新檢視新手引導（不會自動開啟統計）。完整欄位與假名化處理原則請見 [**遙測與隱私說明**](docs/privacy-telemetry.md)。

---

<a id="faq"></a>
## 常見問題（FAQ）

<details>
<summary><b>首次開啟提示「已損毀」或「無法驗證開發者」怎麼辦？</b></summary>
<br/>
NotchHub 為開源專案，尚未加入付費 Apple 公證流程。拖入 `/Applications` 後於終端機執行 `xattr -cr /Applications/NotchHub.app` 即可正常開啟。
</details>

<details>
<summary><b>如何在桌面加入 NotchHub 的官方桌面小工具？</b></summary>
<br/>
在 macOS 桌面空白處點擊右鍵 → **「編輯小工具…」** → 搜尋 `NotchHub`，即可把 4 款官方小工具拖放至桌面並與原生小工具自動對齊讓位。
</details>

<details>
<summary><b>匿名活躍統計會預設開啟或收集隱私嗎？</b></summary>
<br/>
**不會。** 預設為關閉且從舊版升級亦保持關閉；詳細欄位與 `HMAC-SHA256` 假名化說明請參閱 [docs/privacy-telemetry.md](docs/privacy-telemetry.md)。
</details>

<details>
<summary><b>AI 額度統計會上傳對話內容或程式碼嗎？</b></summary>
<br/>
不會。所有記錄解析皆於本機離線進行，僅萃取時間戳、模型名稱、Token 用量與 `rate_limits` 欄位，不會讀取或傳送任何對話正文。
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
- 隱私與遙測說明：[docs/privacy-telemetry.md](docs/privacy-telemetry.md)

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

## 開源授權

- 本專案採用 [**Apache License 2.0**](LICENSE) 授權，附加聲明請見 [NOTICE](NOTICE)。
