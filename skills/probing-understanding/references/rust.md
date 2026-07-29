# Rust: symptoms, diagnoses, discriminating questions

## Contents
- Move versus borrow
- The borrow checker fights
- Lifetimes
- Clone as an escape hatch
- Traits and dispatch

## Move versus borrow

**Symptom** — E0382, use of a moved value; or clones everywhere to make it compile.

Competing diagnoses:
1. No model of the move: expects a copy, as in C++ or Java.
2. Has the move model, does not know `&` avoids it.
3. Knows both, unsure which a given function signature requires.

Discriminating question — show:

```rust
let s = String::from("hi");
let t = s;
```

Ask: "What ran on that second line, and what does `s` hold now?"

- "It copied" → diagnosis 1. Nothing ran; the ownership of one heap buffer
  changed hands. Show the move diagram: one buffer, the source binding greyed.
- "It moved, so `s` is empty" → close, but "empty" is the wrong word. `s` is not
  usable at all — the compiler will not let you look. Not a runtime state.
- Correct → ask them to write the version that does not move, to separate
  diagnosis 2 from 3.

Contrast with `let n = 5; let m = n;` — asking why one moves and the other does
not takes them straight to `Copy`.

## The borrow checker fights

**Symptom** — E0502, E0499. Rearranges code at random until it compiles.

Question, before anything else: "**What would go wrong at runtime if the compiler
accepted this?**"

This is the highest-value question in Rust teaching. Nine times out of ten the
student finds a real bug — a vector reallocating while a reference into it is
held, two paths mutating the same value. At that moment the checker stops being
arbitrary, and no explanation of the rules was needed.

Only if they genuinely cannot find a problem does the rule itself need
explaining — and then it is usually a case where the analysis is conservative,
which is worth saying honestly.

Then: `rustc --explain E0502`, read together. These are written to be taught from.

## Lifetimes

**Symptom** — adds `'a` by pattern matching until it compiles; cannot say what
it means.

Question: "What is `'a` a name for?" The answer is a *region of code*, not a
duration, not a value, not an object. A student who says "how long it lives" has
a near-miss model that will fail on the next signature.

Draw the timeline: horizontal bars for each value's live range. A lifetime error
is a bar ending before the bar that refers to it. Visible at a glance.

Never explain elision before the explicit form. Elision is a shorthand for a
model the student does not have yet.

## Clone as an escape hatch

**Symptom** — `.clone()` scattered to silence the checker.

Question: "What did the compiler stop you from doing, and does this clone let
you do it, or does it avoid needing to?"

Do not moralise about the performance cost — a clone is often the right answer.
The problem is a clone inserted without knowing what it bought. Sometimes the
correct conclusion is "yes, clone here", reached deliberately.

## Traits and dispatch

**Symptom** — confusion between `impl Trait`, `dyn Trait`, and generic bounds.

Question: "At which point is it decided which function body runs — compile time
or run time?" That single axis organises the whole area, and the answer follows
from it rather than being memorised as three separate syntaxes.
