<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**ノッチ付き MacBook 向けのネイティブ macOS メニューバー / Dock・ウィジェット＆AI クォータワークベンチ**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)
[![Website](https://img.shields.io/badge/Website-notchhub.jclab.asia-6366F1?style=flat-square)](https://notchhub.jclab.asia/en/)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · **日本語** · [한국어](README.ko.md) · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

[公式サイト](https://notchhub.jclab.asia/en/) · [スクリーンショット](#screenshots) · [主な機能](#features) · [インストール](#installation) · [プライバシー](#privacy) · [FAQ](#faq) · [Star History](#star-history)

</div>

---

## NotchHub について

ノッチ付き MacBook ではメニューバーの空きスペースが限られています。**NotchHub** は **Swift 6 + SwiftUI + AppKit + WidgetKit** で開発された外部依存なしのネイティブアプリ（待機時 CPU 約 **0.2%**）で、ハードウェアテレメトリ、システム標準デスクトップウィジェット、クイック操作、**AI コーディングツール（5時間 / 週間クォータ）** を **メニューバーまたは Dock** に自由に配置できるアイコンと `424×620` ワークベンチに統合し、アプリ内アップデートとオプトイン型匿名統計も備えています。

---

<a id="screenshots"></a>
## スクリーンショット

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="概要ワークベンチ" /><br/>
      <sub><b>概要</b>：CPU/GPU スパークライン · AI 枠ピル · クイック操作とスリープ防止タイマー</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="240° アークゲージ" /><br/>
      <sub><b>パフォーマンス</b>：CPU P/E＆GPU 240° アークゲージ · コア別バー · プロセス管理</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="AI クォータ分析" /><br/>
      <sub><b>AI 枠</b>：5時間/週間ピル · 消費予測 · 24時間バーチャート</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="デバイスと電源" /><br/>
      <sub><b>デバイス</b>：バッテリー統計 · Wi‑Fi / VPN · IOKit Bluetooth/AirPods 残量</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/widgets-dock.png" width="780" alt="Dock ライブアイコン＆macOS デスクトップウィジェット" /><br/>
  <sub><b>デスクトップウィジェット＆Dock</b>：4種類の WidgetKit ウィジェット（システム標準の整列・回避に対応）+ ライブ Dock アイコン</sub>
</p>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="ネイティブ macOS 設定" /><br/>
  <sub><b>設定</b>：タイトルなし固定ツールバー · ライブプレビュー · 表示位置・省電力サンプリング・更新センター</sub>
</p>

---

<a id="features"></a>
## 主な機能

- **メニューバー & Dock の両対応 + カスタムトークンバー**
  - **メニューバーのみ / Dock のみ / 両方表示** をワンクリックで切り替え可能。
  - システム/ダーク/ライト外観、警告バッジ、右クリックメニュー、自動非表示 Dock 対応のアダプティブ吹出し矢印を備えたネイティブ Squircle Dock アイコン。
  - **クラシック 3-in-1** / **モダンカプセル** / **デュアルリング** の3種類に加え、カスタムバーは初期状態でオフのためメニューバーを圧迫せず、インタラクティブエディタでプリセットや 30+ 種類のトークンを自由に配置できます（JSON インポート/エクスポート対応）。

- **4種類の公式 macOS WidgetKit デスクトップウィジェット**
  - **デバイスバッテリー (2×2)**、**AI クォータ (2×2)**、**システムパフォーマンス (2×2)**、**オールインワンダッシュボード (4×2)**。カレンダーやバッテリー等の標準ウィジェットと自然に整列・回避し、3ステップ追加ガイドとワンクリック登録リフレッシュを備えています。

- **10種類の AI コーディングツール 5時間 / 週間クォータ＆240° ハードウェア監視**
  - **Antigravity**、**Codex CLI**、**Claude Code**（標準オン）に加え、**OpenClaw / Zhipu**、**Qwen Code**、**Kimi Code**、**Trae / MarsCode**、**CodeBuddy**、**Qoder**、**OpenCode**（標準オフ・任意で有効化）に対応。タブ切替バーはマウスホイールとドラッグで横スクロール可能です。
  - 240° オープンアークゲージ + コア別バー、IOKit + HID 統合 Bluetooth/AirPods 個別残量、画面常時オンタイマー（`30m` / `1h` / `2h` / `無期限`）。

- **フールプルーフ省電力サンプリング · アプリ内更新 · プライバシー優先統計**
  - **サンプリング保護**：精度優先 / バランス（推奨）/ パフォーマンス優先 / 省電力優先 + 誤設定防止カスタムモード。バッテリー駆動・低電力モード時の自動スロットリングとバックグラウンドプロセススキャン回避を搭載。
  - **自動/手動アップデート**：最新リリースをチェックし、プログレス表示付きダウンロード、`SHA256` 検証、`config.json` 保持のままアプリ内自動置換・再起動を実行。
  - **オプトイン匿名テレメトリ**：**デフォルト無効**設計（初回ガイドで選択可、アップグレード時は無効維持、Debug ビルド除外）。詳細は [docs/privacy-telemetry.md](docs/privacy-telemetry.md) をご覧ください。

### AI データソースとプライバシー

> **完全ローカル処理**：解析はすべて **ローカル環境で完結** し、`model`、`timestamp`、`usage`、`rate_limits` などのメタデータのみを参照します。**会話本文やソースコードを読み取ることは一切ありません。**

| ツール | ローカルデータパス | クォータ算出方法 | 備考 |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5時間ブロック + ローリング 7日間（Free / Pro / Ultra 推定） | `transcript_full.jsonl` と `scratch/` は除外 |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **公式値**（`rate_limits.primary/secondary`） | `cached_input_tokens` の重複計上を自動分離 |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | 5時間ブロック推定（Pro / Max 5x / Max 20x） | `message.id` で重複排除（OAuth 連携はデフォルト無効） |

---

<a id="installation"></a>
## インストール（`v1.1.0`）

### 方法 1：最新リリースをダウンロード（推奨）

1. **`NotchHub-1.1.0-arm64.dmg`**（または `.zip`）を [**GitHub Releases**](https://github.com/jingchao920315/NotchHub/releases/latest) からダウンロードします。
2. `NotchHub.app` を `Applications` フォルダへドラッグします。
3. **初回起動時の Gatekeeper 解除（未公証オープンソースビルド）**：
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   または **システム設定 → プライバシーとセキュリティ** から **「このまま開く」** をクリックしてください。

### 方法 2：ソースからビルド

要件：macOS 14.0+ (`Apple Silicon arm64`)、Xcode 16+ / Swift 6+、[XcodeGen](https://github.com/yonaskolb/XcodeGen)。

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

cd Packages/NotchKit && swift test && cd ../..
./scripts/build-release.sh 1.1.0
```

---

## ショートカット＆アクセス権限

| ショートカット | 範囲 | 機能 |
| :--- | :--- | :--- |
| `⌥⌘S` | グローバル（設定で切替可） | ワークベンチの表示 / 非表示 |
| `⌘1` ～ `⌘4` | パネル表示中 | タブ切替（概要 / パフォーマンス / AI 枠 / デバイス） |
| `⌘R` | パネル表示中 | すべての指標を今すぐ更新 |
| `⌘,` | パネル表示中 | 設定を開く |
| `Esc` | パネル表示中 | ワークベンチを閉じる |

位置情報（Wi‑Fi SSID のみ）、Bluetooth、Automation（ダークモード切替）、管理者権限（`pmset` 操作時のみ）はすべて任意です。

---

<a id="privacy"></a>
## プライバシー

NotchHub はシステムテレメトリおよび AI ログを **ローカルのみで解析** し、会話本文やソースコード、アカウント情報、Wi‑Fi パスワードを読み取ることは一切ありません。匿名利用統計は **オプトイン方式（デフォルト無効）** です。新規インストール時は初回ガイドで選択でき（ウィンドウを直接閉じた場合は未決定のまま次回再表示）、旧版からのアップデートでは無効のまま維持され、設定からガイドを再表示しても自動的に有効になることはありません。詳細は [**テレメトリとプライバシー説明**](docs/privacy-telemetry.md) をご覧ください。

---

<a id="faq"></a>
## FAQ

<details>
<summary><b>初回起動時に「壊れているため開けません」「開発元を検証できません」と表示されます</b></summary>
<br/>
有料の Apple 公証がない自己署名ビルドのためです。`/Applications` へコピー後、`xattr -cr /Applications/NotchHub.app` を実行してください。
</details>

<details>
<summary><b>デスクトップウィジェットの追加方法は？</b></summary>
<br/>
デスクトップの空白部分を右クリック → **「ウィジェットを編集…」** → `NotchHub` を検索してドラッグするだけで追加できます。
</details>

<details>
<summary><b>匿名統計はデフォルトでオフですか？</b></summary>
<br/>
はい、初回・アップグレード後ともに**デフォルトで無効**です。詳細は [docs/privacy-telemetry.md](docs/privacy-telemetry.md) をご参照ください。
</details>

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

## ライセンス

- [**Apache License 2.0**](LICENSE)（追加表記：[NOTICE](NOTICE)）
