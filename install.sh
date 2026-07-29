#!/usr/bin/env bash
# Installs code-tutor into ~/.claude/ as a user-level agent.
#
# Deliberately not a Claude Code plugin: plugin subagents silently ignore the
# `hooks` frontmatter field, and the hook is what keeps the tutor out of your
# source files. Installed this way, the guarantee holds.
#
# Anything this script would overwrite is moved aside first, so a second run
# never destroys work. Pass --dry-run to see what it would do.

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
STAMP="$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help)
      echo "usage: ./install.sh [--dry-run]"
      exit 0
      ;;
    *)
      echo "unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

SKILLS=(diagramming-concepts building-neighbor-cases probing-understanding)

say()  { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
run()  { [ "$DRY_RUN" -eq 1 ] && { printf '  would: %s\n' "$*"; return 0; }; "$@"; }

# --------------------------------------------------------------------------
# Preflight
#
# The failure mode this guards against is subtle: the hook blocks by default
# when it cannot parse its input, so a machine without node and without python3
# gets *every* write refused. That looks like a broken agent rather than a
# missing dependency, so check it here where the message can be clear.
# --------------------------------------------------------------------------
fatal=0

if ! command -v claude >/dev/null 2>&1; then
  warn "\`claude\` is not on your PATH. Install Claude Code first: https://code.claude.com"
  fatal=1
fi

if ! command -v node >/dev/null 2>&1 && ! command -v python3 >/dev/null 2>&1; then
  warn "neither node nor python3 was found. The guard hook needs one of them to"
  warn "read its input, and it blocks by default when it cannot — which would"
  warn "leave the tutor unable to write anything at all."
  fatal=1
fi

[ "$fatal" -eq 1 ] && { say ""; say "Refusing to install. Fix the above and re-run."; exit 1; }

# Toolchains are advisory: a student learning one language does not need the
# other three.
missing_tools=()
for tool in cc gcc clang g++ clang++ rustc python3; do
  command -v "$tool" >/dev/null 2>&1 || missing_tools+=("$tool")
done
if [ "${#missing_tools[@]}" -gt 0 ]; then
  warn "not found: ${missing_tools[*]}"
  warn "the tutor can still teach, but cannot compile or run neighbour cases in"
  warn "those languages. Install them when you need them."
  say ""
fi

# --------------------------------------------------------------------------
# Install
# --------------------------------------------------------------------------
say "Installing code-tutor into $DEST"
[ "$DRY_RUN" -eq 1 ] && say "(dry run — nothing will be written)"
say ""

run mkdir -p "$DEST/agents" "$DEST/skills" "$DEST/hooks"

# Move an existing file or directory aside rather than clobbering it. Skips the
# backup when the content is already identical, so re-running stays quiet.
preserve() {
  local target=$1 source=$2
  [ -e "$target" ] || return 0

  if [ -d "$source" ]; then
    diff -rq "$source" "$target" >/dev/null 2>&1 && return 1
  else
    cmp -s "$source" "$target" && return 1
  fi

  say "  backing up existing $(basename "$target") -> $(basename "$target").bak-$STAMP"
  run mv "$target" "$target.bak-$STAMP"
  return 0
}

if preserve "$DEST/agents/code-tutor.md" "$SRC/agents/code-tutor.md"; then
  run cp "$SRC/agents/code-tutor.md" "$DEST/agents/"
  say "  agents/code-tutor.md"
else
  say "  agents/code-tutor.md (unchanged)"
fi

for skill in "${SKILLS[@]}"; do
  # Replace rather than merge: a merge leaves files behind that a later version
  # of the skill deleted, and stale reference files are worse than absent ones.
  if preserve "$DEST/skills/$skill" "$SRC/skills/$skill"; then
    run rm -rf "$DEST/skills/$skill"
    run cp -R "$SRC/skills/$skill" "$DEST/skills/"
    say "  skills/$skill"
  else
    say "  skills/$skill (unchanged)"
  fi
done

if preserve "$DEST/hooks/guard-student-files.sh" "$SRC/hooks/guard-student-files.sh"; then
  run cp "$SRC/hooks/guard-student-files.sh" "$DEST/hooks/"
  run chmod +x "$DEST/hooks/guard-student-files.sh"
  say "  hooks/guard-student-files.sh"
else
  say "  hooks/guard-student-files.sh (unchanged)"
fi

# --------------------------------------------------------------------------
# Verify the guard, since it is the only hard promise this project makes
# --------------------------------------------------------------------------
if [ "$DRY_RUN" -eq 0 ] && [ -x "$SRC/tests/test-guard.sh" ]; then
  say ""
  if "$SRC/tests/test-guard.sh" >/dev/null 2>&1; then
    say "Guard self-test passed."
  else
    warn "the guard self-test FAILED. The tutor may be able to write into your"
    warn "source tree. Run ./tests/test-guard.sh to see which cases failed."
  fi
fi

if [ -n "${CLAUDE_CONFIG_DIR:-}" ]; then
  say ""
  warn "CLAUDE_CONFIG_DIR is set to $CLAUDE_CONFIG_DIR."
  warn "Keep it set when you launch Claude Code, or the agent and its hook will"
  warn "not be found."
fi

[ "$DRY_RUN" -eq 1 ] && exit 0

cat <<'DONE'

Installed. Start a session with:

  claude --agent code-tutor

If Claude Code reports that the agent does not exist, restart it once — a
running session only watches directories that existed when it started.

The tutor writes neighbour cases to sandbox/ and diagrams to .tutor/ in
whatever directory you launch it from. Add both to your .gitignore so they do
not end up in a submission:

  printf 'sandbox/\n.tutor/\n' >> .gitignore

To remove it again: ./uninstall.sh
DONE
