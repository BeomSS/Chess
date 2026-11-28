# Chess App Store & Google Play 제출 키트 (복붙용)

> 모든 스토어 문구는 App Store Connect에서 차단되는 특수 기호(Dingbats, 화살표, 이모지 등)를 사전 제거하고 안전한 일반 문자(`-`, `&`, `/`, `·`)로 정제했습니다.

---

## 1. 앱 기본 정보 (공통)

| 항목 | 값 |
| :--- | :--- |
| **Bundle ID / Application ID** | `com.beom.chess` |
| **SKU** | `com.beom.chess.ios` |
| **버전** | `1.0.0` (Build `1`) |
| **기본 카테고리** | 게임 > 보드 (Games > Board) |
| **보조 카테고리** | 게임 > 전략 (Games > Strategy) |
| **연령 등급** | 4+ (iOS) / 전체이용가 Everyone (Android) |
| **가격** | 무료 (Free, 인앱 결제 없음, 광고 없음) |
| **저작권 (Copyright)** | `2026 Beom` |
| **지원 URL (GitHub Pages 예시)** | `https://<github-username>.github.io/<repo-name>/support.html` |
| **개인정보 처리방침 URL** | `https://<github-username>.github.io/<repo-name>/privacy_policy.html` |

---

## 2. App Store Connect — 한국어 (ko)

- **앱 이름 (<=30자, 14자)**:
  ```
  클래식 체스 - 오프라인 AI
  ```
  *(홈 화면 표시 이름은 `InfoPlist.strings`의 `체스`로 별도 표시됩니다.)*

- **부제 / Subtitle (<=30자, 22자)**:
  ```
  4단계 AI & 근거리 Wi-Fi 2인 대전
  ```

- **프로모션 텍스트 / Promotional Text (<=170자, 118자)**:
  ```
  인터넷 없이 비행기 모드에서도 즐기는 정통 3D 체스! 초급부터 전문가까지 4단계 오프라인 AI, 한 기기 로컬 2인 대전, 그리고 같은 Wi-Fi와 핫스팟에서 바로 붙는 근거리 2인 대전을 지금 경험해 보세요.
  ```

- **키워드 / Keywords (<=100자, 78자, 쉼표 구분·중복 제거)**:
  ```
  체스,chess,보드게임,전략,오프라인,AI,2인용,로컬,와이파이,멀티,기보,복기,체크메이트,두뇌,클래식,탁상,무료
  ```

- **상세 설명 / Description (<=4,000자)**:
  ```
  군더더기 없이 몰입에 집중한 정통 클래식 체스.
  모던 슬레이트 & 크림 디자인과 입체 3D 기물, 빠른 순수 자체 AI 엔진으로 언제 어디서나 완성도 높은 체스를 즐겨보세요.

  [주요 기능]

  1. 100% 오프라인 4단계 AI 대전
  - 초급, 중급, 고급, 전문가 4단계 난이도 지원
  - 클래식 오프닝 정석(이탈리안, 루이 로페즈, 시실리안, 퀸즈 갬빗 등)과 정교한 수읽기 엔진 탑재
  - 백 / 흑 / 무작위 진영 선택, 힌트 추천, 무르기, 자동 저장 및 이어하기, 난이도별 승·무·패 전적 관리
  - 비행기 모드와 오프라인 환경에서도 광고나 서버 지연 없이 쾌적하게 플레이

  2. 로컬 2인 & 서버 없는 근거리 Wi-Fi 2인 대전
  - 로컬 2인 대전: 한 기기에서 친구·가족과 번갈아 플레이 (수동/자동 보드 회전 지원)
  - 근거리 Wi-Fi / 핫스팟 2인 대전: 외부 서버나 로그인 없이 같은 Wi-Fi 또는 개인용 핫스팟에 연결된 두 기기(iOS & Android)가 직접 연결되어 실시간 대국
  - 자동 방 탐색 및 IP:포트 직접 연결 백업, 상호 동의 무르기, 무승부 제안, 기권, 재대국 선후공 자동 교대 지원

  3. FIDE 정식 체스 규칙 & 맞춤형 대국 설정
  - 캐슬링, 앙파상, 폰 승진(퀸/룩/비숍/나이트), 체크메이트, 스테일메이트, 기물 부족, 3회 동형 반복, 50수 규칙 완벽 구현
  - 피셔(Fischer) 체스 시계 프리셋(3+2, 5+0, 10+0, 15+10) 및 기본 시간·수당 추가 시간 커스텀
  - 무르기 횟수 제한 설정 (무제한 / 3회 / 1회 / 금지)
  - 대국 종료 후 수순 슬라이더로 처음부터 끝까지 기보 복기 지원

  4. 눈이 편안한 모던 디자인 & 섬세한 손맛
  - 라이트 크림 / 다크 슬레이트 / 시스템 테마 전환 지원
  - 입체 음영과 광택이 살아있는 3D 스턴턴 기물 렌더링
  - 탭 및 드래그 이동, 합법 수 가이드, 체크 경고 헤일로, 잡은 기물 & 기물 우세 표시
  - 기물 이동, 잡기, 캐슬링, 체크, 승진에 맞춘 자체 효과음과 진동 피드백
  ```

- **새로운 기능 / What's New**:
  ```
  클래식 체스 1.0 첫 출시!
  - 4단계 오프라인 AI 대전 (자동 저장, 이어하기, 힌트, 난이도별 전적)
  - 한 기기 로컬 2인 대전 및 서버 없는 근거리 Wi-Fi / 핫스팟 2인 대전
  - FIDE 정식 규칙, 피셔 체스 시계, 대국 후 기보 복기 지원
  - 모던 슬레이트 & 크림 디자인 (라이트 / 다크 모드)
  ```

---

## 3. App Store Connect — English (en-US)

- **App Name (<=30 chars, 29 chars)**:
  ```
  Classic Chess - Offline AI 2P
  ```
  *(Home screen display name stays `Chess` via `InfoPlist.strings`.)*

- **Subtitle (<=30 chars, 28 chars)**:
  ```
  4-Tier AI & Nearby Wi-Fi 2P
  ```

- **Promotional Text (<=170 chars, 154 chars)**:
  ```
  Play refined 3D classic chess completely offline! Challenge a 4-tier AI engine, pass-and-play on one device, or battle nearby friends over Wi-Fi or Hotspot.
  ```

- **Keywords (<=100 chars, 94 chars)**:
  ```
  chess,board,strategy,offline,ai,multiplayer,wifi,lan,2player,fide,clock,checkmate,puzzle,table
  ```

- **Description (<=4,000 chars)**:
  ```
  Classic Chess, thoughtfully crafted for distraction-free focus.
  Featuring a refined Modern Slate & Cream interface, tactile 3D Staunton pieces, and a responsive pure on-device chess engine, you can enjoy crisp chess matches anywhere - even in Airplane Mode.

  [Key Features]

  1. 100% Offline 4-Tier AI Engine
  - Four balanced difficulty levels: Beginner, Intermediate, Advanced, and Expert
  - Classical opening repertoire (Italian, Ruy Lopez, Sicilian, Queen's Gambit, and more) with sharp tactical search
  - Play as White, Black, or Random with Hints, Undo, automatic match resume, and per-difficulty win/draw/loss statistics
  - Zero ads, zero accounts, and zero internet dependency

  2. Local 2-Player & Serverless Nearby Wi-Fi 2P
  - Local 2P: Pass-and-play on a single device with manual or automatic board flipping
  - Nearby Wi-Fi / Personal Hotspot 2P: Connect two devices (iOS & Android) directly over the same Wi-Fi or Hotspot with no external server
  - Auto room discovery plus Direct IP:Port backup, mutual undo requests, draw offers, resignation, and alternating rematch colors

  3. Complete FIDE Rules & Customizable Clock
  - Full support for castling, en passant, pawn promotion (Queen, Rook, Bishop, Knight), checkmate, stalemate, insufficient material, threefold repetition, and the 50-move rule
  - Fischer Chess Clock presets (3+2, 5+0, 10+0, 15+10) plus custom base time and per-move increment
  - Configurable undo limits (Unlimited / 3x / 1x / Off)
  - Post-game move-by-move replay scrubber with Standard Algebraic Notation (SAN)

  4. Modern Slate & Cream Design
  - Switch seamlessly between Light Cream, Dark Slate, and System themes
  - Sculpted 3D pieces with smooth animations, tap & drag controls, legal-move dots, and check halo alerts
  - Custom wooden move, capture, castling, check, and promotion sound effects with subtle haptic feedback
  ```

- **What's New**:
  ```
  Welcome to Classic Chess 1.0!
  - 4-tier offline AI engine with auto-save, hints, and win/draw/loss stats
  - Local 2-player mode and serverless Nearby Wi-Fi / Hotspot 2P multiplayer
  - Complete FIDE rules, Fischer chess clock, and post-game move replay
  - Modern Slate & Cream theme with Light & Dark Slate modes
  ```

---

## 4. Google Play Console 추가 문구

- **한국어 짧은 설명 (<=80자, 57자)**:
  ```
  비행기 모드 지원 4단계 오프라인 AI & 근거리 Wi-Fi 2인 클래식 3D 체스. 광고 없이 깔끔하게!
  ```
- **English Short Description (<=80 chars, 75 chars)**:
  ```
  Offline 4-tier AI, local 2P & nearby Wi-Fi classic 3D chess. Clean, no ads.
  ```
- **Google Play 데이터 보안 (Data Safety)**:
  - 사용자 데이터 수집 여부: **아니요 (No)**
  - 제3자와 데이터 공유 여부: **아니요 (No)**

---

## 5. App Store Connect — 앱 개인정보 보호 (App Privacy) 설문 답변

`ios/Runner/PrivacyInfo.xcprivacy` 선언(`NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`, `UserDefaults CA92.1`)과 100% 일치합니다.

- **귀사 또는 타사 파트너가 이 앱에서 데이터를 수집합니까?**
  - **아니요, 이 앱에서 데이터를 수집하지 않습니다. (No, we do not collect data from this app.)**
- **수출 규정 (Export Compliance)**:
  - `Info.plist`에 `ITSAppUsesNonExemptEncryption = false` 설정 완료 (제출 시 추가 암호화 서류 면제).

---

## 6. 앱 심사 정보 (App Review Notes)

### English (App Store Connect Review Notes 권장)
```
1. No Account / 100% Offline Core Gameplay
- No sign-in or account creation is required. All AI matches, Local 2-Player matches, settings, statistics, and saved games run completely offline on the device.

2. Local Network Permission (NSLocalNetworkUsageDescription / _chess._tcp)
- Local network permission is used strictly for the optional "Nearby 2P" mode so two devices on the same Wi-Fi network or Personal Hotspot can discover each other via Bonjour (_chess._tcp) and play a direct serverless LAN WebSocket chess match.
- How to test:
  a) Select "Nearby 2P" on the Home screen.
  b) On Device A, tap "Create Room (Host)" -> "Open Room & Wait".
  c) On Device B (same Wi-Fi or Hotspot), tap "Join Nearby Room (Guest)" and join the discovered room (or enter the displayed Direct IP:Port address).
- No data is sent to any external server.
```

### 한국어 참고용
```
1. 로그인 불필요 및 100% 오프라인 핵심 동작
- 별도의 로그인/회원가입 없이 앱 실행 즉시 AI 대전, 로컬 2인 대전, 설정, 전적, 이어하기 등 모든 기능을 오프라인으로 테스트할 수 있습니다.

2. 로컬 네트워크 권한 (NSLocalNetworkUsageDescription / _chess._tcp) 사용 사유 및 테스트 방법
- 홈 화면의 '근거리 2인' 탭에서 외부 서버 없이 같은 Wi-Fi 또는 핫스팟에 연결된 두 기기를 Bonjour(_chess._tcp)로 자동 탐색하고 로컬 WebSocket으로 실시간 2인 체스 대전을 진행하기 위해서만 사용됩니다.
- 테스트 방법: 기기 A에서 '방 만들기(호스트)'로 방을 연 뒤, 같은 Wi-Fi의 기기 B에서 '주변 방 참가하기(게스트)' 목록을 선택하거나 표시된 IP:포트로 연결합니다.
```
