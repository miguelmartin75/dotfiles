---
name: semantic-decompression
description: Use Inverse Muratori when an existing abstraction hides affected code behavior. Make the relevant cases explicit before changing them or deciding whether to keep the shared structure. Apply during planning or review when hidden behavior affects the task.
---

# Semantic Decompression

Expand an existing shared construct into explicit cases so their behavior and differences can be understood before deciding whether the shared structure still belongs.

1. Limit the work to the affected path.
2. Inline only the indirection needed to understand or change that path. Make implicit behavior explicit and separate conflated cases.
3. Preserve existing behavior unless the requested change requires otherwise.
4. Make each explicit case correct and understandable.
5. If recompression would improve clarity and multiple cases prove they share the same behavior, use `$semantic-compression`. Recompression is optional.

Stay within the requested scope. Temporary local repetition is acceptable when it reveals meaningful differences. Optimize for clarity and ease of maintenance. In planning or review, use the process to describe or assess the affected cases.
