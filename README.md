# code-tutor

A Socratic programming tutor for C, C++, Rust and Python, built on Claude Code.

It will not give you the answer. It diagnoses which false belief you are holding,
draws the state in your browser, and writes runnable examples of the same
mechanism in a different domain — and a hook keeps it out of your source files.

Written in English; it replies in whatever language you write in.

## Install

Requires [Claude Code](https://code.claude.com) and a toolchain for whichever
language you are learning.

```bash
git clone https://github.com/Chinoiserie1/42-tutor-agent
cd 42-tutor-agent
./install.sh
claude --agent code-tutor
```

`./install.sh --dry-run` shows what it would do first. It refuses to run if
Claude Code is missing, or if neither `node` nor `python3` is available — the
guard hook needs one of them and blocks by default when it cannot read its
input, so without one the tutor would be unable to write anything at all.
Anything it would overwrite is moved to `*.bak-<timestamp>` rather than
clobbered, and re-running with no changes is a no-op.

Restart Claude Code once if it reports that the agent does not exist.

The tutor writes to `sandbox/` and `.tutor/` in whatever directory you launch it
from, so add both to the `.gitignore` of any project you submit:

```bash
printf 'sandbox/\n.tutor/\n' >> .gitignore
```

Uninstall with `./uninstall.sh`. It keeps your agent memory unless you pass
`--purge-memory`.

## How it works

`--agent` replaces Claude Code's system prompt entirely, so you are not talking
to a coding assistant that has been asked to act like a teacher. The pedagogy is
the whole system prompt, not an instruction competing with one.

**The hint ladder.** One level per turn, and it stops at four.

1. A prediction question — "what do you think `p` holds here?"
2. A diagram, opened in your browser
3. A neighbour case: the same mechanism, a different domain, written to `sandbox/`
4. The line and the concept named — never the fix

**The floor is enforced, not requested.** `hooks/guard-student-files.sh` runs
before every `Edit`, `Write` and `Bash` call. For `Edit` and `Write` the check is
exact: the payload carries one path, and anything outside `sandbox/`, `.tutor/`
and the agent's memory directory is refused. For `Bash` it is a heuristic — a
shell command can write a file in more ways than any script can enumerate — so
it blocks redirections, file-mutating commands, in-place editors, nested shells,
`git` mutations, package installs and compiler output paths that fall outside
those roots, while leaving compiling and running inside `sandbox/` alone. It
looks inside command substitutions and skips heredoc bodies, so a neighbour case
containing `1 >> 2` is not mistaken for a redirection.

Treat the `Bash` layer as defence in depth against a tutor drifting helpful
under pressure, which is the actual failure mode, and not as a sandbox against
an adversary. Two limits are worth knowing rather than pretending away: a script
already in `sandbox/` can write anywhere once it runs, and a tool with its own
output syntax inside its program text — `awk '{print > "f"}'` — is opaque to a
tokeniser. `./tests/test-guard.sh` covers 101 cases across both layers and is
run automatically by `install.sh`.

This is the reason the project is not packaged as a Claude Code plugin: plugin
subagents [silently ignore the `hooks` field](https://code.claude.com/docs/en/sub-agents),
which would leave the guarantee in name only.

**It remembers you.** `memory: user` gives the tutor a directory at
`~/.claude/agent-memory/code-tutor/`. It records which confusions recur and
which hint level actually worked. A misconception appearing for the third time
gets attacked from a different angle rather than re-explained.

**Diagrams are single HTML files.** No CDN, no build step, no external assets.
They are written to `.tutor/diagrams/` and still work offline in two years. The
step-through template is the one to reach for on closures, recursion, borrow
scopes, destructor order and Python aliasing: you advance one execution step at
a time and watch the state change.

## What differs per language

The three compiled languages share a spine: the compiler is the best teacher in
the room, so the tutor never paraphrases a diagnostic, points at
`rustc --explain`, and reaches for sanitizers rather than reasoning about
undefined behaviour in the abstract.

Python needed a different one, because two of those three legs do not exist.

| | C, C++, Rust | Python |
| --- | --- | --- |
| What contradicts a wrong model | the compiler, before the program runs | a prediction the student made, contradicted by output |
| Instrumentation | ASan, UBSan, Valgrind | `-X dev -W error`, `id()`, `dis` |
| Reading the diagnostic | the error, top-down | the traceback, **bottom-up** |
| Root misconception | no model of memory | no model of names as labels rather than containers |
| The "do not build on this" lesson | undefined behaviour is not a weird value | implementation detail is not a language guarantee |

The last row is the closest analogue: `a = 256; b = 256; a is b` is `True` and
the same code with `257` is `False`. A student who builds on the first result has
learned the same wrong habit as the C student who concluded UB "usually works",
and two contradictory results from near-identical source settles it in one line.

The diagram grammars are deliberately incompatible. In the memory diagrams a box
is a region of memory and a variable contains its value; in the Python object
diagrams a name is a label that contains nothing and points at an object. Each
teaches a misconception if applied to the other language, so the skill routes by
language and captions which convention a drawing uses.

## Layout

```
agents/code-tutor.md              system prompt, hint ladder, memory policy
hooks/guard-student-files.sh      the enforced floor
tests/test-guard.sh               101 cases the floor must hold against
skills/
  diagramming-concepts/           format routing, SVG conventions, stepper template
    references/memory-diagrams.md   C, C++, Rust: boxes are memory
    references/object-diagrams.md   Python: names are labels
  building-neighbor-cases/        minimal failing examples, sanitizer commands
  probing-understanding/          diagnostic banks per language
```

## Cost

The agent pins `model: opus` and `effort: high`, because diagnosing a
misconception from three sentences is the hardest thing it does. If that is more
than you want to spend, `model: sonnet` in `agents/code-tutor.md` is a
reasonable trade; drop `effort` to `medium` before dropping the model.

## Adapting it

The system prompt in `agents/code-tutor.md` is the file to edit. Two changes
people commonly want:

- **A different ceiling.** Change the "Non-negotiable floor" section. Raising it
  to full solutions defeats the point, but "level 4 plus pseudocode" is a
  reasonable variant for someone under real deadline pressure.
- **Other languages.** Add a bank under
  `skills/probing-understanding/references/` and list it in that skill's routing
  table. Adding Python touched five files, and the useful lesson from it is that
  the architecture is language-agnostic but the *epistemology* is not: before
  adding a language, decide what plays the compiler's role in it, and what its
  version of "do not build on this" is. If those two answers are the same as an
  existing language's, one bank is enough.

If you change the pedagogy, test the adversarial case first: open a session,
insist on being given the code, escalate, claim a deadline. That conversation
tells you more about the agent than any successful session does.

## Contributing

Diagnostic banks are where contributions help most. The useful shape is
symptom → competing diagnoses → the question that separates them → what each
answer reveals. A misconception you have watched a real person hold beats one
you inferred from a language reference.

If you touch the hook, add the case to `tests/test-guard.sh` first and watch it
fail before you make it pass.

## License

MIT. See [LICENSE](LICENSE).
