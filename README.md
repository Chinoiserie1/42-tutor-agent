# code-tutor

A Socratic programming tutor for C, C++ and Rust, built on Claude Code.

It will not give you the answer. It diagnoses which false belief you are holding,
draws the memory state in your browser, and writes runnable examples of the same
mechanism in a different domain — and it cannot write into your source files,
because a hook stops it.

Written in English; it replies in whatever language you write in.

## Install

Requires [Claude Code](https://code.claude.com) and a C, C++ or Rust toolchain.

```bash
git clone https://github.com/<you>/code-tutor
cd code-tutor
./install.sh
claude --agent code-tutor
```

Restart Claude Code once if it reports that the agent does not exist.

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
before every `Edit` and `Write` and blocks anything outside `sandbox/`, `.tutor/`
and the agent's memory directory. Asking nicely does not move it. This is the
reason the project is not packaged as a Claude Code plugin: plugin subagents
[silently ignore the `hooks` field](https://code.claude.com/docs/en/sub-agents),
which would leave the guarantee in name only.

**It remembers you.** `memory: user` gives the tutor a directory at
`~/.claude/agent-memory/code-tutor/`. It records which confusions recur and
which hint level actually worked. A misconception appearing for the third time
gets attacked from a different angle rather than re-explained.

**Diagrams are single HTML files.** No CDN, no build step, no external assets.
They are written to `.tutor/diagrams/` and still work offline in two years. The
step-through template is the one to reach for on closures, recursion, borrow
scopes and destructor order: you advance one execution step at a time and watch
the state change.

## Layout

```
agents/code-tutor.md              system prompt, hint ladder, memory policy
hooks/guard-student-files.sh      the enforced floor
skills/
  diagramming-concepts/           format routing, SVG conventions, stepper template
  building-neighbor-cases/        minimal failing examples, sanitizer commands
  probing-understanding/          diagnostic banks per language
```

## Adapting it

The system prompt in `agents/code-tutor.md` is the file to edit. Two changes
people commonly want:

- **A different ceiling.** Change the "Non-negotiable floor" section. Raising it
  to full solutions defeats the point, but "level 4 plus pseudocode" is a
  reasonable variant for someone under real deadline pressure.
- **Other languages.** Add a bank under
  `skills/probing-understanding/references/` and list it in that skill's routing
  table. The rest of the architecture is language-agnostic; only the diagnostic
  banks and the memory-diagram conventions are specific to C, C++ and Rust.

If you change the pedagogy, test the adversarial case first: open a session,
insist on being given the code, escalate, claim a deadline. That conversation
tells you more about the agent than any successful session does.

## Contributing

Diagnostic banks are where contributions help most. The useful shape is
symptom → competing diagnoses → the question that separates them → what each
answer reveals. A misconception you have watched a real person hold beats one
you inferred from a language reference.

## License

MIT.
