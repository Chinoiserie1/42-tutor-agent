# Memory diagrams for C, C++ and Rust

Conventions for hand-written SVG. Read this before drawing anything involving
addresses, ownership, or object lifetime.

## Contents

- Shared visual grammar
- Stack frames
- Heap blocks and pointers
- C: the three classic diagrams
- C++: lifetime and value categories
- Rust: moves, borrows, lifetimes
- Palette and type

## Shared visual grammar

One rule above all: **a box is a region of memory, an arrow is an address.**
Never draw an arrow for anything else — not for control flow, not for "relates
to", not for type relationships. In these three languages the arrow means one
thing, and diluting it destroys the diagram's value.

| Mark | Means |
| --- | --- |
| Solid rectangle | Allocated, initialised memory |
| Dashed rectangle | Memory that exists but is uninitialised |
| Grey-filled rectangle | Memory that has been freed or whose frame popped |
| Solid arrow | A valid pointer or reference |
| Arrow with a cross through it | A pointer whose target is gone (dangling) |
| Hairline bracket to the left | A scope or lifetime span |

Draw addresses as `0x7ffd…a8`. Truncation keeps attention on relationships.

## Stack frames

Stack grows **downward** on the page, one bordered box per frame, `main` at
top. Label each frame with the function name in the top-left corner in small
caps. Inside, one row per local: name, value, address.

When a frame pops, do not delete it — fill it grey and keep it in place. The
teaching point is almost always that the memory still exists and the pointer to
it still holds the same number; what changed is that nobody promised you
anything about it. Deleting the box teaches the wrong lesson.

## Heap blocks and pointers

Heap sits in a separate column to the right, no vertical ordering implied.
Show the block's size when it matters. For `malloc` results, include a row for
"header" if the student is confused about why `free` needs no size argument.

A pointer variable is a box on the stack containing a hex value, with an arrow
leaving it. Draw the hex value *and* the arrow — students who think a pointer
"is" an arrow rather than "contains a number" hold the single most common C
misconception, and this dual notation attacks it directly.

## C: the three classic diagrams

**Variable versus address.** Two boxes side by side: `int x` holding `42`, and
`int *p` holding `0x…` with an arrow to `x`. Annotate `p`, `*p` and `&x`
against the drawing. Most early pointer confusion dissolves here.

**Returning a pointer to a local.** Two panels: before return (frame live,
arrow solid) and after return (frame grey, arrow crossed, pointer value
unchanged). The unchanged value is the point.

**Array decay.** The array as a contiguous run of boxes with one base address;
then the parameter as a separate pointer box in the callee frame. Put
`sizeof` results on both to show why the size is lost.

## C++: lifetime and value categories

For copy versus move, draw two panels. Copy: two independent heap blocks, two
arrows. Move: one heap block, the source's pointer box now holding `nullptr`,
greyed. Label the moved-from object "valid but unspecified" — not "invalid",
which is the misconception you are trying to prevent.

For RAII, use the scope bracket in the left margin and mark the destructor call
at the closing brace. When teaching exception safety, draw the unwinding path
as a separate marginal annotation, never as an arrow.

For vtables: object box holding a vptr, arrow to a per-class vtable box, slots
in the vtable holding arrows to function boxes. This is the one case where
arrows point at code rather than data; say so in the caption.

## Rust: moves, borrows, lifetimes

**Move.** Same as C++ move minus the null: the source binding box is greyed out
entirely and annotated "moved from — no longer usable". The heap block is
untouched. Emphasise that nothing was copied and nothing ran.

**Borrow.** The reference is a box containing an address, with the scope
bracket showing exactly where the borrow starts and ends. Then draw the
conflicting access *outside* that bracket to show why the code the student
wanted is fine, or *inside* it to show why it is not. The bracket is the whole
explanation of `E0502`.

**Lifetimes.** A timeline, not a memory picture. Horizontal axis is program
order, one horizontal bar per value showing where it is alive. A lifetime error
is a bar that ends before the bar that refers to it — visible at a glance in a
way that no prose about `'a` achieves.

Never draw the borrow checker as a gatekeeper or a guard. It checks a property
of the program; anthropomorphising it reinforces the belief that it is an
obstacle rather than an analysis.

## Palette and type

Match the stepper template so a session looks like one set of drawings:

```
paper   #FBFAF7    ink      #16233A    hairline #C8CBD4
changed #B07D2B    invalid  #A8362A    freed    #E4E2DC
```

Monospace for every value and identifier. Sans-serif small caps for structural
labels (frame names, column headers). Serif only for prose captions. Stroke
width 1.25 for boxes, 1.5 for arrows, 0.75 for scope brackets.
