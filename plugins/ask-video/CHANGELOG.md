# Changelog — ask-video

## 0.2.0 - 2026-12-01
- 2차 보안점검 반영: `shorts-rules`/`video-pipeline`의 allowed-tools를
  범위 없는 `Bash`에서 `Bash(ffprobe:*)`/`Bash(ffmpeg:*)`로 축소.
- `video-pipeline`: ElevenLabs 키는 존재 여부만 확인하고 값은 절대 출력하지
  않는다는 문단 추가.

## 0.1.0 - 2026-12-01
- 첫 배포: `video-pipeline`, `shorts-rules`, `camera-language` 스킬.
- ffmpeg 명령(세로 변환, 자막 입히기, 라우드니스 정리, 이어붙이기, 썸네일 추출)을 실제로 실행해 확인.
- 윈도우 내장 TTS(System.Speech) 기본 경로 + ElevenLabs 선택 키 전환.
