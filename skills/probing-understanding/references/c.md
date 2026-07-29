# C: symptoms, diagnoses, discriminating questions

## Contents
- Pointers and addresses
- Frame lifetime
- Arrays and decay
- Undefined behaviour
- Strings

## Pointers and addresses

**Symptom** — segfault on `*p = x`, or confusion between `p`, `*p`, `&p`.

Competing diagnoses:
1. No distinction between a variable and its address.
2. Believes a pointer *is* the target rather than *holds* its address.
3. Has the model, mixed up declaration syntax (`int *p` reads as "`*p` is an int").

Discriminating question — show:

```c
int x = 42;
int *p = &x;
```

Ask: "How many integers exist in memory here, and how many addresses?"

- "One integer, one address" → model is fine, go to syntax (diagnosis 3).
- "Two integers" → diagnosis 1. Draw the variable-versus-address diagram.
- Hesitation, or "the pointer is 42" → diagnosis 2. Make them print `p` and
  `*p` side by side; seeing the hex number is the intervention.

Follow-up when needed: "What does `sizeof(p)` give, and what does `sizeof(*p)`
give?" A student who cannot separate these does not yet have the box model.

## Frame lifetime

**Symptom** — returns a pointer to a local; garbage or intermittent correctness.

Question: "After the function returns, what is *in* the memory the pointer
refers to?"

- "Nothing" / "it is deleted" → the frame is imagined as destroyed. Show the
  greyed-frame diagram: the bytes are still there, the *promise* is gone.
- "Still my value, that's why it sometimes works" → close to correct but missing
  the point that correctness is not the criterion. Compile at `-O2` and show it
  break.

## Arrays and decay

**Symptom** — `sizeof` inside a function gives 8; passes an array expecting a copy.

Question: given `void f(int a[10])`, "what does `sizeof(a)` give inside `f`, and
why?" Then: "how would you write `f` so that it *cannot* be passed the wrong
length?" The second question reveals whether they know the parameter is a
pointer or are pattern-matching.

## Undefined behaviour

**Symptom** — "it works, so it's fine", or expects a specific wrong value.

Question, on a program with a clear UB such as signed overflow or reading past
an array: "If this is undefined behaviour, what is the compiler allowed to do?"

- "Give a random value" → the central misconception. UB is a constraint on the
  *program*, not a value. Demonstrate with `-O0` versus `-O2` producing different
  output from identical source, or with an optimiser deleting a check entirely.
- "Anything, including things earlier in the program" → they have it.

Do not argue this one. Two contradictory outputs from one source file settles it.

## Strings

**Symptom** — off-by-one, or `strlen` versus `sizeof` confusion.

Question: "How many bytes does `char s[] = "hi"` occupy, and how many does
`strlen(s)` return?" A student who answers 3 and 2 and can say why has the
model. One who answers 2 and 2 has not internalised the terminator as data.
