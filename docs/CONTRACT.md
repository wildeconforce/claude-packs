# 설치기(installer) 담당 에이전트용 계약 문서

이 문서 하나로 `_agentkit`(에이전트 스타터팩 v2 설치기) 쪽에서 알아야 할 전부를 정리한다.
포맷 사실 확인(왜 이렇게 했는지)은 `docs/FORMAT-NOTES.md` 참고.

## 1. 마켓플레이스

- 이름: **`wildeconforce-packs`** (`.claude-plugin/marketplace.json`의 `name`)
- 추가 명령: `claude plugin marketplace add <이 저장소 경로 또는 git URL>`
- 새로고침: `claude plugin marketplace update wildeconforce-packs`

## 2. 플러그인(팩) id — 이름 바꾸지 말 것

| plugin id | 설치 명령 | packs.json id |
|---|---|---|
| `ask-basic` | `claude plugin install ask-basic@wildeconforce-packs` | `basic` (default:true) |
| `ask-video` | `claude plugin install ask-video@wildeconforce-packs` | `video` |
| `ask-shopping-shorts` | `claude plugin install ask-shopping-shorts@wildeconforce-packs` | `shopping` |
| `ask-coupang-partners` | `claude plugin install ask-coupang-partners@wildeconforce-packs` | `coupang` |
| `ask-web-design` | `claude plugin install ask-web-design@wildeconforce-packs` | `web` |

삭제: `claude plugin uninstall <plugin-id>`. 설치 목록 확인: `claude plugin list --json`.
**설치/삭제 후 재시작이 필요하다** (`claude plugin update`/`install` 도움말 원문 — 적용엔 재시작 필요). 설치기 UI에 반드시 안내.

## 3. packs.json 스키마 (저장소 루트, 설치기가 읽는 카탈로그)

```json
{
  "id": "video",
  "plugin": "ask-video",
  "name": "영상 제작",
  "desc": "한 줄 설명",
  "default": false,
  "requires_keys": [
    {"env": "ELEVENLABS_API_KEY", "label": "...", "how_to_get": "...", "optional": true}
  ],
  "external_tools": [
    {"winget": "Gyan.FFmpeg", "check": "ffmpeg"}
  ]
}
```

- `id`: 설치기 체크 화면이 쓰는 내부 식별자(= packs.json 전용, plugin id와 다름).
- `plugin`: 위 표의 marketplace plugin 이름. 정확히 일치해야 설치 명령을 만들 수 있음.
- `default`: `ask-basic`만 `true`. 나머지는 사용자가 체크해야 설치.
- `requires_keys[].env`: 설치기가 **Windows 사용자 환경변수**로 저장해야 하는 이름(아래 4번).
  모든 키가 `optional:true` — 키 없이도 팩이 동작해야 한다(윈도우 내장 TTS, 수동 쿠팡 링크 등으로 대체).
- `external_tools[].winget`: 설치기가 winget으로 설치할 패키지 id. `.check`는 PATH에서 확인할 실행파일 이름.

현재 값(이 저장소 `packs.json` 그대로):
- `ask-video`: `ELEVENLABS_API_KEY`(선택, 없으면 윈도우 내장 TTS로 대체) / winget `Gyan.FFmpeg`
- `ask-shopping-shorts`: `ELEVENLABS_API_KEY`(선택) / winget `Gyan.FFmpeg`
- `ask-coupang-partners`: `COUPANG_ACCESS_KEY`, `COUPANG_SECRET_KEY`(둘 다 선택 — **발급 자체가 누적 매출 15만원 이상 + 채널 심사 최종승인 후에만 가능**하므로 대부분 사용자는 발급 못 받는 게 정상. 그 전까지는 스킬이 쿠팡파트너스 사이트에서 수동으로 링크 만드는 절차를 안내함)
- `ask-basic`, `ask-web-design`: 키/외부도구 없음

## 4. 키 저장 방식 — `${ENV_VAR}` 확장 (실측 확인됨, FORMAT-NOTES.md §4)

- 설치기는 `requires_keys[].env` 이름으로 **Windows 사용자 환경변수**(`setx` 또는 .NET `Environment.SetEnvironmentVariable(... , User)`)를 저장한다. **절대 채팅/텔레그램으로 키를 받지 않는다** — pack-manager 스킬이 그렇게 안내함(아래 6번).
- 우리 쪽 5개 팩은 **현재 버전엔 자체 `.mcp.json`이 없다**(공식 마켓에 Figma/Vercel 같은 "검증된 고정 URL"이 로컬에 없어서 억지로 만들지 않음 — FORMAT-NOTES.md §5 "MCP: only official remote servers if verifiable" 조건을 못 만족하면 만들지 말라는 계약 그대로 따름). 저장된 키는 SKILL.md 안의 안내문이 `$env:ELEVENLABS_API_KEY` 식으로 직접 읽어 PowerShell/REST 호출 예시를 보여주는 데 쓰인다. 나중에 실제 공식 MCP 서버가 검증되면 그 플러그인의 `.mcp.json`에 `"env": {"API_KEY": "${ELEVENLABS_API_KEY}"}` 식으로 바로 연결하면 된다(이름을 지금부터 고정해 둔 이유).
- 설치기가 키를 바꾸거나 입력받는 화면은 "팩 화면"이라고 부른다. 키가 필요한 팩을 설치했는데 키가 비어 있으면, pack-manager 스킬은 "설치기의 팩 화면을 다시 실행해서 키를 넣어 달라"고만 안내하고 자기가 값을 받으려 하지 않는다.

## 5. 비상 정지(STOP 플래그) 계약

- 경로: **`%LOCALAPPDATA%\AgentStarterKit\STOP`** (파일 존재 여부만 의미 있음, 내용은 사람이 읽을 메모 — 정지 이유 + 시각, 1줄이면 충분).
- 런처(`start-agent.cmd`)가 에이전트를 실행하기 **직전에** 이 파일이 있는지 확인한다. **있으면 실행하지 않고 조용히 종료**(또는 트레이/로그에 "정지 상태" 1줄만 남김) — 재부팅/시작프로그램으로 다시 켜져도 이 파일이 있는 한 계속 안 켜져야 한다.
- `ask-basic`의 `emergency-stop` 스킬이 하는 일:
  - 정지: 폴더가 없으면 만들고(`mkdir %LOCALAPPDATA%\AgentStarterKit`), `STOP` 파일에 정지 이유 + 타임스탬프를 적고, 사용자에게 "다시 켜려면 '재개해줘'라고 말하거나 이 파일을 지우세요: %LOCALAPPDATA%\AgentStarterKit\STOP" 안내.
  - 재개: `STOP` 파일이 있으면 지우고, 없으면 "이미 정지 상태가 아님" 안내.
  - **주의**: 이 스킬은 지금 실행 중인 세션 자체를 죽이지 않는다(= 지금 대화는 그대로 끝까지 응답). 효과는 "다음 자동 시작부터" 적용된다 — 사람이 지금 당장 끄고 싶다면 안내문에 "지금 끄려면 이 터미널/트레이 아이콘을 직접 닫으세요"도 같이 표시한다.
- 설치기 쪽 구현 책임: `start-agent.cmd`가 위 체크를 넣는 것. 이 저장소는 스킬만 만들고 런처 코드는 건드리지 않는다.

## 6. 자동 업데이트 — **정정: Claude Code에 내장 기능이 실제로 있다**

(최초 조사에서 "포맷 자체엔 자동 업데이트가 없다"고 적었던 것은 로컬
마켓플레이스 저장소 쪽 포맷에 대해서만 맞는 말이었다. `code.claude.com/
docs/en/plugins/host-marketplace.md`의 "Turn on auto-update" 절을 직접
WebFetch로 인용·확인한 결과, Claude Code 자체에 백그라운드 자동
업데이트가 있고, 그걸 켜는 스위치는 "설치기가 사용자의 설정 파일에
직접 써야 하는 값"이다. 설치기가 직접 폴링 스크립트를 만들 필요가
없다 — Claude Code가 이미 한다.)

**공식 동작**: 대화형 세션에서 사용자가 첫 메시지를 보낸 뒤 최대 10분
무작위 지연 후, "auto-update가 켜진" 마켓플레이스를 전부 새로고침하고
설치된 플러그인을 디스크에 업데이트한다(반영에는 재시작 또는
`/reload-plugins` 필요). 켜고 끄는 우선순위:
1. 어떤 settings 파일이든(사용자 설정 포함) `extraKnownMarketplaces`
   배열, 해당 마켓플레이스 항목의 `autoUpdate` 불리언.
2. `known_marketplaces.json`의 `autoUpdate`(`/plugin`→Marketplaces 토글이
   쓰는 값).
3. 기본값: 서드파티 마켓플레이스(우리 포함)는 **기본 꺼짐**.

**설치기가 해야 할 일(1회, 설치 시점) — 스키마는 문서 재구성이 아니라 이 PC에서
`claude plugin marketplace add`를 실제로 실행해서 생긴 `settings.json`을 직접
눈으로 확인한 결과다(공식 문서 WebFetch가 추정한 배열+`file://` 형태는 틀렸다
— 실제로는 아래처럼 **마켓플레이스 이름을 키로 쓰는 객체**다)**:

```json
{
  "extraKnownMarketplaces": {
    "wildeconforce-packs": {
      "source": { "source": "directory", "path": "<이 마켓플레이스의 실제 설치 경로>" },
      "autoUpdate": true
    }
  }
}
```

(`claude plugin marketplace add <경로>`를 실행하면 `source`/`path`가 있는
상태로 먼저 생기고, `autoUpdate` 키는 없다 — 설치기가 그 뒤에 같은 객체에
`"autoUpdate": true`를 **추가**해야 한다. 이 추가 후에도 `claude plugin list`가
정상 동작하는 것까지 이 세션에서 직접 확인했다.) 설치기는 마켓플레이스를 추가한
뒤 `%USERPROFILE%\.claude\settings.json`을 읽고(없으면 생성), 위 모양으로
**병합**(기존 키·다른 마켓플레이스 항목은 보존, `wildeconforce-packs` 객체에만
`autoUpdate: true` 추가/갱신)한다.
- `source`가 git/url인 경우의 정확한 하위 필드(예: `{"source":"url","url":"..."}`)는
  이번 세션에서 로컬 디렉터리 경로로만 테스트했라 미확인 — 로컬 경로일 때의
  `{"source":"directory","path":"..."}` 형태만 실측했다.
- JSON 쓰기는 **UTF-8, BOM 없이**(PowerShell 5.1 `-Encoding utf8`은 BOM을
  붙임 — 이 프로젝트의 다른 스크립트에서 이미 겪은 문제, 같은 헬퍼 재사용).
- 그 이후로는 설치기가 더 할 일이 없다 — Claude Code가 백그라운드로
  갱신한다. 설치기가 직접 Task Scheduler로 `claude plugin update`를
  폴링하는 건 **불필요**(이전 조사에서 잘못 권고했던 부분, 삭제).

**알림(이 저장소 책임, 변경 없음)**: `ask-basic/hooks/hooks.json`의
`SessionStart` 훅(실제 스크립트 경로: `hooks/pack-update-notice.sh`,
`scripts/` 서브폴더 아님)이 매 세션 시작 때 형제 팩 폴더들
(`${CLAUDE_PLUGIN_ROOT}/../*`, 즉 마켓플레이스 루트의 `plugins/*/`)의
`CHANGELOG.md` 맨 위 `## ` 줄을 `~/.claude/wildeconforce-packs-lastseen.txt`
(평문, 한 줄에 `플러그인이름:버전줄`)와 비교해서, 달라진 팩이 있으면
표준출력으로 "무엇이 바뀌었는지" 찍는다(exit 0, stdout은 트랜스크립트에
표시됨 — 공식 hook-development 레퍼런스로 확인). **이 훅은 업데이트를
일으키지 않는다** — 위 자동 업데이트가 실제로 파일을 갱신해 놓은 뒤에야
이 훅이 그 변화를 알아챈다.
- 검증한 전제: 마켓플레이스 소스가 전부 `"./plugins/<name>"`(로컬
  상대경로) 형태라, 설치 후에도 디스크 구조가 `<마켓플레이스 루트>/
  plugins/<name>/`로 유지된다(공식 문서의 "relative-path 플러그인은
  마켓플레이스 폴더 안에서 그 자리 그대로(in place) 로드되고 복사되지
  않는다" 설명과 일치, FORMAT-NOTES.md 참고). **격리 테스트에서 실제로
  확인함**(아래 7번) — `${CLAUDE_PLUGIN_ROOT}/../..`가 마켓플레이스 루트,
  `${CLAUDE_PLUGIN_ROOT}/..`가 `plugins/` 폴더로 정확히 일치했다.

## 7. 검증 결과 (이 PC, `CLAUDE_CONFIG_DIR`를 스크래치 폴더로 돌려 Jack의 실제 `~/.claude` 전혀 안 건드림)

- `claude plugin marketplace add "<이 저장소 경로>"` → `outcome:"ok"`.
- `claude plugin install <id>@wildeconforce-packs -y --json` 5개 전부 `outcome:"ok"`.
- `claude plugin list --json` → 5개 전부 `"enabled": true`, `"readFromFolder"`가
  각 플러그인의 실제 경로(`...\_claude-packs\plugins\<name>`)를 그대로 가리킴
  — **6번의 "로컬 상대경로 플러그인은 그 자리에서 그대로 로드된다" 전제가 사실로
  확인됨.**
- `claude plugin validate`를 마켓플레이스 1개 + 플러그인 5개(총 6회) 실행 →
  **전부 `"success": true`, `errors: []`.** 경고 2종류만 나왔고 전부 처리함:
  - `hooks.SessionStart`의 `bash ${CLAUDE_PLUGIN_ROOT}/...` 가 인용부호 없어서
    경로에 공백이 있으면 깨질 수 있다는 경고 → `hooks/hooks.json`을
    `bash "${CLAUDE_PLUGIN_ROOT}/hooks/pack-update-notice.sh"`로 고쳐서 해소.
  - 5개 플러그인 모두 `ICON_MISSING`(아이콘 없음, 경고일 뿐 차단 아님) — 아이콘
    이미지 파일이 없어서 그대로 남김(의도적으로 손대지 않음, 아래 "안 한 일" 참고).
  - "README에 마켓플레이스 설치 한 줄이 없다"는 advice(경고보다 약한 안내) —
    `/plugin install <name> --marketplace <owner>/<repo>` 형태인데 아직 GitHub에
    올리지 않아 `<owner>/<repo>`를 채울 수 없다. 공개(push) 이후 README에 추가
    권장.
- `~/.claude/settings.json`의 `extraKnownMarketplaces.wildeconforce-packs`에
  `"autoUpdate": true`를 수동으로 추가한 뒤에도 `claude plugin list --json`이
  정상 동작함을 확인(JSON이 깨지거나 거부되지 않음) — 위 6번 스키마의 근거.
- `tests/check-packs.ps1` 최종 실행: **전부 통과**(JSON 8개, Markdown 25개,
  SKILL.md 12개, marketplace/packs.json 정합성, 비밀값·개인정보 패턴 전부 OK).
- **안 한 일(계약상 금지 범위)**: `claude auth login` 브라우저 로그인, 실제
  GitHub/원격 `claude plugin marketplace add`(git clone 수반), winget 설치,
  유료 API 호출 — 전부 실행하지 않음. 아이콘 이미지는 만들지 않음(ponytail:
  요청 안 받은 걸 새로 만들지 않음, 경고일 뿐 설치를 막지 않으므로).

## 8. 미검증 (설치기 에이전트가 실제 설치 후 다시 확인해야 함)

- `${CLAUDE_PLUGIN_ROOT}/..`에서 형제 팩 폴더가 보이는 것은 **이 세션에서 격리
  설치로 직접 확인됨**(7번 참고, `readFromFolder`가 그대로 증명). 다만 `extraKnownMarketplaces`를
  **원격 git 소스**로 추가했을 때도 같은 디렉터리 구조가 유지되는지는 로컬 경로로만
  테스트했으므로 추가 확인이 필요하다(비공개 GitHub 저장소로 옮긴 뒤 재확인).
- SessionStart 훅이 Windows에서 `bash`로 잘 실행되는지 — `hooks.json`의 명령이 `bash ${CLAUDE_PLUGIN_ROOT}/hooks/pack-update-notice.sh`라서 `bash.exe`가 PATH에 있어야 한다. `_agentkit` 설치기가 Git for Windows를 먼저 설치하므로 보통은 보장되지만, ask-basic 팩만 단독으로 깐(Git 없는) PC에서 `bash`를 못 찾으면 어떻게 되는지(훅 실행 자체가 조용히 실패하고 세션은 정상 진행되는지, 아니면 에러가 보이는지)는 **이번 세션이 실제로 확인하지 못했다** — 훅 스크립트 안의 `set -uo pipefail`·`|| exit 0` 가드는 스크립트가 일단 실행된 뒤의 방어일 뿐, "bash 자체가 없는" 경우는 막지 못한다. 클린 PC 재시험 때 Git 없이 ask-basic만 설치해서 세션이 멈추지 않는지 확인 필요.
- 로그인 필요한 동작(`claude auth login`, 실제 `claude plugin marketplace add`가 git clone을 수반하는 원격 설치 등)은 이번 세션에서 실행하지 않았다(계약상 금지 — Jack의 실제 `.claude` 설정을 건드리지 않기 위해 격리 config에서만 로컬 경로로 테스트함).
