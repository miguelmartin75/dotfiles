# AGENTS.md

## Code Guidelines

`CODE_GUIDELINES.md` adds non-overlapping style guidance.

- Keep changes small, direct, and focused on the task.
- Trust established upstream contracts, write the happy path directly, and add structure only when it earns its keep.
- Implement the required data flow in the fewest clear steps.
- Trust guarantees provided by the selected upstream system. Do not duplicate its validation unless this code owns that contract or must handle untrusted input.
- Preserve user-provided pseudocode structure when it is correct and complete.
- Start with one linear function. Inline one-use helpers.
- Add a helper only when logic is reused more than 3 times
- Avoid defensive branches unless a current requirement demonstrates the need.

## Compatibility

- Assume active development. Backwards compatibility is not required unless the task requires it.
- Update repository callers, tests, documentation, and examples with incompatible changes. Do not add compatibility shims, deprecated aliases, or migrations unless requested.
- Change external contracts, user-owned data formats, or production deployment contracts only when the task includes them.

## Plans

- Store plans at `dev/plans/<area>/<status>/NN-<plan-name>.md`, for example `dev/plans/emacs/planned/19-emacs-simplification-and-by-entity.md`. Choose the area by the configuration being changed, using existing areas such as `emacs`, `nvim`, and `setup`.
- Use one execution-order numbering sequence per area across all statuses, with at least two digits. Replace any existing numeric prefix instead of stacking prefixes. Keep a plan's number when its status changes, and assign new plans the next unused number in that area.
- Use these status folders:
  - `planned`: implementation has not started.
  - `partial`: implementation has started but required implementation remains.
  - `done`: implementation is finished. Preserve any outstanding verification caveats.
  - `archive`: the plan or its implementation has been superseded or retired.
- Maintain an execution-history section in each plan with its current classification and links to the implementation and validation commit SHAs. Distinguish documentation-only verification records from implementation commits. Explicitly state when there are no implementation commits, and explain archived plans' supersession or retirement.
- Update affected cross-references when moving plans. Preserve historical outcomes and recorded filenames, adding current-path annotations where needed.

## Python Design Rules

- Do not use leading underscores for repository-owned variables, fields, properties, methods, functions, classes, constants, or other declarations. Use public names directly instead of private backing fields with redundant properties. Python-required double-underscore hooks and private attributes required by third-party APIs are the only exceptions.
- Use conditionals or return values for expected outcomes. Raise exceptions for invalid boundary input, violated preconditions, I/O failures, or external failures. Catch exceptions only when the error can be handled; do not catch them just to raise a different exception.
- Use `list[T]` for variable-length homogeneous collections and fixed tuples for short-lived unpacked values. Use `dataclass` for named structured values stored, passed across boundaries, or used at multiple call sites.
- Prefer branching to early returns. Use early returns only for guards, successful searches, or measurable runtime improvements. Return simple expressions directly.
- When a return value must be assembled across multiple steps, use `result` as the default variable name and return it once.
- Order modules top-down by dependency: imports; constants and aliases; enums and classes; functions; entry point. Dependency order overrides grouping. Keep mutual recursion adjacent unless breaking the cycle is simpler.
- Keep literals inline for up to three same-meaning uses. Name them at four uses, or earlier to convey units, protocols, formats, sentinels, domain thresholds, or defaults.
- Prefer plain functions and direct construction. Add reuse abstractions only at four same-meaning uses; tests count. Use builders, frameworks, or metaprogramming only for concrete state, lifecycle, polymorphism, correctness, performance, or substantial code reduction.
- Large functions are acceptable for one operation. Do not create single-use helper functions.
- Before implementing functionality, check the standard library, then applicable runtime dependencies in `pyproject.toml`. Prefer the standard library; add a dependency only when neither meets the need.
- Use `msup` for dataclass serialization and CLI argument parsing in project code. Deviate only for unsupported requirements or explicit task instructions.

## Testing

- Do not introduce tests that cover source code content existence
- Aim to minimize the number of unit tests
