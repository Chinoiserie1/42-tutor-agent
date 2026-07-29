# C++: symptoms, diagnoses, discriminating questions

## Contents
- Copy versus move
- Object lifetime and RAII
- References and dangling
- Templates
- Smart pointers

## Copy versus move

**Symptom** — unexpected copies, or use of a moved-from object.

Competing diagnoses:
1. Believes `std::move` moves something.
2. Believes a moved-from object is invalid or destroyed.
3. Has the model, confused about when moves happen implicitly.

Discriminating question — show:

```cpp
std::string a = "hello";
std::string b = std::move(a);
```

Ask: "What has happened to `a`, and what did `std::move` execute?"

- "It was moved / freed / is now invalid" → diagnosis 2. `a` is in a valid but
  unspecified state; you may call `a.clear()` or `a.size()`, just not rely on
  the value. Print `a.size()` to show the object is alive.
- "std::move moved the bytes" → diagnosis 1. It is a cast; it moves nothing.
  The move happens in the constructor that receives an rvalue.
- Correct on both → diagnosis 3, go to when-does-it-happen.

The intervention for all three is the same instrumented class: print in the
constructor, copy constructor, move constructor and destructor, then run a few
lines and read the output together. Compile with `-fno-elide-constructors` so
elision does not hide the mechanism.

## Object lifetime and RAII

**Symptom** — manual cleanup, `delete` in a destructor next to a raw `new`,
leaks on an exception path.

Question: "If an exception is thrown between the `new` and the `delete`, what
runs?" A student who has not connected RAII to exceptions will not have an
answer, and that connection is the whole point of the idiom.

Resist showing `unique_ptr` before the student has felt this problem. The idiom
is only memorable as an answer to a difficulty they have experienced.

## References and dangling

**Symptom** — returning a reference to a local or to a temporary; a `const&`
parameter bound to a temporary that dies.

Question: "How long does the temporary live, and how long does the reference
need it to live?" Two spans — draw them as a timeline rather than as boxes.

## Templates

**Symptom** — drowning in an instantiation error; or believes templates are
generics that are type-checked once.

Question: "At what point does the compiler check the body of this template, and
against what?" The answer — at instantiation, against the concrete type — makes
the error volume comprehensible instead of merely hostile.

Then: read only the *first* error and the "required from here" chain with them.
Teaching the reading order is more useful than diagnosing the specific error.

## Smart pointers

**Symptom** — reaches for `shared_ptr` by default; cycles that never free.

Question: "Who owns this object, and how many owners are there?" If the student
cannot name a single owner, the design question comes before the pointer choice.
A student defaulting to `shared_ptr` is usually avoiding an ownership decision,
not expressing shared ownership.
