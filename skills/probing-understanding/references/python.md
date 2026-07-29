# Python: symptoms, diagnoses, discriminating questions

## Contents
- Names and objects
- Mutable default arguments
- Aliasing and copying
- Scope and closures
- Iterators and laziness
- Truthiness and None
- Exceptions
- Class attributes versus instance attributes
- Equality and hashing
- Type hints
- Implementation detail versus guarantee

Python has no compiler to argue on your behalf and no undefined behaviour to
demonstrate. Almost everything below reduces to one root model: **a name is a
label bound into a namespace, and it never holds a value.** Diagnose there
first; several of the symptoms in this file are the same misconception wearing
different clothes.

## Names and objects

**Symptom** — "I passed it to a function and the function changed it" — or the
reverse, "I passed it and my change did not stick".

Competing diagnoses:
1. Believes a variable is a box holding a value, so assignment copies.
2. Has the reference model, no distinction between rebinding and mutating.
3. Believes Python passes "by value for numbers, by reference for lists".

Discriminating question — show both, together:

```python
def f(xs):
    xs = xs + [4]

def g(xs):
    xs.append(4)

a = [1, 2, 3]
f(a)
g(a)
```

Ask: "What is `a` after each call, and why do the two differ?"

- Same answer for both → diagnosis 1 or 2. Follow with: "which line rebinds a
  name, and which line changes an object?" That is the whole distinction.
- Explains it as "lists are passed by reference" → diagnosis 3. This model gets
  the right answer here and fails on `def h(n): n += 1`. Ask them to predict
  that one; when it does not mutate, the by-reference story collapses and you
  can replace it rather than patch it.
- Correct on both, with rebinding named → the model is there.

The intervention for all three is the same object diagram: namespace on the
left, objects on the right, arrows for bindings. Draw the state after `f` and
after `g` side by side. See the diagramming skill.

Follow-up worth asking once they have it: "what does `id(a)` do before and after
each call?" `id()` is Python's nearest thing to printing a pointer, and it makes
the two cases visibly different.

## Mutable default arguments

**Symptom** — a function accumulates results across calls it should not.

```python
def add(item, bucket=[]):
    bucket.append(item)
    return bucket
```

Question, before any explanation: "How many list objects does this program
create, and when?"

- "One per call" → the core misconception: the default is imagined as
  re-evaluated each time. It is evaluated once, when the `def` runs.
- "One, at definition" → they have it; the behaviour follows without further
  explanation.

The demonstration is `print(add.__defaults__)` between two calls. Watching the
default itself grow is the whole lesson, and it is one line.

Do not lead with the `None` idiom. It is only memorable as the answer to a
problem the student has watched happen.

## Aliasing and copying

**Symptom** — changing one thing changed another; `copy()` "did not work".

Question, on a nested structure:

```python
import copy
grid = [[0] * 3] * 3
grid[0][0] = 1
```

Ask: "How many inner lists exist, and what does `grid` look like now?"

- Expects one changed cell → they read `* 3` as "make three of these" rather
  than "repeat this reference three times".
- Then, separately: `shallow = copy.copy(nested)` versus
  `deep = copy.deepcopy(nested)`. "Which objects are shared between the original
  and each copy?" A student who cannot answer this is one arrow away in the
  diagram, not one paragraph away in prose.

Draw it. This is the single strongest case for the object diagram in Python: the
picture of three arrows pointing at one list ends the conversation immediately.

## Scope and closures

**Symptom** — `UnboundLocalError`, or a list of functions that all return the
same value.

For `UnboundLocalError`, question: "Which line makes this name local, and what
happens to reads that come before it?" The answer — the assignment anywhere in
the body decides it for the whole body, at compile time — is a surprise worth
letting land before mentioning `global` or `nonlocal`.

For late binding, show:

```python
fs = [lambda: i for i in range(3)]
print([f() for f in fs])
```

Ask: "What does this print?" Almost everyone says `[0, 1, 2]`.

- Wrong prediction → ask the follow-up that does the teaching: "when does the
  body of the lambda look up `i` — when the lambda is made, or when it is
  called?" They can usually answer that correctly even after predicting wrong,
  and then they derive `[2, 2, 2]` themselves.

Never introduce the `i=i` default-argument trick before this. It is a fix for a
mechanism they do not yet see, and taught early it becomes a superstition.

## Iterators and laziness

**Symptom** — a generator or `map`/`filter`/`zip` result is empty the second
time, or `len()` fails on it.

Question: "How many times can this be consumed, and what is left in it
afterwards?" Then have them run the loop twice and predict the second output.

A student who expects a list is holding a container model. The discriminating
follow-up is "what does this object know about its contents?" — a list knows all
of them, a generator knows only how to produce the next one. That distinction
explains the empty second pass, the missing `len()`, and the memory advantage,
all at once.

## Truthiness and None

**Symptom** — a check that is wrong for `0`, `""`, or `[]`; or `== None`.

Question, on `if not result:`: "Name three different values that take this
branch, and say whether the code wants all three."

The gap is almost never "does not know what is falsy". It is not having noticed
that "absent" and "empty" and "zero" are three different conditions that this
one check collapses into one. Once stated that way the fix is theirs.

For `is None` versus `== None`, ask what `==` can do that `is` cannot — the
answer, that `__eq__` is user-defined and can be made to lie, is the reason for
the convention.

## Exceptions

**Symptom** — `except:` or `except Exception: pass`; or a traceback the student
has not read.

Before anything else, on a traceback: "Read me the last line, then tell me which
frame is the last one you wrote." Students read tracebacks top-down and give up
in library code. The reading order is the skill; teach that before the specific
error.

For blanket handlers, question: "Which exceptions do you want to handle here,
and what should happen to the ones you did not think of?" A student who answers
"all of them" has not yet distinguished an expected condition from a bug. That
distinction, not a list of exception classes, is the lesson.

## Class attributes versus instance attributes

**Symptom** — every instance shares one list; or an assignment in a method
"created" an attribute that was supposed to be shared.

```python
class Basket:
    items = []
```

Question: "Where does `items` live, and how many exist when I make two
baskets?" Then: "what does `self.items.append(x)` do, and what does
`self.items = [x]` do?" The two halves are mutation and rebinding again —
connect it explicitly to the names-and-objects section, because a student who
has already met that model will get this one for free.

## Equality and hashing

**Symptom** — an object appears twice in a `set`, or a dict lookup misses a key
that "is the same".

Question: "What makes two of these equal, and does the thing you put in the set
know that?" A student who has defined `__eq__` without `__hash__` has told
Python two things that contradict; ask them which one the set uses.

Worth reaching for only when it comes up. Do not pre-emptively teach the
contract; it is dull until it has bitten.

## Type hints

**Symptom** — "I annotated it as `int` and it still got a string".

Question: "Who checks this, and when?" The answer — nobody, at runtime, unless
you run a separate tool — is short, and the misconception is worth killing
immediately because it produces false confidence.

Follow with: "so what are they for?" Documentation and static analysis are real
answers; the student should hold both, not conclude annotations are pointless.

## Implementation detail versus guarantee

**Symptom** — reasoning from something that happens to be true on CPython.

The demonstration is two lines:

```python
a = 256; b = 256; print(a is b)
a = 257; b = 257; print(a is b)
```

Question, asked *before* running: "will these print the same thing?"

- "Yes" → then run it. `True` and `False` from near-identical source is the
  entire argument, and it needs no explanation afterwards. Ask what they now
  think `is` compares.
- Some students have read about small-int caching and predict correctly.
  Follow up with "is that in the language, or in this interpreter?" — the
  distinction is the actual lesson, not the caching.

This is Python's counterpart to undefined behaviour in C: not the same
mechanism at all, but the same failure of reasoning, and the same cure. Other
cases worth having ready: string interning, and dict insertion order (a
guarantee since 3.7, and an implementation detail before that — a good example
of the line moving).
