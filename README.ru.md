<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**Нативная панель меню macOS и монитор AI-квот для MacBook с чёлкой**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Español](README.es.md) · **Русский**

[Скриншоты](#screenshots) · [Возможности](#features) · [Установка](#installation) · [FAQ](#faq) · [Star History](#star-history)

</div>

---

## О проекте

На MacBook с вырезом экрана («чёлкой») место в строке меню строго ограничено. **NotchHub** — это нативная утилита на **Swift 6 + SwiftUI + AppKit** без внешних зависимостей (~0,2 % нагрузки на CPU в фоне), объединяющая системную телеметрию, быстрые переключатели и отслеживание **5-часовых и недельных квот AI-ассистентов** в одном компактном значке и панели `424×620` в стиле macOS HIG.

---

<a id="screenshots"></a>
## Скриншоты

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="Обзорная панель" /><br/>
      <sub><b>Обзор</b>: График CPU/GPU · AI-квоты · Быстрые действия и таймер экрана</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="Круговые диаграммы" /><br/>
      <sub><b>Производительность</b>: Диаграммы CPU P/E и GPU · Память · Топ процессов</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="Аналитика AI-квот" /><br/>
      <sub><b>AI-квоты</b>: Окна 5ч / 7д · Прогноз расхода · График за 24 часа</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="Устройства и питание" /><br/>
      <sub><b>Устройства</b>: Батарея · Wi‑Fi / VPN · AirPods Л/П/Кейс и Аудио</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="Настройки macOS" /><br/>
  <sub><b>Настройки</b>: Предпросмотр светлой/тёмной строки меню · 3 стиля иконок · 5 тем</sub>
</p>

---

<a id="features"></a>
## Основные возможности

- **3 стиля иконок в строке меню + пользовательские токены**
  - **Классический 3-в-1** (по умолчанию): дуга заряда сверху + иконка Wi‑Fi/наушников по центру (высокий контраст в тёмной теме) + шкала громкости снизу.
  - **Современная капсула**: скруглённая капсула с уровнем батареи, процентами, символом состояния и индикатором AI-квоты.
  - **Двойное кольцо**: внешнее кольцо — батарея Mac, внутреннее — наиболее активная 5-часовая AI-квота.
  - 23 токена телеметрии и 4 режима раскладки с импортом/экспортом в JSON.

- **Учёт 5-часовых / недельных AI-квот и токенов**
  - Локальная поддержка **Antigravity**, **Codex CLI** и **Claude Code**.
  - Отображение **5-часового** и **недельного** окон, обратного отсчёта сброса, темпа расхода за 30 минут, графиков за 24 часа и оценки стоимости.

- **4-вкладочный Bento-интерфейс и защита от чёлки**
  - Круговые диаграммы CPU P/E и GPU, рейтинг энергоёмких процессов за 60с (завершение / принудительный выход), удержание экрана активным (`30m` / `1h` / `2h` / `Всегда`), закрепление поверх окон (Pin), 5 тем в стиле Linear / Raycast / Nord и контроль свободного места через `NSScreen.auxiliaryTopRightArea`.

### Источники AI-данных и приватность

> **Принцип локальности**: весь анализ выполняется **офлайн на вашем Mac**, считываются только метаданные (`model`, `timestamp`, `usage`, `rate_limits`). **Текст диалогов и исходный код никогда не читаются и не сохраняются.**

| Инструмент | Локальный путь | Расчёт квоты | Примечания |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5ч блоки + скользящие 7д (Free / Pro / Ultra) | Пропускает `transcript_full.jsonl` и `scratch/` |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **Официальные значения** (`rate_limits.primary/secondary`) | Отделяет `cached_input_tokens` от повторного учёта |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | Оценка по 5ч блокам (Pro / Max 5x / Max 20x) | Дедупликация потоковых `message.id` по максимуму; OAuth отключён по умолчанию |

---

<a id="installation"></a>
## Установка

### Вариант 1: Скачать DMG (рекомендуется)

1. Загрузите `NotchHub-<version>-arm64.dmg` (или `.zip`) со страницы [**Releases**](https://github.com/jingchao920315/NotchHub/releases).
2. Откройте DMG и перетащите `NotchHub.app` в `Applications`.
3. **Первый запуск (сборка без платной нотаризации Apple)**:
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   Либо нажмите **Подтвердить вход (Open Anyway)** в **Системные настройки → Конфиденциальность и безопасность**.

### Вариант 2: Сборка из исходников

Требования: macOS 14.0+ (`Apple Silicon arm64`), Xcode 16+ / Swift 6+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

cd Packages/NotchKit && swift test && cd ../..
./scripts/build-release.sh
```

---

## Горячие клавиши и разрешения

| Клавиши | Область | Действие |
| :--- | :--- | :--- |
| `⌥⌘S` | Глобально (настраивается) | Показать / скрыть панель NotchHub |
| `⌘1` – `⌘4` | При открытой панели | Переключение вкладок Обзор / Производительность / AI-квоты / Устройства |
| `⌘R` | При открытой панели | Обновить все метрики |
| `⌘,` | При открытой панели | Открыть настройки |
| `Esc` | При открытой панели | Закрыть панель |

Минимальные системные разрешения (Геолокация для SSID Wi‑Fi в macOS 14+, Bluetooth, Automation для тёмной темы, запрос прав администратора для `pmset`) запрашиваются только при использовании соответствующих функций.

---

<a id="faq"></a>
## Частые вопросы (FAQ)

<details>
<summary><b>При первом запуске macOS сообщает о повреждённом файле или неизвестном разработчике</b></summary>
<br/>
Релиз подписан локальной ad-hoc подписью без платной нотаризации Apple. После перемещения в `/Applications` выполните `xattr -cr /Applications/NotchHub.app` в Терминале.
</details>

<details>
<summary><b>Передаёт ли трекер AI-квот мои промпты или код?</b></summary>
<br/>
Нет. Парсинг выполняется полностью локально и извлекает только метаданные использования.
</details>

<details>
<summary><b>Зачем для показа имени сети Wi‑Fi требуется доступ к геолокации?</b></summary>
<br/>
Начиная с macOS 14, Apple требует разрешение на геолокацию для чтения `SSID()` через `CoreWLAN`. При отказе статус подключения и скорость сети всё равно отображаются.
</details>

<details>
<summary><b>Поддерживаются ли Intel Mac или более старые версии macOS?</b></summary>
<br/>
Готовые релизы собираются только для **Apple Silicon (`arm64`)** и **macOS 14.0+**.
</details>

---

## Участие в разработке

Приветствуются Issues и Pull Requests:
- Руководство контрибьютора: [CONTRIBUTING.md](CONTRIBUTING.md)
- История изменений: [CHANGELOG.md](CHANGELOG.md)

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

## Лицензия и благодарности

- Распространяется по лицензии [**Apache License 2.0**](LICENSE). Подробности в файле [NOTICE](NOTICE).
- Вдохновлено [Status Trio](https://github.com/lingyired/status-trio) (Apache-2.0), [ccusage](https://github.com/ryoppippi/ccusage) и визуальными системами Linear / Raycast / Nord.
