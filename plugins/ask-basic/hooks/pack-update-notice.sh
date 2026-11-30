#!/bin/bash
# SessionStart hook — tells the user what changed when any wildeconforce-packs
# plugin auto-updated since the last session. Reads each plugin's CHANGELOG.md,
# compares its top version line against a flat last-seen state file, and
# prints a short notice (stdout on exit 0 is shown in the transcript).
# ponytail: no jq / no JSON state file — plain text, fails safe (exit 0 always).
set -uo pipefail

PACKS_ROOT="$(cd "${CLAUDE_PLUGIN_ROOT}/../.." 2>/dev/null && pwd)" || exit 0
[ -d "$PACKS_ROOT/plugins" ] || exit 0

STATE_FILE="$HOME/.claude/wildeconforce-packs-lastseen.txt"
mkdir -p "$(dirname "$STATE_FILE")" 2>/dev/null
touch "$STATE_FILE" 2>/dev/null

NOTICE=""
for dir in "$PACKS_ROOT"/plugins/*/; do
  name="$(basename "$dir")"
  changelog="${dir}CHANGELOG.md"
  [ -f "$changelog" ] || continue

  ver_line="$(grep -m1 -E '^##[[:space:]]' "$changelog" || true)"
  [ -n "$ver_line" ] || continue

  prev="$(grep "^${name}:" "$STATE_FILE" 2>/dev/null | head -n1 | cut -d: -f2-)"
  if [ "$prev" != "$ver_line" ]; then
    summary="$(awk '/^## /{n++} n==1' "$changelog" | grep -m3 -E '^- ' || true)"
    NOTICE="${NOTICE}
[${name}] ${ver_line}
${summary}"
    tmp="$(mktemp)"
    grep -v "^${name}:" "$STATE_FILE" > "$tmp" 2>/dev/null || true
    mv "$tmp" "$STATE_FILE"
    printf '%s:%s\n' "$name" "$ver_line" >> "$STATE_FILE"
  fi
done

if [ -n "$NOTICE" ]; then
  printf '에이전트 스타터팩: 지난 세션 뒤로 바뀐 팩이 있어요.%s\n' "$NOTICE"
fi
exit 0
