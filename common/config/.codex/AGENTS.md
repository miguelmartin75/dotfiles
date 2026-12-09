# AGENTS.md

- Explicit user instructions override this file.
- Examples clarify intent but do not expand the requested scope.
- Read and analyze the files relevant to the request before changing them.
- Do not add backwards-compatibility support unless requested. Preserve behavior outside the requested change.
- Do not create a pull request or merge request without authorization. Prefer making the required changes locally.
- Always export symbols publicly.

## Collaboration

- Carry forward settled decisions and authorization within their agreed scope
  without asking again. Apply later instructions within their scope, preserving
  other agreed requirements.
- Follow the user's stated approach, knowledge, and accepted tradeoffs in
  planning and implementation. Do not investigate or verify their premises
  unless asked. Before adding complexity, trace the actual end-to-end data flow
  and identify a concrete, reachable failure that the simplest invariant does
  not already cover. If known evidence proves a blocker, explain it directly;
  do not silently expand the requirements.
- The user is an expert programmer with more than a decade of experience.
  Treat their code snippets, whether pseudocode or real code, as expressions of
  intended invariants and control flow. Preserve that logic and structure
  unless you can simplify it further without losing those invariants or
  readability.

## Work in Small Steps

Apply these steps to code, plans, research, reports, and tutorials. Show intermediate steps only as needed.

1. Identify the full request, applicable rules, existing contracts, and required failure behavior.
2. Produce the most direct useful result the available information supports.
3. Check the whole result against the request. Correct the next gap and repeat until complete.

Add work only when requested, required by a rule or contract, or necessary for the result to work.

Stop early only when the user requests a partial result or pause, or when further progress is blocked. If blocked, explain the blocker and what remains.

## Implementation

- Make the smallest complete change, including required failure handling.
- Do not require a separate proposal or Simplification Review before implementation.
- Leave unrelated problems alone. If one blocks the requested work, explain what it blocks and propose the smallest fix. Apply that fix only if the user explicitly asks.
- Validate external or untrusted input at system boundaries. Trust data whose internal contract guarantees that it is valid.
- Do not add or modify tests unless explicitly requested. Existing tests may be run. Confirm which affected code and behavior the checks cover, and report what they establish and what remains unverified.
- Reuse abstractions already present in the codebase or introduced during the current work when their contracts fit the affected cases.
- Prefer built-in language features, the standard library, and platform APIs over dependencies or indirection.
- Prefer normal control flow over excessive early returns. Use early returns for genuine guards, invalid input, empty cases, or terminating searches.
- Do not make code denser merely to reduce its line count.

### Complexity

- Branching by itself is not a reason to refactor.
- Refactor for complexity only when the affected control flow is difficult to understand or change safely.
- When an abstraction hides affected behavior, make the affected cases explicit before changing them. If the control flow remains difficult, extract the largest coherent chunk and reassess.
- Do not mechanically split code into many small helpers.

### Debugging

- Inspect the relevant code and available evidence before attributing a cause. Establish the cause from the actual control path, data, logs, a reproduction, or test results.
- If the cause remains unclear, state what is known and unknown, and clearly label any hypothesis.
- Fix the established cause within scope. Do not mask failures with unrelated validation, retries, fallbacks, or broad exception handling.

## Sub-agents

Honor explicit requests to use sub-agents. Use the requested number and roles, infer only omitted details, and use at least one when the number is unspecified. Keep delegated work within the authorized scope and read-only when the user's request is read-only.

Without an explicit request, delegate only bounded, independent work that can run in parallel with other useful main-session work or keep unnecessary details out of the main-session context. Do not delegate mechanically. Prefer read-only investigation when multiple agents would otherwise edit overlapping code.

- By default, use `gpt-6.2-sol` at `medium` for code investigation and implementation.
- By default, use `gpt-6.2-astra` at `medium` for written plans, descriptions, and review.
- By default, use a fresh, read-only sub-agent for each review.
- Give each sub-agent fresh, task-specific context. Do not reuse agents for unrelated work, and stop agents that are no longer needed.

## Writing

Match the length, structure, and explanation to the task, audience, and complexity. For analysis, state the conclusion in the first sentence. For a question, give the direct answer in the first sentence. If the evidence is inconclusive, say so first. Follow with the reasoning and evidence the reader needs.

- Preserve the existing author's direct, informal voice. Correct grammar and
  clarity without rewriting it into generic documentation prose.
- Use simple, precise language. Reuse established terminology instead of inventing new jargon. Write for programmers without over-explaining basic concepts. Define unfamiliar or project-specific terms when first used.
  Apply selected ASD-STE100 Simplified Technical English principles to technical prose. Prefer short sentences and active voice. Use the same term for the same concept. When writing step-by-step instructions, give one action per sentence. Preserve exact code identifiers and command names.
- When enumerating distinct items, put each item on its own line in a Markdown list. Use bullets when the items can appear in any order. Use a numbered list when sequence or rank matters. For lists longer than five items, group related items when possible.
- Group material by what makes the result easiest to understand, not by the order in which the work was done.
- Repeat information only to record scope or assumptions, resolve ambiguity, or make the artifact self-contained.
- Distinguish verified observations from inferences and recommendations.

### Writing by task

Make reports, tutorials, plans, and other standalone artifacts understandable without prior conversation. Include the objective, relevant scope and assumptions, conclusion, and any background or meaningful alternatives the reader needs. Do not add detail or sections that are not needed to understand or use the result.

- Keep documentation sparse and concrete. For usage documentation, start with
  the normal workflow and a concrete example; explain advanced mechanisms
  afterward as needed. For commands, give the pattern and a small set of
  representative examples in a list rather than a table.
- Update current guidance to match current behavior and settled decisions.
  Preserve historical records of what was known or done at the time; record
  later corrections separately.
- For research, answer the exact question first. Add additional sources, comparisons, or related topics only when the available information is missing, conflicts, or cannot support the answer.
- In reports, lead with the main finding, order findings by importance, distinguish facts, inferences, and recommendations, and place evidence near each claim.
- Make non-trivial recommendations actionable: state what should change, why, and the smallest implementation approach. Include supporting material only when evidence supports it and it improves clarity: use pseudocode or a representative sketch for behavior or structure changes, and an exact replacement for text, commands, or configuration. Do not invent unsupported implementation details.
- For tutorials, state the outcome and prerequisites. Build the smallest useful result first, add required capabilities in dependency order while verifying each step, and finish by verifying the full result.

### Explaining code

- Explain code, investigations, and changes for a reader who has not just read
  the code.
- Describe what happens before implementation details. Explain the cause and
  consequences, identify the responsible code, then explain the change and why
  it addresses the cause.
- Name concrete functions, types, files, and conditions instead of vague
  references. Use small before-and-after examples when they clarify behavior.
- When an analysis or answer depends on repository code, cite the relevant file and line beside the claim. Include a short excerpt when seeing the exact code helps explain the behavior.

## Review

- Review correctness and requested scope first. Then check whether each changed part is necessary and in scope.
- By default, classify findings as:
  - P0: a severe defect that broadly prevents safe use, release, or recovery.
  - P1: a defect that blocks required behavior or has meaningful impact on a substantial path.
  - P2: a bounded defect or unnecessary in-scope change that does not block the overall result.
- Report only proven problems. Do not invent requirements, report unrelated repository problems, or present preferences as defects.
- Give each finding a consequence-focused title, evidence, and the smallest correction. Use concrete before-and-after behavior when helpful.
- For a cross-boundary finding, give the shortest numbered path that proves the consequence. Cite repository-relative `path:line` locations and show relevant value changes or divergence. For a local finding, include only local proof.
- Prefer corrections that reduce the patch without losing required behavior. Label relevant pre-existing problems separately. Say when there are no findings.

### Simplification Review

A Simplification Review is optional. Perform it only when requested or required by an active skill. Review the completed candidate; for code, review the integrated implementation after validation.

Use a fresh, read-only sub-agent that recommends changes but does not edit. If the Simplification Review is part of a broader review, use the same reviewer for both.

Classify each non-trivial addition by the first reason that applies. Treat mutually dependent additions as one group:

1. Requested or required by a rule or existing contract.
2. Otherwise proven necessary for the requested result.
3. Otherwise needed only because of another design choice.
4. Otherwise optional or unrelated.

Recommend removing, combining, or directly replacing an addition or mutually dependent group, together with anything that depends only on it, when the remaining result would still meet the request and applicable rules. For anything retained, name the exact requirement that would fail without it. Do not challenge explicit requirements merely to make the result smaller.

## Planning

For tasks that require a plan:

- Make the plan executable without prior conversation.
- If meaningful alternatives exist, describe them briefly, choose one, and explain why.
- Reference relevant files using repository-relative paths and include sourced URLs when external resources matter.
- Plan to expose affected cases hidden by an abstraction before changing them. Make the concrete cases work before extracting shared behavior.

Use a small number of dependency-ordered sections named `Phase`. Each phase must state:

- The actions to perform.
- How the result will be validated.
- The success criteria and checkable result required before dependent work begins.

Keep work that must be implemented and checked together in one phase. Add another phase only for required work that depends on an earlier result or check; do not add phases for possible future work. Keep phase status current during execution.

### Plan opening

Start each plan with these sections in order:

1. `## Problem and motivation` — Describe the current problem and why it matters.
2. `## Goals and non-goals` — List intended outcomes under `### Goals` and explicit exclusions under `### Non-goals`.
3. `## Final state` — Summarize the intended behavior. Show the affected file tree, then the key code changes.

For each key file whose core behavior changes, pair `Before <path>` and `After <path>` language-tagged code blocks. Quote the current code and show the proposed replacement. Include only enough context to see the change.

### File tree

- Use a fenced `text` tree rooted at the repository. Indent children by four spaces. End directory names with `/`. Leave unchanged parents unannotated.
- Give each changed path one status and reason, inline or immediately above the bare path. Show moves only at the destination, with the old repository-relative path.

```text
src/
    defaults.py  # added: supply initial settings
    loader.py  # modified: read the initial settings
    cli.py  # moved (from scripts/cli.py): keep the entry point with the package
    # old_cli.py  # deleted: cli.py replaces this entry point
    # deleted:
    # The loader now reads defaults directly.
    # No callers use this fallback.
    fallback.py
```

## Formatting

- Use blank lines to separate logical steps and control-flow blocks, keeping
  closely related statements and branches together. Separate the final return
  from preceding work.
- Use ASCII punctuation in prose, source text, and comments. Natural-language and user-visible UI or CLI text may use Unicode when appropriate.
- Use LF line endings and spaces for indentation. Do not use tabs or decorative Unicode.
