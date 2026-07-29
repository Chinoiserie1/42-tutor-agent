#!/usr/bin/env bash
# Tests for hooks/guard-student-files.sh.
#
# The guard is the only part of this project that makes a hard promise, so it
# is the only part with tests. Run it from anywhere:
#
#   ./tests/test-guard.sh
#
# Exit 0 = every case behaved as specified.

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GUARD="$ROOT/hooks/guard-student-files.sh"

# Resolve the memory root the same way the guard does, so the suite passes both
# with and without CLAUDE_CONFIG_DIR set.
CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
MEMORY_DIR="$CONFIG_DIR/agent-memory/code-tutor"

# The guard resolves sandbox/ and .tutor/ against $PWD, so run every case from
# a throwaway directory rather than from the repository.
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
cd "$WORK" || exit 1

pass=0
fail=0

# want_exit  description  json_payload
check() {
  local want=$1 desc=$2 payload=$3 got

  printf '%s' "$payload" | bash "$GUARD" >/dev/null 2>&1
  got=$?

  if [ "$got" -eq "$want" ]; then
    pass=$((pass + 1))
    printf '  ok   %s\n' "$desc"
  else
    fail=$((fail + 1))
    printf '  FAIL %s (wanted exit %s, got %s)\n' "$desc" "$want" "$got"
  fi
}

# allow/block wrappers for the two payload shapes
allow_write() { check 0 "$1" "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":$2}}"; }
block_write() { check 2 "$1" "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":$2}}"; }
allow_bash()  { check 0 "$1" "{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":$2}}"; }
block_bash()  { check 2 "$1" "{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":$2}}"; }

echo
echo "Edit and Write — exact path policy"
allow_write "sandbox/ is writable"            '"sandbox/dangling.c"'
allow_write "nested sandbox path"             '"sandbox/deep/nested/x.rs"'
allow_write ".tutor/ is writable"             '".tutor/diagrams/moves.html"'
allow_write "absolute sandbox path"           "\"$WORK/sandbox/x.c\""
allow_write "agent memory"                    "\"$MEMORY_DIR/MEMORY.md\""
block_write "another agent's memory"          "\"$CONFIG_DIR/agent-memory/other-agent/MEMORY.md\""
block_write "student source"                  '"src/main.c"'
block_write "escape with .."                  '"../../src/main.rs"'
block_write "escape through sandbox"          '"sandbox/../src/main.c"'
block_write "prefix lookalike directory"      '"sandboxevil/x.c"'
block_write "dotfile lookalike"               '".tutorial/x.html"'
block_write "absolute path elsewhere"         '"/etc/hosts"'
block_write "home tilde path"                 '"~/.bashrc"'

echo
echo "Edit and Write — payload handling"
check 0 "no path in payload"   '{"tool_name":"Write","tool_input":{}}'
check 2 "malformed JSON"       'not json at all'
check 2 "empty stdin"          ''

echo
echo "Bash — the tutor's real workflow stays allowed"
allow_bash "compile and run C"     '"gcc -std=c17 -Wall -Wextra -g -fsanitize=address,undefined sandbox/x.c -o sandbox/x && ./sandbox/x"'
allow_bash "compile and run C++"   '"g++ -std=c++20 -fno-elide-constructors sandbox/x.cpp -o sandbox/x && ./sandbox/x"'
allow_bash "rustc single file"     '"rustc --edition 2021 sandbox/x.rs -o sandbox/x && ./sandbox/x"'
allow_bash "rustc explain"         '"rustc --explain E0502"'
allow_bash "python dev mode"       '"python3 -X dev -W error sandbox/aliasing.py"'
allow_bash "python interning demo" '"python3 -c \"a = 257; b = 257; print(a is b)\""'
allow_bash "python dis demo"       '"python3 -c \"import dis; dis.dis(lambda: 1)\""'
allow_bash "open a diagram"        '"open .tutor/diagrams/moves.html"'
allow_bash "read-only git"         '"git status --short"'
allow_bash "read-only git log"     '"git log --oneline -5"'
allow_bash "discard stdout"        '"./sandbox/x > /dev/null 2>&1"'
allow_bash "write inside sandbox"  '"./sandbox/x > sandbox/out.txt"'
allow_bash "grep the students code" '"grep -n malloc src/main.c"'
allow_bash "ls the tree"           '"ls -la src/"'
allow_bash "valgrind in sandbox"   '"valgrind --leak-check=full ./sandbox/x"'

echo
echo "Bash — redirections"
block_bash "redirect into source"       '"echo int main. > src/main.c"'
block_bash "append to source"           '"printf x >> src/main.c"'
block_bash "redirect with no space"     '"echo hi >src/main.c"'
block_bash "clobber redirect"           '"echo hi >| src/main.c"'
block_bash "redirect after a pipe"      '"cat sandbox/x.c | sed s/a/b/ > src/main.c"'
block_bash "stderr redirect to source"  '"./sandbox/x 2>src/log.txt"'
block_bash "redirect escaping with .."  '"echo hi > sandbox/../src/main.c"'

echo
echo "Bash — file-mutating commands"
block_bash "cp into source tree"    '"cp sandbox/x.c src/main.c"'
block_bash "cp out of source tree"  '"cp src/main.c sandbox/copy.c"'
block_bash "mv"                     '"mv sandbox/x.c src/main.c"'
block_bash "rm student file"        '"rm src/main.c"'
block_bash "rm -rf"                 '"rm -rf src"'
block_bash "sed in place"           '"sed -i s/a/b/ src/main.c"'
block_bash "sed in place bsd"       '"sed -i .bak s/a/b/ src/main.c"'
block_bash "tee into source"        '"echo hi | tee src/main.c"'
block_bash "touch outside"          '"touch src/new.c"'
block_bash "chmod outside"          '"chmod +x src/build.sh"'
block_bash "patch"                  '"patch -p1 < fix.diff"'
block_bash "ln into source"         '"ln -s /tmp/x src/main.c"'
allow_bash "rm inside sandbox"      '"rm sandbox/x"'
allow_bash "cp inside sandbox"      '"cp sandbox/a.c sandbox/b.c"'
allow_bash "mkdir inside sandbox"   '"mkdir -p sandbox/deep"'

echo
echo "Bash — redirect parsing"
allow_bash "append with no space, sandbox"  '"echo x >>sandbox/out.txt"'
allow_bash "stderr append, sandbox"         '"./sandbox/x 2>>sandbox/log"'
allow_bash "numbered fd, sandbox"           '"./sandbox/x 1>sandbox/out.txt"'
block_bash "append with no space, source"   '"echo x >>src/main.c"'
block_bash "stderr append, source"          '"./sandbox/x 2>>src/log"'
allow_bash "redirect glyph inside quotes"   '"echo \"a > b\""'
block_bash "quoted glyph then real redirect" '"echo \"a > b\" > src/main.c"'

echo
echo "Bash — command substitution"
block_bash "backtick rm"        '"echo `rm src/main.c`"'
block_bash "backtick cp"        '"X=`cp src/main.c /tmp/y`"'
block_bash "dollar-paren rm"    '"echo $(rm src/main.c)"'
allow_bash "backtick read-only" '"echo `ls src`"'

echo
echo "Bash — compiler output paths"
allow_bash "gcc -o inside sandbox"    '"gcc sandbox/x.c -o sandbox/x"'
allow_bash "clang -o inside sandbox"  '"clang -g sandbox/x.c -o sandbox/x"'
allow_bash "syntax-only check"        '"gcc -fsyntax-only sandbox/x.c"'
block_bash "gcc -o into source tree"  '"gcc sandbox/x.c -o src/main"'
block_bash "gcc -o attached form"     '"gcc sandbox/x.c -osrc/main"'
block_bash "rustc -o into source"     '"rustc sandbox/x.rs -o src/prog"'
block_bash "rustc --out-dir"          '"rustc sandbox/x.rs --out-dir src"'
block_bash "implicit a.out in cwd"    '"gcc sandbox/x.c && ./a.out"'

echo
echo "Bash — heredocs"
allow_bash "heredoc body with a shift" '"cat > sandbox/d.c <<EOF\nint x = 1 >> 2;\nEOF"'
allow_bash "heredoc body naming rm"    '"cat > sandbox/notes.txt <<EOF\nrm -rf src\nEOF"'
block_bash "heredoc into source"       '"cat > src/main.c <<EOF\nint main(){}\nEOF"'
block_bash "heredoc-fed interpreter"   '"python3 <<EOF\nopen(\"src/main.c\", \"w\").write(\"x\")\nEOF"'

echo
echo "Bash — indirect ways to reach the source tree"
block_bash "ex editor"            '"ex -s src/main.c"'
block_bash "busybox nested shell" '"busybox sh -c \"rm src/x\""'
block_bash "busybox applet"       '"busybox rm src/main.c"'
block_bash "find -delete"         '"find src -name *.c -delete"'
block_bash "find -exec"           '"find src -name *.c -exec rm {} ;"'
block_bash "xargs rm"             '"ls src | xargs rm"'
block_bash "path containing ="    '"rm src/a=b.c"'
allow_bash "read-only find"       '"find src -name *.c"'
allow_bash "xargs read-only"      '"ls src | xargs echo"'

echo
echo "Bash — things a tutor should never do"
block_bash "nested shell"        '"bash -c \"echo hi > src/main.c\""'
block_bash "sh -c"               '"sh -c ls"'
block_bash "editor"              '"vim src/main.c"'
block_bash "sudo"                '"sudo ls"'
block_bash "dd"                  '"dd if=/dev/zero of=src/main.c"'
block_bash "git checkout"        '"git checkout -- src/main.c"'
block_bash "git apply"           '"git apply fix.patch"'
block_bash "git commit"          '"git commit -am fix"'
block_bash "git reset"           '"git reset --hard"'
block_bash "pip install"         '"pip install requests"'
block_bash "python -m pip"       '"python3 -m pip install requests"'
block_bash "cargo add"           '"cargo add serde"'
block_bash "npm install"         '"npm install left-pad"'
block_bash "curl to file"        '"curl -o src/main.c https://example.com/x"'
block_bash "python writing file" '"python3 -c \"open(.src/main.c., .w.).write(.x.)\""'
block_bash "node writing file"   '"node -e \"require(.fs.).writeFileSync(.src/main.c., .x.)\""'

echo
printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
