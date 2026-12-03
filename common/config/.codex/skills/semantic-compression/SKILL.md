---
name: semantic-compression
description: Use the Muratori process when several in-scope code cases may share behavior. Compare working concrete cases before extracting shared code. Apply during planning or review when shared extraction is in scope.
---

# Semantic Compression

Derive shared code from concrete cases that perform the same operation. Compare input contracts, effects, failure behavior, and results. Similar-looking code alone does not justify an abstraction.

1. Implement each affected concrete case as direct, readable, linear code.
2. Make each case work before designing shared structure.
3. Compare the cases and identify only the behavior they prove they share.
4. Extract and name that behavior while keeping case-specific behavior local.
5. If another case does not fit, revise the shared code or keep that case on a separate path.

Stay within the requested scope. Temporary local repetition is acceptable when it reveals meaningful differences. Optimize for clarity and ease of maintenance. In planning or review, use the process to describe or assess the proposed code shape.
