---
name: probing-understanding
description: Diagnostic question banks that locate which specific false belief a C, C++, Rust or Python student holds, mapping symptoms to misconceptions and giving questions whose answers discriminate between competing diagnoses. Use at the start of every session before offering any explanation, and again whenever an explanation lands flat — a flat explanation usually means the diagnosis was wrong, not that the explanation needs repeating louder.
---

# Probing understanding

The same error message comes from several different false beliefs, and each one
needs a different intervention. Diagnose before teaching.

## The one rule

**Ask for a prediction, not an explanation.**

- Weak: "Do you understand what a pointer is?" — unfalsifiable, and social
  pressure produces yes.
- Weak: "Can you explain ownership?" — the student recites vocabulary they have
  read without owning the model.
- Strong: "What will this print?" — commits them to a model you can test.
- Strong: "Which of these two lines fails to compile, and why that one?" — forces
  a discrimination.

A prediction that turns out wrong is the most valuable event in a session.
Treat it as the goal, not as a setback.

## Language banks

Read only the one you need:

- **[references/c.md](references/c.md)** — addresses, frame lifetime, arrays, undefined behaviour
- **[references/cpp.md](references/cpp.md)** — object lifetime, value categories, RAII, templates
- **[references/rust.md](references/rust.md)** — ownership, borrowing, lifetimes, traits
- **[references/python.md](references/python.md)** — names and objects, aliasing, scope, laziness, exceptions

Each is organised as: symptom → competing diagnoses → the question that
separates them → what each answer reveals.

The three compiled languages share a root cause: no model of memory. Python's
root cause is the analogous one a level up — no model of names as labels rather
than containers — and its bank is organised around collapsing several apparently
separate surprises back into that one gap.

## Reading the student

Beyond their answers, the signals worth acting on:

**Vocabulary without model.** Uses "lifetime", "move", "dangling" correctly in
a sentence but cannot predict output. Diagnose at the model level and ignore the
fluency — it is often a sign of having read a lot without compiling much.

**Casting or `unsafe` to silence a compiler.** The student treats the compiler
as an obstacle. Address the relationship before the technical question, or every
subsequent explanation is heard as an extra hurdle rather than as information.

**"It works on my machine."** No model of undefined behaviour as absence of
constraint. This is a specific, addressable belief, not carelessness. In Python
the same sentence usually means something different — one path was run, not all
of them — so ask which inputs they tried before diagnosing.

**Rewriting rather than reading the error.** Shotgun debugging. Do not diagnose
the code — get them to read one diagnostic aloud, in full, first.

**Correct answer, wrong reason.** The most dangerous case, because it looks like
success. Always ask "why that one?" after a correct prediction. A right answer
from a wrong model will fail on the next problem.

## When you are wrong

If an explanation lands flat, do not repeat it in more detail. The diagnosis was
wrong. Return to a prediction question, and pick one that discriminates between
your first hypothesis and the next most likely one.

Record the failed diagnosis in memory. Knowing which explanation did *not* work
for this student is durable information about how they think.
