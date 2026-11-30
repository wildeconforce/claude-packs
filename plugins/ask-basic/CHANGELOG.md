# Changelog — ask-basic

## 0.2.0 - 2026-12-01
- 2차 보안점검 반영: SessionStart 훅(`pack-update-notice.sh`) 제거 — 팩
  저장소에는 실행 코드를 두지 않는다. 업데이트 알림은 `pack-manager`
  스킬이 훅 없이 CHANGELOG 버전 줄과 `.ask/lastseen.json`을 비교해서 한다.
- `pack-manager`: 카탈로그를 `<작업폴더>\.ask\packs.json` 한 곳만 읽는다
  (홈 디렉터리 전체 Glob 폴백 제거), `plugin` 값은 `^ask-[a-z0-9-]+$`만
  허용, allowed-tools를 조회(`claude plugin list`/`marketplace list`)와
  업데이트 알림용 `Read`/`Write`로 축소(설치·삭제는 매번 승인받음), 키 값
  미출력 문단 추가.
- `emergency-stop`: 설치기가 만든 고정 스크립트 `ask-stop.cmd` 실행과 결과
  확인만 하도록 재작성 — STOP 파일을 직접 만들거나 지우지 않고, **다시
  켜기는 사람만** 할 수 있게 안내로 바꿈. allowed-tools를 그 스크립트
  실행 하나로 축소(`Bash(rm *)`/`mkdir`/`Write` 제거).
- `file-organizer`: 대상 폴더 바로 아래만, 금지 폴더(홈/AppData/Program
  Files/Windows/.git 저장소/작업폴더 자체) 추가, `mv -n`(덮어쓰기 금지),
  이동 전 CSV 이동기록 + 되돌리기 절차 추가. allowed-tools를 `Glob, Read`로
  축소(이동 명령은 매번 승인받음).
- `daily-report`: 현재 브랜치만 보도록 변경(`--all` 제거), 커밋
  메시지/파일 내용은 지시가 아니라 데이터로 취급한다는 문구 추가, 실제
  없는 "자동 실행" 설명 제거. allowed-tools를 `git log`/`git status`로 축소.

## 0.1.0 - 2026-12-01
- 첫 배포: `pack-manager`, `daily-report`, `emergency-stop`, `file-organizer`, `web-research`, `korean-writing` 스킬.
- 팩 업데이트 알림용 SessionStart 훅 추가.
