<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**Barre de menus native macOS & poste de suivi de quotas IA pour MacBook à encoche**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · **Français** · [Español](README.es.md) · [Русский](README.ru.md)

[Aperçu](#screenshots) · [Fonctionnalités](#features) · [Installation](#installation) · [FAQ](#faq) · [Star History](#star-history)

</div>

---

## À propos de NotchHub

Sur les MacBook dotés d'une encoche, l'espace dans la barre de menus est très limité. **NotchHub** est une application native développée en **Swift 6 + SwiftUI + AppKit** sans aucune dépendance externe (~0,2 % de CPU au repos) qui regroupe la télémétrie matérielle, des commandes système rapides et le suivi des **quotas de codage IA (5 heures / hebdomadaire)** dans une seule icône compacte et un panneau `424×620` conforme aux guidelines macOS.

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
      <img src="docs/assets/performance.png" width="380" alt="Graphiques de performance" /><br/>
      <sub><b>Performance</b> : Camemberts CPU P/E & GPU · Mémoire en 3 segments · Processus</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="Analyse des quotas IA" /><br/>
      <sub><b>Quotas IA</b> : Fenêtres 5h / 7j · Estimation d'épuisement · Histogramme 24h</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="Appareils et alimentation" /><br/>
      <sub><b>Appareils</b> : Batterie · Wi‑Fi / VPN · AirPods G/D/Boîtier & Audio</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="Réglages macOS" /><br/>
  <sub><b>Réglages</b> : Aperçu en direct clair/sombre · 3 styles d'icônes · 5 thèmes sobres</sub>
</p>

---

<a id="features"></a>
## Fonctionnalités principales

- **3 styles d'icônes + bandes personnalisées**
  - **Compact classique** (par défaut) : arc de batterie en haut + icône Wi‑Fi/écouteurs au centre (contraste optimisé en mode sombre) + barre de volume en bas.
  - **Capsule moderne** : pilule arrondie combinant batterie, pourcentage, icône d'état et point de quota IA.
  - **Double anneau** : anneau externe pour la batterie Mac, anneau interne pour le quota IA 5h le plus élevé.
  - 23 jetons de télémétrie et 4 dispositions configurables, avec import/export JSON.

- **Suivi des quotas & jetons de codage IA (5h / 7j)**
  - Prend en charge **Antigravity**, **Codex CLI** et **Claude Code** localement.
  - Suit les fenêtres de **5 heures** et **hebdomadaires**, comptes à rebours de réinitialisation, rythme sur 30 minutes, graphiques sur 24h et coûts estimés.

- **Panneau Bento à 4 onglets & Garde d'encoche**
  - Diagrammes circulaires CPU P/E et GPU, processus énergivores sur 60s (quitter / forcer à quitter), maintien en éveil temporisé (`30m` / `1h` / `2h` / `Toujours`), épinglage au premier plan, 5 palettes inspirées de Linear / Raycast / Nord et détection d'encombrement via `NSScreen.auxiliaryTopRightArea`.

### Sources de données IA & Confidentialité

> **100 % local** : NotchHub analyse uniquement les métadonnées locales (`model`, `timestamp`, `usage`, `rate_limits`). **Aucun texte de conversation ni code source n'est jamais lu ou conservé.**

| Outil | Source locale | Calcul du quota | Notes |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | Blocs 5h + 7j glissants (Free / Pro / Ultra) | Ignore `transcript_full.jsonl` et `scratch/` |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **Officiel** (`rate_limits.primary/secondary`) | Sépare `cached_input_tokens` pour éviter les doublons |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | Estimation par blocs de 5h (Pro / Max 5x / Max 20x) | Déduplique `message.id` par maximum ; OAuth officiel désactivé par défaut |

---

<a id="installation"></a>
## Installation

### Option 1 : Télécharger le DMG (Recommandé)

1. Téléchargez `NotchHub-<version>-arm64.dmg` (ou `.zip`) depuis [**Releases**](https://github.com/jingchao920315/NotchHub/releases).
2. Ouvrez le DMG et glissez `NotchHub.app` dans `Applications`.
3. **Premier lancement (build open-source non notarié par Apple)** :
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   Ou cliquez sur **Ouvrir quand même** dans **Réglages Système → Confidentialité et sécurité**.

### Option 2 : Compiler depuis les sources

Prérequis : macOS 14.0+ (`Apple Silicon arm64`), Xcode 16+ / Swift 6+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

cd Packages/NotchKit && swift test && cd ../..
./scripts/build-release.sh
```

---

## Raccourcis & Autorisations

| Raccourci | Portée | Action |
| :--- | :--- | :--- |
| `⌥⌘S` | Global (configurable) | Afficher / masquer le panneau NotchHub |
| `⌘1` – `⌘4` | Panneau ouvert | Changer d'onglet (Vue d'ensemble / Performance / Quotas IA / Appareils) |
| `⌘R` | Panneau ouvert | Actualiser toutes les données |
| `⌘,` | Panneau ouvert | Ouvrir les réglages |
| `Esc` | Panneau ouvert | Fermer le panneau |

Les autorisations minimales (Localisation pour le SSID Wi‑Fi sous macOS 14+, Bluetooth, Automation pour le mode sombre, invite administrateur pour `pmset`) ne sont demandées qu'au moment de l'utilisation.

---

<a id="faq"></a>
## FAQ

<details>
<summary><b>macOS affiche « est endommagé » ou « développeur non vérifié » au premier lancement</b></summary>
<br/>
Les versions publiées utilisent une signature ad-hoc locale sans notarisation Apple payante. Exécutez `xattr -cr /Applications/NotchHub.app` dans le Terminal après installation dans `/Applications`.
</details>

<details>
<summary><b>Le suivi des quotas IA envoie-t-il mes conversations ou mon code ?</b></summary>
<br/>
Non. Tout est analysé hors ligne en local à partir des seules métadonnées d'usage.
</details>

<details>
<summary><b>Pourquoi afficher le nom du réseau Wi‑Fi demande-t-il la localisation ?</b></summary>
<br/>
Depuis macOS 14, Apple exige l'autorisation de localisation pour lire le `SSID()` via `CoreWLAN`. En cas de refus, le statut et le débit réseau restent affichés.
</details>

<details>
<summary><b>Les Mac Intel ou versions antérieures de macOS sont-ils pris en charge ?</b></summary>
<br/>
Les binaires précompilés ciblent uniquement **Apple Silicon (`arm64`)** sous **macOS 14.0+**.
</details>

---

## Contribuer

Les Issues et Pull Requests sont les bienvenues :
- Guide de contribution : [CONTRIBUTING.md](CONTRIBUTING.md)
- Journal des modifications : [CHANGELOG.md](CHANGELOG.md)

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

## Licence et remerciements

- Distribué sous licence [**Apache License 2.0**](LICENSE). Voir [NOTICE](NOTICE).
- Inspiré par [Status Trio](https://github.com/lingyired/status-trio) (Apache-2.0), [ccusage](https://github.com/ryoppippi/ccusage), et les systèmes visuels Linear / Raycast / Nord.
