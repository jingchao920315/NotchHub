<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**Barra de menús / Dock nativos para macOS, widgets de escritorio y monitor de cuotas IA para MacBook con notch**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)
[![Website](https://img.shields.io/badge/Website-notchhub.jclab.asia-6366F1?style=flat-square)](https://notchhub.jclab.asia/en/)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · **Español** · [Русский](README.ru.md)

[Sitio web](https://notchhub.jclab.asia/en/) · [Capturas](#screenshots) · [Características](#features) · [Instalación](#installation) · [Privacidad](#privacy) · [FAQ](#faq) · [Star History](#star-history)

</div>

---

## Descripción general

En los MacBook con notch, el espacio en la barra de menús es muy limitado. **NotchHub** es una utilidad nativa creada con **Swift 6 + SwiftUI + AppKit + WidgetKit** sin dependencias externas (~0,2 % de CPU en reposo) que reúne telemetría del hardware, widgets oficiales en el escritorio, controles rápidos y seguimiento de **cuotas IA (5h / semanal)** en un icono ubicable en **barra de menús o Dock**, junto con un panel `424×620`, perfiles de ahorro energético, actualizaciones integradas y telemetría opcional.

---

<a id="screenshots"></a>
## Capturas de pantalla

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="Vista general" /><br/>
      <sub><b>Resumen</b>: Gráfico CPU/GPU · Cuotas IA · Controles rápidos y temporizador activo</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="Indicadores en arco 240°" /><br/>
      <sub><b>Rendimiento</b>: Arcos de 240° CPU P/E y GPU · Barras por núcleo · Procesos</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="Análisis de cuotas IA" /><br/>
      <sub><b>Cuotas IA</b>: Ventanas 5h / 7d · Ritmo de consumo · Barras de 24 horas</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="Dispositivos y energía" /><br/>
      <sub><b>Dispositivos</b>: Batería · Wi‑Fi / VPN · AirPods I/D/Estuche y Audio</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/widgets-dock.png" width="780" alt="Icono dinámico en Dock y Widgets de escritorio" /><br/>
  <sub><b>Widgets y Dock</b>: 4 widgets nativos de WidgetKit (alineación automática con macOS) + icono en vivo en el Dock</sub>
</p>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="Ajustes nativos de macOS" /><br/>
  <sub><b>Ajustes</b>: Barra superior fija · Vista previa en vivo · Ubicación, muestreo y actualizaciones</sub>
</p>

---

<a id="features"></a>
## Características principales

- **Ubicación en Barra de menús y/o Dock + Tiras personalizadas**
  - Elige **Solo barra de menús**, **Solo Dock** o **Ambos**, con icono Squircle en vivo en el Dock (tema claro/oscuro/sistema y flecha adaptativa incluso con Dock oculto automáticamente).
  - 3 estilos principales; las tiras personalizadas vienen desactivadas por defecto y se editan en el nuevo editor interactivo con 30+ tokens y plantillas JSON.

- **4 Widgets Oficiales de macOS (WidgetKit)**
  - **Anillos de batería (2×2)**, **Panel de cuotas IA (2×2)**, **Anillos de rendimiento (2×2)** y **Panel completo (4×2)** con guía visual en 3 pasos y recarga en un clic.

- **10 Cuotas IA (5h / 7d) y Telemetría de 240°**
  - Soporte local para **Antigravity**, **Codex CLI**, **Claude Code** (activos por defecto) más **OpenClaw**, **Qwen Code**, **Kimi Code**, **Trae**, **CodeBuddy**, **Qoder** y **OpenCode** (desactivados por defecto, activables bajo demanda) con desplazamiento horizontal mediante rueda del ratón o arrastre.

- **Muestreo inteligente anti-errores · Actualización en un clic · Privacidad**
  - Perfiles **Precisión / Equilibrado (recomendado) / Rendimiento / Ahorro** y ajuste personalizado con restricción (`idle >= active`), reducción automática con batería y verificación `SHA256` en cada actualización.
  - Telemetría anónima **desactivada por defecto** ([docs/privacy-telemetry.md](docs/privacy-telemetry.md)).

### Fuentes de datos IA y Privacidad

> **Local por diseño**: NotchHub solo analiza metadatos locales (`model`, `timestamp`, `usage`, `rate_limits`). **Nunca** lee ni almacena conversaciones ni código fuente.

| Proveedor | Fuente local | Método de cuota | Notas |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | Bloques de 5h + 7d continuos (Free / Pro / Ultra) | Omite `transcript_full.jsonl` y `scratch/` |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **Oficial** (`rate_limits.primary/secondary`) | Separa `cached_input_tokens` |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | Estimación por bloques de 5h (Pro / Max 5x / Max 20x) | Deduplica `message.id` ; OAuth desactivado por defecto |

---

<a id="installation"></a>
## Instalación (`v1.1.0`)

1. Descarga **`NotchHub-1.1.0-arm64.dmg`** (o `.zip`) desde [**GitHub Releases**](https://github.com/jingchao920315/NotchHub/releases/latest).
2. Arrastra `NotchHub.app` a `Applications` y, la primera vez, ejecuta `xattr -cr /Applications/NotchHub.app` (o haz clic en **Abrir de todos modos**).
3. Compilar desde código fuente: `brew install xcodegen`, `cd Packages/NotchKit && swift test`, `./scripts/build-release.sh 1.1.0`.

---

<a id="privacy"></a>
## Privacidad

NotchHub procesa la telemetría del sistema y los registros IA **localmente en tu Mac** y nunca lee ni envía conversaciones, código fuente ni contraseñas Wi‑Fi. Las estadísticas anónimas son **opcionales y están desactivadas por defecto**: las nuevas instalaciones eligen en la guía inicial (si cierras la ventana sin elegir, volverá a mostrarse en el próximo inicio), las actualizaciones se mantienen desactivadas y volver a abrir la guía desde Ajustes nunca las activa automáticamente. Consulta [**Telemetría y privacidad**](docs/privacy-telemetry.md).

---

<a id="faq"></a>
## FAQ

<details>
<summary><b>macOS indica «dañado» o «no se puede verificar el desarrollador»</b></summary>
<br/>
Al ser una compilación open-source sin notarización de pago, ejecuta <code>xattr -cr /Applications/NotchHub.app</code> tras instalar.
</details>

<details>
<summary><b>¿Cómo añado los widgets al escritorio?</b></summary>
<br/>
Haz clic derecho en el escritorio → <b>Editar widgets…</b> → busca <code>NotchHub</code>.
</details>

<details>
<summary><b>¿La telemetría está desactivada por defecto?</b></summary>
<br/>
Sí, siempre desactivada por defecto y tras actualizar desde versiones previas ([docs/privacy-telemetry.md](docs/privacy-telemetry.md)).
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

## Licencia

- [**Apache License 2.0**](LICENSE) ([NOTICE](NOTICE))
