# 포맷 확인 기록 (2026-12-01)

클로드 코드 `claude 2.1.332` 설치본, 로컬에 캐시된 공식 마켓플레이스(`claude-plugins-official`,
읽기 전용 사본)를 직접 읽고, `claude plugin --help` 계열 명령을 실제로 실행하고,
`code.claude.com` 공식 문서를 WebFetch로 직접 재확인해서 적는다. 추측·기억으로 쓴 내용은 없음.

## 1. marketplace.json

위치: 저장소 루트 `.claude-plugin/marketplace.json`.

필수: `name`(마켓플레이스 id, `plugin@marketplace` 형태로 설치 시 사용), `plugins[]`.
각 plugin 항목: `name`, `description` 필수에 가까움. `source`는 두 형태:
- **로컬/자체 호스팅**: 문자열 상대경로, 예 `"./plugins/ask-video"` — 공식 마켓도 자체 플러그인은 전부 이 형태(`agent-sdk-dev`, `claude-code-setup` 등).
- **원격**: 객체, 예 `{"source":"git-subdir","url":"...","path":"...","ref":"...","sha":"..."}` 또는 `{"source":"url","url":"..."}` / `{"source":"github","repo":"...","commit":"..."}`.

`version`/`author`/`category`/`homepage`/`keywords`/`tags`는 marketplace.json 쪽에 따로 적어도 되고(표시용, plugin.json과 완전히 동일할 필요 없음), `strict`/`lspServers`/`skills`(스킬 서브경로 override)는 LSP류·특수 케이스에만 쓰임 — 우리 5팩엔 불필요.

## 2. plugin.json

위치: `plugins/<name>/.claude-plugin/plugin.json`. `name`만 필수(케밥케이스, 정규식 `^[a-z][a-z0-9]*(-[a-z0-9]+)*$`). `version` 없으면 기본값 `0.1.0`. `commands`/`agents`는 문자열 또는 배열, 전부 `./`로 시작하는 상대경로만 허용(`../` 금지, 백슬래시 금지). `hooks`/`mcpServers`는 파일경로 문자열 또는 인라인 객체, 기본값이 각각 `./hooks/hooks.json`/`./.mcp.json`이라 기본 위치에 두면 plugin.json에 안 적어도 자동 인식됨.

## 3. SKILL.md

위치: `plugins/<name>/skills/<skill-id>/SKILL.md`. frontmatter: `name`, `description`(필수급 — 자동 트리거 문장, "Use when..." 식으로 구체적으로 써야 함), 선택: `version`, `user-invocable`(true면 `/plugin:skill-id`로 직접 호출 가능), `allowed-tools`(스킬이 쓸 수 있는 도구 제한, 예 `telegram:access`가 `Read, Write, Bash(ls *)`로 제한).

## 4. `${CLAUDE_PLUGIN_ROOT}` / `${ENV_VAR}` 치환 — 실제 사례로 확인

- `${CLAUDE_PLUGIN_ROOT}`: 플러그인 설치 경로로 치환. 예(공식 telegram `.mcp.json`): `"args": ["run", "--cwd", "${CLAUDE_PLUGIN_ROOT}", ...]`.
- `${ENV_VAR}`: **사용자 OS/세션 환경변수**로 치환 — 사용자가 chat에 키를 입력하는 게 아니라 OS에 미리 설정돼 있어야 함. 실제 확인된 예:
  - 공식 `github` 외부 플러그인 `.mcp.json`: `"headers": {"Authorization": "Bearer ${GITHUB_PERSONAL_ACCESS_TOKEN}"}` (type: `"http"`)
  - `plugin-dev` 매뉴얼 레퍼런스의 stdio 예: `"env": {"API_KEY": "${MY_API_KEY}", "DATABASE_URL": "${DB_URL}"}`
  - MCP 서버 타입은 4종(stdio/SSE/HTTP/WebSocket), 전부 env var로 토큰을 넣는 걸 "Best Practice"로 명시.
  → **결론(설치기 담당자에게)**: `packs.json`의 `requires_keys[].env` 이름으로 **Windows 사용자 환경변수**를 저장하면, 그 이름을 쓰는 `.mcp.json`의 `${이름}`이 다음 `claude` 실행(재시작) 시 그대로 치환된다. 채팅으로 키를 받으면 안 된다는 계약과 정확히 맞물림.

## 5. 자동 업데이트 — 로컬 마켓플레이스 저장소 포맷엔 없음, 하지만 **설치기 쪽(settings.json)엔 있다** (정정)

공식 마켓플레이스 저장소 전체(= 이 문서가 배포하는 `marketplace.json`/`plugin.json`)를
`auto.update|autoupdate`로 grep — **0건**. 즉 **우리가 쓰는 쪽 포맷에는
그런 필드가 없다** — 맞다.

하지만 이건 "자동 업데이트 기능 자체가 없다"는 뜻이 아니다. 자동 업데이트는
**마켓플레이스를 설치하는 쪽**(사용자의 `settings.json`)에서 켠다. 공식
문서(`code.claude.com/docs/en/plugins/loading.md`, claude-code-guide
서브에이전트가 직접 인용 확인)에 따르면:
- 대화형 세션에서 첫 메시지를 보낸 뒤 최대 10분 내 무작위 지연 후, "auto-update가
  켜진" 마켓플레이스를 전부 새로고침하고 설치된 플러그인을 디스크에 업데이트한다
  (재시작해야 적용 — `claude plugin update`의 "restart required to apply"와
  같은 제약).
- 켜고 끄는 단위는 `settings.json`의 `extraKnownMarketplaces` 아래, 그
  마켓플레이스 항목의 `autoUpdate` 불리언이다(`/plugin` → Marketplaces 탭에서도
  토글 가능).
- 기본값: Anthropic 공식 마켓플레이스는 기본 켜짐, 그 외 서드파티(우리
  `wildeconforce-packs` 포함)는 **기본 꺼짐**.
- `DISABLE_UPDATES=1` / `DISABLE_AUTOUPDATER=1` 환경변수로 전체를 끌 수 있다.

수동/스크립트 트리거(이것도 확인됨, 자동 업데이트와는 별도):
- `claude plugin marketplace update [name]` — 마켓플레이스 카탈로그를 소스에서 새로고침(안 주면 전체).
- `claude plugin update <plugin>` — 설치된 플러그인 1개를 최신으로. **"restart required to apply"**(명령 도움말 원문).
- 둘 다 `--json`/`-y`(비대화형) 지원, 마켓플레이스가 설치 커맨드 자체를 바꿔온 경우(`shownCommand.sha256`) 재확인을 요구하는 보안 장치 있음.
- `claude plugin prune` — 더는 안 쓰는 자동설치 의존성 제거.

공식 문서(`code.claude.com/docs/en/plugins/host-marketplace.md` "Turn on
auto-update" 절)를 직접 fetch해서 정확한 우선순위도 확인했다. **우선순위
(가장 먼저 설정된 것이 적용됨)**:
1. 어떤 settings 파일이든(`~/.claude/settings.json` 사용자 설정 포함 —
   "관리형(managed) 설정"만을 뜻하는 게 아니다) `extraKnownMarketplaces`
   배열 안, 그 마켓플레이스 항목의 `autoUpdate` 불리언.
2. `known_marketplaces.json`의 `autoUpdate`(= `/plugin` → Marketplaces
   토글이 쓰는 값).
3. 기본값: 공식 Anthropic 마켓플레이스는 켜짐, 그 외(우리
   `wildeconforce-packs` 포함)는 **꺼짐**.

`extraKnownMarketplaces` 항목의 정확한 스키마는 공식 문서 WebFetch로는
"배열 + `file://` URI"로 **잘못** 나왔다(문서가 스스로 "재구성한 것"이라고
밝혔음). 그래서 이 세션이 이 PC에서 `claude plugin marketplace add`를 실제로
실행해 생긴 `settings.json`을 직접 열어 확인했다 — **실제로는 마켓플레이스
이름을 키로 쓰는 객체**다:
```json
{
  "extraKnownMarketplaces": {
    "wildeconforce-packs": {
      "source": { "source": "directory", "path": "<실제 설치 경로>" },
      "autoUpdate": true
    }
  }
}
```
`claude plugin marketplace add <경로>`를 실행하면 `source`가 있는 상태로
먼저 생기고 `autoUpdate`는 없다. 거기에 `"autoUpdate": true`를 수동으로
추가한 뒤 `claude plugin list --json`이 그대로 정상 동작하는 것까지 이
세션에서 확인했다. `name` 필드는 따로 없다(바깥 키가 이름이다).

→ **설치기가 해야 할 일(중요, docs/CONTRACT.md에도 명시)**: 마켓플레이스를
추가할 때 `claude plugin marketplace add <경로>`만 실행하면 자동
업데이트는 꺼진 채로 등록된다. "연결된 팩은 자동 업데이트"를 실제로
켜려면 설치기가 사용자의 `~/.claude/settings.json`을 직접 읽고
`extraKnownMarketplaces.wildeconforce-packs` 객체에 `"autoUpdate": true`를
**병합**해서 써야 한다(다른 마켓플레이스 항목·다른 키는 보존). 이건
"관리형 설정"이 아니라 개인 사용자 설정이라 Pro/Max 개인 계정에서도
그대로 동작한다. 이 저장소의 `ask-basic` 훅(`hooks/pack-update-notice.sh`)은
업데이트를 트리거하지 않는다 — "이미 업데이트돼서 바뀌었으면 다음 세션에
알려주는" 쪽만 담당한다(CHANGELOG.md 첫 버전 줄 vs 마지막 확인 지점 비교,
평문 상태 파일).

## 6. 다른 마켓플레이스 플러그인에 대한 의존 선언 — **지원되지만 로컬엔 쓰는 예가 없다** (정정)

로컬 `plugin-dev` 스킬 레퍼런스 파일들을 grep하면 `dependencies` 필드를 쓰는
예시가 안 보인다(= "이 저장소 안에 예시가 없다"는 사실은 맞음). 하지만 공식
문서(`code.claude.com/docs/en/plugins/dependencies.md`, claude-code-guide
서브에이전트가 직접 인용 확인)에는 분명히 있다:
- `plugin.json`에 `dependencies` 배열(바로 이름 문자열, 또는
  `{"name":"...", "version":"~2.1.0"}` 형태) — 설치/업데이트 시 자동 설치됨.
- 크로스 마켓플레이스 의존(`name@marketplace-name` 형식)은 **루트
  마켓플레이스의 `allowCrossMarketplaceDependenciesOn`에 그 마켓플레이스
  이름이 허용 목록으로 있어야** 동작한다.

→ 결론: "없는 기능"이 아니라 "이번에 일부러 안 쓴 기능"이다. 우리 5개
팩은 **서로 완전히 독립적으로 설치/삭제 가능해야 한다**(하나만 설치해도
완전히 동작)는 요구사항과, `allowCrossMarketplaceDependenciesOn` 설정까지
설치기가 추가로 관리해야 하는 복잡성을 피하려고 `dependencies` 필드를 쓰지
않았다. Anthropic 공식 docx/xlsx/pptx/pdf 스킬을 설치해줄까 제안하는 기능도
같은 이유로 `dependencies` 선언이 아니라 **`pack-manager` 스킬이 안내
문구로 `claude plugin marketplace add claude-plugins-official` +
`claude plugin install pdf@claude-plugins-official` 같은 명령을 사용자에게
제시**하는 방식으로만 구현했다(라이선스 문제로 그 콘텐츠를 우리가 복사하지
않는 이유와도 일치).

## 7. `claude plugin validate` — 실제 존재, 실행 결과

```
claude plugin validate <path> [--json] [--strict] [--profile directory]
```
"플러그인 또는 마켓플레이스 매니페스트, 혹은 디렉터리 안의 skills/agents/commands를 검증." `--strict`는 경고도 실패로 처리(배포 전 CI용), `--profile directory`는 마켓플레이스 제출 기준(README 누락 등)까지 추가 검사. 이 저장소의 마켓플레이스와 5개 플러그인 전부에 대해 격리 설정으로 실행한 결과는 `docs/CONTRACT.md`의 "검증 결과" 절 참고.

## 8. 마켓플레이스를 브랜치/ref에 고정하는 문법 — 2차 보안점검 1.1(다)/6.3 "확인 필요" 해소

`code.claude.com/docs/en/plugins/host-marketplace`와
`code.claude.com/docs/en/plugins/cli-reference`를 WebFetch로 직접 열어
확인(확인일: 2026-12-01). `claude plugin marketplace add --help`는 이
세션에서 실행했을 때 일반 CLI 도움말로 흘러서 서브커맨드 전용 출력을
얻지 못했다 — 아래는 **공식 문서 원문 확인**이 근거다.

- `claude plugin marketplace add <source>`의 `<source>`가 GitHub 저장소
  형태(`owner/repo`)일 때: **`owner/repo#ref`** 또는 **`owner/repo@ref`**
  둘 다 브랜치나 태그에 고정한다. `ref`를 안 쓰면 그 저장소의 기본
  브랜치를 따라간다(고정 없음 — 2차 점검 1.1이 치명으로 지적한 바로 그
  상태).
  - 공식 문서 "Host and maintain a marketplace" 원문: "To pin a branch or
    tag of a GitHub or git-URL marketplace, tell users to append `#<ref>`,
    as in `your-org/your-marketplace#stable`."
  - CLI 레퍼런스의 `<source>` 표: `owner/repo`, `owner/repo#ref`, 또는
    `owner/repo@ref` → source type `github` → "Clones the GitHub
    repository, pinned to `ref` when given."
- 같은 문서가 안내하는 운영 방식("Run release channels")은 **스테이블/
  최신 두 마켓플레이스를 따로 호스팅**하는 것이지만, 우리는 마켓플레이스
  하나(`wildeconforce-packs`)를 쓰고 **브랜치로만** 나눈다(`main`
  개발 / `stable` 배포) — 이 경우 설치기는 그냥
  `wildeconforce/claude-packs#stable`로 추가하면 된다. 플러그인 엔트리의
  `ref`/`sha` 필드(마켓플레이스 전체가 아니라 플러그인 1개를 고정하는
  용도)는 우리 플러그인들이 전부 로컬 상대경로 소스(`"./plugins/<name>"`)라
  해당하지 않는다 — 전체가 마켓플레이스 체크아웃 안에서 같이 움직인다.
- 비공개 저장소에서도 이 `#ref` 문법이 그대로 동작하는지(= `owner/repo#ref`
  형태로 비공개 저장소를 clone)는 문서상 당연히 될 것으로 보이나(같은 문서의
  "Grant access to a private marketplace" 절이 비공개 저장소의 git 인증
  방법만 다루고 `#ref` 형태 자체를 막는다는 언급은 없음) 이 세션이 실제
  `git clone`까지 실행해서 확인하지는 못했다(계약상 금지 — 8번 "미검증"
  참고).

## 9. Bash 허용 규칙 문법 — `Bash(cmd *)` 공백형과 `Bash(cmd:*)` 콜론형은 동일

`code.claude.com/docs/en/permissions`를 WebFetch로 직접 확인(확인일
2026-12-01). `tests/check-packs.ps1`의 allowed-tools 정책 검사를 설계하기
위해 확인한 내용:

- "The `:*` suffix is an equivalent way to write a trailing wildcard, so
  `Bash(ls:*)` matches the same commands as `Bash(ls *)`." — 즉
  **`Bash(ffmpeg *)`와 `Bash(ffmpeg:*)`는 완전히 같은 규칙**이다. 이
  저장소는 공식 `plugin-dev` 스킬의 문서(`Bash(git:*)` 식)와 맞춰 콜론형을
  기본으로 쓰지만, 공식 외부 플러그인(telegram/discord의 `access`/
  `configure` 스킬)은 공백형(`Bash(ls *)`)을 실제로 쓰고 있어 둘 다
  유효하다 — `check-packs.ps1`의 정규식은 두 표기를 모두 잡는다.
- "A `*` at the end, with a space before it, also matches the bare
  command." — `Bash(claude plugin list:*)`는 `claude plugin list`와
  `claude plugin list --json` 둘 다 허용한다(따로 `Bash(claude plugin
  list)` 규칙을 더 둘 필요 없음).
- "Put the `*` after the subcommand... `Bash(git * main)` matches every
  git subcommand" — 중간에 `*`를 두면 "그 자리에 올 수 있는 임의의
  내용"으로 넓게 풀린다는 경고라서, 이 저장소의 `emergency-stop` 처럼
  "이 파일 하나만 실행"이 목적인 규칙에는 중간 `*`를 함부로 쓰지 않고
  고정 스크립트 이름(`ask-stop.cmd`)을 양쪽에서 감싸는 형태
  (`Bash(*ask-stop.cmd*)`)로 최소화했다. 셸 연산자(`&&`, `;`, `|` 등)로
  이어진 복합 명령은 **각 조각이 전부** 허용 규칙과 맞아야 승인 없이
  돌아간다는 것도 같은 문서에서 확인(`Bash(safe-cmd *)`가 `safe-cmd &&
  other-cmd`를 허용하지 않는다는 예시).
