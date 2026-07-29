#!/usr/bin/env bash
# Installs code-tutor into ~/.claude/ as a user-level agent.
#
# Deliberately not a Claude Code plugin: plugin subagents silently ignore the
# `hooks` frontmatter field, and the hook is what makes the tutor unable to
# write into your source files. Installed this way, the guarantee holds.

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

echo "Installing code-tutor into $DEST"

mkdir -p "$DEST/agents" "$DEST/skills" "$DEST/hooks"

cp "$SRC/agents/code-tutor.md" "$DEST/agents/"
cp -R "$SRC/skills/diagramming-concepts"     "$DEST/skills/"
cp -R "$SRC/skills/building-neighbor-cases"  "$DEST/skills/"
cp -R "$SRC/skills/probing-understanding"    "$DEST/skills/"
cp "$SRC/hooks/guard-student-files.sh" "$DEST/hooks/"
chmod +x "$DEST/hooks/guard-student-files.sh"

echo "  agents/code-tutor.md"
echo "  skills/{diagramming-concepts,building-neighbor-cases,probing-understanding}"
echo "  hooks/guard-student-files.sh"

cat <<'DONE'

Installed. Start a session with:

  claude --agent code-tutor

If Claude Code reports that the agent does not exist, restart it once — a
running session only watches directories that existed when it started.
DONE
