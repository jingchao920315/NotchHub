<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**Barra de menús nativa de macOS y panel de cuotas de codificación IA para MacBook con notch**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · **Español** · [Русский](README.ru.md)

[Capturas](#screenshots) · [Características](#features) · [Instalación](#installation) · [FAQ](#faq) · [Star History](#star-history)

</div>

---

## Descripción general

En los MacBook con notch, el espacio en la barra de menús es muy limitado. **NotchHub** es una utilidad nativa creada con **Swift 6 + SwiftUI + AppKit** sin dependencias externas (~0,2 % de CPU en reposo) que reúne telemetría del hardware, controles rápidos del sistema y el seguimiento de **cuotas de asistentes IA (5 horas / semanal)** en un icono compacto y un panel de `424×620` acorde con las guías HIG de macOS.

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
      <img src="docs/assets/performance.png" width="380" alt="Gráficos de rendimiento" /><br/>
      <sub><b>Rendimiento</b>: Gráficos circulares CPU P/E y GPU · Barra RAM · Procesos activos</sub>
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
  <img src="docs/assets/settings.png" width="780" alt="Ajustes nativos de macOS" /><br/>
  <sub><b>Ajustes</b>: Vista previa en vivo claro/oscuro · 3 estilos de icono · 5 temas sobrios</sub>
</p>

---

<a id="features"></a>
## Características principales

- **3 estilos de icono + barras personalizadas**
  - **Compacto clásico** (predeterminado): arco superior de batería + icono central de Wi‑Fi/auriculares (alto contraste en modo oscuro) + barra inferior de volumen.
  - **Cápsula moderna**: cápsula redondeada con batería, porcentaje, símbolo de estado y punto de cuota IA.
  - **Doble anillo**: anillo exterior para batería del Mac y anillo interior para la cuota IA de 5h más activa.
  - 23 tokens de telemetría y 4 diseños configurables con importación/exportación JSON.

- **Cuotas y analítica de tokens IA (5h / 7d)**
  - Compatible localmente con **Antigravity**, **Codex CLI** y **Claude Code**.
  - Ventanas de **5 horas** y **semanales**, cuentas atrás de reinicio, tasa de consumo en 30 minutos, gráficos de 24h y estimación de costes.

- **Panel Bento de 4 pestañas y Guardia del Notch**
  - Gráficos circulares de CPU P/E y GPU, procesos de mayor consumo en 60s (salir / forzar salida), mantener pantalla encendida (`30m` / `1h` / `2h` / `Siempre`), modo fijado (Pin), 5 paletas Linear / Raycast / Nord y detección de saturación vía `NSScreen.auxiliaryTopRightArea`.

### Fuentes de datos IA y Privacidad

> **Local por diseño**: NotchHub solo analiza metadatos locales (`model`, `timestamp`, `usage`, `rate_limits`). **Nunca** lee ni almacena conversaciones ni código fuente.

| Proveedor | Fuente local | Método de cuota | Notas |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | Bloques de 5h + 7d continuos (Free / Pro / Ultra) | Omite `transcript_full.jsonl` y `scratch/` |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **Oficial** (`rate_limits.primary/secondary`) | Separa `cached_input_tokens` para evitar duplicados |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | Estimación por bloques de 5h (Pro / Max 5x / Max 20x) | Deduplica `message.id` por máximo; OAuth desactivado por defecto |

---

<a id="installation"></a>
## Instalación

### Opción 1: Descargar DMG (Recomendado)

1. Descarga `NotchHub-<version>-arm64.dmg` (o `.zip`) desde [**Releases**](https://github.com/jingchao920315/NotchHub/releases).
2. Abre el DMG y arrastra `NotchHub.app` a `Applications`.
3. **Primer inicio (compilación open-source sin notarización de Apple)**:
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   O haz clic en **Abrir de todos modos** en **Ajustes del Sistema → Privacidad y seguridad**.

### Opción 2: Compilar desde el código fuente

Requisitos: macOS 14.0+ (`Apple Silicon arm64`), Xcode 16+ / Swift 6+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

cd Packages/NotchKit && swift test && cd ../..
./scripts/build-release.sh
```

---

## Atajos y Permisos

| Atajo | Ámbito | Acción |
| :--- | :--- | :--- |
| `⌥⌘S` | Global (configurable) | Mostrar / ocultar panel de NotchHub |
| `⌘1` – `⌘4` | Panel abierto | Cambiar entre Resumen / Rendimiento / Cuotas IA / Dispositivos |
| `⌘R` | Panel abierto | Actualizar todas las métricas |
| `⌘,` | Panel abierto | Abrir Ajustes |
| `Esc` | Panel abierto | Cerrar panel |

Los permisos mínimos (Ubicación para leer SSID Wi‑Fi en macOS 14+, Bluetooth, Automatización para Modo Oscuro y solicitud de administrador para `pmset`) solo se piden al usar la función correspondiente.

---

<a id="faq"></a>
## Preguntas frecuentes (FAQ)

<details>
<summary><b>macOS indica «está dañado» o «no se puede verificar el desarrollador» al abrirlo</b></summary>
<br/>
Las versiones publicadas utilizan firma ad-hoc local sin notarización de pago de Apple. Tras copiarla a `/Applications`, ejecuta `xattr -cr /Applications/NotchHub.app` en la Terminal.
</details>

<details>
<summary><b>¿El seguimiento de cuotas IA envía mis conversaciones o código?</b></summary>
<br/>
No. Todo se analiza de forma local y sin conexión usando únicamente metadatos de uso.
</details>

<details>
<summary><b>¿Por qué ver el nombre del Wi‑Fi requiere permiso de Ubicación?</b></summary>
<br/>
Desde macOS 14, Apple exige autorización de Ubicación para leer el `SSID()` mediante `CoreWLAN`. Si la deniegas, se seguirá mostrando el estado y la velocidad de red.
</details>

<details>
<summary><b>¿Es compatible con Mac Intel o versiones anteriores de macOS?</b></summary>
<br/>
Las compilaciones publicadas están dirigidas exclusivamente a **Apple Silicon (`arm64`)** y **macOS 14.0+**.
</details>

---

## Contribuir

¡Los Issues y Pull Requests son bienvenidos!
- Guía de contribución: [CONTRIBUTING.md](CONTRIBUTING.md)
- Historial de cambios: [CHANGELOG.md](CHANGELOG.md)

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

## Licencia y Atribuciones

- Publicado bajo [**Apache License 2.0**](LICENSE). Consulta [NOTICE](NOTICE) para más detalles.
- Inspirado en [Status Trio](https://github.com/lingyired/status-trio) (Apache-2.0), [ccusage](https://github.com/ryoppippi/ccusage) y los sistemas visuales Linear / Raycast / Nord.
