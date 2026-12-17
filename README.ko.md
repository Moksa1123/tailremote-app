<p align="center"><img src="app/assets/icon/macos.png" width="96" alt=""></p>

<h1 align="center">RemoGate</h1>

<p align="center">TailRemote용 비공식 네이티브 앱 (Android / macOS)<br>컴퓨터를 기억하고, 연결이 안 되는 이유를 알려 주고, 휴대폰에서 원격 데스크톱을 편하게 쓰게 해 줍니다.</p>

<p align="center"><a href="README.md">English</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <b>한국어</b></p>

> 이 프로젝트는 [TailRemote](https://tailremote.com)([GitHub](https://github.com/LewisOrton/tailremote), Lewis Orton) 및 Tailscale Inc.와 관련이 없습니다. 제어할 컴퓨터에는 TailRemote 호스트와 Tailscale이 설치되어 있어야 합니다.
>
> 앱 화면은 현재 번체 중국어만 지원합니다(아래 스크린샷도 마찬가지입니다).

<p align="center">
  <img src="docs/images/computers.webp" width="200" alt="컴퓨터 목록: 컴퓨터마다 연결 가능 여부 표시">
  <img src="docs/images/diagnosis.webp" width="200" alt="진단: 어디서 막혔는지 단계별로 표시">
  <img src="docs/images/viewer-portrait.webp" width="200" alt="세로 모드: 하단 키 바와 떠 있는 방향키">
</p>
<p align="center"><img src="docs/images/viewer-landscape.webp" width="620" alt="가로 모드: 키 바가 왼쪽 검은 여백으로 들어가고 원격 화면은 전체 높이 유지"></p>
<p align="center"><sub>스크린샷은 예시 데이터이며, 원격 화면은 예시 이미지입니다.</sub></p>

## 왜 RemoGate인가요?

TailRemote는 브라우저만으로 컴퓨터를 원격 제어할 수 있지만, 휴대폰에서는 이런 문제가 자주 생깁니다.

- 주소가 길어서 외우기 어렵고, 휴대폰을 바꿀 때마다 다시 찾아야 합니다.
- 연결이 안 되면 빈 화면만 나와서, 컴퓨터가 절전 중인지, Tailscale이 꺼졌는지, 휴대폰 DNS 문제인지 알 수 없습니다.
- 휴대폰 키보드에는 Ctrl, Alt, Esc, F1–F12가 없고, 한글 입력도 불편합니다.

RemoGate는 이 세 가지를 해결합니다: **컴퓨터 기억 → 진단 → 편한 원격 조작**.

## 기능

**연결과 진단**
- 🖥 **컴퓨터 목록**: 컴퓨터마다 "연결 가능 / 연결 불가 / 예비 경로"를 실시간으로 표시하고, 탭하면 연결됩니다.
- 🩺 **단계별 진단**: Tailscale 인터페이스 → 시스템 DNS → MagicDNS → TLS 인증서 → 호스트 상태. 어디서 막혔는지, 어떻게 고치는지 쉬운 말로 알려 줍니다.
- 🛟 **DNS 구조 (Android)**: 휴대폰 DNS가 컴퓨터 이름을 찾지 못할 때(비공개 DNS, 다른 VPN) 앱이 직접 MagicDNS에 물어서 연결합니다. 휴대폰 설정을 바꿀 필요가 없습니다.
- 🔁 **직접 연결 대안**: TailRemote의 LAN/VPN 직접 연결 모드(`http://100.x.x.x:7444`)도 지원합니다.

**원격 조작**
- ⌨️ **휴대폰 키 바**: Ctrl / Alt / Win(Mac 호스트는 ⌃⌥⌘), Esc, Tab, 방향키, ⋯ 더 많은 키, ⌨ 입력.
  - 보조 키를 한 번 탭하면 다음 키 하나에만 적용되고, 빠르게 두 번 탭하면 고정됩니다. Ctrl / Win을 길게 누르면 단축키가 열립니다.
- ✥ **떠 있는 방향키**: 누르고 있으면 계속 입력됩니다. 끌어서 옮기거나 네 모서리 중 하나에 둘 수 있습니다.
- 🀄 **입력 줄**: 휴대폰의 기본 입력기(한글, 중국어, 일본어 등)로 입력한 뒤 보냅니다. 보낸 뒤 Enter를 누르도록 설정할 수도 있습니다.
- ⚡ **단축키 패널**: 호스트가 Windows인지 Mac인지에 따라 자동 전환(Alt+Tab, Win+D, 작업 관리자, ⌘Tab, Spotlight, 스크린샷 등).
- 🧰 **⋯ 더 많은 키**: F1–F12, Home / End / PgUp / PgDn, Del, Ins, PrtSc, Ctrl+Alt+Del(Windows 호스트에서만 표시, 실수 방지를 위해 길게 누르기). Mac 호스트에서는 Mac이 받을 수 없는 Ins, PrtSc, 미디어 키가 자동으로 숨겨집니다.
- 🧩 **사용자 매크로**: 키, 텍스트, 대기 시간을 묶어 저장하고 한 번에 실행합니다.
- 🔊 **미디어 키**: 볼륨, 음소거, 재생 / 일시 정지.

**레이아웃**
- 📱 **휴대폰 세로**: 키 바는 아래에, 원격 화면은 그 위에 최대한 크게 표시합니다.
- 🔄 **휴대폰 가로**: 키 바가 왼쪽 검은 여백으로 들어가고(노치와 제스처 영역은 피함), 원격 화면은 전체 높이를 유지합니다. 입력 중에는 입력 줄만 표시합니다.
- 📲 **태블릿**: 큰 버튼의 전체 키 바. 블루투스 키보드나 키보드 케이스를 연결하면 화면 키가 자동으로 숨겨집니다.
- 💻 **macOS**: 전체 화면(⌃⌘F), ⌘⇧K로 키 바 표시 전환, 원격 화면을 '다운로드'에 저장.
- ♿ WCAG 2.2 AA를 목표로 합니다: 터치 영역 48dp 이상, TalkBack과 큰 글꼴 지원, 라이트/다크 테마는 시스템을 따릅니다.

**개인정보**
- 🔒 토큰을 저장하지 않고, 데이터를 수집하지 않으며, 자체 서버도 없습니다. 연결 기록은 기기에만 저장됩니다.

## 준비물

| 항목 | 설명 |
|---|---|
| 제어할 컴퓨터 | [TailRemote](https://tailremote.com) 호스트 설치 후 실행(Windows / macOS / Linux) |
| Tailscale | 컴퓨터와 휴대폰이 같은 tailnet에 로그인되어 있고 MagicDNS가 켜져 있어야 함 |
| 휴대폰 / Mac | Android 7.0 이상 또는 macOS |

## 설치

**Android**: 앞으로 [Releases](https://github.com/Moksa1123/tailremote-app/releases)에 올릴 예정입니다. 지금은 아래 방법으로 직접 빌드해 주세요. 설치할 때 '출처를 알 수 없는 앱 설치'를 허용해야 합니다.

**macOS**: 마찬가지로 Releases에 올릴 예정입니다. 아직 Apple 공증을 받지 않았으므로 처음에는 Finder에서 오른쪽 클릭 → '열기'를 선택하세요.

**소스에서 빌드** (Flutter 3.50 이상):

```bash
cd app
flutter pub get
flutter test                 # 단위 테스트
flutter build apk --release  # Android: build/app/outputs/flutter-apk/app-release.apk
flutter build macos          # macOS (Xcode가 있는 Mac에서)
```

## 시작하기

1. 제어할 컴퓨터에서 TailRemote를 열고 표시되는 주소(예: `https://my-pc.example-tailnet.ts.net:7443`)를 복사합니다.
   - 휴대폰의 Tailscale 앱에서 컴퓨터를 탭하고 `my-pc.example-tailnet.ts.net`을 복사해도 됩니다. `https://`와 `:7443`은 자동으로 붙습니다.
   - `https://100.x.x.x`는 쓰지 마세요. 인증서는 전체 이름에만 맞습니다.
2. RemoGate → '新增電腦'(컴퓨터 추가) → 붙여넣기 → '加入'(추가).
3. '可以連線'(연결 가능)이 보이면 '連線'(연결)을 탭합니다. 연결이 안 되면 들어가서 진단을 확인합니다.

## ⚠️ 휴대폰의 Tailscale 설정 (중요)

연결이 안 될 때 원인은 대부분 컴퓨터가 아니라 휴대폰에 있습니다.

| 확인 | 방법 |
|---|---|
| **스플릿 터널링(Split tunneling)** | Tailscale 앱 → 설정 → Split tunneling. 켜져 있다면 **RemoGate가 제외되어 있지 않은지** 확인하세요. '선택한 앱만 Tailscale 사용'이라면 RemoGate를 추가하세요. 바꾼 뒤에는 최근 앱에서 RemoGate를 닫고 다시 엽니다. |
| **비공개 DNS** | Android 설정 → 네트워크 → 비공개 DNS를 '자동' 또는 '사용 안 함'으로. DNS 서버를 지정하면 컴퓨터 이름을 찾지 못합니다(RemoGate는 예비 경로로 연결하지만 휴대폰 브라우저에서는 열리지 않습니다). |
| **다른 VPN** | VPN은 한 번에 하나만 쓸 수 있습니다. 다른 VPN을 켜면 Tailscale이 꺼집니다. |
| **Tailscale 연결 여부** | Tailscale 앱에 Connected가 표시되어야 합니다. |

**진단 결과 읽는 법**

| 진단 결과 | 의미 | 해결 |
|---|---|---|
| 이 기기의 Tailscale이 연결되지 않음 | 휴대폰의 Tailscale이 꺼져 있음 | Tailscale 앱을 열고 연결 |
| 컴퓨터 이름을 못 찾지만 Tailscale은 찾음 | 휴대폰 DNS가 MagicDNS를 거치지 않음 | 앱이 자동으로 예비 경로를 사용. 근본 해결은 비공개 DNS / 다른 VPN 끄기 |
| Tailscale도 컴퓨터를 못 찾음 | RemoGate의 통신이 Tailscale을 거치지 않거나 이름이 틀림 | 위의 스플릿 터널링을 확인한 뒤 이름 확인 |
| 컴퓨터가 응답하지 않음 | 절전 중, TailRemote 미실행, 또는 Tailscale Serve 비활성 | 컴퓨터를 깨우고 TailRemote 실행 |
| 인증서 문제 | 이름이 틀렸거나 인증서가 아직 발급되지 않음 | TailRemote가 보여 주는 전체 주소 사용 |

## 연결 화면 사용법

| 동작 | 휴대폰 | 태블릿 / Mac |
|---|---|---|
| 키 바 표시 / 숨기기 | 툴바의 ⌨ | 툴바의 ⌨, Mac에서는 ⌘⇧K |
| Ctrl 한 번만 누르기 | Ctrl을 탭한 뒤 다음 키 | 동일 |
| Ctrl 고정 | 빠르게 두 번 탭(다시 탭하면 해제) | 동일 |
| 한글 입력 | 키 바 오른쪽 끝의 ⌨ → 입력 → 보내기 | 키 바의 '打字'(입력) |
| 방향키 | ✥로 떠 있는 방향키를 열고, 누르고 있으면 계속 입력 | 키 바의 방향키 |
| 연결 종료 | 툴바의 '結束連線'(연결 종료) 또는 뒤로 가기 | 동일 |

**마우스와 터치 조작**은 RemoGate의 키 바가 아니라 TailRemote 뷰어가 직접 처리합니다. 기본값은 '트랙패드 모드'입니다:

| 제스처 | 동작 |
|---|---|
| 한 손가락 드래그 | 포인터 이동 |
| 탭 | 포인터 위치에서 왼쪽 클릭 |
| 약 0.5초 길게 누른 뒤 드래그 | 왼쪽 버튼을 누른 채 드래그 |
| 두 손가락 탭 | 오른쪽 클릭 |
| 두 손가락 평행 드래그 | 확대하지 않았을 때: 원격 화면 스크롤. 확대했을 때: 화면 이동(RemoGate가 추가한 기능, 설정에서 끌 수 있음) |
| 핀치 | 확대 / 축소(휴대폰 화면에서만) |
| 세 손가락 드래그 | 확대한 상태에서 화면 이동(TailRemote 원래 동작, 그대로 사용 가능) |
| 뷰어 툴바의 'Mouse' | 화면 마우스 버튼(왼쪽, 휠, 오른쪽)을 표시하고, 트랙패드 모드와 직접 터치 모드(손가락이 닿은 곳으로 포인터 이동)를 전환 |

화면 휠: 위아래로 밀면 스크롤, 멀리 끌어서 멈춰 두면 계속 스크롤, 탭하면 가운데 클릭.

휴대폰에서는 RemoGate가 TailRemote의 마우스 버튼을 가장자리에 붙은 직사각형으로 바꿉니다. 세로로 들면 아래쪽, 가로로 들면 오른쪽 검은 여백에 두어 화면을 가리지 않습니다. '설정 › 滑鼠與觸控'(마우스와 터치, 연결 중에는 ⋯에서도 열림)에서 TailRemote 원래 버튼으로 되돌리기, 버튼이나 포인터 크게 하기, 확대 중 두 손가락 이동 끄기를 할 수 있고, 바꾸면 바로 적용됩니다.

## 명령줄 도구

Node.js 20 이상, 설치할 패키지는 없습니다.

```bash
npm test                                         # 도구 단위 테스트
npm run doctor -- my-pc.example-tailnet.ts.net   # 호스트 한 대 진단
npm run doctor -- --all --redact                 # 온라인 상태인 모든 기기 진단, 이름과 IP 가림(화면 공유 가능)
npm run check-secrets                            # commit/push 전에 토큰이나 실제 호스트 이름이 있는지 확인
```

## 프로젝트 구조

| 경로 | 내용 |
|---|---|
| `app/` | Flutter 앱(Android + macOS) |
| `app/lib/src/hosts.dart` | 주소 해석과 검증 |
| `app/lib/src/probe.dart`, `magicdns.dart`, `dns_rescue.dart` | 연결 진단과 DNS 구조 |
| `app/lib/src/ui/viewer_shell.dart` | 연결 화면 틀: 세로 / 가로 레이아웃, 툴바 |
| `app/lib/src/ui/key_pill.dart`, `key_bar.dart` | 휴대폰 키 바, 방향키, 입력 줄, 태블릿 키 바 |
| `app/lib/src/remote_input.dart` | 단축키 정의와 키 / 텍스트를 보내는 JS 브리지 |
| `tools/` | `doctor.mjs`(진단 CLI), `check-secrets.mjs`(민감 정보 검사) |
| `docs/設計.md` | 설계 문서(중국어): 프로토콜 조사, 프레임워크 비교, 아키텍처, 보안, 라이선스 |

## 라이선스

[GNU AGPL-3.0](LICENSE) (AGPL-3.0-only). 수정판을 배포할 때는 같은 라이선스로 소스 코드를 제공해야 합니다. 서드파티 구성 요소는 [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)를 참고하세요.

앱 아이콘에 쓰인 moksa 로고(`app/assets/icon/`와 각 플랫폼 아이콘 파일)는 상표이며 AGPL 적용 대상이 아닙니다. 수정판을 배포할 때는 직접 만든 아이콘으로 바꿔 주세요.
