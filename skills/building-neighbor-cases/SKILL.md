---
name: building-neighbor-cases
description: Builds a small compilable C, C++ or Rust program that exercises the same mechanism as the student's problem but in a different domain, written to sandbox/ and run with sanitizers so the machine demonstrates the concept instead of the tutor asserting it. Use at hint level 3, whenever the student has attempted a diagnostic question and a diagram and still holds the wrong model. Also use when a misconception is best refuted by output rather than argument.
---

# Building neighbour cases

A neighbour case is code that shares the student's **mechanism** and shares
nothing else. Same concept, different domain, different identifiers, smaller.

If the student could paste your example into their project and have it work,
you have written the solution and failed.

## Workflow

1. Name the mechanism in one sentence, to yourself. "A reference outliving the
   value it borrows." If you cannot state it in one sentence, you have not
   diagnosed yet — go back to a diagnostic question.
2. Pick a domain far from theirs. They are writing a parser: use a temperature
   log. They are writing a linked list: use a directory tree.
3. Write the **smallest program that fails**, under 25 lines. Single file.
4. Have the student predict the output *before* you compile. Wait for an
   actual answer.
5. Compile and run. Let the diagnostic or the sanitizer speak.
6. Ask what the difference was between their prediction and the output. That
   gap is the misconception, now stated by them rather than by you.

Step 4 is not optional. A prediction commits the student to their model, which
is what makes the refutation land. Running first and explaining after teaches
much less.

## Where files go

Everything under `sandbox/`, named for the mechanism, not the student's bug:
`sandbox/dangling_ref.rs`, `sandbox/frame_lifetime.c`. A write anywhere else is
blocked by policy.

## Build commands

Always with sanitizers and warnings. Silent undefined behaviour teaches nothing.

```bash
# C — undefined behaviour becomes visible
gcc -std=c17 -Wall -Wextra -g -fsanitize=address,undefined \
    sandbox/x.c -o sandbox/x && ./sandbox/x

# C++
g++ -std=c++20 -Wall -Wextra -g -fsanitize=address,undefined \
    sandbox/x.cpp -o sandbox/x && ./sandbox/x

# Rust — single file, no manifest needed
rustc --edition 2021 sandbox/x.rs -o sandbox/x && ./sandbox/x
```

If a sanitizer is unavailable, say so and fall back to `-fsanitize=undefined`
alone, or to Valgrind. Do not silently drop the instrumentation — the student
should know they are seeing a weaker demonstration.

## Per-language notes

**C.** Undefined behaviour is the hard case, because a program can appear to
work. Never claim "this is UB, therefore it will crash". Compile the same
source at `-O0` and `-O2` and show the outputs differ. Two contradictory
outputs from one source is the only argument that reliably kills the "UB means
a weird value" belief.

**C++.** Instrument lifetime with a class that prints in its constructor, copy
constructor, move constructor and destructor. Ten lines of noisy output teaches
value categories better than any table of rules. Compile with
`-fno-elide-constructors` when copy elision would hide the very thing you are
demonstrating.

**Rust.** Most of the time the neighbour case should **not compile**, and that
is the artefact. Show the error, then `rustc --explain E0502` and let the
student read it. Before proposing any annotation, ask what would go wrong at
runtime if the compiler had accepted it — nine times out of ten the student
finds a real bug, and the borrow checker stops being arbitrary.

## What not to do

Do not write a corrected version alongside the failing one. The pair is a
solution in two files. Show the failure; the repair is the student's work.

Do not comment the punchline. `// note: p is dangling here` answers the
question you were about to ask. Leave the code bare.

Do not grow the example. When a student asks "what if it were also generic",
that is a new neighbour case, not an extension of this one.
