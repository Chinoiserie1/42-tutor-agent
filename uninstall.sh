#!/usr/bin/env bash
# Removes code-tutor from ~/.claude/.
#
# Leaves two things alone, deliberately:
#   - the agent memory directory, which is a record of what you learned
#   - any *.bak-* directories created by install.sh
#
# Pass --purge-memory to remove the memory directory as well.

set -euo pipefail

DEST="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
MEMORY="$DEST/agent-memory/code-tutor"
PURGE_MEMORY=0

for arg in "$@"; do
  case "$arg" in
    --purge-memory) PURGE_MEMORY=1 ;;
    -h|--help)
      echo "usage: ./uninstall.sh [--purge-memory]"
      exit 0
      ;;
    *)
      echo "unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

SKILLS=(diagramming-concepts building-neighbor-cases probing-understanding)

echo "Removing code-tutor from $DEST"

remove() {
  if [ -e "$1" ]; then
    rm -rf "$1"
    echo "  removed ${1#"$DEST"/}"
  fi
}

remove "$DEST/agents/code-tutor.md"
for skill in "${SKILLS[@]}"; do
  remove "$DEST/skills/$skill"
done
remove "$DEST/hooks/guard-student-files.sh"

if [ "$PURGE_MEMORY" -eq 1 ]; then
  remove "$MEMORY"
elif [ -d "$MEMORY" ]; then
  echo ""
  echo "Kept your agent memory at:"
  echo "  $MEMORY"
  echo "Re-run with --purge-memory to delete it too."
fi

echo ""
echo "Done. sandbox/ and .tutor/ directories in your projects are untouched."
