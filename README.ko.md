<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**노치 MacBook을 위한 네이티브 macOS 메뉴 막대 상태 통합 및 AI 코딩 할당량 워크벤치**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · **한국어** · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

[스크린샷](#screenshots) · [주요 기능](#features) · [설치 방법](#installation) · [자주 묻는 질문](#faq) · [Star History](#star-history)

</div>

---

## NotchHub 소개

노치가 있는 MacBook에서는 메뉴 막대 공간이 매우 부족합니다. **NotchHub**는 외부 서드파티 패키지 의존성 없이 순수 **Swift 6 + SwiftUI + AppKit**으로 제작된 네이티브 앱(유휴 CPU 약 **0.2%**)으로, 하드웨어 원격 측정, 빠른 시스템 제어, **AI 코딩 도구의 5시간 / 주간 할당량**을 하나의 컴팩트한 아이콘과 `424×620` 워크벤치로 통합합니다.

---

<a id="screenshots"></a>
## 스크린샷

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="개요 워크벤치" /><br/>
      <sub><b>개요</b>: 실시간 CPU/GPU 그래프 · AI 할당량 막대 · 빠른 제어 및 화면 켜짐 타이머</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="성능 원형 차트" /><br/>
      <sub><b>성능</b>: CPU P/E 코어 및 GPU 원형 차트 · 3단 메모리 막대 · 프로세스 관리</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="AI 할당량 분석" /><br/>
      <sub><b>AI 할당량</b>: 5시간 / 주간 창 · 소진 예측 · 24시간 사용량 막대 그래프</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="기기 및 전원" /><br/>
      <sub><b>기기</b>: 배터리 전력/상태 · Wi‑Fi / VPN · AirPods 배터리 및 오디오 제어</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="네이티브 macOS 설정" /><br/>
  <sub><b>설정</b>: 라이트/다크 메뉴 막대 실시간 미리보기 · 3가지 아이콘 스타일 · 5가지 테마 팔레트</sub>
</p>

---

<a id="features"></a>
## 주요 기능

- **3가지 메뉴 막대 아이콘 스타일 + 커스텀 토큰 스트립**
  - **클래식 3-in-1**(기본): 상단 배터리 아크 + 중앙 Wi‑Fi/오디오 아이콘(다크 모드 고대비 지원) + 하단 볼륨 바.
  - **모던 캡슐**: 배터리 막대, 잔량 %, 상태 심볼, AI 할당량 도트를 하나의 캡슐에 배치.
  - **듀얼 링**: 바깥 링은 Mac 배터리, 안쪽 링은 가장 활성화된 AI 5시간 할당량을 표시.
  - 23가지 시스템/AI 토큰과 4가지 레이아웃(단일 행/이중 행/상단 강조/하단 강조)을 지원하며 JSON 가져오기/내보내기가 가능합니다.

- **AI 코딩 도구 5시간 / 주간 할당량 및 토큰 통계**
  - **Antigravity**, **Codex CLI**, **Claude Code**를 로컬에서 지원합니다.
  - **5시간 할당량**, **주간 할당량**, 초기화 카운트다운, 최근 30분 소모 속도 및 예상 고갈 시간, 24시간 막대 차트, 모델/프로젝트별 추정 비용을 제공합니다.

- **macOS HIG 기반 4탭 Bento 워크벤치**
  - **개요 / 성능 / AI 할당량 / 기기** 4개의 탭으로 구성되며, CPU P/E 및 GPU 원형 차트, 60초 기준 고전력 프로세스 종료/강제 종료, 화면 켜짐 유지 타이머(`30m` / `1h` / `2h` / `무제한`), 항상 위 고정(Pin)을 지원합니다.

- **5가지 절제된 테마 & 노치 가드 알림**
  - **Linear Indigo**(기본), **Champagne Gold**, **Sage Emerald**, **Nord Frost**, **Minimal Slate** 테마를 제공하며 `NSScreen.auxiliaryTopRightArea`를 감지해 메뉴 막대 혼잡도를 알려줍니다.

### AI 데이터 출처 및 개인정보 보호

> **로컬 우선 설계**: 모든 로그는 **사용자 기기에서 오프라인으로만 파싱**되며 `model`, `timestamp`, `usage`, `rate_limits` 메타데이터만 읽습니다. **대화 내용이나 소스 코드는 절대 읽거나 저장하지 않습니다.**

| 도구 | 로컬 경로 | 할당량 계산 방식 | 비고 |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5시간 블록 + 롤링 7일 (Free / Pro / Ultra 추정) | `transcript_full.jsonl` 및 `scratch/` 제외 |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **공식 값** (`rate_limits.primary/secondary`) | `cached_input_tokens` 중복 집계 방지 분리 |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | 5시간 블록 추정 (Pro / Max 5x / Max 20x) | 스트리밍 동일 `message.id` 최대 토큰 기준 중복 제거 (OAuth 기본 비활성화) |

---

<a id="installation"></a>
## 설치 방법

### 방법 1: DMG 다운로드 (권장)

1. [**Releases 페이지**](https://github.com/jingchao920315/NotchHub/releases)에서 최신 `NotchHub-<version>-arm64.dmg`(또는 `.zip`)를 다운로드합니다.
2. DMG를 열고 `NotchHub.app`을 `Applications` 폴더로 드래그합니다.
3. **최초 실행 시 Gatekeeper 허용(미공증 오픈소스 빌드 안내)**:
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   또는 **시스템 설정 → 개인정보 보호 및 보안** 하단의 **확인 없이 열기**를 클릭하세요.

### 방법 2: 소스에서 직접 빌드

요구 사항: macOS 14.0+ (`Apple Silicon arm64`), Xcode 16+ / Swift 6+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

cd Packages/NotchKit && swift test && cd ../..
./scripts/build-release.sh
```

---

## 단축키 및 권한

| 단축키 | 범위 | 동작 |
| :--- | :--- | :--- |
| `⌥⌘S` | 전역 (설정 가능) | NotchHub 워크벤치 열기 / 닫기 |
| `⌘1` ~ `⌘4` | 워크벤치 열림 시 | 개요 / 성능 / AI 할당량 / 기기 탭 전환 |
| `⌘R` | 워크벤치 열림 시 | 모든 지표 즉시 새로고침 |
| `⌘,` | 워크벤치 열림 시 | 설정 창 열기 |
| `Esc` | 워크벤치 열림 시 | 워크벤치 닫기 |

위치 정보(Wi‑Fi SSID 확인용, macOS 14+), Bluetooth, System Events(다크 모드 전환), 관리자 권한(`pmset` 제어 시에만)은 해당 기능 사용 시에만 선택적으로 요청됩니다.

---

<a id="faq"></a>
## 자주 묻는 질문 (FAQ)

<details>
<summary><b>처음 실행할 때 "손상되었기 때문에 열 수 없습니다" 또는 "개발자를 확인할 수 없습니다"라고 뜹니다.</b></summary>
<br/>
현재 배포 파일은 유료 Apple 공증 없이 Ad-hoc 서명되어 있습니다. `/Applications`에 복사한 뒤 터미널에서 `xattr -cr /Applications/NotchHub.app`을 한 번 실행하면 정상 실행됩니다.
</details>

<details>
<summary><b>AI 할당량 추적이 내 프롬프트나 코드를 업로드하나요?</b></summary>
<br/>
아니요. 모든 파싱은 로컬 오프라인에서 메타데이터만 추출하며 대화 내용이나 코드는 읽지도 전송하지도 않습니다.
</details>

<details>
<summary><b>Wi‑Fi 이름을 표시하는 데 왜 위치 권한이 필요한가요?</b></summary>
<br/>
macOS 14부터 Apple 개인정보 보호 정책으로 인해 `CoreWLAN`의 `SSID()` 조회 시 위치 권한이 필요합니다. 거부하더라도 네트워크 연결 상태와 속도는 정상 표시됩니다.
</details>

<details>
<summary><b>Intel Mac이나 이전 macOS를 지원하나요?</b></summary>
<br/>
사전 빌드된 릴리스는 **Apple Silicon (`arm64`)** 및 **macOS 14.0+** 전용입니다.
</details>

---

## 기여하기

Issue와 Pull Request를 환영합니다!
- 기여 가이드: [CONTRIBUTING.md](CONTRIBUTING.md)
- 변경 이력: [CHANGELOG.md](CHANGELOG.md)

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

- 본 프로젝트는 [**Apache License 2.0**](LICENSE)을 따릅니다. 자세한 내용은 [NOTICE](NOTICE)를 참고하세요.
- 영감 및 참고: [Status Trio](https://github.com/lingyired/status-trio) (Apache-2.0), [ccusage](https://github.com/ryoppippi/ccusage), Linear / Raycast / Nord 디자인 시스템.
