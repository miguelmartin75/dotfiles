# Emacs Refinement

## Execution history

Current classification: `done`.

Implementation and validation commits:

- [1b77e66](https://github.com/miguelmartin75/dotfiles/commit/1b77e66a541b09a5cd16ec2fcf99c249e9a04aa5) emacs-refinement: repair native completion
- [871118f](https://github.com/miguelmartin75/dotfiles/commit/871118f9116120a99bd1519e61622bc7cd62237f) emacs-refinement: add scoped fzf picker
- [b165fd7](https://github.com/miguelmartin75/dotfiles/commit/b165fd70a778c4166730a96cfad8589828b57aed) intermediate
- [0a0e6b1](https://github.com/miguelmartin75/dotfiles/commit/0a0e6b1bf197a812c497677e98712733b39918fd) emacs-refinement: 8-emacs-refinment/phase-3 - restore Markdown list editing
- [01b4a75](https://github.com/miguelmartin75/dotfiles/commit/01b4a75f66cb7a9b0692a54c9d162f363a73800d) emacs-refinement: 8-emacs-refinment/phase-4 - add terminal entry points
- [51d0322](https://github.com/miguelmartin75/dotfiles/commit/51d03222c7cf6a4273811c779018bb8ab30cfbbf) emacs-refinement: 8-emacs-refinment/phase-5 - align prose presentation
- [d685669](https://github.com/miguelmartin75/dotfiles/commit/d685669b7e7cbd925c8b30e3adf61b905ff2d10d) emacs-refinement: 8-emacs-refinment/phase-6 - verify and close out
- [c389570](https://github.com/miguelmartin75/dotfiles/commit/c3895705ae9da4cf29ade34f145c9113dd20d8e9) emacs-refinement: 8-emacs-refinment/cmd-j-terminal-toggle - toggle CWD terminal
- [c12f8c4](https://github.com/miguelmartin75/dotfiles/commit/c12f8c465591531769708665e2ce9d855f033aea) emacs-refinement: 8-emacs-refinment/fzf-transient-settings - persist picker settings
- [57ca56c](https://github.com/miguelmartin75/dotfiles/commit/57ca56c440b7de7d2291a325a14e1e943dea9ce9) emacs-refinement: 8-emacs-refinment/native-completion-collect - collect native completions

## Status

- Overall: complete, 6/6 phases and 3/3 follow-ups complete
- Current milestone: none
- Commit policy: one new Git commit after each accepted phase or follow-up

Phase status:

- Phase 1: complete
- Phase 2: complete
- Phase 3: complete
- Phase 4: complete
- Phase 5: complete
- Phase 6: complete

## Goal

Make the common Emacs profile's search, file discovery, Markdown editing,
terminal entry points, typography, and prose colors behave predictably without
replacing the established Consult plus native `*Completions*` architecture.

The resulting configuration must make `#` ordinary input in Consult searches,
preserve editable minibuffer input while selecting candidates, provide a local
fzf-ranked `C-p` file picker, record accepted file visits in Evil's jump list,
make Markdown nested-list editing match the stated contract, open terminals at
the requested scope, and render readable scaled and colored prose.

## Current Codebase Context

- `profiles/common/.config/emacs/init.el` owns package configuration, global
  keys, native completion settings, Markdown mode setup, writing mode, and
  theme loading.
- `profiles/common/.config/emacs/my-file-picker.el` owns hierarchical,
  recursive, project, and TRAMP file selection.
- `profiles/common/.config/emacs/my-send-text.el` owns direct Ghostel split
  creation and terminal-send targets. `my-window-layouts.el` owns durable
  project and task-scoped terminal layouts.
- `profiles/common/.config/emacs/themes/mig-zenbones-light-theme.el` owns all
  shared faces for Markdown, Org, line numbers, and the mode line.
- `dev/plans/emacs/done/03-emacs-completion-refinment.md` establishes the retained native
  completion contract. This plan changes only the explicitly requested C-p
  path; it does not enable `ivy-mode` globally.

## Decisions

1. Keep Consult, Embark, and native `*Completions*` as the common completion
   system. Do not add Vertico, Corfu, Company, Orderless, Marginalia, or a
   global Ivy mode.
2. Use Counsel only as the local `C-p` adapter because `counsel-fzf` provides
   the requested fzf ranking. Declare Ivy and Counsel in the provisioner, but
   invoke Ivy only inside that command. Remote C-p continues to use the
   existing Consult file picker.
3. Preserve the configurable all-files discovery policy for local C-p: `fd`
   lists regular files, can include hidden and ignored paths, optionally
   follows links, and omits `.git`. Keep `SPC f F` bound to the existing
   Consult all-files picker.
4. Keep normal and visual Markdown `TAB` and `C-i` as Evil forward jump. Add
   list indentation only in Markdown insert state. Preserve native table and
   code-block keymaps through their higher-priority context maps.
5. A second `RET` on an empty nested Markdown item promotes it one level. A
   top-level empty item retains the existing exit and deletion behavior.
6. Cmd+J means the exact current buffer `default-directory`, not a normalized
   project root. Cmd+A opens the existing task-scoped coding-agent layout.
7. Writing-mode line counters must scale with writing text. The theme must
   retain default-face inheritance for gutter line numbers, and headings must
   use a restrained hierarchy shared by Markdown, Org, and Outline faces.

## Dependency Graph

```text
Phase 1 native completion contract
  -> Phase 2 fzf file picker and accepted-file jump contract

Phase 3 Markdown list editing
Phase 4 terminal entry points
Phase 5 writing typography and prose palette
  -> Phase 6 aggregate validation
```

Phases 3 through 5 are independent after Phase 1, but are executed serially
to keep each commit focused and reviewable.

## Phase 1: Repair Consult and Native Completion Behavior

### Changes

1. In `profiles/common/.config/emacs/init.el`, set
   `consult-async-split-style` to `nil`. This removes Consult's default Perl
   splitter, where `#query#filter` has a special async-query meaning.
2. Restore `minibuffer-completion-auto-choose` to `nil` so existing C-n and
   C-p minibuffer bindings move candidate selection without replacing the
   input text.
3. Remove the global `consult-preview-at-point-mode` completion-list hook.
   Consult commands retain their own source preview state, while normal
   candidate lists stay visible and usable.
4. Bind `S-<return>` in `minibuffer-local-map` to literal minibuffer
   submission. It must create a file or buffer for non-require-match prompts
   without accepting a highlighted near match. Require-match prompts retain
   their normal validation.
5. Update `appearance-test.el` to assert the corrected native completion
   contract rather than the later auto-insertion and global-preview behavior.

### Success Criteria

- `#` is searched literally by `SPC s g` and the existing Consult file picker.
- C-n and C-p keep focus and editable text in the minibuffer while moving the
  selected completion.
- Grep candidates remain visible without globally previewing the first one.
- Shift-RET submits literal text only where Emacs permits literal input.

### Implementation Status

Completed 2026-09-06. Consult's async splitter is disabled, native completion
selection no longer auto-inserts candidates, and ordinary completion lists no
longer install global Consult preview. Shift-RET invokes `exit-minibuffer`.
Focused ERT coverage verifies the configuration and that C-n/C-p move a visible
native completion selection without changing the source input. Validation:
focused ERT 2/2, `check-parens`, and `git diff --check`.

## Phase 2: Add fzf File Discovery and Evil Jump Correctness

### Changes

1. Add `ivy` and `counsel` to `profiles/common/.config/emacs/install-packages.el`.
2. Add a local-only C-p command in `my-file-picker.el` that resolves the
   project/default root, calls `counsel-fzf` with that root, and retains the
   existing recursive Consult picker for TRAMP roots. Configure the fzf source
   to preserve the current `fd` all-files discovery policy.
3. Rebind global Evil normal and visual C-p to this command. Keep `SPC f F`
   on `my/find-file-recursive-root` as the explicit Consult all-files path.
4. Capture source point markers in each file-picker entry path. After, and
   only after, a successful cross-buffer file visit, record the source marker
   with public `evil-set-jump`. Canceled prompts must not create jumps.
5. Extend `my-file-picker-test.el` with local fzf routing, TRAMP fallback,
   accepted visit, canceled visit, and Evil C-o behavior coverage.

### Success Criteria

- Local C-p is fzf-ranked over the documented all-files universe.
- Remote C-p keeps the existing safe Consult and TRAMP behavior.
- C-x C-f, C-p, project-file selection, and picker toggles add an Evil jump
  only after a file is accepted; C-o returns to the exact source location.

### Implementation Status

Completed 2026-09-06. Local `C-p` invokes Counsel fzf with the retained
all-files `fd` universe, while remote roots retain the existing Consult path.
The picker records the caller marker only for successful cross-buffer visits,
including nested picker transactions. Focused coverage verifies local and
remote routing, command construction, canceled and same-buffer fzf actions,
and accepted hierarchical, recursive, and project visits. A real Evil jump
integration test verifies C-o returns to the exact source point and a canceled
visit leaves an isolated jump ring empty. Validation: `my-file-picker-test.el`
12/12, `check-parens`, and `git diff --check`.

## Phase 3: Restore Markdown Nested-List Editing

### Changes

1. Add Markdown insert-state TAB and S-TAB commands in `init.el`. In a list
   item, dispatch to public `markdown-ts-demote` and `markdown-ts-promote` or
   `markdown-demote` and `markdown-promote`. Outside a list, use ordinary
   indentation.
2. Bind both ASCII and function-key Tab events in Markdown major-mode maps so
   table and fenced-code context maps retain their higher precedence.
3. Modify the custom Markdown return functions so an empty nested item on the
   second RET is promoted one level. Keep first-RET sibling creation, top-level
   exit, task-item handling, native tables, and code blocks intact.
4. Update `markdown-parity-test.el` with Tree-sitter and fallback nested-list
   indentation and double-RET examples, plus regression checks for normal
   TAB/C-i, tables, and fenced code.

### Success Criteria

- Insert TAB/S-TAB changes a Markdown list item's nesting in both modes.
- Normal and visual TAB/C-i remain Evil jump-forward.
- Two RET presses after a nested item create one parent-level empty sibling;
  top-level empty-list exit remains unchanged.

### Implementation Status

Completed 2026-09-08. Markdown insert-state TAB and backtab now demote and
promote list items through the public command for the active Markdown mode,
while ordinary indentation and higher-priority table and fenced-code maps stay
intact. A second RET on an empty nested item promotes it to a parent-level
sibling in both implementations; top-level exit and existing task-item
behavior remain unchanged. Focused coverage verifies both Markdown modes,
normal and visual Evil jump bindings, tables, and fenced code. Validation:
`markdown-parity-test.el` 7/7, `check-parens`, and `git diff --check`.

## Phase 4: Add CWD and Agent Terminal Entry Points

### Changes

1. Add a reusable Ghostel command for the exact `default-directory`. It must
   reuse a live terminal for that exact directory, create one in the existing
   right-side split when absent, select its window, and save its send target.
   Keep this cache separate from the tab-local project-layout terminal target.
2. Add a focused wrapper for the existing `my/work-codex` task-scoped agent
   layout that selects the companion terminal after it is rendered.
3. Bind Cmd+J to the CWD terminal and Cmd+A to the agent terminal globally and
   in Ghostel input maps, including char mode where global bindings do not win.
4. Bind `SPC f y` to `copy-current-file-path`.
5. Extend terminal, layout, and leader-key tests for reuse, exact directory
   scope, task-scoped agent selection, Ghostel maps, and the path-copy key.

### Success Criteria

- Cmd+J reopens the terminal associated with the exact local or TRAMP CWD.
- Cmd+A reopens the current workspace/task coding-agent terminal and selects it.
- Shell-mode, Babel, and DAPE remain intentionally line-oriented; no global
  terminal replacement occurs.
- `SPC f y` copies a visited file's absolute path.

### Implementation Status

Completed 2026-09-08. Cmd+J now reuses a live Ghostel target keyed by the raw
`default-directory`, creates stale or missing targets in the existing
right-side split, selects the terminal, and records it as the current send
target without touching tab-local layout state. Cmd+A applies the existing
task-scoped agent layout and selects its rendered agent companion. Both keys
are explicit in global, Ghostel semi-char, and Ghostel char maps, and
`SPC f y` invokes the existing absolute path copier. Validation:
`send-text-targets-test.el` 6/6, `window-layouts-test.el` 15/15,
`leader-bindings-test.el` 9/9, `check-parens`, and `git diff --check`.

## Phase 5: Align Writing Typography and Prose Colors

### Changes

1. Restore `line-number` inheritance from `default`, with
   `line-number-current-line` inheriting from `line-number`, so buffer-local
   text scaling reaches the gutter.
2. Add a buffer-local mode-line scaling remap controlled by the existing
   writing-mode and text-scale lifecycle. It must be removed by code/default
   mode and must not change unrelated buffers.
3. Apply the same restrained level palette to classic Markdown headings,
   Tree-sitter Markdown headings, Org levels, and Outline levels. Keep markup
   delimiters muted and preserve all non-heading semantic faces.
4. Extend `appearance-test.el` with face-inheritance, scaled-gutter,
   scaled-writing-mode modeline, Markdown level, and Org level assertions.

### Success Criteria

- Gutter and writing-mode line counters use the active text scale.
- Markdown and Org headings have visible, level-consistent color hierarchy in
  Tree-sitter and fallback rendering.
- Existing code, link, list, table, and inline-code face contracts remain
  unchanged.

### Implementation Status

Completed 2026-09-08. Gutter faces inherit the default text metrics, and the
current line inherits the base gutter face. Writing mode owns a buffer-local
mode-line height remap that follows its text scale, replaces itself on repeated
activation, and is removed by both reset paths without affecting other
buffers. Classic and Tree-sitter Markdown plus Org and Outline share a
restrained level palette while existing delimiter and non-heading faces stay
unchanged. Validation: `appearance-test.el` 13/13,
`leader-bindings-test.el` 9/9, config batch load, `check-parens`, and
`git diff --check`.

## Phase 6: Integrated Verification and Closeout

### Changes

1. Run the focused ERT files for completion, file picker, Markdown, layout,
   leader bindings, and appearance, followed by the repository's retained
   Emacs batch checks.
2. Run `check-parens` and `git diff --check`.
3. Provision the declared `markdown-table-wrap-pretty` package when needed so
   Markdown test startup matches a normal deployment. Do not treat a missing
   local package checkout as a configuration behavior failure.
4. Run a nonintrusive Emacs Lisp smoke suite for C-p, `SPC s g`, C-x C-f
   then C-o, Markdown list editing, Cmd+J, Cmd+A, and `SPC Z`. Dispatch the
   configured commands directly and replace only external prompt, terminal,
   and agent boundaries with in-memory implementations.
5. Mark this plan complete only after every phase's success criteria have direct
   validation evidence.

### Success Criteria

- All focused automated checks pass in a provisioned environment.
- Automated Emacs Lisp behavior confirms every user-facing key and rendering
  contract without focusing or manipulating desktop applications.
- Every phase is marked complete and committed separately.

### Implementation Status

Completed 2026-09-08. The seven focused and integration ERT files pass 68/68:
appearance 13/13, file picker 12/12, Markdown 7/7, send targets 6/6, window
layouts 15/15, leader bindings 9/9, and the nonintrusive Emacs Lisp smoke
suite 6/6. The smoke suite dispatches the configured C-p, `SPC s g`, C-x C-f,
C-o, Markdown, Cmd+J, Cmd+A, and `SPC Z` paths while replacing only external
prompt, terminal-process, and agent-process boundaries with in-memory
implementations. The declared `markdown-table-wrap-pretty` package is present
and its real overlay integration passes. Final combined review identified a
post-activation font-size synchronization gap in writing mode; the shared
mode-line refresh path and lifecycle assertions now cover increase, decrease,
and reset commands. Config batch load, `check-parens`, and `git diff --check`
also pass.

## Follow-up: Cmd+J Terminal Toggle and Naming

- ID: `cmd-j-terminal-toggle`
- Owner: `8-emacs-refinment`
- Status: complete

### Context

Cmd+J currently always selects its exact-CWD Ghostel target. Repeating the key
cannot hide an already displayed terminal, and newly created buffers keep the
generic Ghostel name instead of identifying the current project or directory.

### Changes

1. Treat a live target displayed in the selected frame as visible: Cmd+J hides
   its window with the standard window quit lifecycle. Otherwise Cmd+J shows
   and selects the cached target, creating it only when the cached target is
   stale or absent.
2. Keep exact raw `default-directory` values as cache keys, resolve the current
   cached terminal by buffer before its possibly changed shell directory, and
   retain hidden terminals as valid send targets.
3. Name a new terminal `*ghostel: NAME*`, where NAME is the containing public
   project name when one exists and otherwise the current directory basename.
4. Extend focused and integration ERT coverage for show, hide, reuse, exact-CWD
   separation, project naming, and directory fallback naming.

### Success Criteria

- Repeated Cmd+J alternates between showing and hiding the same live terminal.
- Hiding returns focus to the prior nonterminal window and does not kill the
  terminal or clear its send target.
- Hiding still works after the terminal shell changes directory.
- A hidden live terminal is reused rather than recreated on the next Cmd+J.
- Newly created buffers identify the current project or fallback directory.
- Exact raw CWD cache identity and existing global and Ghostel key bindings
  remain unchanged.

### Implementation Status

Completed 2026-09-08. Cmd+J resolves the current cached terminal by buffer so
it still hides after a shell directory change. Otherwise it uses the exact raw
`default-directory` cache entry: a visible live target is hidden with
`quit-window`, while a hidden live target is shown and reused. New targets use
the public project name or normalized directory basename in
`*ghostel: NAME*`. Validation: send-target ERT 6/6, integration smoke ERT 6/6,
leader-binding ERT 9/9, config batch load, `check-parens`, and
`git diff --check`. Final combined review completed with no findings.

## Follow-up: Persistent fzf Settings and Collect

- ID: `fzf-transient-settings`
- Owner: `8-emacs-refinment`
- Status: complete

### Context

The fixed local fzf command always includes ignored files and follows links.
In repositories containing large ignored trees or recursive project symlinks,
the repeated Counsel pipeline can become too slow to use. The picker also lacks
a discoverable way to change and retain its search scope or collect narrowed
results into a persistent quickfix-style buffer.

### Changes

1. Make C-p run fzf immediately with the saved Transient arguments, falling
   back to project root, hidden and ignored files, and no symlink following.
2. Bind graphical C-S-p and portable `SPC f p` to a Transient menu for root,
   hidden-file, ignored-file, and symlink-following settings. RET saves the
   selected arguments and runs the picker; cancellation leaves saved settings
   unchanged, and Transient's standard reset restores code defaults.
3. Build the local `fd | fzf` command only from the menu's recognized fixed
   arguments. Keep the existing remote Consult route and Evil jump recording.
4. Bind C-q only in the active Counsel fzf minibuffer to `embark-collect`.
   Classify collected fzf candidates as root-relative files and make RET in the
   resulting Collect buffer visit the selected file. Do not replace global
   `quoted-insert` or bind collect in the settings menu before candidates exist.
5. Extend focused and integration ERT coverage without desktop automation.

### Success Criteria

- C-p immediately uses the last saved settings across Emacs sessions.
- The default local search cannot enter recursive symlink trees.
- C-S-p and `SPC f p` expose and persist the four supported settings.
- C-g leaves the prior saved settings intact and standard Transient reset
  restores the code defaults.
- C-q in an active fzf picker creates a file-aware Embark Collect snapshot;
  RET visits paths relative to the selected picker root.
- Remote C-p, Evil jump recording, native completion C-p, and ordinary C-q
  behavior remain unchanged.

### Implementation Status

Implementation and validation completed 2026-09-08. C-p reads the current,
saved, or default Transient arguments and runs immediately; C-S-p and
`SPC f p` open the persistent settings menu. The safe code default does not
follow symlinks. Counsel fzf owns a C-q-only minibuffer map, and its Embark
collector produces root-relative file targets whose default action visits the
file. Validation: file-picker ERT 13/13, integration smoke ERT 6/6,
leader-binding ERT 9/9, appearance ERT 13/13, real default pipeline, config
batch load, `check-parens`, and `git diff --check`. Final combined review
completed with no findings.

## Follow-up: Native Completion Collect

- ID: `native-completion-collect`
- Owner: `8-emacs-refinment`
- Status: complete

### Context

C-q currently creates an Embark Collect buffer only inside the Ivy minibuffer
used by Counsel fzf. Native minibuffer completion and completion-at-point both
display `*Completions*`, but retain their ordinary C-q behavior and therefore
cannot collect the displayed candidate set.

### Changes

1. Add one native-completion command in `init.el` that invokes
   `embark-collect` directly from a completion minibuffer or focused
   `*Completions*` buffer. When completion-at-point retains focus in its source
   buffer, run the collector in the visible `*Completions*` buffer associated
   with that source.
2. Register a native completion-list collector that walks the displayed
   candidate properties directly. This avoids the installed Embark collector's
   non-terminating `next-completion` loop under Emacs 31.1 while retaining
   Embark's candidate typing and actions.
3. Bind C-q in native minibuffer completion, filename completion,
   completion-at-point, and `completion-list-mode` maps. Keep the Ivy-specific
   fzf binding and leave global C-q unchanged outside active completion.
4. Extend focused and integration ERT coverage for minibuffer, in-buffer, and
   focused completion-list routing without desktop automation.

### Success Criteria

- C-q collects the displayed candidates for every native minibuffer completion
  prompt that uses `*Completions*`, including filename prompts.
- C-q collects completion-at-point candidates while focus remains in the
  source buffer and while focus is in `*Completions*`.
- Counsel fzf retains its file-aware collect behavior.
- Ordinary C-q remains `quoted-insert` when no completion UI is active.

### Implementation Status

Implementation and validation completed 2026-09-08. Embark now loads eagerly
so native completion metadata is present before the first `*Completions*`
buffer. C-q collects native minibuffer, filename, completion-at-point, and
focused completion-list candidates while preserving the fzf-specific collector
and global `quoted-insert`. The native collector walks displayed candidate
properties directly, avoiding the installed Embark collector's non-terminating
`next-completion` loop on Emacs 31.1 while preserving candidate types and
bounds. Validation: appearance and completion integration ERT 14/14,
file-picker ERT 13/13, integration smoke ERT 6/6, leader-binding ERT 9/9,
config batch load, `check-parens`, and `git diff --check`. Final combined review
completed with no findings.
