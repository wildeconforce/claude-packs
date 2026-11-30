# wildeconforce-packs — 목적별 작업 팩

클로드 코드(Claude Code) 플러그인 마켓플레이스입니다. "에이전트 스타터팩 v2"
설치기가 이 저장소를 추가해서, 사용자가 하고 싶은 일(영상 제작, 쇼핑 쇼츠,
쿠팡 파트너스, 웹 디자인 등)을 고르면 그에 맞는 스킬·규칙 묶음("팩")을 한 번에
설치해 줍니다.

## 팩 목록

| 플러그인 | 이름 | 하는 일 | 추가 키 |
|---|---|---|---|
| `ask-basic` | 기본 · 전원 | 팩 관리, 매일 활동 보고, 비상 정지, 파일 정리, 웹 조사, 한국어 글쓰기 | 없음 (기본 설치) |
| `ask-video` | 영상 제작 | 대본→음성→자막→편집→썸네일→업로드 체크리스트, 카메라 언어 가이드 | 없음(ElevenLabs는 선택) |
| `ask-shopping-shorts` | 쇼핑 쇼츠 | 상품 사진으로 세로 영상, 가격·후기 자막, 설명란 템플릿 | 없음(ElevenLabs는 선택) |
| `ask-coupang-partners` | 쿠팡 파트너스 | 제휴 링크 안내, 공정위 대가성 문구, 블로그 템플릿 | 없음(Open API 키는 선택) |
| `ask-web-design` | 웹 디자인 | 한국어 우선 랜딩페이지 설계, 접근성·성능, 배포 체크리스트 | 없음 |

모든 팩은 **키 없이도 동작**합니다. 키가 있으면 더 나은 결과(자연스러운 음성 등)로
자동 전환되는 구조입니다. 각 팩의 `requires_keys`는 저장소 루트 [`packs.json`](packs.json)에
정리돼 있습니다.

## 사용 방법

사람이 직접 클로드 코드에서 쓰려면:

```
claude plugin marketplace add <이 저장소 경로 또는 git URL>#stable
claude plugin install ask-basic@wildeconforce-packs
claude plugin install ask-video@wildeconforce-packs   # 필요한 팩만 더 설치
```

`#stable`은 브랜치 고정이다(GitHub 소스라면 `owner/repo#stable` 형태) —
개발은 `main`에서 하고, 설치기와 사용자는 `stable`만 따라간다. 정확한
근거는 `docs/FORMAT-NOTES.md` 8번 참고.

설치/삭제 후에는 클로드 코드를 재시작해야 적용됩니다. "에이전트 스타터팩"
설치기를 쓰는 경우에는 설치기의 팩 화면에서 체크박스로 고르면 위 명령이
자동으로 실행됩니다.

## 구성

```
.claude-plugin/marketplace.json   마켓플레이스 정의 (이름: wildeconforce-packs)
packs.json                        설치기가 읽는 카탈로그(한국어 설명, 필요 키·외부 프로그램)
plugins/ask-*/                    팩 5개 (plugin.json + skills/ + README/CHANGELOG)
docs/CONTRACT.md                  설치기 에이전트용 계약(이름, 스키마, 키 저장 방식, 비상정지, 자동 업데이트)
docs/FORMAT-NOTES.md              클로드 코드 플러그인 포맷을 실제로 확인한 기록
tests/check-packs.ps1             저장소 정합성·보안 자가검증 스크립트
.github/workflows/check.yml       위 스크립트를 push/PR마다 돌리는 CI
```

## 만든 원칙

- **키 없이도 유용해야 한다.** 모든 `requires_keys`는 선택이고, 없으면 무료/로컬
  대안(윈도우 내장 TTS, 수동 쿠팡 링크 등)으로 자동 대체됩니다.
- **키는 채팅으로 받지 않는다.** 설치기(exe)의 팩 화면에서만 입력합니다 —
  텔레그램·모델 서버를 거치지 않기 위함입니다.
- **개인정보·채널 실명·토큰을 담지 않는다.** 모든 스킬 내용은 실제 운영
  경험을 일반화한 것이고, 특정 채널/계정을 식별할 수 있는 내용은 넣지
  않았습니다.
- **공식 포맷만 쓴다.** 추측한 MCP 서버 URL이나 없는 자동 업데이트 필드는
  쓰지 않았습니다 — 실제로 확인한 내용만 `docs/FORMAT-NOTES.md`에 남겼습니다.

## 라이선스

MIT — [`LICENSE`](LICENSE) 참고. 각 팩의 내용(저작물)도 동일하게 MIT입니다.
