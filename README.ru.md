<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**Нативная панель меню / Dock macOS, виджеты рабочего стола и монитор AI-квот для MacBook с чёлкой**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)
[![Website](https://img.shields.io/badge/Website-notchhub.jclab.asia-6366F1?style=flat-square)](https://notchhub.jclab.asia/en/)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Español](README.es.md) · **Русский**

[Официальный сайт](https://notchhub.jclab.asia/en/) · [Скриншоты](#screenshots) · [Возможности](#features) · [Установка](#installation) · [Приватность](#privacy) · [FAQ](#faq) · [Star History](#star-history)

</div>

---

## О проекте

На MacBook с чёлкой место в строке меню строго ограничено. **NotchHub** — это нативная утилита на **Swift 6 + SwiftUI + AppKit + WidgetKit** без внешних зависимостей (~0,2 % CPU в фоне), объединяющая системную телеметрию, официальные виджеты рабочего стола, быстрые переключатели и учёт **5-часовых и недельных AI-квот** в значке для **строки меню или Dock** и панели `424×620`, дополненная защитой от лишнего энергопотребления, встроенными обновлениями и добровольной анонимной статистикой.

---

<a id="screenshots"></a>
## Скриншоты

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="Обзорная панель" /><br/>
      <sub><b>Обзор</b>: График CPU/GPU · Капсулы AI-квот · Быстрые действия и таймер экрана</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="Дуговые шкалы 240°" /><br/>
      <sub><b>Производительность</b>: Дуги 240° CPU P/E и GPU · Шкалы ядер · Топ процессов</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="Аналитика AI-квот" /><br/>
      <sub><b>AI-квоты</b>: Окна 5ч / 7д · Прогноз расхода · График за 24 часа</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="Устройства и питание" /><br/>
      <sub><b>Устройства</b>: Батарея · Wi‑Fi / VPN · AirPods Л/П/Кейс (IOKit + HID) и Аудио</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/widgets-dock.png" width="780" alt="Живой значок в Dock и виджеты macOS" /><br/>
  <sub><b>Виджеты рабочего стола и Dock</b>: 4 официальных виджета WidgetKit (совместимы с системной сеткой) + живой значок в Dock</sub>
</p>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="Настройки macOS" /><br/>
  <sub><b>Настройки</b>: Фиксированная верхняя панель · Предпросмотр · Размещение, энергосбережение и обновления</sub>
</p>

---

<a id="features"></a>
## Основные возможности

- **Размещение в строке меню и/или Dock + пользовательские токены**
  - Режимы **Только строка меню**, **Только Dock** или **Везде**, живая Squircle-иконка в Dock (светлая/тёмная/системная тема, индикатор тревоги и адаптивная стрелка панели даже при автоскрытии Dock).
  - 3 стиля значков; дополнительные полосы по умолчанию отключены, а в новом интерактивном редакторе доступно более 30 системных и AI-токенов с импортом/экспортом JSON.

- **4 официальных виджета рабочего стола macOS (WidgetKit)**
  - **Заряд устройств (2×2)**, **AI-квоты (2×2)**, **Производительность (2×2)** и **Сводная панель (4×2)** с 3-шаговым гидом добавления и обновлением списка виджетов в один клик.

- **10 AI-квот (5ч / 7д) и дуговые шкалы 240°**
  - Локальная поддержка **Antigravity**, **Codex CLI**, **Claude Code** (включены по умолчанию), а также **OpenClaw**, **Qwen Code**, **Kimi Code**, **Trae**, **CodeBuddy**, **Qoder** и **OpenCode** (отключены по умолчанию) с горизонтальной прокруткой колесом мыши и перетаскиванием.

- **Энергосберегающее сэмплирование · Обновление в приложении · Приватность**
  - Профили **Точность / Баланс (рек.) / Производительность / Энергосбережение** и безопасный ручной режим (`idle >= active`), автозамедление от батареи.
  - Проверка и установка обновлений с индикатором прогресса и проверкой `SHA256`.
  - Анонимная телеметрия **отключена по умолчанию** ([docs/privacy-telemetry.md](docs/privacy-telemetry.md)).

### Источники AI-данных и приватность

> **Принцип локальности**: весь анализ выполняется **офлайн на вашем Mac**, считываются только метаданные (`model`, `timestamp`, `usage`, `rate_limits`). **Текст диалогов и исходный код никогда не читаются и не сохраняются.**

| Инструмент | Локальный путь | Расчёт квоты | Примечания |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5ч блоки + скользящие 7д (Free / Pro / Ultra) | Пропускает `transcript_full.jsonl` и `scratch/` |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **Официальные значения** (`rate_limits.primary/secondary`) | Отделяет `cached_input_tokens` |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | Оценка по 5ч блокам (Pro / Max 5x / Max 20x) | Дедупликация `message.id`; OAuth отключён по умолчанию |

---

<a id="installation"></a>
## Установка (`v1.1.0`)

1. Скачайте **`NotchHub-1.1.0-arm64.dmg`** (или `.zip`) со страницы [**GitHub Releases**](https://github.com/jingchao920315/NotchHub/releases/latest).
2. Перетащите `NotchHub.app` в `Applications` и при первом запуске выполните `xattr -cr /Applications/NotchHub.app` (или нажмите **Подтвердить вход**).
3. Сборка из исходников: `brew install xcodegen`, `cd Packages/NotchKit && swift test`, `./scripts/build-release.sh 1.1.0`.

---

<a id="privacy"></a>
## Приватность

NotchHub считывает системную телеметрию и логи AI **исключительно локально на вашем Mac** и никогда не читает переписку, исходный код или пароли Wi‑Fi. Анонимная статистика **отключена по умолчанию (opt-in)**: при новой установке выбор делается в окне приветствия (закрытие окна оставляет выбор нерешённым до следующего запуска), при обновлении с прошлых версий остаётся выключенной, а повторное открытие руководства в Настройках никогда не включает её автоматически. Подробности: [**Телеметрия и приватность**](docs/privacy-telemetry.md).

---

<a id="faq"></a>
## FAQ

<details>
<summary><b>macOS сообщает «Файл повреждён» или «Разработчик не установлен»</b></summary>
<br/>
Это самоподписанная open-source сборка без платной нотаризации Apple. Выполните <code>xattr -cr /Applications/NotchHub.app</code> после копирования.
</details>

<details>
<summary><b>Как добавить виджеты на рабочий стол?</b></summary>
<br/>
Нажмите правой кнопкой мыши по рабочему столу → <b>Изменить виджеты…</b> → найдите <code>NotchHub</code>.
</details>

<details>
<summary><b>Отключена ли телеметрия по умолчанию?</b></summary>
<br/>
Да, по умолчанию полностью отключена как при новой установке, так и при обновлении ([docs/privacy-telemetry.md](docs/privacy-telemetry.md)).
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

## Лицензия

- [**Apache License 2.0**](LICENSE) ([NOTICE](NOTICE))
