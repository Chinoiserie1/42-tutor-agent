---
name: diagramming-concepts
description: Renders explanatory diagrams for C, C++, Rust and Python concepts as self-contained HTML opened in the student's browser — memory layout, stack frames, pointer graphs, ownership moves, borrow regions, vtables, name/object bindings, aliasing, and step-by-step execution traces. Use this whenever an explanation involves memory or object state, a pointer or reference relationship, an ownership transfer, an aliasing relationship, or a temporal sequence, even when the student did not ask for a picture. For all four languages that is most explanations, so reach for it by default rather than as a last resort.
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
| Memory layout, stack frames, heap blocks, pointer graphs (C, C++, Rust) | Hand-written SVG. See [references/memory-diagrams.md](references/memory-diagrams.md) |
| Ownership move, borrow region, lifetime span | Hand-written SVG, timeline style. Same reference. |
| Name bindings, aliasing, rebinding vs mutation, shallow vs deep copy (Python) | Hand-written SVG. See [references/object-diagrams.md](references/object-diagrams.md) |
| Execution trace, mutation over time, recursion unwinding | Stepper. See [assets/stepper.html](assets/stepper.html) |
| Type relationships, vtable dispatch, trait resolution | SVG boxes and arrows |
| Control flow, state machine, decision tree | Inline SVG; avoid Mermaid so the file stays dependency-free |
| Complexity or benchmark comparison | Inline SVG plot, axes drawn by hand |

When two formats fit, pick the stepper. Watching state change beats seeing a
final state.

**Do not mix the two grammars.** In the memory diagrams a box is a region of
memory and a variable contains its value; in the object diagrams a name is a
label that contains nothing and points at an object. Both are correct for their
language and each teaches a misconception if applied to the other. Pick by
language, and say which convention the drawing uses in the caption.

## The stepper is the high-value case

For closures, recursion, borrow scopes, move semantics, destructor order, and —
in Python — aliasing, late binding and iterator exhaustion, the winning artefact
is a single HTML page where the student advances through execution one step at a
time and sees the state at each step.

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

**Escape the source before injecting it.** `SOURCE` lands inside a JavaScript
template literal, so a backtick or a `${` in the student's code produces a page
that silently fails to render. Replace `\` with `\\`, `` ` `` with ``\` `` and
`${` with `\${` on the way in. Python f-strings and C macros hit this regularly.

For Python, the `state` rows are names and objects rather than addresses. Give
each name a row whose `value` is the object it is bound to, and add a row for
any object reached by more than one name — that shared row is what makes
aliasing visible step by step.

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

## Worked examples

Two filled templates. Read the one matching your language before writing your
own — they set the expected density of `note` and `state`, which is lower than
most people's first instinct.

`assets/example-filled.html` — C, "returning a pointer to a local". Four steps,
showing the pointer value staying identical while the frame it refers to
disappears. The unchanged value is the teaching point.

`assets/example-filled-python.html` — Python, "rebinding versus mutation". Five
steps over a function that does both, showing the caller's list gaining an
element from one call and not the other. Note how the `state` rows name objects
(`list@A`) rather than showing addresses: the student needs to see *which object*
a name points at, and a hex value would only distract.
