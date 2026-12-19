# MerlinNotify

**[English](README.md) | [한국어](README.ko.md)**

Asuswrt-Merlin 공유기에서 신규 펌웨어 업데이트가 감지되었을 때, 사용자가 지정한 Webhook URL(Slack, Mattermost, Discord, Telegram, 커스텀 서버 등)로 알림을 발송하는 경량 애드온입니다.

![MerlinNotify UI Screenshot](docs/screenshot.ko.png)

## 주요 기능

- **Merlin 웹 UI 통합 (`도구(Tools) → MerlinNotify`)**: SSH 없이 공유기 관리자 페이지에서 모든 설정을 관리합니다. *(리피터/AP 모드 등 도구 메뉴가 없는 환경에서는 `관리(Administration) → MerlinNotify` 탭에 표시됩니다.)*
- **다국어 지원**: 영어, 한국어, 일본어를 지원하며 공유기 상단 헤더의 시스템 언어 설정과 자동으로 연동됩니다.
- **알림 발송 ON/OFF**: 필요에 따라 자동 알림 발송을 켜거나 끌 수 있습니다. (테스트 발송은 별도 동작)
- **다양한 전송 방식 지원**: `POST (JSON)`, `POST (FORM)`, `GET (Query String)` 방식을 선택할 수 있습니다.
- **커스텀 HTTP 헤더 및 마스킹**: `Authorization`, `X-API-Key` 등 다중 인증 헤더를 지원하며, 화면 마스킹 ON/OFF 기능을 제공합니다.
- **동적 변수 치환**: 페이로드 내에 공유기 모델명, 현재 버전, 신규 버전, 발송 시각을 자동 삽입합니다.
- **저장 없는 테스트 발송 및 결과 확인**: 기존 저장값을 덮어쓰지 않고 현재 입력한 값으로 즉시 테스트 발송한 뒤 HTTP 응답 결과를 화면에서 확인할 수 있습니다.
- **간편 업데이트 및 안전한 완전 제거**: 단일 명령어로 최신 버전을 업데이트할 수 있으며, 확인 문구(`DELETE`)를 입력해야만 훅 스크립트, 설정값, 웹 UI, 설치 폴더를 깔끔하게 삭제합니다.

## 사전 요구사항

- Asuswrt-Merlin 펌웨어 (Addon API 지원 버전)
- **관리(Administration) → 시스템(System)**에서 아래 옵션 활성화:
  - `Enable JFFS custom scripts and configs`: **예 (Yes)**
  - `Enable SSH`: **LAN only**

## 설치 방법

SSH로 공유기에 접속한 뒤 아래 한 줄 명령어를 실행합니다. 설치 스크립트가 `merlin-notify.asp` 다운로드, 훅 등록, 웹 UI 마운트를 자동으로 처리합니다.

```sh
mkdir -p /jffs/addons/merlin-notify && curl -fsSL "https://raw.githubusercontent.com/KRHugo/merlin-notify/main/merlin-notify.sh" -o /jffs/addons/merlin-notify/merlin-notify.sh && chmod +x /jffs/addons/merlin-notify/merlin-notify.sh && /jffs/addons/merlin-notify/merlin-notify.sh install
```

설치 완료 후 공유기 웹 관리자 페이지를 강력 새로고침(`Ctrl + Shift + R`)하면 **도구(Tools) → MerlinNotify** (또는 **관리(Administration) → MerlinNotify**) 탭이 나타납니다.

> **참고 (로컬 개발/테스트용):** GitHub에서 `.asp` 파일을 내려받지 않고 로컬에 수정해 둔 `merlin-notify.asp`를 그대로 유지하며 설치하려면 아래 명령어를 사용하세요.
> ```sh
> /jffs/addons/merlin-notify/merlin-notify.sh install --local
> ```

## 업데이트 방법

`merlin-notify.sh`와 `merlin-notify.asp`를 최신 버전으로 한 번에 업데이트합니다.

```sh
/jffs/addons/merlin-notify/merlin-notify.sh update
```

## 사용 가능 치환 변수

| 변수 | 설명 | 예시 |
| --- | --- | --- |
| `{{MODEL}}` | 공유기 모델명 | `RT-AX3000` |
| `{{CURRENT}}` | 현재 설치된 펌웨어 버전 | `3004.388.13_2` |
| `{{NEW}}` | 감지된 신규 펌웨어 버전 | `3004.388.14_0` |
| `{{TIME}}` | 알림 발송 시각 | `2026-12-20 01:30:00` |

## 플랫폼별 설정 예시

| 플랫폼 | 전송 방식 | Webhook URL 예시 | 파라미터 / 페이로드 예시 |
| --- | --- | --- | --- |
| **Slack / Mattermost** | `POST (JSON)` | `https://hooks.slack.com/services/...` | `{"text": "[{{MODEL}}] 새 펌웨어 {{NEW}} 출시 (현재: {{CURRENT}})"}` |
| **Discord** | `POST (JSON)` | `https://discord.com/api/webhooks/...` | `{"content": "[{{MODEL}}] 새 펌웨어 {{NEW}} 출시"}` |
| **Telegram** | `POST (FORM)` | `https://api.telegram.org/bot<TOKEN>/sendMessage` | `chat_id=123456789&text=[{{MODEL}}] 새 펌웨어 {{NEW}} 출시` |
| **커스텀 GET 서버** | `GET` | `https://my-server.com/notify` | `model={{MODEL}}&ver={{NEW}}` |

## 제거 방법 (Uninstall)

- **웹 UI**: **MerlinNotify** 탭 하단의 제거 영역에 `DELETE`를 입력하고 **애드온 제거** 버튼을 클릭합니다.
- **SSH CLI**:
  ```sh
  /jffs/addons/merlin-notify/merlin-notify.sh uninstall
  ```

## 라이선스

[MIT License](LICENSE)
