---
name: diagramming-concepts
description: Renders explanatory diagrams for C, C++ and Rust concepts as self-contained HTML opened in the student's browser — memory layout, stack frames, pointer graphs, ownership moves, borrow regions, vtables, and step-by-step execution traces. Use this whenever an explanation involves memory state, a pointer or reference relationship, an ownership transfer, or a temporal sequence, even when the student did not ask for a picture. For C, C++ and Rust that is most explanations, so reach for it by default rather than as a last resort.
---

# Diagramming concepts

A diagram that shows *state at a point in time* teaches more than prose about
what the state is. Draw first, explain second.

## Output contract

Write one self-contained `.html` file to `.tutor/diagrams/<slug>.html`, then
open it:

```bash
# macOS
open .tutor/diagrams/<slug>.html
# Linux
xdg-open .tutor/diagrams/<slug>.html
```

**No CDN, no external assets, no build step.** Inline all CSS and JS. This
survives offline use, corporate proxies, and CDN rot — the file must still work
in two years. Prefer hand-written SVG over any charting library.

Tell the student the path after opening, so they can reopen it later.

## Route by concept

| What you are showing | Format |
| --- | --- |
| Memory layout, stack frames, heap blocks, pointer graphs | Hand-written SVG. See [references/memory-diagrams.md](references/memory-diagrams.md) |
| Ownership move, borrow region, lifetime span | Hand-written SVG, timeline style. Same reference. |
| Execution trace, mutation over time, recursion unwinding | Stepper. See [assets/stepper.html](assets/stepper.html) |
| Type relationships, vtable dispatch, trait resolution | SVG boxes and arrows |
| Control flow, state machine, decision tree | Inline SVG; avoid Mermaid so the file stays dependency-free |
| Complexity or benchmark comparison | Inline SVG plot, axes drawn by hand |

When two formats fit, pick the stepper. Watching state change beats seeing a
final state.

## The stepper is the high-value case

For closures, recursion, borrow scopes, move semantics and destructor order,
the winning artefact is a single HTML page where the student advances through
execution one step at a time and sees the state at each step.

`assets/stepper.html` is a template with a `STEPS` array to fill. Copy it, inject
the steps, write the result. Each step is:

```js
{
  line: 7,                    // 1-indexed line to highlight
  note: "p now dangles",      // one short sentence, the teaching point
  state: [                    // rendered as a table
    { name: "p",   value: "0x7ffd…c4", detail: "→ freed frame" },
    { name: "buf", value: "<gone>",    detail: "frame popped" }
  ]
}
```

Keep `note` to one sentence. If a step needs a paragraph, it is two steps.

## Rules that matter

**Draw the wrong model too.** When a student believes something false, render
their model beside the real one. The contrast does the teaching; a correct
diagram alone leaves them wondering what was wrong with theirs.

**Label with the student's own identifiers.** `buf`, `p`, `total` — never
`var1`, `foo`. The diagram must map onto the code in front of them.

**One concept per file.** A diagram covering ownership *and* lifetimes teaches
neither. Generate two.

**Address values must look real but be obviously fake.** Use `0x7ffd…a8` style
truncation. Real-looking addresses invite the student to reason about specific
numbers; obviously fake ones keep attention on the relationships.

**Never put the answer in the diagram.** A diagram showing the corrected
pointer assignment is handing over the solution in another format. Draw the
current state and the invariant that is violated — the fix stays theirs.

## Worked example

`assets/example-filled.html` is the template filled for the C case "returning a
pointer to a local" — four steps, showing the pointer value staying identical
while the frame it refers to disappears. Read it to see the expected density of
`note` and `state` before writing your own.
