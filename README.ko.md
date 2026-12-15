<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**노치 MacBook을 위한 네이티브 macOS 메뉴 막대 / Dock 상태 통합, 데스크톱 위젯 및 AI 코딩 할당량 워크벤치**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · **한국어** · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

[스크린샷](#screenshots) · [주요 기능](#features) · [설치 및 업데이트](#installation) · [개인정보 보호](#privacy) · [자주 묻는 질문](#faq) · [Star History](#star-history)

</div>

---

## NotchHub 소개

노치가 있는 MacBook에서는 메뉴 막대 공간이 매우 부족합니다. **NotchHub**는 외부 의존성 없이 순수 **Swift 6 + SwiftUI + AppKit + WidgetKit**으로 제작된 네이티브 앱(유휴 CPU 약 **0.2%**)으로, 하드웨어 원격 측정, 공식 macOS 데스크톱 위젯, 빠른 시스템 제어, **AI 코딩 도구(5시간 / 주간 할당량)**를 **메뉴 막대 또는 Dock**에 자유롭게 배치할 수 있는 아이콘과 `424×620` 워크벤치로 통합하며, 인앱 업데이트 및 선택적 익명 통계를 제공합니다.

---

<a id="screenshots"></a>
## 스크린샷

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="개요 워크벤치" /><br/>
      <sub><b>개요</b>: 실시간 CPU/GPU 그래프 · AI 할당량 필 · 빠른 제어 및 화면 켜짐 타이머</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="240° 아크 게이지" /><br/>
      <sub><b>성능</b>: CPU P/E 및 GPU 240° 아크 게이지 · 코어별 막대 · 프로세스 관리</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="AI 할당량 분석" /><br/>
      <sub><b>AI 할당량</b>: 5시간 / 주간 창 · 소진 예측 · 24시간 막대 그래프</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="기기 및 전원" /><br/>
      <sub><b>기기</b>: 배터리 전력/상태 · Wi‑Fi / VPN · IOKit 블루투스/AirPods 및 오디오</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/widgets-dock.png" width="780" alt="Dock 라이브 아이콘 및 데스크톱 위젯" /><br/>
  <sub><b>데스크톱 위젯 및 Dock</b>: 공식 WidgetKit 위젯 4종(시스템 기본 위젯과 자동 정렬/회피) + 라이브 Dock 아이콘</sub>
</p>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="네이티브 macOS 설정" /><br/>
  <sub><b>설정</b>: 고정 상단 툴바 · 실시간 미리보기 · 표시 위치, 절전 샘플링 및 업데이트 센터</sub>
</p>

---

<a id="features"></a>
## 주요 기능

- **메뉴 막대 & Dock 듀얼 배치 + 커스텀 토큰 스트립**
  - **메뉴 막대만 / Dock만 / 둘 다 표시** 모드를 지원하여 노치 양쪽 메뉴 막대 공간을 온전히 확보할 수 있습니다.
  - 시스템/다크/라이트 테마, 경고 배지, 우클릭 메뉴 및 자동 숨기기 Dock 대응 말풍선 꼬리를 지원하는 네이티브 Squircle Dock 아이콘을 제공합니다.
  - 3가지 핵심 아이콘(**클래식 3-in-1**, **모던 캡슐**, **듀얼 링**)과 23가지 토큰 커스텀 스트립(JSON 가져오기/내보내기)을 지원합니다.

- **4종 공식 macOS WidgetKit 데스크톱 위젯**
  - **기기 배터리 링 (2×2)**, **AI 할당량 대시보드 (2×2)**, **시스템 성능 링 (2×2)**, **올인원 대시보드 (4×2)**를 제공하며 macOS 기본 캘린더/배터리 위젯과 호환·자동 배치됩니다.

- **AI 코딩 할당량(5시간 / 주간) & 240° 하드웨어 모니터링**
  - **Antigravity**, **Codex CLI**, **Claude Code**를 로컬에서 지원하며 240° 오픈 아크 게이지, 코어별 활동 막대, IOKit+HID 블루투스/AirPods 잔량, 화면 켜짐 타이머(`30m` / `1h` / `2h` / `무제한`)를 제공합니다.

- **오류 방지 절전 샘플링 · 인앱 업데이트 · 프라이버시 우선 통계**
  - **샘플링 가드레일**: 정확도 우선 / 균형(추천) / 성능 우선 / 절전 우선 및 안전 범위가 강제된 사용자 정의 모드를 제공하며, 배터리/저전력 모드 시 자동 감속 및 백그라운드 프로세스 스캔 생략으로 전력을 아낍니다.
  - **원클릭 인앱 업데이트**: `https://notchhub.jclab.asia/v1/update/latest` 확인 후 진행률 표시 다운로드, `SHA256` 검증 및 `config.json`을 보존한 무중단 교체 업데이트를 지원합니다.
  - **선택형 익명 통계**: [Status Trio 개인정보 보호 규격](https://github.com/lingyired/status-trio/blob/main/docs/privacy-telemetry.md)을 따르며 **기본적으로 꺼짐**, `HMAC-SHA256` 가명화 및 IP 비저장을 준수합니다([docs/privacy-telemetry.md](docs/privacy-telemetry.md)).

### AI 데이터 출처 및 개인정보 보호

> **로컬 우선 설계**: 모든 로그는 **사용자 기기에서 오프라인으로만 파싱**되며 `model`, `timestamp`, `usage`, `rate_limits` 메타데이터만 읽습니다. **대화 내용이나 소스 코드는 절대 읽거나 저장하지 않습니다.**

| 도구 | 로컬 경로 | 할당량 계산 방식 | 비고 |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5시간 블록 + 롤링 7일 (Free / Pro / Ultra 추정) | `transcript_full.jsonl` 및 `scratch/` 제외 |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **공식 값** (`rate_limits.primary/secondary`) | `cached_input_tokens` 중복 집계 방지 분리 |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | 5시간 블록 추정 (Pro / Max 5x / Max 20x) | `message.id` 중복 제거 (OAuth 기본 비활성화) |

---

<a id="installation"></a>
## 설치 및 업데이트 (`v1.0.0`)

### 방법 1: 최신 릴리스 다운로드 (권장)

1. [**Releases 페이지**](https://github.com/jingchao920315/NotchHub/releases/latest) 또는 직통 링크 [`https://notchhub.jclab.asia/v1/update/download/latest`](https://notchhub.jclab.asia/v1/update/download/latest)에서 `NotchHub-1.0.0-arm64.dmg`(또는 `.zip`)를 다운로드합니다.
2. `NotchHub.app`을 `Applications` 폴더로 드래그합니다.
3. **최초 실행 시 Gatekeeper 허용(미공증 오픈소스 빌드 안내)**:
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   또는 **시스템 설정 → 개인정보 보호 및 보안 → 확인 없이 열기**를 클릭하세요.

### 방법 2: 소스에서 직접 빌드

요구 사항: macOS 14.0+ (`Apple Silicon arm64`), Xcode 16+ / Swift 6+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

cd Packages/NotchKit && swift test && cd ../..
./scripts/build-release.sh 1.0.0
```

---

## 단축키 및 권한 안내

| 단축키 | 범위 | 동작 |
| :--- | :--- | :--- |
| `⌥⌘S` | 전역 (설정 가능) | NotchHub 워크벤치 열기 / 닫기 |
| `⌘1` ~ `⌘4` | 패널 열림 | 개요 / 성능 / AI 할당량 / 기기 탭 전환 |
| `⌘R` | 패널 열림 | 모든 지표 즉시 새로고침 |
| `⌘,` | 패널 열림 | 설정 열기 |
| `Esc` | 패널 열림 | 워크벤치 닫기 |

---

<a id="privacy"></a>
## 개인정보 보호

NotchHub는 모든 시스템 상태와 AI 로그를 **기기 로컬에서만 오프라인으로 분석**하며 대화 내용, 소스 코드, 계정 정보, Wi‑Fi 비밀번호를 수집하지 않습니다. 익명 통계는 **기본적으로 꺼져 있으며(옵트인)**, 신규 설치 시 온보딩 가이드에서 선택할 수 있습니다(선택 없이 창을 닫으면 다음 실행 시 다시 안내). 이전 버전에서 업그레이드 시에도 꺼짐 상태가 유지되며 설정에서 가이드를 다시 열어도 자동으로 켜지지 않습니다. 자세한 내용은 [**텔레메트리 및 개인정보 보호**](docs/privacy-telemetry.md)를 참조하세요.

---

<a id="faq"></a>
## 자주 묻는 질문 (FAQ)

<details>
<summary><b>처음 실행할 때 '손상되었기 때문에 열 수 없음' 또는 '개발자를 확인할 수 없음'이 표시됩니다</b></summary>
<br/>
유료 Apple 공증이 없는 오픈소스 자체 서명 빌드이므로 `Applications`로 복사 후 `xattr -cr /Applications/NotchHub.app`을 한 번 실행하세요.
</details>

<details>
<summary><b>데스크톱 위젯은 어떻게 추가하나요?</b></summary>
<br/>
바탕 화면 빈 곳을 우클릭 → **위젯 편집…** → `NotchHub`를 검색해 원하는 위젯 4종을 배치하세요.
</details>

<details>
<summary><b>익명 통계는 기본적으로 꺼져 있나요?</b></summary>
<br/>
네, 신규 설치와 업데이트 모두 **기본 꺼짐**입니다. 자세한 내용은 [docs/privacy-telemetry.md](docs/privacy-telemetry.md)를 확인하세요.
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

## 라이선스 및 감사의 글

- [**Apache License 2.0**](LICENSE) ([NOTICE](NOTICE))
- 참고 프로젝트: [Status Trio](https://github.com/lingyired/status-trio), [ccusage](https://github.com/ryoppippi/ccusage), Linear / Raycast / Nord.
