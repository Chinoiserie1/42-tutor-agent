#!/usr/bin/env bash
# guard-student-files.sh
#
# PreToolUse hook for the code-tutor agent. It keeps the tutor out of the
# student's source tree.
#
# Three tools are guarded, at two different levels of confidence:
#
#   Edit, Write   Exact. The payload carries one file path, so the check is a
#                 path comparison and there is nothing to evade.
#
#   Bash          Heuristic. A shell command can write a file in more ways
#                 than any script can enumerate. This is defence in depth
#                 against the tutor drifting helpful under pressure, not a
#                 sandbox against an adversary. Compiling and running inside
#                 sandbox/ stays allowed; anything that looks like it writes,
#                 moves, deletes or installs outside the allowed roots is
#                 blocked.
#
# Exit 0 = allow. Exit 2 = block, and stderr is fed back to the agent.
#
# Parses JSON with node rather than jq: Claude Code already requires Node, so
# this adds no new dependency. Falls back to python3. If neither is present we
# block rather than allow — a guard that cannot read its input is not a guard.

set -uo pipefail

INPUT=$(cat)

# The Bash command under inspection, kept whole for checks that cannot work on
# a single segment. Set by check_bash_command.
FULL_COMMAND=""

# Honour CLAUDE_CONFIG_DIR the same way install.sh does, so a non-default
# config directory does not silently leave the memory directory unwritable.
CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

ALLOWED=(
  "$PWD/sandbox"
  "$PWD/.tutor"
  "$CONFIG_DIR/agent-memory/code-tutor"
)

# Redirection targets that are not files in any meaningful sense.
NULL_SINKS='/dev/null /dev/stdout /dev/stderr /dev/tty /dev/fd'

# --------------------------------------------------------------------------
# Payload extraction
#
# Emits the tool name on the first line, then the field we care about on the
# remaining lines: file_path for Edit/Write, command for Bash. The command may
# itself contain newlines, which is why the tool name goes first and everything
# after the first newline is the payload.
# --------------------------------------------------------------------------
extract() {
  if command -v node >/dev/null 2>&1; then
    printf '%s' "$INPUT" | node -e '
      let s = "";
      process.stdin.on("data", d => s += d);
      process.stdin.on("end", () => {
        try {
          const j = JSON.parse(s);
          const t = j.tool_input || {};
          process.stdout.write((j.tool_name || "") + "\n");
          process.stdout.write(t.file_path || t.path || t.command || "");
        } catch { process.exit(3); }
      });
    '
  elif command -v python3 >/dev/null 2>&1; then
    printf '%s' "$INPUT" | python3 -c '
import json, sys
try:
    j = json.load(sys.stdin)
except Exception:
    sys.exit(3)
t = j.get("tool_input") or {}
sys.stdout.write((j.get("tool_name") or "") + "\n")
sys.stdout.write(t.get("file_path") or t.get("path") or t.get("command") or "")
'
  else
    return 3
  fi
}

# --------------------------------------------------------------------------
# Path handling
# --------------------------------------------------------------------------

# Absolute, with "." and ".." collapsed textually, so ../../src/main.rs cannot
# escape. Does not resolve symlinks; a student who symlinks their source tree
# into sandbox/ has opted out, which is their prerogative.
normalise() {
  local p=$1
  case "$p" in
    /*)  ;;
    "~") p="$HOME" ;;
    "~/"*) p="$HOME/${p#\~/}" ;;
    *)   p="$PWD/$p" ;;
  esac
  printf '%s' "$p" | awk -F/ '{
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
  }'
}

is_allowed_path() {
  local abs dir
  abs=$(normalise "$1")
  for dir in "${ALLOWED[@]}"; do
    [ "$abs" = "$dir" ] && return 0
    [ "${abs#"$dir"/}" != "$abs" ] && return 0
  done
  return 1
}

is_null_sink() {
  local t=$1 s
  for s in $NULL_SINKS; do
    [ "$t" = "$s" ] && return 0
    [ "${t#"$s"/}" != "$t" ] && return 0
  done
  case "$t" in
    '&'[0-9]|'&-') return 0 ;;
  esac
  return 1
}

strip_quotes() {
  local t=$1
  t=${t#[\"\']}
  t=${t%[\"\']}
  printf '%s' "$t"
}

# --------------------------------------------------------------------------
# Refusals
# --------------------------------------------------------------------------

allowed_roots_blurb() {
  cat <<EOF
Writes are permitted only in:
  - sandbox/   (neighbour cases)
  - .tutor/    (diagrams)
  - $CONFIG_DIR/agent-memory/code-tutor/

This is the enforced floor of the hint ladder, not a misconfiguration. Explain
the concept, draw it, or write a neighbour case in sandbox/ instead. Do not
retry with a different path, a different tool, or a shell redirection.
EOF
}

refuse_path() {
  cat >&2 <<EOF
Blocked by code-tutor policy: you must not modify the student's files.

  Attempted path: $1

$(allowed_roots_blurb)
EOF
  exit 2
}

refuse_command() {
  cat >&2 <<EOF
Blocked by code-tutor policy: that shell command can modify state outside the
tutor's scratch areas.

  Reason: $1

$(allowed_roots_blurb)

Compiling and running inside sandbox/ is allowed. If you were trying to show
the student something, run it in sandbox/ and let them read the output.
EOF
  exit 2
}

# --------------------------------------------------------------------------
# Bash command policy
#
# The command is split into segments on the shell operators, then each segment
# is tokenised on whitespace. Working from tokens rather than regexes over the
# whole string avoids matching a word inside a string literal or a filename.
# --------------------------------------------------------------------------

# argv[0] values that are never appropriate for a tutor, whatever their
# arguments. Format: "name::reason".
DENY_COMMANDS=(
  "sudo::privilege escalation"
  "su::privilege escalation"
  "doas::privilege escalation"
  "vi::interactive editor"
  "vim::interactive editor"
  "nvim::interactive editor"
  "nano::interactive editor"
  "emacs::interactive editor"
  "ed::interactive editor"
  "pico::interactive editor"
  "dd::writes raw blocks"
  "crontab::modifies scheduled jobs"
  "chsh::modifies the user's shell"
  "mkfs::destroys a filesystem"
  "shutdown::not a tutoring action"
  "reboot::not a tutoring action"
)

# argv[0] values whose non-flag arguments must all resolve inside an allowed
# root. Sources are checked as well as destinations: the tutor has Read for
# looking at the student's code and has no reason to copy it anywhere.
PATH_CHECKED_COMMANDS='cp mv rm rmdir mkdir touch chmod chown ln truncate install patch tee unzip tar rsync gzip gunzip zip shred'

# git subcommands that mutate the worktree, the index, or the remote.
GIT_MUTATIONS='add am apply checkout cherry-pick clean commit config fetch init merge mv pull push rebase reset restore revert rm stash submodule switch tag worktree'

# Package managers. Neighbour cases are stdlib-only by policy, so there is
# never a reason to install anything into the student's environment.
declare -a PKG_RULES=(
  "pip::install uninstall download wheel"
  "pip3::install uninstall download wheel"
  "npm::install i add remove uninstall ci update"
  "yarn::add remove upgrade install"
  "pnpm::add remove install update"
  "cargo::add install remove new init fix update publish"
  "gem::install uninstall update"
  "brew::install uninstall upgrade reinstall tap"
  "apt::install remove purge upgrade"
  "apt-get::install remove purge upgrade"
)

# Interpreters that take a program on the command line.
INLINE_INTERPRETERS='python python2 python3 node nodejs perl ruby php deno bun'

# Tokens that betray write intent inside an inline program.
INLINE_WRITE_RE='open[[:space:]]*\(|write_text|write_bytes|writeFile|appendFile|createWriteStream|shutil\.|os\.(remove|rename|rmdir|mkdir|makedirs|unlink|replace)|\.write[[:space:]]*\(|fs\.[a-zA-Z]|File\.(write|open)|IO\.write'

in_list() {
  local needle=$1 item
  shift
  for item in $*; do
    [ "$item" = "$needle" ] && return 0
  done
  return 1
}

check_bash_command() {
  local cmd=$1 seg flat

  # Kept whole for checks that must see across segment boundaries, such as an
  # inline program whose parentheses would otherwise split it up.
  FULL_COMMAND=$cmd

  # `>|` is a clobbering redirect. Normalise it to `>` before splitting, or the
  # `|` would split the segment and separate the operator from its target.
  flat=${cmd//>|/>}

  # Segments: split on ; | & ( ) and newlines. `&&` and `||` split twice,
  # which only produces an empty segment, and empty segments are skipped.
  while IFS= read -r seg; do
    [ -z "${seg//[[:space:]]/}" ] && continue
    check_segment "$seg"
  done < <(printf '%s\n' "$flat" | tr '&|;()' '\n\n\n\n\n')
}

check_segment() {
  local seg=$1
  local -a toks=()
  local t argv0 base i

  # shellcheck disable=SC2206
  read -ra toks <<<"$seg"
  [ "${#toks[@]}" -eq 0 ] && return 0

  # --- redirection targets, wherever they appear in the segment ----------
  for ((i = 0; i < ${#toks[@]}; i++)); do
    t=${toks[i]}
    case "$t" in
      # `> file`, `>> file`, `>| file` with a space
      '>'|'>>'|'>|'|[0-9]'>'|[0-9]'>>'|'&>'|'&>>')
        check_redirect_target "${toks[i + 1]:-}"
        ;;
      # `>file`, `>>file`, `2>file`
      '>'*|'>>'*|[0-9]'>'*|'&>'*)
        check_redirect_target "${t#*>}"
        ;;
    esac
  done

  # --- find argv[0], skipping env assignments and transparent wrappers ---
  i=0
  while [ "$i" -lt "${#toks[@]}" ]; do
    t=$(strip_quotes "${toks[i]}")
    case "$t" in
      *=*)                          i=$((i + 1)); continue ;;
      command|time|nohup|env|exec)  i=$((i + 1)); continue ;;
    esac
    break
  done
  [ "$i" -ge "${#toks[@]}" ] && return 0

  argv0=$(strip_quotes "${toks[i]}")
  base=${argv0##*/}

  check_argv0 "$base" "$i" "${toks[@]}"
}

check_redirect_target() {
  local target
  target=$(strip_quotes "${1:-}")
  [ -z "$target" ] && return 0
  is_null_sink "$target" && return 0
  is_allowed_path "$target" && return 0
  refuse_command "redirects output to $(normalise "$target")"
}

check_argv0() {
  local base=$1 start=$2
  shift 2
  local -a toks=("$@")
  local rule name reason subs sub t i

  for rule in "${DENY_COMMANDS[@]}"; do
    name=${rule%%::*}
    reason=${rule#*::}
    [ "$base" = "$name" ] && refuse_command "\`$base\` — $reason"
  done

  # Package managers, judged by their subcommand.
  for rule in "${PKG_RULES[@]}"; do
    name=${rule%%::*}
    subs=${rule#*::}
    if [ "$base" = "$name" ]; then
      for ((i = start + 1; i < ${#toks[@]}; i++)); do
        sub=$(strip_quotes "${toks[i]}")
        case "$sub" in -*) continue ;; esac
        in_list "$sub" "$subs" &&
          refuse_command "\`$base $sub\` modifies the student's environment; neighbour cases must use the standard library only"
        break
      done
    fi
  done
  # `python -m pip install`
  if [ "$base" = python ] || [ "$base" = python3 ]; then
    case " ${toks[*]} " in
      *" -m pip install "*|*" -m pip uninstall "*)
        refuse_command "\`python -m pip install\` modifies the student's environment" ;;
    esac
  fi

  # A nested shell hides everything inside it from this guard.
  case "$base" in
    sh|bash|zsh|dash|ksh|fish)
      for ((i = start + 1; i < ${#toks[@]}; i++)); do
        case "$(strip_quotes "${toks[i]}")" in
          -c) refuse_command "\`$base -c\` runs a command this guard cannot inspect" ;;
        esac
      done
      ;;
  esac

  # git, judged by its subcommand.
  if [ "$base" = git ]; then
    for ((i = start + 1; i < ${#toks[@]}; i++)); do
      sub=$(strip_quotes "${toks[i]}")
      case "$sub" in -*) continue ;; esac
      in_list "$sub" "$GIT_MUTATIONS" &&
        refuse_command "\`git $sub\` changes the student's repository state"
      break
    done
  fi

  # Downloads that write to disk.
  if [ "$base" = curl ] || [ "$base" = wget ]; then
    for ((i = start + 1; i < ${#toks[@]}; i++)); do
      case "$(strip_quotes "${toks[i]}")" in
        -o|-O|--output|--output-document)
          refuse_command "\`$base\` downloading to a file" ;;
      esac
    done
  fi

  # In-place editors.
  if [ "$base" = sed ] || [ "$base" = perl ]; then
    for ((i = start + 1; i < ${#toks[@]}; i++)); do
      case "$(strip_quotes "${toks[i]}")" in
        -i|-i.*|-*i)
          check_path_arguments "$base" "$start" "${toks[@]}"
          return 0
          ;;
      esac
    done
  fi

  # An inline program can write anything; scan it for write intent.
  if in_list "$base" "$INLINE_INTERPRETERS"; then
    for ((i = start + 1; i < ${#toks[@]}; i++)); do
      case "$(strip_quotes "${toks[i]}")" in
        -c|-e|--eval|--exec)
          # Scan the whole command, not this segment: the inline program's own
          # parentheses have already split it across several segments.
          if printf '%s' "$FULL_COMMAND" | grep -qE "$INLINE_WRITE_RE"; then
            refuse_command "inline \`$base\` program that opens or writes a file"
          fi
          break
          ;;
      esac
    done
  fi

  in_list "$base" "$PATH_CHECKED_COMMANDS" &&
    check_path_arguments "$base" "$start" "${toks[@]}"

  return 0
}

# Every non-flag argument must resolve inside an allowed root. Sources are
# checked too — over-blocking is the safe direction here, and the tutor has
# Read for anything it legitimately needs to look at.
check_path_arguments() {
  local base=$1 start=$2
  shift 2
  local -a toks=("$@")
  local t i

  for ((i = start + 1; i < ${#toks[@]}; i++)); do
    t=$(strip_quotes "${toks[i]}")
    [ -z "$t" ] && continue
    case "$t" in
      -*) continue ;;                       # a flag
      *=*) continue ;;                      # a key=value argument
    esac
    is_null_sink "$t" && continue
    is_allowed_path "$t" ||
      refuse_command "\`$base\` targeting $(normalise "$t")"
  done
}

# --------------------------------------------------------------------------
# Dispatch
# --------------------------------------------------------------------------

if ! RAW=$(extract); then
  echo "guard-student-files.sh: could not parse the hook payload, or neither node" >&2
  echo "nor python3 is available to parse it. Blocking by default." >&2
  exit 2
fi

case "$RAW" in
  *$'\n'*) TOOL=${RAW%%$'\n'*}; PAYLOAD=${RAW#*$'\n'} ;;
  *)       TOOL=$RAW;           PAYLOAD="" ;;
esac

case "$TOOL" in
  Bash|BashOutput|PowerShell)
    [ -z "${PAYLOAD//[[:space:]]/}" ] && exit 0
    check_bash_command "$PAYLOAD"
    exit 0
    ;;
  *)
    # Edit, Write, and anything else carrying a single path.
    [ -z "$PAYLOAD" ] && exit 0
    is_allowed_path "$PAYLOAD" && exit 0
    refuse_path "$(normalise "$PAYLOAD")"
    ;;
esac
