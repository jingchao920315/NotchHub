<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**Barre de menus / Dock macOS, widgets bureau natifs & suivi de quotas IA pour MacBook à encoche**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)
[![Website](https://img.shields.io/badge/Website-notchhub.jclab.asia-6366F1?style=flat-square)](https://notchhub.jclab.asia/en/)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · **Français** · [Español](README.es.md) · [Русский](README.ru.md)

[Site officiel](https://notchhub.jclab.asia/en/) · [Aperçu](#screenshots) · [Fonctionnalités](#features) · [Installation](#installation) · [Confidentialité](#privacy) · [FAQ](#faq) · [Star History](#star-history)

</div>

---

## À propos de NotchHub

Sur les MacBook dotés d'une encoche, l'espace dans la barre de menus est très limité. **NotchHub** est une application native développée en **Swift 6 + SwiftUI + AppKit + WidgetKit** sans aucune dépendance externe (~0,2 % de CPU au repos) qui regroupe la télémétrie matérielle, des widgets bureau officiels, des commandes système rapides et le suivi des **quotas de codage IA (5h / 7j)** dans une icône plaçable en **barre de menus ou dans le Dock**, accompagnée d'un panneau `424×620`, de profils d'économie d'énergie, de mises à jour intégrées et d'une télémétrie anonyme optionnelle.

---

<a id="screenshots"></a>
## Aperçu

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="Vue d'ensemble" /><br/>
      <sub><b>Vue d'ensemble</b> : Courbe CPU/GPU · Quotas IA · Actions rapides & minuteur d'éveil</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="Jauges en arc 240°" /><br/>
      <sub><b>Performance</b> : Jauges 240° CPU P/E & GPU · Barres par cœur · Processus</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="Analyse des quotas IA" /><br/>
      <sub><b>Quotas IA</b> : Fenêtres 5h / 7j · Rythme d'utilisation · Histogramme 24h</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="Appareils et alimentation" /><br/>
      <sub><b>Appareils</b> : Batterie · Wi‑Fi / VPN · AirPods G/D/Boîtier & Audio</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/widgets-dock.png" width="780" alt="Icône Dock en direct et Widgets macOS" /><br/>
  <sub><b>Widgets bureau & Dock</b> : 4 widgets WidgetKit natifs (alignement et répulsion système) + icône Dock temps réel</sub>
</p>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="Réglages macOS" /><br/>
  <sub><b>Réglages</b> : Barre fixe sans titre · Aperçu en direct · Emplacement, échantillonnage & mises à jour</sub>
</p>

---

<a id="features"></a>
## Fonctionnalités principales

- **Barre de menus & Dock + Bandes personnalisées**
  - Affichez l'icône en **Barre de menus uniquement**, **Dock uniquement** ou **Les deux**.
  - Icône Squircle Dock temps réel (clair/sombre/système, badge d'alerte, menu contextuel et flèche adaptative haut/bas compatible avec le masquage automatique du Dock).
  - 3 styles (**Compact classique**, **Capsule moderne**, **Double anneau**) ; les bandes personnalisées sont désactivées par défaut pour préserver l'espace et configurables dans le nouvel éditeur interactif (30+ jetons, modèles et import/export JSON).

- **4 Widgets Bureau Officiels macOS (WidgetKit)**
  - **Batteries des appareils (2×2)**, **Quotas IA (2×2)**, **Performances système (2×2)** et **Tableau complet (4×2)**, avec guide visuel en 3 étapes et rafraîchissement d'enregistrement en un clic.

- **10 Quotas IA (5h / 7j) & Jauges Matérielles 240°**
  - Suivi local pour **Antigravity**, **Codex CLI**, **Claude Code** (activés par défaut) ainsi que **OpenClaw**, **Qwen Code**, **Kimi Code**, **Trae**, **CodeBuddy**, **Qoder** et **OpenCode** (désactivés par défaut, activables à la demande) avec défilement horizontal à la molette ou au glisser. Jauges 240° CPU P/E et GPU, lecture Bluetooth IOKit + HID multi-sources, et maintien en éveil temporisé (`30m` / `1h` / `2h` / `Toujours`).

- **Profils anti-erreur basse consommation · Mises à jour · Télémétrie privée**
  - Préréglages **Précision / Équilibré (recommandé) / Performance / Économie** + mode personnalisé contraint (`idle >= active`), ralentissement automatique sur batterie/Mode économie d'énergie.
  - Vérification et mise à jour intégrée avec barre de progression et contrôle `SHA256`.
  - Télémétrie **désactivée par défaut**, pseudonymisée via `HMAC-SHA256` sans stockage d'IP ([docs/privacy-telemetry.md](docs/privacy-telemetry.md)).

### Sources de données IA & Confidentialité

> **100 % local** : NotchHub analyse uniquement les métadonnées locales (`model`, `timestamp`, `usage`, `rate_limits`). **Aucun texte de conversation ni code source n'est jamais lu ou conservé.**

| Outil | Source locale | Calcul du quota | Notes |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | Blocs 5h + 7j glissants (Free / Pro / Ultra) | Ignore `transcript_full.jsonl` et `scratch/` |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **Officiel** (`rate_limits.primary/secondary`) | Sépare `cached_input_tokens` pour éviter les doublons |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | Estimation par blocs de 5h (Pro / Max 5x / Max 20x) | Déduplique `message.id` ; OAuth désactivé par défaut |

---

<a id="installation"></a>
## Installation (`v1.1.0`)

1. Téléchargez **`NotchHub-1.1.0-arm64.dmg`** (ou `.zip`) depuis [**GitHub Releases**](https://github.com/jingchao920315/NotchHub/releases/latest).
2. Glissez `NotchHub.app` dans `Applications`, puis au premier lancement exécutez `xattr -cr /Applications/NotchHub.app` (ou cliquez sur **Ouvrir quand même** dans Réglages Système).
3. Compilation depuis les sources : `brew install xcodegen`, `cd Packages/NotchKit && swift test`, puis `./scripts/build-release.sh 1.1.0`.

---

<a id="privacy"></a>
## Confidentialité

NotchHub lit l'état du système et les journaux IA **localement sur votre Mac**, sans jamais accéder au contenu des conversations, au code source ou aux mots de passe Wi‑Fi. Les statistiques anonymes sont **désactivées par défaut (opt-in)** : les nouvelles installations choisissent dans le guide d'accueil (fermer la fenêtre laisse le choix indécis pour le prochain lancement), les mises à jour restent désactivées et rouvrir le guide depuis les Réglages ne l'active jamais automatiquement. Voir [**Télémétrie et confidentialité**](docs/privacy-telemetry.md).

---

<a id="faq"></a>
## FAQ

<details>
<summary><b>macOS affiche « endommagé » ou « développeur non vérifié »</b></summary>
<br/>
Build open-source auto-signé : exécutez <code>xattr -cr /Applications/NotchHub.app</code> après l'installation.
</details>

<details>
<summary><b>Comment ajouter les widgets sur le bureau ?</b></summary>
<br/>
Clic droit sur le bureau → <b>Modifier les widgets…</b> → recherchez <code>NotchHub</code>.
</details>

<details>
<summary><b>La télémétrie anonyme est-elle désactivée par défaut ?</b></summary>
<br/>
Oui, strictement désactivée par défaut et après mise à niveau ([docs/privacy-telemetry.md](docs/privacy-telemetry.md)).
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

## Licence

- [**Apache License 2.0**](LICENSE) ([NOTICE](NOTICE))
