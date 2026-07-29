#!/usr/bin/env bash
# guard-student-files.sh
#
# PreToolUse hook for the code-tutor agent. Blocks Edit and Write anywhere
# except the tutor's own scratch areas, so the tutor structurally cannot write
# a solution into the student's source tree.
#
# Exit 0 = allow. Exit 2 = block, and stderr is fed back to the agent.
#
# Parses JSON with node rather than jq: Claude Code already requires Node, so
# this adds no new dependency. Falls back to python3.

set -uo pipefail

INPUT=$(cat)

extract() {
  if command -v node >/dev/null 2>&1; then
    printf '%s' "$INPUT" | node -e '
      let s = "";
      process.stdin.on("data", d => s += d);
      process.stdin.on("end", () => {
        try {
          const t = (JSON.parse(s).tool_input) || {};
          process.stdout.write(t.file_path || t.path || "");
        } catch { process.exit(3); }
      });
    '
  elif command -v python3 >/dev/null 2>&1; then
    printf '%s' "$INPUT" | python3 -c '
import json, sys
try:
    t = json.load(sys.stdin).get("tool_input") or {}
except Exception:
    sys.exit(3)
sys.stdout.write(t.get("file_path") or t.get("path") or "")
'
  else
    return 3
  fi
}

if ! FILE_PATH=$(extract); then
  echo "guard-student-files.sh: could not parse the hook payload. Blocking by default." >&2
  exit 2
fi

# No path in the payload means there is nothing to guard.
[ -z "$FILE_PATH" ] && exit 0

# Make absolute without requiring the file to exist yet.
case "$FILE_PATH" in
  /*) ABS="$FILE_PATH" ;;
  *)  ABS="$PWD/$FILE_PATH" ;;
esac

# Collapse "." and ".." segments so ../../src/main.rs cannot escape.
ABS=$(printf '%s' "$ABS" | awk -F/ '{
  n = 0
  for (i = 1; i <= NF; i++) {
    if ($i == "" || $i == ".") continue
    if ($i == "..") { if (n > 0) n--; continue }
    n++; p[n] = $i
  }
  s = ""
  for (i = 1; i <= n; i++) s = s "/" p[i]
  if (s == "") s = "/"
  print s
}')

ALLOWED=(
  "$PWD/sandbox"
  "$PWD/.tutor"
  "$HOME/.claude/agent-memory/code-tutor"
)

for dir in "${ALLOWED[@]}"; do
  if [ "$ABS" = "$dir" ] || [ "${ABS#"$dir"/}" != "$ABS" ]; then
    exit 0
  fi
done

cat >&2 <<EOF
Blocked by code-tutor policy: you must not modify the student's files.

  Attempted path: $ABS

Writes are permitted only in:
  - sandbox/   (neighbour cases)
  - .tutor/    (diagrams)
  - the agent memory directory

This is the enforced floor of the hint ladder, not a misconfiguration. Explain
the concept, draw it, or write a neighbour case in sandbox/ instead. Do not
retry with a different path.
EOF
exit 2
