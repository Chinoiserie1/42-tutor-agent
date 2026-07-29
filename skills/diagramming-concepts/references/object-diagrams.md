# Object diagrams for Python

Conventions for hand-written SVG showing names, objects and references. Read
this before drawing anything involving assignment, mutation, aliasing or
copying.

For C, C++ and Rust use [memory-diagrams.md](memory-diagrams.md) instead. The
two grammars are deliberately different and must not be mixed in one drawing.

## Contents

- Why this is not a memory diagram
- Shared visual grammar
- Namespaces
- Objects
- The four diagrams that carry most of Python
- What not to draw
- Palette and type

## Why this is not a memory diagram

In C a box is a region of memory and a variable *contains* its value. Drawing
Python that way teaches the misconception you are trying to remove: that a name
is a container.

In Python **a name is a label, not a box.** It has no size, no address worth
showing, and no contents — it points at an object, or it is not bound at all.
Every object lives in the same conceptual place; there is no stack-versus-heap
distinction to draw, and inventing one adds a false detail the student will
later have to unlearn.

So: names on the left as a list of labels, objects on the right as boxes,
arrows from label to object. Never draw a value inside a name.

## Shared visual grammar

| Mark | Means |
| --- | --- |
| Rounded box, right column | An object |
| Bare label, left column | A name bound in a namespace |
| Solid arrow, label → object | A binding |
| Arrow between objects | One object holds a reference to another |
| Grey-filled object | Unreachable: nothing refers to it any more |
| Dashed label with no arrow | A name that exists in the code but is unbound |
| Ochre arrow | The binding that changed in this step |
| Hairline frame around labels | One namespace: a module, a function call, a class body |

Type goes in the object box, in small caps, above the value: `list`, `int`,
`str`. Students who cannot see the type will read `[1, 2]` and `(1, 2)` as the
same thing.

Show `id()` only when the point *is* identity — aliasing, `is` versus `==`,
interning. Otherwise it is noise. When you do show it, truncate as `0x7f3a…c0`
so nobody reasons about the digits.

## Namespaces

Each namespace is a hairline-framed column of labels, titled with what it is:
`module`, `add()`, `class Basket`. Stack them vertically in call order, most
recent at the bottom, but do **not** draw them as a stack of frames with sizes —
that is the C diagram and it re-imports the container model.

When a call returns, grey the namespace frame and drop its arrows. Objects it
referred to stay drawn: whether they survive depends on whether anything else
still points at them, and that is usually the question worth asking.

For `global` and `nonlocal`, draw the arrow from the inner namespace's label
crossing out to the outer namespace, and say in the caption which namespace the
binding actually lands in.

## Objects

One box per object, never per name. Two names bound to the same object is the
single most important thing this notation can show, and it only works if you
resist drawing a second box.

Containers get a row per slot, each slot holding an arrow rather than a value:

```
list                          int
┌──────────────┐             ┌─────┐
│ 0  ──────────┼────────────▶│  1  │
│ 1  ──────────┼──────┐      └─────┘
└──────────────┘      └─────▶ ...
```

For small immutables (`int`, `str`, `bool`, `None`) it is acceptable to write
the value inside the slot instead of drawing an arrow, *except* when the point
is identity or interning. State which convention you are using in the caption.

Mark mutability on the box: a small `mut` tag on `list`, `dict`, `set` and
user-defined objects. Half of Python's surprises are a mutable object reached
through two names, and the tag is what makes the student ask the right question.

## The four diagrams that carry most of Python

**Rebinding versus mutation.** Two panels, same starting state. Left panel:
`xs = xs + [4]` — a *new* list object, the local label swung to it, the original
untouched and still pointed at from the caller. Right panel: `xs.append(4)` —
one list object, a new slot, no arrow moved. Put them side by side. This one
drawing answers "why did my change not stick" permanently.

**Aliasing.** `b = a` on a list: one object, two labels, two arrows. Then the
mutation, and the caption asking what `a` looks like now. Draw the wrong model
beside it — two separate boxes — because that is what the student is holding and
the contrast is what teaches.

**Shallow versus deep copy.** Three columns: original, `copy.copy`, and
`copy.deepcopy`, over a nested list. The shallow copy is a new outer box whose
slots point at the *same* inner objects. Students who have only read the
definition will draw this wrong; ask them to draw it before you do.

**The mutable default.** The function object itself as a box, with a
`__defaults__` slot pointing at the list. Then the same list after two calls,
with two elements. Showing that the default hangs off the *function*, drawn once
at definition, is the whole explanation.

## What not to draw

**Never draw the fix.** A diagram of the corrected `bucket=None` version hands
over the solution in another format. Draw the current state and the invariant
being violated.

**No addresses for their own sake.** A column of `id()` values invites the
student to reason about numbers that mean nothing.

**No reference counts** unless the student asked about garbage collection.
It is a true detail that pulls attention away from the model being taught.

**No stack-versus-heap split.** It is not a distinction the Python object model
makes, and drawing it undoes the work of this whole notation.

**One concept per file.** Aliasing *and* closures teaches neither. Generate two.

## Palette and type

Same as the stepper template and the memory diagrams, so a session looks like
one set of drawings:

```
paper   #FBFAF7    ink      #16233A    hairline #C8CBD4
changed #B07D2B    invalid  #A8362A    freed    #E4E2DC
```

Here `invalid` marks an unbound name or a raised exception, and `freed` marks an
unreachable object. Monospace for every value and identifier. Sans-serif small
caps for structural labels (namespace titles, type tags). Serif only for prose
captions. Stroke width 1.25 for boxes, 1.5 for arrows, 0.75 for namespace
frames.
