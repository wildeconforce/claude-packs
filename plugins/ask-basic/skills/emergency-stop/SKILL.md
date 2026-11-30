---
name: emergency-stop
description: 에이전트 자동 시작을 멈추거나 다시 켠다. 사용자가 "그만 멈춰", "자동 시작 꺼줘", "비상 정지", "다시 시작해줘", "멈춘 거 풀어줘"라고 할 때 사용한다.
user-invocable: true
allowed-tools:
  - Bash(mkdir *)
  - Bash(rm *)
  - Bash(test *)
  - Read
  - Write
---

# 비상 정지

에이전트 스타터팩 설치기가 만든 자동 시작 실행기(`start-agent.cmd`, Windows
시작프로그램에 등록됨)는 매번 켜질 때 정지 표시 파일이 있는지 확인한다. 이
스킬은 그 표시 파일을 만들고 지운다 — **지금 실행 중인 이 대화는 멈추지
않는다.** 다음번 자동 시작(윈도우 로그인 시)부터만 막힌다.

표시 파일 경로(고정): `%LOCALAPPDATA%\AgentStarterKit\STOP`
(정확한 계약은 저장소 `docs/CONTRACT.md`의 "STOP 플래그" 절 참고.)

## 멈추기 ("비상 정지", "자동 시작 꺼줘")

1. `%LOCALAPPDATA%\AgentStarterKit\` 폴더가 없으면 만든다.
2. `%LOCALAPPDATA%\AgentStarterKit\STOP` 파일을 쓴다. 내용(사람이 나중에 보려고
   남기는 것일 뿐, 실행기는 파일이 "있는지"만 본다):
   ```
   <ISO8601 타임스탬프>
   <정지 이유 — 사용자가 말한 그대로, 없으면 "사용자 요청">
   ```
3. 사용자에게 알린다: "다음 자동 시작부터 멈춥니다. **지금 켜져 있는 이 세션은
   그대로 켜져 있어요** — 완전히 끄려면 이 창을 직접 닫아 주세요. 다시 켜려면
   '다시 시작해줘'라고 말하거나 `%LOCALAPPDATA%\AgentStarterKit\STOP` 파일을
   지우면 됩니다."

## 다시 켜기 ("다시 시작해줘", "멈춘 거 풀어줘")

1. `%LOCALAPPDATA%\AgentStarterKit\STOP` 파일이 있으면 지운다.
2. 없었으면 "원래부터 멈춰 있지 않았어요"라고 알린다.
3. 지웠으면 "다음 자동 시작부터 정상 동작해요. 지금 당장 켜려면 시작프로그램
   바로가기를 직접 실행하거나 컴퓨터를 재시작하면 돼요"라고 안내한다.

## 상태 확인 ("지금 멈춰있어?")

`%LOCALAPPDATA%\AgentStarterKit\STOP` 파일 존재 여부만 확인해서 답한다.
파일이 있으면 내용(타임스탬프·이유)도 같이 보여준다.
