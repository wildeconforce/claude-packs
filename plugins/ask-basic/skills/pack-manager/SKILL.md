---
name: pack-manager
description: 사용 가능한 목적별 작업 팩(영상 제작, 쇼핑 쇼츠, 쿠팡 파트너스, 웹 디자인 등) 목록을 보여주고 설치·삭제한다. 사용자가 "팩 뭐 있어", "무슨 기능 추가할 수 있어", "영상 팩 설치해줘", "쿠팡 파트너스 팩 깔아줘", "팩 지워줘" 처럼 물을 때 사용한다.
user-invocable: true
allowed-tools:
  - Read
  - Bash(claude plugin *)
  - Glob
---

# 팩 관리 (경로 스킬)

이 스킬은 "에이전트 스타터팩" 마켓플레이스(`wildeconforce-packs`)에서 제공하는
목적별 작업 팩을 조회·설치·삭제한다. **키 입력은 이 스킬이 하지 않는다** — 채팅
(텔레그램 포함)으로 API 키를 받으면 모델 서버·메신저 서버를 거치게 되어 보안
정책 위반이다. 키가 필요한 팩은 항상 "설치기의 팩 화면을 다시 실행해서 입력"
하도록 안내한다.

## 1. 카탈로그 찾기

`packs.json`은 저장소 루트에 있고, 마켓플레이스가 설치되면 그 전체 저장소가
`~/.claude/plugins/marketplaces/wildeconforce-packs/`(또는 프로젝트 범위라면
`.claude/plugins/marketplaces/wildeconforce-packs/`) 아래 그대로 복제된다.

1. `claude plugin marketplace list --json` 실행 → 출력에서 이름이
   `wildeconforce-packs`인 항목을 찾아 그 로컬 경로를 얻는다.
2. `--json`이 안 되거나 경로 필드를 못 찾으면 `Glob`으로
   `**/marketplaces/wildeconforce-packs/packs.json`을 찾는다(사용자 홈 디렉터리
   기준).
3. 찾은 경로의 `packs.json`을 `Read`로 읽는다. 각 항목은
   `{id, plugin, name, desc, default, requires_keys[], external_tools[]}` 형식이다.
4. 마켓플레이스 자체가 안 보이면: "에이전트 스타터팩 설치기를 통해 설치해야
   팩 목록을 볼 수 있어요. 설치기를 다시 실행해 주세요"라고 안내하고 멈춘다.

## 2. 설치 현황 확인

`claude plugin list --json`으로 현재 설치된 플러그인 목록을 얻어, `packs.json`의
각 `plugin` 이름과 대조해 설치됨/안 됨을 표시한다.

## 3. 목록 보여주기 ("팩 뭐 있어?")

packs.json의 각 항목을 한국어로 정리해서 보여준다. 형식 예:

```
[설치됨] 기본 · 전원 — 팩 관리, 매일 보고, 비상 정지 (키 불필요)
[미설치] 영상 제작 — 대본부터 업로드까지 체크리스트 (키 없이도 동작, ElevenLabs 키는 선택)
[미설치] 쿠팡 파트너스 — 제휴 링크 안내, 공정위 문구 (API 키는 선택, 매출 15만원 이상부터)
```

`external_tools`가 있는 팩은 "ffmpeg 같은 프로그램이 추가로 필요할 수 있어요"
한 줄을 덧붙인다.

## 4. 설치 ("영상 팩 설치해줘")

1. 사용자가 말한 팩을 packs.json에서 찾는다(이름이 모호하면 가장 가까운 것을
   확인받는다 — 엉뚱한 팩을 까는 사고를 막기 위해 추측으로 설치하지 않는다).
2. `requires_keys` 중 `optional:false`(필수)인 키가 있고 아직 환경변수로
   설정 안 되어 있으면: "이 팩은 `<env>` 키가 필요해요. 설치기의 팩 화면에서
   입력해 주세요 — 채팅으로는 키를 받지 않습니다"라고 안내하고 설치를 보류한다.
   `optional:true`인 키는 없어도 설치를 진행한다(팩은 키 없이도 동작해야 함).
3. `claude plugin install <plugin>@wildeconforce-packs -y`를 실행한다.
4. 성공하면 "설치 완료. **Claude Code를 재시작해야 새 스킬이 적용돼요**"라고
   안내한다. `requires_keys`가 하나라도 있으면 "더 좋은 기능(예: 자연스러운
   음성)을 쓰려면 설치기의 팩 화면에서 키를 넣어 주세요"를 덧붙인다.
5. 실패하면 에러 메시지를 그대로 보여주고, `claude plugin marketplace update
   wildeconforce-packs`로 카탈로그를 갱신한 뒤 한 번만 재시도한다.

## 5. 삭제 ("팩 지워줘", "쿠팡 파트너스 그만 쓸래")

1. packs.json에서 플러그인 이름을 찾는다.
2. `claude plugin uninstall <plugin> -y`를 실행한다.
3. "삭제 완료. 재시작하면 반영돼요"라고 안내한다. `ask-basic`은 기본 팩이라
   삭제 요청이 와도 "정말 기본 팩까지 지울까요?"로 한 번 더 확인한다.

## 6. 팩 업데이트 알림과의 관계

패키지가 자동 업데이트되면 다음 세션 시작 때 `daily-report`/세션 시작 훅이
각 플러그인의 `CHANGELOG.md`를 보여준다(별도 스킬). 이 스킬은 그 알림을
만들지 않는다 — 설치·삭제·목록 조회만 한다.
