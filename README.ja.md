<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**ノッチ付き MacBook 向けのネイティブ macOS メニューバー統合＆AI コーディング枠ワークベンチ**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · **日本語** · [한국어](README.ko.md) · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

[スクリーンショット](#screenshots) · [主な機能](#features) · [インストール](#installation) · [FAQ](#faq) · [Star History](#star-history)

</div>

---

## NotchHub について

ノッチ付き MacBook ではメニューバーの空きスペースが限られており、ユーティリティを少し並べるだけですぐにノッチに隠れてしまいます。**NotchHub** は **Swift 6 + SwiftUI + AppKit** でゼロから開発された外部依存なしのネイティブアプリ（待機時 CPU 約 **0.2%**）で、システムテレメトリ、クイック操作、そして **AI コーディングツールの 5時間 / 週間クォータ** を 1 つのメニューバーアイコンと `424×620` のワークベンチに集約します。

---

<a id="screenshots"></a>
## スクリーンショット

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="概要ワークベンチ" /><br/>
      <sub><b>概要</b>：CPU/GPU スパークライン · AI 枠バー · クイック操作とスリープ防止タイマー</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="パフォーマンス円グラフ" /><br/>
      <sub><b>パフォーマンス</b>：CPU P/E コア＆GPU 円グラフ · 3分割メモリバー · プロセス管理</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="AI クォータ分析" /><br/>
      <sub><b>AI 枠</b>：5時間/週間ウィンドウ · 消費予測 · 24時間バーチャート</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="デバイスと電源" /><br/>
      <sub><b>デバイス</b>：バッテリー統計 · Wi‑Fi / VPN · AirPods 個別残量とオーディオ</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="ネイティブ macOS 設定" /><br/>
  <sub><b>設定</b>：ライト/ダーク メニューバー ライブプレビュー · 3種類のアイコン · 5種類のテーマ</sub>
</p>

---

<a id="features"></a>
## 主な機能

- **3種類のメニューバーアイコン＋カスタムトークンバー**
  - **クラシック 3-in-1**（標準）：上部バッテリーアーク + 中央 Wi‑Fi/イヤホンアイコン（ダークモード高視認性対応）+ 下部音量バー。
  - **モダンカプセル**：バッテリーバー、残量%、ステータスシンボル、AI 枠ドットを 1 つのカプセルに集約。
  - **デュアルリング**：外周で Mac バッテリー、内周で最も消費率の高い AI 5時間枠を表示。
  - 23 種類のトークンと 4 種類のレイアウト（1行 / 2行 / 上大下小 / 上小下大）で複数インスタンスを自由構成（JSON インポート/エクスポート対応）。

- **AI コーディングツール 5時間 / 週間クォータ＆トークン分析**
  - **Antigravity**、**Codex CLI**、**Claude Code** にローカル対応。
  - **5時間枠**、**週間枠**、リセットカウントダウン、直近 30 分間の消費ペースと枯渇予測、24時間チャート、モデル/プロジェクト別換算コストを表示。

- **macOS HIG 準拠の 4 タブ Bento ワークベンチ**
  - **概要 / パフォーマンス / AI 枠 / デバイス** の 4 タブ構成。CPU P/E コア・GPU 円グラフ、60 秒間の高負荷プロセス一覧（終了 / 強制終了）、画面常時オンタイマー（`30m` / `1h` / `2h` / `無期限`）、最前面ピン留めに対応。

- **5種類の落ち着いたカラーテーマ & ノッチ監視**
  - **Linear Indigo**（標準）、**Champagne Gold**、**Sage Emerald**、**Nord Frost**、**Minimal Slate** を収録。`NSScreen.auxiliaryTopRightArea` を監視してメニューバーの混雑を通知します。

### AI データソースとプライバシー

> **完全ローカル処理**：解析はすべて **ローカル環境で完結** し、`model`、`timestamp`、`usage`、`rate_limits` などのメタデータのみを参照します。**会話本文やソースコードを読み取ることは一切ありません。**

| ツール | ローカルデータパス | クォータ算出方法 | 備考 |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5時間ブロック + ローリング 7日間（Free / Pro / Ultra 推定） | `transcript_full.jsonl` と `scratch/` は除外 |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **公式値**（`rate_limits.primary/secondary`） | `cached_input_tokens` の重複計上を自動分離 |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | 5時間ブロック推定（Pro / Max 5x / Max 20x） | ストリーミングの同一 `message.id` を最大値で重複排除（OAuth 連携はデフォルト無効） |

---

<a id="installation"></a>
## インストール

### 方法 1：DMG をダウンロード（推奨）

1. [**Releases ページ**](https://github.com/jingchao920315/NotchHub/releases) から最新の `NotchHub-<version>-arm64.dmg`（または `.zip`）をダウンロードします。
2. DMG を開き、`NotchHub.app` を `Applications` フォルダへドラッグします。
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
./scripts/build-release.sh
```

---

## ショートカット & 権限

| ショートカット | 対象 | 機能 |
| :--- | :--- | :--- |
| `⌥⌘S` | グローバル（設定で変更可） | ワークベンチの表示 / 非表示 |
| `⌘1` ~ `⌘4` | ワークベンチ表示中 | 概要 / パフォーマンス / AI 枠 / デバイスの切り替え |
| `⌘R` | ワークベンチ表示中 | 全データを即時更新 |
| `⌘,` | ワークベンチ表示中 | 設定ウィンドウを開く |
| `Esc` | ワークベンチ表示中 | ワークベンチを閉じる |

位置情報（Wi‑Fi SSID 取得用・macOS 14+）、Bluetooth、System Events（ダークモード切替）、管理者権限（`pmset` 操作時のみ）の最小限の権限のみを該当操作時にリクエストします。

---

<a id="faq"></a>
## よくある質問（FAQ）

<details>
<summary><b>初回起動時に「壊れているため開けません」「開発元を検証できません」と表示されます</b></summary>
<br/>
本リリースは個人による Ad-hoc 署名ビルドのため Apple 公証を取得していません。`/Applications` へ移動後、ターミナルで `xattr -cr /Applications/NotchHub.app` を実行してください。
</details>

<details>
<summary><b>AI クォータ解析でプロンプトやコードが外部送信されることはありますか？</b></summary>
<br/>
ありません。ローカルログのメタデータのみをオフライン解析します。Claude Code の公式 OAuth 取得もデフォルトで無効です。
</details>

<details>
<summary><b>なぜ Wi‑Fi 名の取得に位置情報権限が必要なのですか？</b></summary>
<br/>
macOS 14 以降の OS 仕様により、`CoreWLAN` の `SSID()` 取得には位置情報権限が必須となっています。拒否した場合でも接続状態と通信速度は表示されます。
</details>

<details>
<summary><b>Intel Mac や macOS 13 以前はサポートされていますか？</b></summary>
<br/>
配布中の公式ビルドは **Apple Silicon (`arm64`)** および **macOS 14.0+** 専用です。
</details>

---

## コントリビュート

Issue や Pull Request を歓迎しています：
- コントリビュートガイド：[CONTRIBUTING.md](CONTRIBUTING.md)
- 更新履歴：[CHANGELOG.md](CHANGELOG.md)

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

## ライセンスと謝辞

- 本プロジェクトは [**Apache License 2.0**](LICENSE) のもとで公開されています（詳細は [NOTICE](NOTICE) を参照）。
- クレジット：[Status Trio](https://github.com/lingyired/status-trio)（Apache-2.0）、[ccusage](https://github.com/ryoppippi/ccusage)、Linear / Raycast / Nord デザインシステム。
