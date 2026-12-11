# Emacs picker refresh follow-up

## Problem and motivation

The Emacs profile uses `C-c C-r` for two different actions. Worktree branch selection fetches in a project shell, exits the picker, and opens it again. File pickers use the same key to switch between hierarchical and recursive discovery. Most other pickers keep their initial candidates until they close, even though many already have a builder that refreshes their Embark Collect results. In-buffer completion already has a familiar entry point in `C-SPC`. [19a worktree follow-up](emacs/done/19a-follow-ups.md) [Current bindings](../../common/config/.config/emacs/init.el#L5443)

A refresh should feel like the list changed within the current interaction. An SSH fetch, a restarted search, or an updated buffer list should preserve the user's query, focus, and selection wherever those still apply.

## Goals and non-goals

### Goals

- Make `C-c C-r` refresh the active source in place in every data-backed picker in the inventory below. Use the same interaction under both `native-consult` and `ivy-counsel`, including readers that intentionally use the built-in frontend under Ivy.
- Preserve the exact query, cursor offset, scope, active group or narrowing, highlighted identity, scroll position where possible, and live preview. When a selection disappears, highlight the nearest remaining match. Restore the original preview when there are no matches. Require the reader's usual acceptance key even when only one candidate remains.
- Keep the prompt interactive during slow work. Show progress and a useful failure message in the active UI. Keep the last successful results on failure, and keep an empty list available for another refresh. Refresh only the current source and allow late results to affect only their owning session and generation.
- Preserve insert-state `C-SPC` (`Ctrl+Space`) as the primary show-and-refresh command for Eglot and other completion at point. Add `C-c C-r` while a refreshable completion list owns the interaction, including when its `*Completions*` window has focus.
- Move the file picker discovery toggle to `C-c C-d` in both stacks. Preserve the toggle's input transfer and the other picker commands. Scope refresh and toggle bindings to the applicable UI.

### Non-goals

- Fixed choices such as scope, store, command options, transport type, and confirmation have no candidate refresh. The data-backed prompt that follows a fixed choice can have one.
- Preserve existing project layout, machine selection, Git refspecs and authentication, terminal naming, and checkout safety rules from [19a](emacs/done/19a-follow-ups.md).
- Use the profile's current completion stacks and existing package pins. Package-private integration belongs in the relevant adapter and should use the installed version's contracts. Reuse existing view-level reload actions for results buffers.

## Final state

A user can type a query, highlight a candidate, and request fresh data without leaving the active picker. The picker publishes new rows, action identities, and Collect data together. Native and Ivy readers each rebuild their own completion state from those rows. Source providers retain their own semantics, including querying the chosen host, restarting a search with the same options, and keeping a file path within its current directory.

`SPC W c` opens from stored refs. `C-c C-r` fetches through the project shell when a remote is configured and reruns the ref listing after fetch completes. A local-only repository reruns the ref listing directly. The terminal is accessible for credentials. Back in the picker, refresh preserves input and selection, including after an error or terminal detach. `C-c C-d` switches file discovery modes. `C-SPC` opens or refreshes the completion field at point, and `C-c C-r` refreshes an active in-buffer list.

```text
./
    common/
        config/
            .config/
                emacs/
                    init.el  # modified: add scoped refresh to picker and completion entry points
    README.md  # modified: document refresh, file discovery toggle, and completion at point
```

### Before common/config/.config/emacs/init.el

```elisp
(let* ((completion-ignore-case nil)
       (collect/picker-context
        (and build (list category candidates build)))
       (choices (mapcar (lambda (candidate)
                          (propertize (car candidate) 'my/project-identity (cdr candidate)))
                        candidates))
       (table (lambda (input predicate action)
                (if (eq action 'metadata)
                    (list 'metadata (cons 'category category))
                  (complete-with-action action choices input predicate))))
       (label (completing-read prompt table nil (not allow-new) nil history)))
  (or (cdr (assoc-string label candidates))
      (and allow-new label)
      (user-error "No target selected")))
```

This excerpt from `picker/read-target` shows how the original rows serve the completion table, Collect, and the accepted choice. The three consumers must see the same refresh. [Typed reader](../../common/config/.config/emacs/init.el#L766)

### After common/config/.config/emacs/init.el

The following is the proposed data flow. The session owns the reload callback, the currently published candidates, and the UI adapter. The specific storage and functions may follow the surrounding Lisp.

```elisp
;; The reader's completion table, Collect, and acceptance read current rows.
(let ((generation (completion/refresh/begin session)))
  (funcall (completion/refresh-session-reload session)
           (lambda (status rows)
             (when (completion/refresh/current-p session generation)
               (if (eq status 'ok)
                   (completion/refresh/publish session rows)
                 (completion/refresh/report-error session status))))))
```

```text
completion-table -> current candidate labels and metadata
C-q              -> current labels mapped to current identities and the source builder
RET              -> current identity or the reader's existing allow-new behavior
```

### Before common/config/.config/emacs/init.el

```elisp
(defvar-keymap picker/file/minibuffer-map
  :doc "Keymap added locally to native file picker minibuffers."
  "C-c C-r" #'picker/file/toggle-discovery-mode)

(defvar-keymap picker/file/fzf/map
  :doc "Keymap composed with Ivy for the repository-owned fzf reader."
  "C-c C-r" #'picker/file/toggle-discovery-mode
  "C-c p" #'picker/file/fzf/session/scope-to-project
  "C-q" #'completion/collect
  "C-c C-o" #'picker/file/fzf/session/export-to-dired)

(define-key evil-insert-state-map (kbd "C-SPC") #'completion-help-at-point)
(define-key evil-insert-state-map (kbd "M-/") #'dabbrev-expand)
(define-key evil-insert-state-map (kbd "C-M-/") #'dabbrev-completion)
```

[File keymaps](../../common/config/.config/emacs/init.el#L5443) [Insert bindings](../../common/config/.config/emacs/init.el#L4904)

### After common/config/.config/emacs/init.el

```elisp
(defvar-keymap picker/file/minibuffer-map
  :doc "Keymap added locally to native file picker minibuffers."
  "C-c C-d" #'picker/file/toggle-discovery-mode)

(defvar-keymap picker/file/fzf/map
  :doc "Keymap composed with Ivy for the repository-owned fzf reader."
  "C-c C-d" #'picker/file/toggle-discovery-mode
  "C-c p" #'picker/file/fzf/session/scope-to-project
  "C-q" #'completion/collect
  "C-c C-o" #'picker/file/fzf/session/export-to-dired)

;; Compose this key only into a list that owns a refresh callback.
(keymap-set refresh-map "C-c C-r" #'completion/refresh-current)

;; This command starts ordinary completion help or refreshes the active field.
(keymap-set evil-insert-state-map "C-SPC" #'completion/show-or-refresh-at-point)
```

### Before README.md

```markdown
Use `SPC W c` to create a worktree from stored branch refs. Press `C-c C-r`
in the branch picker to fetch in the project shell and reopen the picker
with your input intact. Leave an existing project shell at an empty prompt
before fetching. When Git finishes creating the checkout, Emacs opens it if
the invoking project view is still current. Use `Cmd+j` for a shell in that
checkout and `SPC q d` to stop a zmx session.
```

[Worktree usage](../../README.md#L125)

### After README.md

```markdown
Press `C-c C-r` in a refreshable picker to reload its candidates and keep
your query and selection. In the file picker, `C-c C-d` switches between
hierarchical and recursive discovery.

Use `SPC W c` to create a worktree from stored branch refs. Press `C-c C-r`
to fetch in the project shell and update the list, or reread local refs
when the repository has no remote. Leave an existing project shell at an
empty prompt before fetching. When Git finishes creating the checkout,
Emacs opens it if the invoking project view is still current. Use `Cmd+j`
for a shell in that checkout and `SPC q d` to stop a zmx session.

In insert state, `C-SPC` shows or refreshes completion at point, including
Eglot. While the completion list is open, `C-c C-r` also refreshes it.
```

## Phase 1 - Establish in-place refresh for list pickers

Status is pending.

1. Make two concrete readers work first under both stacks. Use `picker/project/list` for stable typed targets and `picker/window/list` for choices whose labels can change. Record the originating buffer, window, frame, relevant tab, source context, and directory before entering the minibuffer. Bind `C-c C-r` in that particular prompt. A refresh must never repeat the outer interactive command.
2. Update `picker/read-target` and `picker/read-source` to keep a current set of rows. Reuse each scoped builder. Replace labels, metadata, exact identities, and `collect/picker-context` together. Keep refresh independent of the availability of a typed Embark action map. An empty or failing refresh must preserve the existing require-match and allow-new rules. When the selected item survives, select it by identity. Capture the old position as a fallback when it disappears. For task rows, use a stable heading identity for highlighting and the fresh marker and change tick for action validation. [Typed reader](../../common/config/.config/emacs/init.el#L766) [Collect dispatch](../../common/config/.config/emacs/init.el#L4812)
3. In native completion, update the table the active minibuffer already uses. Invalidate the cached sorted choices before redrawing through `minibuffer-completion-help` or the reader's equivalent. Use its existing candidate preservation for an unchanged label. Restore a renamed surviving identity or the nearest match when needed. Retain `completion-reference-buffer` so a focused `*Completions*` window refreshes its owning reader.
4. In Ivy, use the active reader and its actual editable query, excluding inline-rendered candidates. Refresh its authoritative collection and candidate pool, invalidate cached matches for the unchanged query, and run the normal matcher and exhibit path. Preserve the caller's matcher, ranking, metadata, indices, and selection action. `ivy-update-candidates` alone formats a pool and is insufficient for static lists that need the matcher reapplied. Keep the text field untouched to preserve characters such as `+` and trailing whitespace. Limit this integration to the installed Ivy adapter. [Pinned Ivy reader and display implementation](https://github.com/abo-abo/swiper/blob/0d02f5063d36ff4fa6138f0973c83c6d3874fba0/ivy.el)
5. Generalize only the behavior demonstrated by those readers. Keep one per-prompt refresh action, an exact origin, published candidates, and request ownership. Synchronous local builders may return rows directly. Let slow providers report progress and deliver a result asynchronously without blocking edits. Invalidate a pending generation when the prompt exits or its source changes. Collapse duplicate requests for a source that is already busy. Ignore superseded values and preserve the last valid snapshot until fresh data is available. Run each producer in its captured source context. Keep Collect builders usable after the prompt exits.
6. Connect the local typed, database-backed, and live-state sources assigned to Phase 1 below. Add builders to prompts currently supplied a fixed snapshot of a mutable source. A builder for a workflow prompt must reproduce that prompt's original eligibility constraints, such as a citation filtered to the citekey at point. Keep ordinary native and Ivy reader behavior for fixed-choice prompts. Verify matching, allow-new, history, Embark Collect and action resolution on the updated rows before proceeding.

### Validation and exit criteria

- In each stack, keep Project Open and a pane or tab picker active while candidate data changes. Verify insertion and removal, renamed or reordered identities, empty-list recovery, a refresh failure retaining usable rows, and repeated refresh with unchanged query. Try a literal `+`, Unicode input, a trailing space, and a cursor in the middle of the query.
- Exercise a reader with no Embark action map, plus one with typed `C-q` actions. Verify that acceptance and Collect resolve only the rows currently displayed. Check that a refresh with a single row never accepts it.
- Exercise the Phase 1 inventory with disposable projects, notes, buffers, terminals, and queued annotations. Verify stack switching outside a prompt leaves no refresh bindings or callbacks behind. Proceed when both stacks refresh the representative readers without moving focus or restarting the prompt and all Phase 1 sources have the scoped builder shown in the inventory.

## Phase 2 - Connect process-backed, file, and delegated pickers

Status is pending. Requires the working reader lifecycle and redraw adapters from Phase 1.

1. Move discovery mode switching to `C-c C-d` in both file maps. Preserve the existing `picker/file/open-selection` transaction, query transfer, TRAMP host validation, scope change, Collect, export, and cancel behavior. Bind `C-c C-r` to rescan the directory currently addressed by a hierarchical file prompt. Rebuild the current Ivy directory without using a directory-change action that erases the input. Use the active filename completion table in native mode. Invalidate only the addressed directory's listing on its TRAMP route when cached. Cover repo-owned file prompts and stock `read-file-name` or `read-directory-name` call sites without applying file refresh to unrelated minibuffers. [File transaction](../../common/config/.config/emacs/init.el#L6085)
2. Make recursive file and ripgrep refresh change the producer generation, keeping the outer prompt. Use `picker/file/fzf/session/restart-for-query` and `search/rg/session/update-query` in Ivy, with explicit reload retaining the prior published list until fresh output is available. Preserve their process cleanup, candidate payload, export, and preview behavior. An fd/fzf or rg search that completes with no matches must publish an empty generation and clear its old highlight and preview. Interpret the usual fzf or rg no-match status as success with zero rows. Preserve previous published results for a real producer error. In pinned Consult, use a per-reader `:async-wrap` and a replaceable inner pipeline attached to the same sink. Recreate the inner pipeline on refresh and feed it the identical editable query. This resets both the input throttle and process argv deduplication while retaining the outer prompt, options, history, and preview. Dispose of the old pipeline and ignore any old chunks. A display-only redraw or a same-input call through the unchanged throttle cannot restart the process. [Ivy file producer](../../common/config/.config/emacs/init.el#L5848) [Ivy ripgrep producer](../../common/config/.config/emacs/init.el#L7288) [Pinned Consult async implementation](https://github.com/minad/consult/blob/1b217ca2fb8bcfc4bb56feef829d1bb2b61c85b1/consult.el)
3. Connect the delegated readers for recent files, buffers, line search, Imenu, Isearch history, M-x, Org-roam insertion and citations, and Xref or Eglot result selection. Use the reader's existing generator and action or build a refreshable collection around them when the package snapshots results. Consult buffer sources cache `:items` during a prompt. Swiper and Counsel also need to recompute matches from the original source, even for unchanged text. A refresh should never call the final opening, insertion, execution, or LSP action itself. For Xref use a callable fetcher with the original query context. Reuse the stock results view's revert action under Ivy. Where a backend supplies a fixed Xref result list, capture a rerunnable query at the command that produces it. Only enable refresh while a result chooser exists.
4. Convert worktree refresh from abort-and-reopen to publication into the active reader. `worktree/read-ref` keeps asynchronous stored-ref listing on entry. On `C-c C-r`, read the current repository's refs asynchronously if there is no remote. If remotes exist, run the established fetch in the selected project's Ghostel/zmx shell, then reread refs and publish into the same reader. Keep the configured fetch arguments, atomic status watcher, terminal-detach handling, reservation cleanup, and checkout preparation. Change `worktree/fetch-branches` to report transport/fetch status to its caller after cleanup, including failure and detach. The callback should resolve the captured picker session and project tab directly, including while the minibuffer is active. [Current ref reader](../../common/config/.config/emacs/init.el#L1969) [Current fetch watcher](../../common/config/.config/emacs/init.el#L3298)
5. Make the authentication shell visible and reachable without losing the picker. Establish the terminal access path with the real Ghostel/zmx frontend before changing the watcher. Prefer displaying/attaching the existing shell without taking focus on a normal refresh. Provide a way to focus the shell for credentials and return to the original picker with its query, cursor, candidate identity, and preview intact. Verify window selection and the recursive minibuffer's focus behavior with a real terminal and interactive SSH, including a running shell left at an empty prompt. Keep the current picker generation separate from the lifetime of the actual fetch and its reservation. Leaving the picker prevents late UI publication and allows the operation's watcher to clean up. The persistent zmx shell remains available to the project.
6. Wire setup's separate `Initial checkout` prompt to reread prepared local branch refs on its selected machine without starting a fetch. Retain `Skip initial checkout` and orphan semantics. Rerun usable-worktree lists with their caller-specific eligibility filters. Requery zmx on captured routes, using the normal route timeouts and filtering, and allow explicit refresh to retry the current failed route. Run heavy filesystem and host queries outside the active key handler using cancellable processes where supported. For in-Emacs APIs, use bounded batches where needed to keep input responsive. Serialize Org-roam synchronization for the selected store and avoid changing stores when a capture is active. [Setup checkout](../../common/config/.config/emacs/init.el#L2164) [zmx source](../../common/config/.config/emacs/init.el#L9776) [Org-roam store lifecycle](../../common/config/.config/emacs/init.el#L8973)

### Validation and exit criteria

- Test hierarchical, project, and recursive files locally and over disposable `sshx`. Add and delete files while the prompt is open. Verify `C-c C-r` refreshes the same scope and `C-c C-d` still transfers input across discovery modes. Cover remote fd and the existing portable find fallback, literal special characters, and the original option flags. Confirm the selected directory's new listing appears without disrupting another SSH route.
- Run a same-query refresh for fzf, ripgrep, current-buffer lines, and multi-buffer lines after editing or adding a result source. Check native and Ivy routes, including intentional native fallback under Ivy. Verify an old process result cannot replace a newer result or preview. Collect and export the refreshed search results and jump to their exact source positions.
- Exercise note-scope search after adding an eligible note, Imenu after adding a symbol, recent files, command loading, buffers, Xref and Eglot action queries, and the other delegated sources in the inventory. Check that a refresh preserves the initial action and only an explicit acceptance runs it.
- Test local and remote worktree refs on disposable repositories. Exercise stored refs with an unreachable remote, refreshed upstream refs, an unborn checkout, a local-only ref change, empty input, Git failure, terminal detach, switching project views, and closing the picker before completion. Use real Ghostel/zmx and loopback SSH for authentication access, status, and cleanup. Test setup's branch prompt separately.
- Proceed when all Phase 2 readers reload in place under their designated frontend, old generations cannot publish, the Git picker stays usable through success/failure, and search/ref operations retain their existing scope and process cleanup.

## Phase 3 - Complete in-buffer refresh, results views, and usage documentation

Status is pending. Requires Phase 1's frontend ownership contract and Phase 2's final keys and list behavior for integrated verification.

1. Preserve the native completion-in-region frontend in `completion/set-stack` under both stack settings. Keep insert `C-SPC` as the entry to completion help. With an active field, route it to that provider's refresh path. Compose `C-c C-r` into the eligible list's scoped keymap. In a source buffer, associate refresh ownership with the completion field. In `*Completions*`, use `completion-reference-buffer` and the owner recorded for that render to resolve the live originating window and provider. Moving focus to that window can leave a visible list after `completion-in-region-mode` turns off. An active minor-mode flag alone is insufficient to route refresh from the list. A later or nested minibuffer may also reuse `*Completions*`, so resolve the owner anew on each redraw. [Stack contract](../../common/config/.config/emacs/init.el#L4550) [Native completion maps](../../common/config/.config/emacs/init.el#L4854)
2. Refresh candidates at the original field with its normal provider order. Re-evaluate the CAPF and update displayed candidates and insertion metadata. In Eglot, invalidate only the current CAPF session before redisplaying an explicitly refreshed list. If using Emacs's existing session lifecycle, end the old completion-in-region session before obtaining new CAPF data so Eglot's flush hook runs. Preserve the highlighted candidate when still valid and retain Eglot's normal completion exit function, documentation, text edits, and resolve behavior. A fresh redraw must leave buffer text, point, and user focus intact. Keep file-at-point precedence and mode-native completion behavior. Capture the original Dabbrev scope and build a fresh list-only table from it on refresh. Calling the insertion command again can insert a common or unique match, and reusing its cached table can miss new words. Keep `M-/` direct expansion and the automatic inline preview behavior, including `TAB` and `SPC s p`. [Insert bindings and path CAPF](../../common/config/.config/emacs/init.el#L4887) [Eglot hook](../../common/config/.config/emacs/init.el#L7858) [Emacs minibuffer source](https://github.com/emacs-mirror/emacs/blob/master/lisp/minibuffer.el) [Eglot CAPF source](https://github.com/emacs-mirror/emacs/blob/master/lisp/progmodes/eglot.el)
3. Expose scoped refresh aliases for the applicable results views in the inventory. Call their existing reload commands, retaining their ordinary refresh keys and selection/mark behavior. Check that entering and leaving an eligible picker or focused list preserves the surrounding Evil, Org, Python, Comint, and Eshell keymaps. Update the completion comments and README with the final commands, including the Git authentication interaction verified in Phase 2.
4. Recheck all inventory rows. Verify both stack settings from real interactive Emacs in addition to running existing checks. Use disposable fixtures or transient batch probes. Record the implementation and validation SHAs in execution history and report any environment limits before moving the plan to done.

### Validation and exit criteria

- Exercise insert `C-SPC` and `C-c C-r` in a real Eglot session under each stack setting. Use a completion list already open for the same prefix and verify explicitly refreshed data reaches the server and returns. Verify a completion item with documentation or an insertion edit still accepts correctly. Repeat from a focused `*Completions*` window and after switching to an unrelated source buffer.
- Cover explicit paths at point, including a path that shadows Eglot candidates, a stock language CAPF, Org or shell completion, Dabbrev with no prefix and both prefix scopes, and preview-only behavior. Verify source text and point, selection, and normal acceptance behavior.
- Check native and Ivy startup and switching, Collect's existing `g r`, preserved ordinary mode bindings outside an active list, and documented file toggle and Git behavior against the implementation. Run full init Lisp syntax checks and `git diff --check`.
- Completion requires both frontends to meet the same interaction contract, all applicable inventory rows exercised, the physical or interactive key events checked for the supported contexts, and no unresolved task-owned correctness or scope finding.

## Picker and completion inventory

Each row identifies the entry point, its current `C-c C-r` behavior, and the provider that must reload. `No` means the current key does not refresh that surface. File discovery's existing `Toggle` changes the reader mode. Phase assignments identify the work that delivers each row.

### In-buffer completion

Both stacks use native `*Completions*` for these rows. Phase 3 owns the list-local binding and preservation of `C-SPC`.

| Source and entry point | Current `C-c C-r` | Refresh and special behavior |
|---|---|---|
| Eglot / LSP, insert `C-SPC` | No. `C-SPC` already opens or recomputes completion at point. | Keep `C-SPC`. Explicit refresh obtains fresh completions for the same token by clearing the current Eglot CAPF session. Preserve point, candidate identity, documentation, normal resolve and insertion edits. [Eglot hook](../../common/config/.config/emacs/init.el#L7858) |
| Paths at point, insert `C-SPC` | No | Reread the directory addressed by `/`, `./`, `../`, or `~/` at point, preserving path text and the invoking buffer's directory. Retain file CAPF precedence in managed buffers. [Path provider](../../common/config/.config/emacs/init.el#L4887) |
| Other CAPFs, `C-SPC` or the mode's completion command | No | Recompute the same field with the mode's usual provider order. Include Lisp, Org, stock Python, shell and Comint, spelling, tags, and installed modes. Support source-buffer and focused-list invocation. [Native completion maps](../../common/config/.config/emacs/init.el#L4854) |
| `dabbrev-completion`, insert `C-M-/` | No | Recreate the Dabbrev candidate table with its original search scope: current buffer, friend buffers with `C-u`, or all eligible buffers with `C-u C-u`. Refresh the list without triggering insertion of a unique or common match. `M-/` continues to expand and cycle text. [Insert bindings](../../common/config/.config/emacs/init.el#L4904) |
| Inline Completion Preview, `SPC s p` | No | Keep automatic suggestions and `TAB` acceptance. `C-SPC` opens the full list. Add `C-c C-r` when a list is active. [Preview binding](../../common/config/.config/emacs/init.el#L11278) |

### Files and buffers

| Command and keys | Current `C-c C-r` | Phase | Refresh and scope |
|---|---|---|---|
| `picker/file/hierarchical/list`, `C-x C-f` / `SPC f h` | Toggle | 2 | Reread the directory addressed by the current path. Update Ivy's active directory candidates or native filename completions, keeping literal input and cursor. Refresh only the addressed TRAMP listing where relevant. [Reader](../../common/config/.config/emacs/init.el#L5653) |
| Stock `find-file` and file/directory input prompts, including file operations and worktree move destinations | No profile refresh | 2 | Apply the same directory refresh to filename completion. Preserve the original validation, path syntax, existing-only or new-path policy, and host. [File operations](../../common/config/.config/emacs/init.el#L5173) [Worktree move](../../common/config/.config/emacs/init.el#L3568) |
| `picker/file/project/list`, `SPC f f` | Toggle | 2 | Rerun `project-files` for the captured project and regenerate displayed labels, exact paths, and Collect identities. [Source](../../common/config/.config/emacs/init.el#L5667) |
| `picker/file/list`, `C-p` / `SPC f p` / `SPC f l` / `SPC f P RET` / `M-p RET` | Toggle | 2 | Run a fresh recursive process with the captured root and hidden, ignored, symlink, and case flags. Preserve the same query in Ivy fzf or native Consult fd/find. [Command and menu](../../common/config/.config/emacs/init.el#L6153) |
| `picker/file/root/list`, `SPC f F` | Toggle | 2 | Restart recursive discovery at the captured managed worktree, stock project, or current-directory fallback. [Root reader](../../common/config/.config/emacs/init.el#L6161) |
| `picker/file/directory/list`, `SPC f D` | Toggle | 2 | Restart recursion at the invoking file's directory. Keep that directory when another file is being previewed. [Directory reader](../../common/config/.config/emacs/init.el#L6198) |
| `picker/file/remote/list`, `SPC f R` | No in the machine prompt. Toggle in the file prompt. | 2 | Reload configured SSH aliases and preserve typed hostnames. After selection, refresh only the addressed location or recursive search on that host. [Remote picker](../../common/config/.config/emacs/init.el#L6205) |
| `picker/file/recent/list`, `SPC f o` | No | 2 | Reread current Recentf entries and any enabled Counsel extras, retaining selection and preview. [Recent files](../../common/config/.config/emacs/init.el#L5339) |
| `picker/buffer/list`, `C-x b` / `SPC b b` / `SPC b l` / `SPC b B RET` | No | 2 | Dispatch to the refreshed all-buffer or project-buffer source captured on entry. Preserve saved scope and case options. [Dispatcher](../../common/config/.config/emacs/init.el#L6438) |
| `picker/buffer/open/list`, `SPC .` / `SPC b .` | No | 2 | Reread live buffers and existing virtual sources. Rebuild Consult source items or Ivy candidates and preserve identity through a buffer rename. [Open buffers](../../common/config/.config/emacs/init.el#L6486) |
| `picker/buffer/context/list`, `SPC ,` / `SPC b ,` | No | 1 | Refilter open buffers in the captured managed checkout and notes, stock project, or invoking directory. [Context source](../../common/config/.config/emacs/init.el#L6448) |
| `picker/buffer/project/list`, `SPC b p` | No | 2 | Recompute live project buffers and project files, preserving each stack's sources, groups, typed identities, and preview. [Project buffers](../../common/config/.config/emacs/init.el#L6414) |

### Search, navigation, and commands

| Command and keys | Current `C-c C-r` | Phase | Refresh and scope |
|---|---|---|---|
| `picker/line/list`, `SPC /` / `SPC s l` / `SPC s L RET` | No | 2 | Rescan the invoking buffer at its original search origin and case setting. Update preview locations. Rebuild native Consult line candidates or refresh same-query Swiper matches. [Line reader](../../common/config/.config/emacs/init.el#L6918) |
| `picker/line/multi-buffer/list`, `SPC s b` / `SPC s B RET` | No | 2 | Recompute the eligible buffer roster and matches. Preserve project or all-buffer scope. Project scope uses native Consult under either stack setting. [Multi-buffer reader](../../common/config/.config/emacs/init.el#L6948) |
| `search/incremental`, `C-s` | No | 2 | Refresh the active Swiper list under Ivy. Native Isearch updates its running search as the user types. [Incremental search](../../common/config/.config/emacs/init.el#L6505) |
| `search/rg/run` / `search/rg/region-or-symbol`, `SPC s g` / `SPC s w` / `SPC s G` / `SPC s W` | No | 2 | Restart ripgrep with the same input, root, regex or literal mode, and original flags. Use local Ivy restart or restart the native Consult inner pipeline, including remote searches under Ivy. [Ripgrep dispatcher](../../common/config/.config/emacs/init.el#L7433) |
| `note/search` / `note/search-scope`, `SPC n s` / `SPC n S` | No | 2 | Re-enumerate eligible active Org files in the chosen project or scope before restarting the same search. The reader uses native Consult in both settings. [Notes search](../../common/config/.config/emacs/init.el#L4046) |
| `picker/imenu/list`, `SPC s s` | No | 2 | Rebuild the source buffer's Imenu index and navigation locations, invalidating its relevant cache. Preserve symbol selection and preview. [Imenu picker](../../common/config/.config/emacs/init.el#L6510) |
| `picker/isearch-history/list`, `SPC ?` / `SPC s h` | No | 2 | Rebuild literal and regexp rings with their existing type annotations, direction, and narrowing. Use the existing native Consult reader in both stack settings. [History picker](../../common/config/.config/emacs/init.el#L6518) |
| `picker/command/list`, `M-x` / `SPC s c` | No | 2 | Recompute valid commands in the invoking buffer. Refresh the native command table or regenerate Counsel's collection, preserving ranking, predicate, selected symbol, and prefix argument. Scope the key to the command-name prompt. [Command picker](../../common/config/.config/emacs/init.el#L4962) |
| `picker/window/list`, `SPC w b` | No | 1 | Rebuild the invoking frame and tab's live layout panes, identifying the same window even if its buffer label changes. [Pane source](../../common/config/.config/emacs/init.el#L405) |
| `picker/tab/list` / `tab/open`, `SPC T l` / `SPC T o` | No | 1 | Reread tabs in the invoking frame, selecting the same tab ID across renames and index changes. [Tab picker](../../common/config/.config/emacs/init.el#L537) |
| `picker/mark/list`, `SPC m` / `SPC s m` | No | 1 | Reread source-buffer local and global Evil marks and their current destinations. [Mark picker](../../common/config/.config/emacs/init.el#L7672) |
| `picker/jumplist/list`, `SPC j` / `SPC s j` | No | 1 | Reread the original window's Evil jump history and retain the jump identity. [Jump picker](../../common/config/.config/emacs/init.el#L7678) |
| `picker/kill-ring/list`, `SPC s k` | No | 1 | Reread live kill-ring entries while tracking the exact entry and preserving the original insertion point. [Kill-ring reader](../../common/config/.config/emacs/init.el#L4981) |
| Xref and Eglot locations, `SPC s S/d/D/r/i/t` | No | 2 | Rerun the fetcher from the original symbol, marker, or pattern. Refresh the Consult chooser in the native stack and the stock Xref result view in the Ivy setting. A direct jump has no results list. [Stack routing](../../common/config/.config/emacs/init.el#L4581) [Bindings](../../common/config/.config/emacs/init.el#L11283) |
| `eglot-code-actions`, `SPC c a` / `C-c e a` | No | 2 | Re-request actions for the original range and server context while the picker is active. Keep a surviving action highlighted. [Eglot keys](../../common/config/.config/emacs/init.el#L7865) |

### Projects and worktrees

| Command and keys | Current `C-c C-r` | Phase | Refresh and scope |
|---|---|---|---|
| `project/open` / `picker/project/list`, `SPC p o` / `SPC p l` | No | 1 | Rescan local managed projects plus saved SQLite locations. Refresh the separate **Machine** chooser from saved locations and configured SSH aliases. Connect after host selection. Apply the project builder to the unresolved project-context prompt as well. [Project source](../../common/config/.config/emacs/init.el#L1491) [Machine picker](../../common/config/.config/emacs/init.el#L1582) |
| `picker/project/remembered/list` / `project/index/open`, `SPC p O` | No | 1 | Reload persisted stock remembered roots explicitly to see updates by other Emacs instances. Preserve unavailable entries. Use the stock reader's index semantics with pruning disabled. [Remembered roots](../../common/config/.config/emacs/init.el#L1346) [Reader](../../common/config/.config/emacs/init.el#L3197) |
| `picker/project/archive/list` / `project/archive/open` / `project/restore`, `SPC p H` / `SPC p L` / `SPC p R` | No | 1 | Rescan the same archive roots and keep exact project identities. [Archive source](../../common/config/.config/emacs/init.el#L2995) |
| `project/remember` / `project/forget` / `project/notes/initialize`, `SPC p a` / `SPC p u` / `SPC p N` | No | 1 | Rebuild each operation's eligible managed roots in the chosen scope. Recompute remembered or unremembered membership as applicable. [Management prompts](../../common/config/.config/emacs/init.el#L1890) |
| `project/attach` / `project/detach` and saved-location selection for project commands | No | 1 | Reread SSH destinations or saved location rows for the original container. Keep explicit Local and hostname input. The action uses the refreshed exact machine, kind, and path. [Attach and detach](../../common/config/.config/emacs/init.el#L1828) [Saved location resolver](../../common/config/.config/emacs/init.el#L1572) |
| `project/delete-code-and-notes` / `project/delete-legacy-directories`, `SPC p x` / `SPC p X` | No | 1 | Recompute eligible targets within the selected scope while preserving already-entered selections that remain valid. Retain multi-choice input, strict target validation, and separate destructive confirmation. [Reset pickers](../../common/config/.config/emacs/init.el#L3098) |
| `picker/worktree/list` / `worktree/open`, `SPC W l` / `SPC W o` / `SPC p w`, plus move/remove/copy and checkout prompts | No | 2 | Reread registered checkouts on the selected machine. Reapply the calling reader's original eligibility filter. In particular, preserve usable-checkout checks for `worktree/require-current` and the file/terminal paths that require them. [List](../../common/config/.config/emacs/init.el#L3232) [Usable checkout](../../common/config/.config/emacs/init.el#L1607) |
| `worktree/create`, `SPC W c` / `SPC p b`, **Initial branch** and **Starting point** | Yes with a remote. Exits, fetches, and reopens. | 2 | Show stored refs initially. On request fetch and rerun the ref query, or reread local refs directly if there are no remotes. Keep the live picker, highlighting, and authentication shell access. Return to the same input if the user visits that shell. Handle fetch errors and detach in the original session. [Ref reader](../../common/config/.config/emacs/init.el#L1969) [Remote gate](../../common/config/.config/emacs/init.el#L3449) |
| Initial checkout during `project/create`, `SPC p c` | No | 2 | Reread branch refs in the prepared repository on the selected machine. Keep skip and orphan choices where applicable. [Setup picker](../../common/config/.config/emacs/init.el#L2164) |

### Notes, tasks, and citations

| Command and keys | Current `C-c C-r` | Phase | Refresh and scope |
|---|---|---|---|
| `picker/note/list` / `note/open`, `SPC n l` / `SPC n o`, plus note actions | No | 1 | Rescan active Org-note paths inside the captured project. Preserve exact file identities. [Note source](../../common/config/.config/emacs/init.el#L3803) |
| `picker/note/archive/list`, `SPC n H` / `SPC n L`, plus archive actions | No | 1 | Rescan the selected project's archived notes and preserve the same file where present. [Archived notes](../../common/config/.config/emacs/init.el#L3863) |
| `picker/task/list` / `task/open`, `SPC t l` / `SPC t o` / `SPC t e`, plus task actions | No | 1 | Reparse active task headings in the invoking project overview. Include unsaved edits and handle external disk edits with normal visited-file conflict handling. Replace marker and change-tick snapshots. [Task source](../../common/config/.config/emacs/init.el#L4163) |
| `picker/task/archive/list`, `SPC t H` / `SPC t L`, plus archive actions | No | 1 | Reparse the archived section in the same overview and preserve a surviving heading identity. [Archived tasks](../../common/config/.config/emacs/init.el#L4224) |
| `picker/roam/list` / `picker/roam/shared/list`, `SPC o F` / `SPC n f` / `SPC n v` / `SPC n F`, plus Roam edit and delete | No | 2 | Sync and reread the selected store. Keep node IDs, shared allow-new capture, and private existing-only selection. [Roam reader](../../common/config/.config/emacs/init.el#L9013) |
| `note/roam/insert-link`, `SPC i` / `SPC n i` / `SPC o i` | No | 2 | Refresh the existing upstream node chooser for the invoking store. Retain the insertion point, node formatting, link template, and store's create policy. [Link insertion](../../common/config/.config/emacs/init.el#L9077) |
| `note/refile`, `SPC o R` / `SPC n m` | No | 1 | Rescan destination projects or categories within the existing store and destination type. [Refile](../../common/config/.config/emacs/init.el#L9209) |
| `citation/copy-identifier`, `SPC o y` | No | 1 | Reread local entries in the captured bibliography and preserve any exact-key filter. Use visiting BibTeX contents where available. Keep the identity as file and citekey. Direct point or one exact match can bypass the prompt. [Citation copy](../../common/config/.config/emacs/init.el#L9347) |
| `org-ref-insert-cite-link`, `SPC o b` | No | 2 | Rebuild the Org Ref BibTeX candidates from the bibliography in scope, preserving annotations and formatting. Resolve the accepted citation against the same updated entries. Keep citation insertion and type selection intact. [Citation integration](../../common/config/.config/emacs/init.el#L9317) |

### Terminals and review

| Command and keys | Current `C-c C-r` | Phase | Refresh and scope |
|---|---|---|---|
| `picker/term/zmx/list`, `SPC q l` | No | 2 | Requery the captured local and remote routes. Maintain identity by session name and backend route. Preserve route timeouts and retry scope. [Entry point](../../common/config/.config/emacs/init.el#L9569) [Session builder](../../common/config/.config/emacs/init.el#L9776) |
| `term/zmx/open-project` / `term/zmx/open-in-split`, `SPC q t` / `SPC q z` | No | 2 | Requery the current project or split command's captured route scope. Preserve typed session names, use of an existing session, and the choice to start a new one. [Project picker](../../common/config/.config/emacs/init.el#L10147) [Split picker](../../common/config/.config/emacs/init.el#L10334) |
| zmx stop, history, link, copy, and send prompts, `SPC q d/h/o/y/R` when a session chooser opens | No | 2 | Reload the same backend/name source. Preserve local-only routes, session-name history, existing-only rules, and native table or current terminal shortcuts. Cover the upstream name reader used by history and link commands. [Existing-session reader](../../common/config/.config/emacs/init.el#L9805) [Terminal keys](../../common/config/.config/emacs/init.el#L11316) |
| `picker/term/ghostel/list`, `SPC q G`, and Ghostel stop, rename, and copy prompts | No | 1 | Reread live standalone Ghostel buffers and processes, retaining selection by buffer/process identity through a label change. [Ghostel source](../../common/config/.config/emacs/init.el#L10043) |
| `send/region-or-buffer`, `SPC q R` or Evil Visual `C-c C-r` | No inside its picker. | 1 for live buffer or process targets, 2 for zmx | Refresh eligible writable buffer, live process, Ghostel or zmx targets. Keep captured text and the chosen target type. Scope the refresh key inside the corresponding picker. [Send prompts](../../common/config/.config/emacs/init.el#L10494) |
| `term/run-project-command`, `SPC q c` | No | 1 | Rebuild the original project's validated local-variable catalog. Retain label order and default commands. Invoke the task only on acceptance. [Command catalog](../../common/config/.config/emacs/init.el#L10393) |
| `picker/review/list`, `SPC r l`, plus annotation prompts outside the review view | No | 1 | Reread queued annotations, selecting a surviving annotation ID and using its current source location. [Review picker](../../common/config/.config/emacs/init.el#L10990) |

### Fixed choices and results views

| Surface | Current behavior | Planned handling |
|---|---|---|
| Scope, store, copy field, operation/target type, Transient options, and confirmation | Fixed choices | Leave `C-c C-r` available to the enclosing mode. Any data-backed picker launched from one of these choices uses the refresh in its own inventory row. |
| Embark Collect, `C-q` | `g r` rebuilds the collection. | Phase 3 binds `C-c C-r` to the same action for an owned collection with a rebuild source. Preserve typed identities and exact marks when the existing view supports them. Fresh `C-q` from the active picker collects the current rows. [Collect mode](../../common/config/.config/emacs/init.el#L861) |
| Dired, zmx session table, stock Xref results, Org agenda, and review queue | Existing revert, redo, or refresh action | Phase 3 uses the appropriate existing view-level action as the scoped refresh alias. Preserve each view's normal position and mark behavior and its existing reload key. `C-q` in Dired continues to collect marked or visible rows. [Dired Collect](../../common/config/.config/emacs/init.el#L5351) [Agenda integration](../../common/config/.config/emacs/init.el#L4427) [Review refresh](../../common/config/.config/emacs/init.el#L10976) |

## Execution history

Current classification is `planned`. Phases 1, 2, and 3 are pending. There are no implementation or validation commits for this plan. The baseline is the completed [19a validation record](https://github.com/miguelmartin75/dotfiles/commit/e291ed5865d1297a6c7e03592f9d236362bcf930). Links to existing definitions refer to that configuration. Add implementation and validation commit links as work completes, and identify any documentation-only validation record.
