# Emacs simplification and entity workflows

## Execution history

Current classification is `done`.

- Phase 1 consolidation is in [3ea3ed4](https://github.com/miguelmartin75/dotfiles/commit/3ea3ed4228a5b9785d8988f7f8f97adcdd8d723f).
- Phase 2 and the copy, binding layout, and variable naming follow-ups are in
  [de58f1c](https://github.com/miguelmartin75/dotfiles/commit/de58f1c74c44744e5eb8bcddf2c5420fd2d90026).
  The integrated checks and final correctness review validated this revision.
  The plan completion commit records the validation and is documentation only.
- The automatic Eglot startup follow-up is in
  [24adac1](https://github.com/miguelmartin75/dotfiles/commit/24adac1661be939d6bdfe171fff014f1497ca20a).
  Batch validation against that revision covered a file visit through the
  command loop, installed and missing servers, alternatives, project reuse,
  reload, and live loopback TRAMP discovery. The follow-up review found no
  P0 through P2 issues. This plan update records validation only.
- The project shell follow-up is in
  [7c8f2a1](https://github.com/miguelmartin75/dotfiles/commit/7c8f2a19df30d9d8cd4cf289b1a66c8f74b85f0c).
  Batch validation and the final review covered the project switch, shell
  toggle, login shell, reattachment, and cross-tab failure recovery. The
  final review found no P0 through P2 issues. The commit that adds this
  record documents validation only.
- The project locations and setup follow-up is in
  [efe6607](https://github.com/miguelmartin75/dotfiles/commit/efe6607e039624037b6490e710f138a431471f34).
  Batch and loopback tests covered attachment, detachment, selected-host
  routing, bare-repository reuse, optional checkout, and refreshed refs.
  The final review found no P0 through P2 issues. The commit that adds this
  record documents validation only.
- The selected-machine Project Open follow-up is in
  [60a981d](https://github.com/miguelmartin75/dotfiles/commit/60a981d6852e5f867c557c52a889699b3f974c36).
  Batch and loopback SSH tests and the final correctness review validated
  that revision. The commit that adds this record documents validation only.
- Phase 1 fresh-profile startup installed all direct dependencies and the
  Ghostel native module. The pinned source files loaded with competing archive
  and built-in copies present. Startup and reload preserved the init bytes.
- Phase 2 resource operations are integrated. The guideline pass removed eight
  lines and the semantic compression pass removed another 65. The first
  correctness review led to fixes for sorted jump rows, remote path copying,
  multiple opens, and mixed file and buffer rows. Batch probes passed for sorted
  jump and tab copying, mixed rows, and ordered pane and tab opens. The live
  loopback check passed for same-name local and TRAMP zmx sessions.
- The second review found one P1 and three P2 issues. Native file Collect and
  refresh now use the completion base, and native and Ivy file rows preserve
  literal filenames. Project copy supports an unremembered active Git project
  and copies remembered TRAMP paths without expanding them. Server startup
  lives beside its settings. A separate probe found and verified the fix for
  copy at point in a saved Virtual Dired listing.
- The third review found one P2 issue. Native ripgrep Collect now uses the
  literal filename for tilde-leading results in the snapshot and on refresh.
- The fourth review found one P2 issue in file operation preflight. Equivalent
  destinations now reject the batch before any file moves. Batch probes
  passed with case-only names and symlinked parent directories. A live
  loopback probe renamed a TRAMP file to a path containing spaces and `$`.
- The fifth review found three P2 issues. Delayed package settings and maps
  now use the owning `use-package` declaration. File operations bind the
  native Dired state per batch. Batch checks passed with overwrite backups
  enabled, after answering `all` for recursive deletion, and when copying
  data succeeded but preserving its timestamp failed.
- The sixth review found one P2 issue in package configuration ownership.
  Evil-Ghostel uses one declaration with the shared keymaps created before
  it can load. Its overlay checks passed on deferred load and reload. The
  Org, Eglot, Markdown, Consult, and Embark settings use their owning
  declarations.
- The seventh review found two static search options in the shared completion
  defaults. Evil and Ivy now set their own case behavior.
- The eighth review found package settings for Ispell, Isearch, and line
  numbering outside their declarations. Those settings, the built-in
  major-mode defaults, and the TRAMP backup settings now sit with their
  packages.
- The ninth review found the Org Capture templates outside their declaration.
  Templates, mode hooks, and capture bindings now use one declaration.
- The copy keys, binding groups, and 66 entity variable names are integrated.
  Savehist probes passed for fresh, former, invalid, and coexisting preferences.
  A normal save wrote the entity name and retained the selected stack.
- Integrated batch checks covered startup and reload, both completion stacks,
  the leader command inventory, exact file and entity copies, marked actions,
  Git and Org archive and restore, stale selections, and a child `emacsclient`
  reaching a disposable `main` socket. Additional probes confirmed review
  send order and queue retention on error or quit, plus duplicate file
  destinations, cancellation, and partial failure reporting. The pinned
  term-sessions suite passed 120 tests with `TZ=UTC`.
- The final combined review found no P0 through P2 issues. Batch validation
  exercised Emacs's clipboard hook. Graphical clipboard integration and
  graphical frames remain unverified. The live profile's term-sessions
  checkout is `13019c4`. Startup reports its mismatch with the declared
  `0815dbe` pin. Disposable profiles used the pin.

## Automatic Eglot startup follow-up

Automatic startup is restored in the configured source modes. Eglot checks
the server on the project host after local variables have been applied. If the
server is absent, the buffer opens without an Eglot prompt or startup warning.
`SPC c l` remains available for manual connections. Batch checks with a real
`ty` server and a disposable TRAMP host passed for both availability cases.

## Project shell follow-up

### Phase 1: Select the new project and use its login shell

Project creation switches the current editor pane to the new container and
records the attached shell for the project before Git finishes. The zmx session
runs preparation in the foreground, then starts the default login shell.
Checkout runs the Bash helper from that shell and leaves it in the checkout.

Status is complete. Batch Emacs used local Git and isolated zmx sessions.
The Super-j event hid and showed the same shell from the editor and terminal
while setup was pending and after checkout. Zsh, Bash, and Dash completed
checkout with a tab in the project directory name. Fresh Emacs reattached
to the same session. The reviews led to restoring each tab's prior project
on failure and using portable quoting for control characters in POSIX shells.
Failed and interrupted clones retained their shell and output. The pinned
term-sessions suite passed 120 tests. The physical macOS key event and live
profile remain unverified.

## Project locations and setup follow-up

### Phase 1 - Open an existing checkout on one machine

Status is complete. Discover conventional local containers. Save explicit checkout
locations by scope, project name, and machine. Extend Create with Attach
existing directory and use the SSH aliases already offered by the remote
file picker. Open selects one location and keeps it in the tab so files,
Git, and terminal commands use the same checkout. Notes use the logical
project identity. Detaching an external checkout removes the association.

Batch checks exercised local and TRAMP attachments, selection of one machine,
shared notes, shell routing by project and checkout, and Embark detach. Guard
checks covered saved directories inside code and notes paths. A loopback SSH
fixture used a prestarted remote zmx backend because the unprivileged macOS
sshd cannot initialize PTY login accounting. Physical macOS key input remains
unverified.

### Phase 2 - Finish project setup before the initial checkout

Status is complete. Publish and register a completed bare repository independently
of checkout. Resume completed clones from Create and offer Skip checkout
with branch selection. Refresh refs asynchronously before the later
branch picker, using the existing zmx shell and the exact selected checkout.

Batch Emacs and Git fixtures covered successful preparation, interrupted and
failed stages, competing preparation attempts, reuse of a finished bare
clone, registration without a worktree, and deferral past an active minibuffer.
Live zmx checks covered fetch before branch selection, pruned remote refs,
opening the newly selected worktree, moving the existing shell into it, and
recovery from a disconnected Ghostel frontend. The pinned term-sessions suite
passed all 120 tests.

### Phase 3 - Prepare a project on the machine selected by Open

Status is complete.

`SPC p o` selects a logical project and a machine. The picker offers saved
machines and SSH aliases and accepts a hostname or `user@host`. Reuse a
managed bare repository or an exact existing checkout on that machine.
For an unused path, prefill the clone prompt from the local Git origin and
run the existing bare setup in the selected machine's persistent zmx shell.
Save the location once Git publishes `.bare` and open the shared project
overview. Worktrees remain optional and worktree actions use the selected
machine. Migrate existing attachments to checkout locations.

Validate in batch Emacs with disposable SQLite, Git, and loopback SSH fixtures.
The phase is complete when a new location opens with its shared overview
and shell, reopening reuses the saved location, and worktree creation
fetches and checks out on the selected host. Failed clones must remain
retryable through Open and must leave the location unsaved. Unreachable
machines, denied directories, and occupied paths must report the failure.
Keep local Open, Create, and existing attachments working.

The first review found stale asynchronous opens on a shared overview,
customized catalog paths at risk, changed local Open and remote copy
behavior, missing tabs in batch opens, and a setup path race. The revised
implementation keeps the catalog setting, checks which Open request still
owns the pane, opens requested background tabs, preserves local and copy
behavior, and checks the path again before setup.

The next reviews covered repository publication, metadata permissions, and
the distinction between saved and current attached checkouts. A competing
`.bare` path now fails preparation and releases the claim. When an attached
project switches to a linked worktree, its Git commands, shell, buffer picker,
and code-root copy follow that worktree. The saved location remains the
original attachment. Existing checkout aliases resolve to the checkout root
before saving, so the project buffer picker includes the files opened there.

Batch Emacs covered startup and reload, migration of a customized catalog,
original Create and Attach workflows, retry after a failed clone, setup
completion after an active minibuffer, stale Open requests, and background
tabs. Git fixtures checked a competing `.bare` path, an occupied directory,
permission errors, and branching from the active linked checkout. Live
loopback SSH exercised a typed host, a checkout symlink, bare preparation,
overview opening, shell toggling, saved-location reuse, branch fetch, and
worktree creation, copy, move, and removal. All 120 pinned term-sessions tests
passed. The final review found no P0 through P2 issues. SSH validation used a
disposable loopback host.

## Complete target outline

Consolidate the Emacs configuration into one foldable `init.el`. Put each
package's installation, Git pin when applicable, and configuration in that
package's `use-package` declaration. Install missing packages and the required
Ghostel native module on first startup. Activate pinned libraries before their
dependents and keep package metadata out of the active `init.el`. Remove Gptel
and keep the Codex terminal, text delivery, and review workflows.

Name public functions by `entity/operation`. Name selection commands
`picker/<entity>/list`, with narrower scopes before `/list`, as in
`picker/buffer/context/list` and `picker/file/hierarchical/list`. Use the
active completion backend for completion-backed pickers by default. Preserve
native Consult for Isearch history, project-scoped line search, managed-note
search, and remote rg under Ivy. Keep the existing remote file routes. Use
`C-q` for Collect. Keep existing selectable views where they carry useful
structure, such as the zmx session table, review annotations, and Evil marks
and jumps.
Keep resource actions under their own namespaces, such as `project/open`,
`buffer/rename`, and `term/zmx/delete`. Keep ripgrep under `search/rg/`. Names
and key sequences can have different depths.

Use one public `picker/<entity-or-scope>/list` command per selection workflow.
Do not also expose `<entity>/list` for the same UI. Keep raw data functions
separate with names such as `worktree/project/registered-paths` or
`picker/buffer/project/candidates`. An interactive list can choose/open a row,
show an established view, or open typed Collect. An action such as
`project/open` acts on an exact target and may use the picker when invoked
without one. Collect is an action on a list, not another name for that list.

Give every user-facing operation an interactive command and a documented key,
including List, Restore, and Collect. Keep data enumerators, process callbacks,
validators, and setup hooks as functions. For example,
`picker/worktree/list` opens the worktree list, using `worktree/project/registered-paths`
for data.

Keep all 14 fast shortcuts and add the entity fallbacks below. Fit ordinary
entity operations within two keys after the leader. Keep `s g`, `q g`, `p w`,
and `p b` as commands. Add `W` for worktrees and `T` for tabs.

The 2026-12-04 source inventory covers 144 named commands, 178 noninteractive
functions, five anonymous commands, three structs, and two upstream generic
method specializations. The tables record where each current function goes.

### One runtime file

The runtime files total about 7,100 lines before removing module boilerplate.
Move their bodies into the sections below, preserving lexical binding and
load-time dependencies.

| Current file under `common/config/.config/emacs/` | Destination |
| --- | --- |
| `my-projects.el` | Projects, worktrees, managed notes/tasks, and shared context |
| `my-completion-stack.el` | Completion backends and dispatch |
| `my-file-picker.el` | Pickers and fd/fzf sessions |
| `my-search.el` | Buffers, line search, and rg sessions |
| `my-org-datetree.el` | Org datetrees |
| `my-send-text.el` | Terms, text delivery, and annotations |

Move package installation and Git revisions from `install-packages.el` into the
corresponding `use-package` declarations, then remove the installer. Keep one
declaration per installable package, with the existing source URL, revision,
and optional conditions alongside its configuration. Features provided by the
same package use that declaration's installation. Provision and activate
pinned libraries before the configuration or its dependents load them.
Built-in and archive copies can coexist with the verified VC checkouts.

On first startup with a fresh package directory, Emacs installs the missing
dependencies. Run Ghostel native module setup in the Ghostel declaration when
the required module is missing or too old. Subsequent startups reuse installed
packages and a compatible module. Keep `install-tree-sitter-grammars.el` as
the explicit grammar installer and keep `themes/mig-zenbones-light-theme.el`
discoverable by Emacs.

```elisp
;;; Bootstrap and environment
;;;; Package archives, paths, environment and configuration commands

;;; Editing and remote access
;;;; Editing defaults, backups, files and TRAMP

;;; View, windows and tabs
;;;; Theme, fonts, writing layout and pane operations
;;;; Shared window map and tmux-style C-b overlays

;;; Evil
;;;; Core behavior and extensions

;;; Projects
;;;; Storage, discovery, context and lifecycle
;;;; Typed selection and Embark actions

;;; Worktrees

;;; Managed notes and tasks

;;; Completion
;;;; Backends, native UI, completion at point and history

;;; Pickers
;;;; Hierarchical, recursive, fd and fzf

;;; Buffers and search
;;;; Buffer selection, line search and rg

;;; Code, Git and diagnostics
;;;; Languages, Tree-sitter, Eglot, debugging and diff hunks

;;; Markdown
;;;; Classic and Tree-sitter structural editing

;;; Org and general notes
;;;; Capture, agenda, datetrees, journals, stores and Roam
;;;; Research and bibliography

;;; Terms, sending and review
;;;; Ghostel, zmx, target delivery and annotations

;;; Codex

;;; Global and leader bindings
;;;; Entity groups, fast aliases, state overlays and Which Key

;;; Startup finalization
```

Use `outline-minor-mode` in Emacs Lisp buffers to navigate these headings. Keep
definitions beside their settings, hooks, advice, and package-local keys. Keep
the shared leader bindings together in the final section for bindings.

### Entity groups and shallow keys

In the tables, bare leader sequences follow `SPC` in Evil normal/visual state.
`M-SPC` in Ghostel exposes the shared base map. Preserve the normal and visual
overlays for the retained commands. `s-` denotes Super, which this macOS
configuration maps to Command.

| Entity or workflow | Leader group | Rule |
| --- | --- | --- |
| Codex | `a` | Keep the terminal agent key |
| Buffers | `b` | Add list, create, rename, save, and kill |
| Code | `c` | Keep language-server operations |
| Diagnostics | `d` | Keep diagnostics and Dape |
| Files and pickers | `f` | Keep quick file routes and add file lifecycle |
| Git | `g` | Keep Magit and hunk operations |
| Help and configuration | `h` | Keep help and add config open/reload |
| Managed notes and Roam | `n` | Preserve managed-note keys, add flat Roam slots |
| Org | `o` | Preserve capture, effort, agenda, and local Org actions |
| Projects | `p` | Preserve project keys and worktree aliases |
| Terms and sending | `q` | Preserve direct Ghostel/zmx/send leaves |
| Review | `r` | List, annotate, edit, delete, and send |
| Search and completion | `s` | Preserve direct search/backend leaves |
| Tasks | `t` | Preserve task keys and Markdown-local block aliases |
| Windows and view | `w` | Preserve layout keys and add writing fallbacks |
| Worktrees | `W` | New shallow resource group |
| Tabs | `T` | New shallow resource group, retain `w t ...` aliases |

Use `o` for open, `c` for create, `l` for list, `r` for rename/move, and `d`
for delete where those slots fit. Keep established keys.
For example, `f d` already changes the buffer directory, so file delete uses
`f k`. Share collection keys in the collection maps.

### Fast shortcuts and verbose fallbacks

Keep all 14 existing single-key leader leaves. Both columns must resolve to the
same command and retain its current scope and Evil-state behavior.

| Fast key | Verbose fallback | Operation |
| --- | --- | --- |
| `,` | `b ,` | Context buffers |
| `.` | `b .` | All open buffers, independent of configurable `b b` scope |
| `RET` | `s RET` | Toggle persistent Evil search highlighting |
| `/` | `s l` | Search current-buffer lines |
| `?` | `s h` | Isearch history |
| `m` | `s m` | Marks |
| `j` | `s j` | Jumps |
| `l` | `h l` | Line numbers |
| `x` | `o c` | Org capture |
| `e` | `o e` | Org effort |
| `i` | `o i` | Insert a note link |
| `Z` | `w Z` | Writing layout with text scaling |
| `z` | `w V` | Writing layout without text scaling |
| `v` | `w c` | Return to normal editing layout |

Preserve global and local shortcuts, including `M-x`, `C-x b`, `C-x C-f`,
`C-p`, `M-p`, `C-s`, font scaling keys, Super terminal keys, tab keys, and
mode-local structural editing. The explicit global `s-9` form can be shadowed
by tab-bar's last-tab binding. Preserve that existing precedence and give the
named ninth-tab command an unambiguous `T 9` binding.

### CRUD, List, Collect, and marked actions

Give each resource an interactive List command and the create, open, update,
and delete commands its lifecycle supports. Keep workflow commands such as search
and completion focused on their existing actions and collect their results
where applicable.

| Entity | Current lifecycle and collection | Required target |
| --- | --- | --- |
| Projects and index entries | Create/open/rename/delete/archive, typed Embark aggregate actions, no direct List command | Active/archive lists, interactive restore, and guarded actions on marked rows |
| Worktrees | Managed create/open and typed picker, no managed move/delete/action map | List/open/create/move/delete, typed Collect, and actions on marked rows |
| Managed note files | CRUD/archive and typed aggregate actions, no direct List command | Active/archive lists, interactive restore, and typed selection |
| Tasks | Capture/open/rename/state/delete/archive and aggregate actions, no direct List command | Active/archive lists, interactive restore, native logging, and marked actions on current task snapshots |
| Files | Find/open/create-by-editing, native file/Dired actions, recursive export | Bound list/create/rename/delete/copy/move, Embark Collect in each picker, native save, and actions on marked files |
| Buffers | Native create/open/edit/save/rename/kill, partially typed pickers | Bound list/create/rename/save/kill, Collect by buffer object, and save/kill for marked buffers |
| zmx sessions | Native create/open/list/history/link/send/kill | Native list, typed Collect, open after checking backend liveness, and marked stop/send/link actions |
| Ghostel terminals | Create/open/toggle, native buffer lifecycle | List/Collect, selection, display-name rename, and standalone PTY stop |
| Windows | Split/select/resize/swap/zoom/close | Layout list and Collect, and close marked panes while keeping one ordinary pane |
| Tabs | Native create/select/rename/close, no explicit owned List command | List/Collect/CRUD using stable frame-scoped tab identity |
| Review annotations | Region/hunk creation, list view, row edit/delete, whole-queue send | Collect by annotation ID, marked delete/send |
| Kill-ring entries | Backend history selection with duplicate/removal limitations | One owned history source, exact-entry yank/edit/delete/copy, marked delete/copy, no Create Kill Ring operation |
| General Roam nodes | Capture/open/link/edit/refile, no explicit owned List/delete surface | Scoped List/Collect/create/edit/delete with separate file-node and heading-node behavior |
| Search, completion, code, diagnostics, help, and view | Interactive workflows and navigable results | Keep workflow commands bound and collect results where applicable |

### Common Collect interaction

Use one interaction vocabulary on configuration-owned collections:

| Key in collection or picker | Behavior |
| --- | --- |
| `RET` | Open the exact existing row |
| `a` or `C-c .` | Single-row typed action menu |
| `m` | Mark or unmark the row |
| `A` | Typed action menu for explicitly marked rows |
| `g r` | Refresh the same entity and scope using an installed rerun source |
| `C-q` in supported pickers/views | Real Embark Collect snapshot |
| `C-c C-o` in custom fzf/rg readers | Preserve Dired/grep export |

Bind `m`, `A`, and `g r` explicitly in the ordinary collection map and in the
Evil normal and visual maps for owned collections. With no marks, both `A`
and `C-c . A` report that marks are required. In commands that require marks,
the `interactive` spec reads the current marks so the command also works from
`M-x`. Keep these bindings and checks scoped to owned collections and categories.

Provide `o/r/d/h/R` actions for open/rename/delete/archive/restore where those
operations exist, plus project-specific `D/x/e/u` and task state `s`. Renaming
asks for a new name per selected item. A move or copy to a common destination
asks once. Action commands accept interactive selection and explicit targets.

Project, worktree, managed-note, and task lists supply typed candidates for
Collect. Keep Dired, the native zmx list, and the review view and bind `C-q` in
each to open an Embark Collect snapshot.

### Command naming and binding inventory

Current custom names below omit `my/`. The two unprefixed commands and the five
anonymous commands are labeled. `No` in the current binding column means no
explicit key was found. `New` identifies a proposed operation. List commands
enable their support modes.

#### Configuration, editing, and view

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `soft-reload` | `config/reload` | Global `C-x R` | Keep, add `h R` |
| Init-file lambda | `config/open` | Global `C-x C` | Keep, add `h E` |
| `cut` | `edit/cut-region-or-line` | Global `s-x` | Keep |
| `copy` | `edit/copy-region-or-line` | Global `s-c` | Keep |
| `increase-font-size` | `view/font/increase` | Global `C-=` | Keep, add `w +` |
| `decrease-font-size` | `view/font/decrease` | Global `C--` | Keep, add `w -` |
| `reset-font-size` | `view/font/reset` | Global `C-0` | Keep, add `w 0` |
| `write-mode` | `view/writing/enter` | `Z` | Keep, add `w Z` |
| `write-mode-no-zoom` | `view/writing/enter-without-zoom` | `z` | Keep, add `w V` |
| `default-mode` | `view/writing/exit` | `v` | Keep, add `w c` |
| `center-window` | `view/writing/center-buffer` | No | `w O` |

#### Buffers

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `select-buffer` | `picker/buffer/list` | `b b`, `C-x b`, menu `RET` | Keep, add `b l` |
| `search-buffer-menu` | `picker/buffer/menu` | `b B` | Keep |
| `select-context-buffer` | `picker/buffer/context/list` | `,` | Keep, add `b ,` |
| `select-all-buffers` | `picker/buffer/open/list` | `.` | Keep, add `b .` |
| New | `buffer/copy-file-name-relative-to-directory` | No | `b Y` |
| New | `buffer/copy-file-name-relative-to-project` | No | `b P` |
| New | `buffer/copy-identifier` | No | `b y`, owned buffer action `w` |
| `set-default-directory-to-project-root` | `buffer/use-project-root` | `f r` | Keep |
| `set-default-directory-to-current-file` | `buffer/use-file-directory` | `f d` | Keep |
| `region-to-some-buffer` (unprefixed) | `buffer/copy-region-to-scratch` | No | Visual `b R` |
| New | `buffer/create` | No | `b c` |
| New | `buffer/rename` | No owned key | `b u`, collection `r` |
| Native save operation | `buffer/save` or native command | `s-s` | Keep, add `b s`, collection `s` |
| Native kill operation | `buffer/delete` | No owned key | `b k`, collection `d` |

The relative commands use the invoking buffer's `default-directory` or its
active project checkout/root. Their bases and failure behavior are specified
under Copying identifiers and file paths below.

#### Completion

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `set-completion-stack` | `completion/set-stack` | No | `s C` |
| `toggle-completion-stack` | `completion/toggle-stack` | `s v`, menu `t` | Keep |
| `completion-stack-menu` | `completion/stack-menu` | `s V` | Keep |
| `select-native-completion-stack` | `completion/use-native` | Stack menu `n` | Keep |
| `select-ivy-completion-stack` | `completion/use-ivy` | Stack menu `i` | Keep |
| `select-command` | `picker/command/list` | `s c`, global/Ghostel `M-x` | Keep |
| `select-kill-ring` | `picker/kill-ring/list` | `s k` | Keep |
| `completion-collect` | `completion/collect` | Completion-local `C-q` | Keep |
| `completion-next-or-accept` | `completion/next-or-accept` | Completion-in-region `TAB` | Keep |

#### Files and pickers

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `find-file` | `picker/file/hierarchical/list` | `f h`, `C-x C-f` | Keep |
| `find-file-project` | `picker/file/project/list` | `f f` | Keep |
| `find-file-recursive-root` | `picker/file/root/list` | `f F` | Keep |
| `find-file-recursive-configured` | `picker/file/list` | `f p`, N/V `C-p`, menu `RET` | Keep, add `f l` |
| `find-file-recursive-current-directory` | `picker/file/directory/list` | `f D` | Keep |
| `file-picker-fzf-menu` | `picker/file/menu` | `f P`, N/V `M-p` | Keep as a command |
| `connect-remote` | `picker/file/remote/list` | `f R` | Keep |
| `select-recent-file` | `picker/file/recent/list` | `f o` | Keep |
| `file-picker-toggle` | `picker/file/toggle-discovery-mode` | Picker-local `C-c C-r` | Keep |
| `file-picker-fzf-project` | `picker/file/fzf/session/scope-to-project` | Ivy fzf-local `C-c p` | Keep |
| `file-picker-fzf-export` | `picker/file/fzf/session/export-to-dired` | Ivy fzf-local `C-q`, `C-c C-o` | `C-c C-o`, use `C-q` for Collect |
| New | `file/create` | Native file creation available | `f c` |
| New | `file/rename` | Native/Embark actions available | `f u`, collection `r` |
| New | `file/delete` | Native/Embark actions available | `f k`, collection `d` |
| New | `file/copy` | Native/Dired actions available | Collection `c` |
| `copy-current-file-path` (unprefixed) | `file/copy-identifier` | `f y` | `f y`, Dired `C-c w`, owned file action `w` |
| New | `file/move` | Native/Dired actions available | Collection `m` after entering action menu |

#### Search

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `search-incremental` | `search/incremental` | N/V/insert `C-s` | Keep |
| `search-line` | `picker/line/list` | `/`, `s l`, menu `RET` | Keep |
| `search-line-menu` | `picker/line/menu` | `s L` | Keep |
| `search-lines` | `picker/line/multi-buffer/list` | `s b`, menu `RET` | Keep |
| `search-lines-menu` | `picker/line/multi-buffer/menu` | `s B` | Keep |
| `select-imenu` | `picker/imenu/list` | `s s` | Keep |
| `select-isearch-history` | `picker/isearch-history/list` | `?`, `s h` | Keep |
| Native `evil-show-marks` | `picker/mark/list` | `m`, `s m` | Keep native marks list |
| Native `evil-show-jumps` | `picker/jumplist/list` | `j`, `s j` | Keep native jump list |
| `toggle-search-highlighting` | `search/toggle-evil-highlighting` | `RET` | Keep, add `s RET` |
| `search-ripgrep` | `search/rg/run` | `s g`, menu `RET` | Keep `s g` as a command |
| `search-ripgrep-region-or-symbol` | `search/rg/region-or-symbol` | `s w`, menu `w` | Keep |
| `search-ripgrep-menu` | `search/rg/menu` | `s G`, `s W` | Keep as commands |
| `search-rg-export` | `search/rg/session/export-to-grep` | Ivy rg-local `C-q`, `C-c C-o` | `C-c C-o`, use `C-q` for Collect |

Keep native Consult for Isearch history (`consult-isearch-history`),
project-scoped multi-buffer lines (`consult-line-multi` with the project
buffer list), managed-note search, and remote rg. Under Ivy, run these
through the existing native-completion wrapper.

Bind `C-q` to Embark Collect in the configured `swiper-isearch` and
`swiper-all` readers. Install scoped candidate collectors ahead of Embark's
generic Ivy collector. Build typed rows with source markers from the
`swiper-isearch` integer positions and the `swiper-all` candidates' `buffer`
and `point` properties. Give distinct matches distinct row identities even
when display text repeats. Use the markers for the Collect default open and
source copy. Keep `C-c C-o` for Ivy Occur.

#### Projects and index

| Current command/action | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `project-open` | `project/open` | `p o` | Keep |
| `project-create` | `project/create` | `p c` | Keep |
| `project-remember` | `project/remember` | `p a`, Embark `a` | Keep |
| `project-forget` | `project/forget` | `p u`, Embark `u` | Keep |
| `project-overview` | `project/open-overview` | `p e`, Embark `e` | Keep |
| `project-rename` | `project/rename` | `p r`, Embark `r` | Keep |
| `project-delete-code` | `project/delete-code` | `p d`, Embark `d` | Keep |
| `project-delete-notes` | `project/delete-notes` | `p D`, Embark `D` | Keep |
| `project-archive` | `project/archive` | `p h`, Embark `h` | Keep |
| `project-browse-archive` | `picker/project/archive/list` | `p H` | Keep, add `p L` and `C-q` in the picker |
| `project-reset` | `project/delete-code-and-notes` | `p x` | Keep |
| `project-reset-marked` | `project/delete-marked-code-and-notes` | Embark `x` | Marked action `A x`, read marks when called from `M-x` |
| `project-reset-existing` | `project/delete-legacy-directories` | No | `p X` |
| `project-open-targets` | `project/open-in-tabs` | Embark `o` | Keep as interactive action |
| `project-act-all` | `collect/act-on-marked` | Managed Collect/menu `A`, precedence defect | Bind `A` in the owned ordinary and Evil maps |
| `project-collect-mode` | `collect/owned-mode` | Enabled by hook | Support mode enabled by bound lists |
| `select-remembered-projects` | `picker/project/remembered/list` | No | `p O` |
| `project-index-terminal` | `project/open-index-terminal` | `p i`, new-tab callback | Keep |
| `project-restore` (currently noninteractive) | `project/restore` | Archived Embark `R` | Add interactive selector and `p R`, retain action |
| New | `picker/project/list` | No | `p l`, direct active Collect |
| New | `project/archive/open` | Archive browse opens Dired | Archived row default, `RET`, and action `o` |

#### Worktrees

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `project-switch-worktree` | `worktree/open` | `p w` | Keep fast alias, add `W o` |
| `project-create-branch` | `worktree/create` | `p b` | Keep fast alias, add `W c` |
| New | `picker/worktree/list` | Only data helpers/picker | `W l`, direct Collect |
| New | `worktree/move` | Unintegrated Magit operation exists | `W r`, typed action `r` |
| New | `worktree/delete` | Unintegrated Magit operation exists | `W d`, typed action `d` |

`worktree/create` creates a branch and checkout. Moving a worktree does not
rename its branch. Deleting a worktree retains its branch, notes, and tasks.
Project archive remains the operation that archives a repository and its
worktrees together.

#### Managed notes and general Roam nodes

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `project-note-open` | `note/open` | `n o`, Embark `o` | Keep |
| `project-note-create` | `note/create` | `n c` | Keep |
| `project-note-rename` | `note/rename` | `n r`, Embark `r` | Keep |
| `project-note-delete` | `note/delete` | `n d`, Embark `d` | Keep |
| `project-note-search` | `note/search` | `n s` | Keep |
| `project-note-search-all` | `note/search-scope` | `n S` | Keep |
| `project-note-archive` | `note/archive` | `n h`, Embark `h` | Keep |
| `project-note-browse-archive` | `picker/note/archive/list` | `n H` | Keep, add `n L` and `C-q` in the picker |
| `project-note-open-archived` | `note/archive/open` | Archived Embark `o`, raw interactive string | Use typed interactive archive selector, retain action |
| `project-note-restore` | `note/restore` | Archived Embark `R` | Add `n R`, retain action |
| `work-roam-find-shared` | `picker/roam/shared/list` | No | `n F` |
| `work-roam-find-select-store` | `picker/roam/list` | `o F` | Keep, add `n f`, `n v`, and `C-q` in the picker |
| `work-roam-insert` | `note/roam/insert-link` | `i`, `o i` | Keep, add `n i` |
| `work-inbox-note-create` | `note/inbox/create` | `o I` | Keep, add `n I` |
| `work-note-refile` | `note/refile` | `o R` | Keep, add `n m` |
| New | `picker/note/list` | No | `n l`, direct active Collect |
| New | `note/roam/create` | No dedicated general-create key | `n n` |
| New | `note/roam/edit` | Native Org editing | `n E`, node action `e` |
| New | `note/roam/delete` | No owned operation | `n D`, node action `d` |

Use `n R` for managed-note Restore. Keep `o R` for general file refile and add
`n m` as its note-group fallback. In Roam collections, refile applies only to
eligible file nodes.

#### Tasks

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `project-task-open` | `task/open` | `t o`, `t e`, Embark `o` | Keep both leaves |
| `project-task-create` | `task/create` | `t c` | Keep |
| `project-task-rename` | `task/rename` | `t r`, Embark `r` | Keep |
| `project-task-delete` | `task/delete` | `t d`, Embark `d` | Keep |
| `project-task-state` | `task/set-state` | `t s`, Embark `s` | Keep |
| `project-task-archive` | `task/archive` | `t h`, Embark `h` | Keep |
| `project-task-browse-archive` | `picker/task/archive/list` | `t H` | Keep, add `t L` and `C-q` in the picker |
| `project-task-open-archived` | `task/archive/open` | Archived Embark `o`, raw interactive string | Use typed interactive archive selector, retain action |
| `project-task-restore` | `task/restore` | Archived Embark `R` | Add `t R`, retain action |
| New | `picker/task/list` | No | `t l`, direct active Collect |

Keep `t a` and `o a` bound to native `org-agenda`. The global capture template
`T` and the task command's local capture template must both call the renamed
`task/capture-target` helper.

#### Org and Markdown

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `org-return` | `org/return` | Org-local `RET` | Keep |
| `org-toggle-subtree-narrowing` | `org/toggle-subtree-narrowing` | `n z` | Keep, add `o z` |
| `org-copy-to-datetree` | `org/datetree/copy-subtree` | No | Org-local `o C` |
| `org-refile-to-datetree` | `org/datetree/refile-subtree` | No | Org-local `o D` |
| `refile-to-journal` | `org/journal/refile-subtree` | No | Org-local `o J` |
| `markdown-return` | `markdown/return-classic` | Classic/GFM `RET` | Keep |
| `markdown-ts-return` | `markdown/return-treesit` | Markdown Tree-sitter `RET` | Keep |
| `markdown-insert-tab` | `markdown/indent-item-or-tab` | Major-mode `TAB`, `<tab>` | Keep |
| `markdown-insert-backtab` | `markdown/promote-item-or-tab` | Major-mode `S-TAB`, `<backtab>` | Keep |
| `markdown-move-up` | `markdown/move-up` | Markdown N/V `M-k` | Keep |
| `markdown-move-down` | `markdown/move-down` | Markdown N/V `M-j` | Keep |
| `markdown-promote` | `markdown/promote` | Markdown N/V `M-h` | Keep |
| `markdown-demote` | `markdown/demote` | Markdown N/V `M-l` | Keep |
| `markdown-cycle` | `markdown/cycle` | Markdown N/V `TAB`, `<tab>` | Keep |
| `markdown-cycle-buffer` | `markdown/cycle-buffer` | Markdown N/V `S-TAB`, `<backtab>` | Keep |
| `markdown-narrow-to-subtree` | `markdown/narrow-to-subtree` | Markdown N/V `C-x n s` | Keep |
| `markdown-align-table` | `markdown/table/align` | Markdown-local `o m` | Keep |
| `markdown-setup` | `markdown/install-structural-bindings` | Hook and M-x only | Make a noninteractive setup helper |

Preserve code-context indentation and table cell navigation separately from
Evil normal/visual structural Tab behavior.

#### Code, Git, and Codex

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| Incoming-call lambda | `code/call/incoming` | `s I` | Keep, add `c I` |
| Outgoing-call lambda | `code/call/outgoing` | `s O` | Keep, add `c O` |
| `project-magit-status` | `git/status` | `g g` | Keep |
| `diff-hl-preview-revert-hunk` | `git/hunk/revert-from-preview` | Preview-local `r` | Keep |
| `project-agent` | `ai/codex/open` | `a a`, global/Ghostel `s-a` | Keep |
| `gptel-compose-region` | Remove | Visual `a c` | Remove |
| Upstream `gptel` | Remove | Normal `a c` | Remove |
| Upstream `gptel-rewrite` | Remove | Visual `a r` | Remove |
| Upstream `gptel-send` | Remove | `a s` | Remove |

Keep existing code, Git, diagnostics, and help commands and keys. Remove the
Gptel declaration and settings. Keep Codex and the terminal send commands.

#### Terms and sending

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `project-terminal` | `term/ghostel/open-project` | `q p` | Keep |
| `project-zmx` | `term/zmx/open-project` | `q t` | Keep |
| `open-cwd-terminal` | `term/zmx/toggle-for-directory` | Global/Ghostel `s-j` | Keep, add `q j` |
| `open-project-ghostel` | `term/ghostel/toggle-for-project-tab` | Global/Ghostel `s-J` | Keep, add `q J` |
| `create-ghostel-terminal-in-split` | `term/ghostel/create-in-split` | `q g` | Keep as a command |
| `open-or-create-zmx-session-in-split` | `term/zmx/open-in-split` | `q z` | Keep as a command |
| `create-zmx-terminal-right` | `term/zmx/create-right` | `C-b v`, `C-b %` | Keep |
| `create-zmx-terminal-below` | `term/zmx/create-below` | `C-b s`, `C-b "` | Keep |
| `ghostel-enter-emacs-mode` | `term/ghostel/enter-command-input` | Ghostel `s-escape`, `s-:` | Keep |
| `ghostel-enter-terminal-input` | `term/ghostel/resume-input` | Ghostel insert-like keys and Return | Keep |
| `project-run-command` | `term/run-project-command` | `q c` | Keep shell catalog distinct from Org tasks |
| Literal Ctrl-B lambda | `term/ghostel/send-control-b` | Ghostel input `C-b C-b` | Keep |
| `send-region-or-buffer` | `send/region-or-buffer` | `q R`, visual `C-c C-r` | Keep |
| `send-region-or-buffer-to-last-target` | `send/region-or-buffer-to-last-target` | `q r`, visual `C-c C-c` | Keep |
| `send-markdown-fenced-code-to-last-target` | `send/markdown-fenced-code-to-last-target` | Markdown `o RET`, `t b` | Keep |
| `send-markdown-fenced-code-to-target` | `send/markdown-fenced-code` | Markdown `t B` | Keep |
| Native `term-sessions-list` | `picker/term/zmx/list` | `q l` | Keep native List, use `term/zmx/open` on `RET` and `o` |
| New | `term/zmx/collect` | No | `q L`, native zmx list `C-q` |
| New | `term/zmx/open` | Native list uses open-or-create | Native list and owned Collect `RET`/`o`, active-session selector from M-x, liveness check before opening |
| New | `picker/term/ghostel/list` | No | `q G`, direct live-terminal Collect |
| New | `term/zmx/create` | Only combined open/create route | `q n` |
| Native stop adapter | `term/zmx/delete` | Native actions available | `q d`, zmx action `d` |
| New | `term/ghostel/stop` | Native buffer kill available | `q D`, local-terminal action `d` |
| New | `term/ghostel/rename-buffer` | Native buffer rename available | `q u`, local-terminal action `r` |

Keep native `q h` session history and `q o` session Org links. Window commands
close terminal views. Ghostel Stop ends a standalone PTY, and zmx Stop ends a
persistent backend session. Typed collections expose open, history, send, and
link where the selected target supports them.

#### Review annotations

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `annotate-region` | `review/add-region` | Visual `r a` | Keep |
| `annotate-current-hunk` | `review/add-hunk` | `g a` | Keep, add `r h` |
| `annotate-send-all` | `review/send-all` | `r s` | Keep whole-queue meaning |
| `annotations-show` | `picker/review/list` | `r v` | Keep, add `r l` |
| `annotations-mode` | `review/mode` | Enabled by bound list command | Support mode |
| `annotations-next` | `review/next` | Review-local `n` | Keep |
| `annotations-previous` | `review/previous` | Review-local `p` | Keep |
| `annotations-visit` | `review/visit` | Review-local `RET` | Keep, collection `o` |
| `annotations-edit` | `review/edit` | Review-local `e` | Keep, collection `e` |
| `annotations-delete` | `review/delete` | Review-local `d` | Keep, collection `d` |
| `annotations-refresh` | `review/refresh` | Review-local `g` | Keep |
| `annotations-send` | `review/send` | Review-local `s` | Keep |
| New | `review/collect` | No | `r L`, review-local `C-q` |
| New | `review/copy-identifier` | No | `r y`, review-local `C-c w`, collection `w` |
| New | `review/delete-marked` | No | Review collection `A d` |
| New | `review/send-marked` | No | Review collection `A s` |

#### Windows and tabs

| Current command | Target command | Current binding | Target binding |
| --- | --- | --- | --- |
| `toggle-window-zoom` | `window/toggle-zoom` | `C-b z` | Keep, add `w f` without replacing `w z` |
| New | `window/swap-previous` | No | `w {`, inherited `C-b {` |
| New | `window/swap-next` | No | `w }`, inherited `C-b }` |
| New | `picker/window/list` | No | `w b`, direct current-layout Collect |
| Native close adapter | `window/delete` | `w q`, inherited `C-b q` | Keep, window action `d` |
| Tab-9 lambda | `tab/select-ninth` | Explicit global `s-9` | Keep declaration, add `T 9` |
| New/native adapter | `picker/tab/list` | No owned list key | `T l`, direct frame-local Collect |
| Native create | `tab-bar-new-tab` | `w t c`, `s-t` | Keep, add `T c` |
| Existing-only select adapter | `tab/open` | Native tab selection available | `T o`, collection `o` |
| Rename adapter | `tab/rename` | Native tab rename available | `T r`, collection `r` |
| Close adapter | `tab/delete` | `w t q`, `s-w` | Keep, add `T d`, collection `d` |

Keep all other window and tab bindings, including `w z` for
`delete-other-windows`, `w x` for window-state swap, Winner, Super tab navigation,
and `w t [/]`. `T` provides shallow resource operations without removing those
fallbacks.

### Kill-ring history

The kill ring is one existing history collection. Its entries are the items
users select, yank, edit, delete, and copy. There is no Create Kill Ring or
Delete Kill Ring operation, and no new persistent entry-ID scheme.

| Command | Binding | Behavior |
| --- | --- | --- |
| `picker/kill-ring/list` | Existing `s k` | Show history with the active matching backend, `RET` yanks into the original editing buffer, `C-q` collects |
| `kill-ring/yank-entry` | Owned entry `RET` or action `o` | Yank one exact entry with native yank properties and rotation state |
| `kill-ring/edit-entry` | Owned action `e` | Edit one captured entry, revalidating it after the prompt |
| `kill-ring/delete-entries` | Owned action `d` or marked `A d` | Remove only the selected entries and repair the yank pointer |
| `kill-ring/copy-entries` | Owned action `w` or marked `A w` | Copy full original text with one `kill-new` |

Use one owned source/category for both completion stacks. The pinned Consult
reader hides duplicate entries, the pinned Counsel reader removes blank and
duplicate entries from the ring on entry, and stock Embark deletion can leave
the yank pointer detached. Those readers are not suitable as-is for exact
entry editing and marked deletion.

Capture each original list cell and its original string, and use distinct
display candidates even when texts are equal. Before acting, check that the
cell still belongs to `kill-ring` and still holds that string. Do not identify
an entry by truncated display text or by its current numeric position. After
deletion, point `kill-ring-yank-pointer` at a surviving tail, or nil for an empty
ring. Editing and deleting history do not publish new clipboard text. Yank
must target the original live editing context, not the Collect buffer. Keep
yank and edit single-entry operations, with marked delete and copy.
Set yank rotation from the validated original cell, not a search for the first
entry with equal text.

### Copying identifiers and file paths

Copy means `kill-new`: the kill ring and Emacs's configured clipboard hook.
It does not insert text in a destination buffer. Copying is read-only with
respect to projects, files, notes, IDs, sessions, and editor context.

#### File-path copies

- `file/copy-identifier` on `f y` copies the exact visiting `buffer-file-name`
  or the full file path at point in Dired. Dired also uses `C-c w`.
- `buffer/copy-file-name-relative-to-directory` on `b Y` uses the invoking
  buffer's `default-directory`.
- `buffer/copy-file-name-relative-to-project` on `b P` uses the root already
  captured in the source context for a remote project. For an unmanaged local
  project, use the native project root. For a managed local project, including
  when invoked from a managed note, first use `project/resolve-location` to
  find the visiting code file's enclosing checkout. Otherwise reuse the tab's
  checkout after verifying that it belongs to the resolved project. If neither
  provides a checkout, use `picker/worktree/read` to choose a usable registered
  checkout for this invocation. If the required checkout or project root is
  unavailable, report a missing base before copying.

For local paths, call `file-relative-name` with the explicit base and bind
`read-file-name-completion-ignore-case` to nil so the filesystem determines
case sensitivity. For TRAMP paths, parse the connection and hop without
connecting. Compare the absolute local path components case-sensitively and
lexically within the same connection and hop. Avoid remote discovery,
case-sensitivity probes, and path canonicalization. Reject incompatible
local/remote or TRAMP locations before relativizing. Allow `..` outside the
base and preserve literal filename characters, including `$`. Prefix a
tilde-leading literal result with `./` and reject any result that is still
absolute.

#### Entity copy commands

Normal invocation copies the default value. A prefix argument offers the
available fields. Explicitly requested unavailable fields fail before copying.
Each command supports the current context, a typed selected row, and a marked
selection where the field applies. Native upstream view keys are preserved.

| Entity | Command and direct key | Default value | Other available fields |
| --- | --- | --- | --- |
| Project/index entry | `project/copy-identifier`, `p y` | `scope/name` | Bare name, exact code/notes root, stored index root for an index entry |
| Worktree | `worktree/copy-identifier`, `W y` | Checkout path | Attached branch name, existing branch ref |
| Managed note | `note/copy-identifier`, `n y` | Note file path | Relative note path, Org title, existing file-level Org ID |
| Roam node | `note/roam/copy-identifier`, `n Y` | Existing Org ID | Title, file path, heading locator, `id:` link |
| Task | `task/copy-identifier`, `t y` | Clean heading title | File plus outline path and live line, existing heading-local ID or `id:` link |
| File | `file/copy-identifier`, `f y`, Dired `C-c w` | Exact path | Basename, directory-relative or project-relative path |
| Buffer | `buffer/copy-identifier`, `b y` | Live buffer name | Visiting filename when present |
| zmx session | `term/zmx/copy-identifier`, `q y` | Session name | Backend label, original backend directory, existing Org link |
| Standalone Ghostel | `term/ghostel/copy-identifier`, `q Y` | Live buffer name | Terminal title, directory |
| Window | `window/copy-identifier`, `w y` | Displayed buffer name | Current pane position, visiting filename |
| Tab | `tab/copy-identifier`, `T y` | Current tab label | Frame-local position, an existing meaningful session token |
| Annotation | `review/copy-identifier`, `r y`, review-list `C-c w` | Queue ID | Captured source and line range |
| Search/Imenu result | `search/copy-identifier`, `s y` | Source location | Symbol label or matched text when supplied |
| Evil mark | `mark/copy-identifier`, marks-view `C-c w` | Mark character | File/buffer and location |
| Evil jump | `jumplist/copy-identifier`, jumps-view `C-c w` | Source location | Native file and character position |
| Command | `command/copy-identifier`, owned command action `w` | Lisp symbol name | No artificial ID |
| Search-history entry | `search/history/copy-entry`, owned history action `w` | Original query | Literal/regexp kind when present |
| Kill-ring entry | `kill-ring/copy-entries`, owned entry action `w` | Full original text | No timestamp or persistent ID |
| Bibliography record | `citation/copy-identifier`, `o y`, citation action `w` | Citekey | DOI/URL only when present in the record |

Use owned action-menu `w` for single and marked copy. Keep native `w`/`y`
meanings in Dired and term-sessions views. Add source-view `C-c w` when an owned
adapter is needed instead of replacing a native key. For typed file rows,
action `W` copies relative to the source directory and `P` relative to the
active project. Register copy adapters as Embark multitarget actions so exact
candidate payloads survive single and marked dispatch.

The copy payload is a readable existing field, not the internal object used to
validate selection. Never create Org IDs, add permanent UUIDs, rename a
resource, query the network, or write an Org/Roam database just to copy a value.
Tasks without IDs still support title and locator copy. An explicit ID request
does not call `org-id-get-create`.
For Consult and Swiper locations, derive file/buffer coordinates from the
original source marker or point. A displayed visual row number is not
necessarily the physical source line.

Resolve the complete selected set before calling `kill-new` once. Join marked
values with newlines in displayed row order, deriving that order from the
marked row bounds rather than assuming Embark's mark order is display order.
Use one captured source context for relative paths. No marks, stale resources,
missing fields, incompatible bases, or quit during resolution leave the ring
unchanged. This does not promise rollback after the platform clipboard hook
itself fails, because native `kill-new` has already updated the ring then.

### Remaining configured entities

The final coverage review includes all entity groups exposed by this
configuration. It does not turn every upstream Emacs capability into another
configuration-owned CRUD subsystem.

| Entity/workflow | Disposition |
| --- | --- |
| Project index and active/archive resources | Covered by exact stored roots, typed pickers, CRUD, and marked actions |
| Worktrees, managed notes/tasks, files, buffers, terms, windows, tabs, review | Covered above, including identifier copy |
| Kill-ring entries | Add the owned history picker and exact-entry operations above, no collection creation |
| Marks and jumplist | Keep `m`/`s m` and `j`/`s j` listing/navigation, add scoped Collect/copy using their actual mark or jump locations |
| Recent files and Isearch history | Keep `f o` and `?`/`s h` as scoped pickers, copy the exact path/query, distinguish forgetting history from deleting a file |
| Capture templates and note stores | Existing capture-menu keys and fixed shared/private scope remain, no new template/store lifecycle |
| Journals, reflections, life | Existing Org documents with capture/refile, add existing-only open commands below |
| Bibliography/citations and Scholar results | Bind the configured native entry points, preserve native result actions, copy real citekeys |
| Project shell-command catalog | Keep `q c`, labels and shell commands remain user configuration, no marked shell-command execution |
| Code symbols, Xref, diagnostics, Dape, Git/hunks, help, fonts/view | Keep native interactive workflows and result views, no fabricated CRUD for settings or queries |
| Registers, generic minibuffer history, frames/bookmarks | Native functionality without an owned management surface in this config, no extra subsystem |

Bind the existing research commands directly: `org-ref-insert-cite-link` on
`o b`, `org-ref-open-pdf-at-point` on `o p`, `org-ref-open-url-at-point` on
`o u`, and `gscholar-bibtex` on `o S`. Preserve Scholar's native display,
write/append, and BibTeX-copy actions. `citation/copy-identifier` on `o y`
copies citekeys from the current bibliography or selected citation.

Add `org/journal/open` on `o j`, `org/reflections/open` on `o w`, and
`org/life/open` on `o l`. These visit an existing resolved file without creating
the capture directories/headings or changing note-store scope. Their absence
is reported without creating data. Keep `o J` for refile-to-journal.

### Tmux-style pane behavior

`common/config/.tmux.conf` selects `C-b`, vim-style pane navigation and splits.
The missing braces come from Emacs maps lacking entries, not from tab switching.
Tmux defaults bind `{` to `swap-pane -U` and `}` to `swap-pane -D`.

| Sequence | Current Emacs | Target |
| --- | --- | --- |
| `C-b {` / `C-b }` | Unbound | Previous/next cyclic pane swap in the current frame/tab, focus follows contents |
| `C-b h/j/k/l` | Evil window focus | Preserve |
| `C-b v/%`, `C-b s/"` | Open persistent zmx right/below | Preserve the existing opening path |
| `C-b z` | Reversible pane zoom | Preserve |
| `C-b C-b` | Editor page-up or Ghostel literal Ctrl-B | Preserve each context |
| `s-{` / `s-}` | Previous/next tab | Preserve |

Pass both windows to `window-swap-states`. Choose the previous or next window
in the current frame, excluding the minibuffer. Selection follows the moved
contents. Preserve the existing editor swap on `C-b x`, Winner redo on `C-b r`,
and Evil resize keys. The bare Alt-vim keys remain Markdown editing commands.

### Noninteractive helper audit

The current names below also omit `my/`. The first table covers helpers whose
effects are useful from `M-x` and a key. The other tables retain functions that
support existing commands, return data, validate inputs, or configure packages
and hooks. Keep retained functions public.

#### Promoted operations

| Current helper | Bound command | Behavior |
| --- | --- | --- |
| `select-project-buffer` | `picker/buffer/project/list`, `b p` | Promote the existing project buffer/file reader to a command. Reuse it from the Ivy project branch of `b b`. Preserve the native `b b` Consult branch's buffers/recent-files scope instead of silently expanding it to all project files. |
| `project-scaffold` | `project/notes/initialize`, `p N` | Select an active managed project, validate and confirm its paths, and create its missing notes directory and overview using `project/notes/scaffold`. This also works for projects already in the index with missing notes. |
| `work-roam-select-store` | `note/roam/activate-store`, `n A` | Prompt for a store and activate and sync it without requiring node selection. Preserve the active capture check. |
| `project-set-org-title` | `org/document/set-title`, Org-local `o T` | Prompt for a single-line title in the current Org buffer and leave saving to the usual buffer command. Keep the explicit title argument for existing mutation callers. |

`project/restore` and `note/roam/create` are listed with the other resource
commands. `markdown/paragraph/swap` remains behind the existing paragraph move
commands. Git checks and repair stay with the worktree and project mutations.
Terminal readers and constructors stay behind list, open, create, and split.

#### Configuration, view, buffers, and completion helpers

| Current helper | Target function |
| --- | --- |
| `finish-client-edit` | `config/server/finish-client-edit` |
| `update-write-mode-line-scale` | `view/writing/update-mode-line-scale` |
| `search-project-buffers` | Inline its stock `project-buffers` call into its only line-search caller |
| `search-project-buffer-candidates` | `picker/buffer/project/candidates` |
| `configure-ivy-minibuffer-map` | `completion/ivy/configure-minibuffer-map` |
| `configure-ivy` | `completion/ivy/configure` |
| `configure-counsel` | `completion/counsel/configure` |
| `call-with-native-completion` | `completion/call-with-native` |
| `dispatch-completion-stack-command` | `completion/dispatch-command` |
| `completion-stack-which-key-description` | `completion/describe-stack-binding` |
| `completion-list-candidates` | `completion/list-candidates` |
| `file-completion-at-point` | `completion/file-at-point` |

#### Picker helpers

| Current helper | Target function |
| --- | --- |
| `file-picker-record-jump-after-visit` | `picker/file/record-jump-after-visit` |
| `file-picker-setup` | `picker/file/configure-minibuffer` |
| `file-picker-prompt-result` | `picker/file/read-prompt-result` |
| `file-picker-literal-query` | `picker/file/consult/decode-literal-query` |
| `file-picker-hierarchical-session` | `picker/file/hierarchical/read` |
| `file-picker-project-session` | `picker/file/project/read` |
| `file-picker-fd-arguments` | `picker/file/fd/build-argv` |
| `file-picker-fzf-arguments` | `picker/file/fzf/build-argv` |
| `file-picker-consult-recursive-session` | `picker/file/consult/read-recursive` |
| `file-picker-current-fzf-generation-p` | `picker/file/fzf/session/current-generation-p` |
| `file-picker-stop-fzf-processes` | `picker/file/fzf/session/stop-processes` |
| `file-picker-close-fzf-session` | `picker/file/fzf/session/close` |
| `file-picker-fd-filter` | `picker/file/fzf/session/forward-fd-output` |
| `file-picker-fd-sentinel` | `picker/file/fzf/session/handle-fd-exit` |
| `file-picker-fzf-filter` | `picker/file/fzf/session/collect-output` |
| `file-picker-fzf-sentinel` | `picker/file/fzf/session/handle-process-exit` |
| `file-picker-start-fzf-generation` | `picker/file/fzf/session/restart-for-query` |
| `file-picker-fzf-collection` | `picker/file/fzf/session/update-query` |
| `file-picker-fzf-preview` | `picker/file/fzf/session/preview-current-file` |
| `file-picker-fzf-restore-preview` | `picker/file/fzf/session/restore-origin` |
| `file-picker-ivy-fzf-session` | `picker/file/fzf/read` |
| `file-picker-recursive-session` | `picker/file/read-recursive` |
| `file-picker-run` | `picker/file/open-selection` |
| `find-file-recursive` | `picker/file/open-recursively-with-options` |

#### Search helpers

| Current helper | Target function |
| --- | --- |
| `search-argument` | `search/option-value` |
| `search-case-fold-p` | `search/case-fold-p` |
| `search-ivy-case-fold-p` | `search/ivy/case-fold-setting` |
| `search-run-with-preview-restoration` | `search/call-with-abort-restoration` |
| `search-consult-lines` | `picker/line/consult/read` |
| `search-root` | `search/rg/resolve-configured-root` |
| `search-ripgrep-arguments` | `search/rg/build-json-argv` |
| `search-consult-ripgrep-arguments` | `search/rg/build-consult-args` |
| `search-consult-ripgrep` | `search/rg/read-with-consult` |
| `search-ivy-ripgrep` | `search/rg/read-with-ivy` |
| `search-rg-current-generation-p` | `search/rg/session/current-generation-p` |
| `search-rg-stop-process` | `search/rg/session/stop-process` |
| `search-rg-close-session` | `search/rg/session/close` |
| `search-rg-restore-origin` | `search/rg/session/restore-origin` |
| `search-rg-candidate-display` | `search/rg/candidate/format-for-ivy` |
| `search-rg-preview` | `search/rg/session/preview-match` |
| `search-rg-publish` | `search/rg/session/publish-candidates` |
| `search-rg-json-candidate` | `search/rg/candidate/parse-json-record` |
| `search-rg-filter` | `search/rg/session/collect-output` |
| `search-rg-sentinel` | `search/rg/session/handle-process-exit` |
| `search-rg-collection` | `search/rg/session/update-query` |
| `search-rg-visit` | `search/rg/session/visit-selection` |
| `search-rg-action` | `search/rg/session/preview-or-visit-selection` |
| `search-rg-create-grep-buffer` | `search/rg/session/show-grep-snapshot` |

The Ivy case-fold setting is three-valued, so it does not keep a predicate
suffix. File-picker readers return prompt outcomes.
`picker/file/open-selection` handles visits and transitions.

#### Project discovery and context helpers

| Current helper | Target function |
| --- | --- |
| `project-name-p` | `project/valid-name-p` |
| `project-path-under-p` | `project/path/under-truename-p` |
| `project-separate-roots-p` | `project/roots/local-disjoint-p` |
| `project-paths` | `project/resolve-paths` |
| `project-valid-notes` | `project/notes/require-directory` |
| `project-git` | `project/git/run` |
| `project-valid-code` | `project/code/require-container` |
| `project-find-container` | `project/find-container` |
| `project-known-roots` | `project/index/remembered-roots` |
| `project-known` | `project/index/managed-roots` |
| `project-remember-root` | `project/index/remember-root` |
| `project-forget-root` | `project/index/forget-root` |
| `project-set-context` | `project/context/set` |
| `project-location` | `project/resolve-location` |
| `project-labels` | `project/format-labels` |
| `project-read-scope` | `project/read-scope` |
| `project-context` | `project/context/resolve` |
| `project-command-directory` | `project/command-directory` |
| `project-org-visit-context` | `project/context/update-after-org-visit` |
| `project-overview-file` | `project/overview/resolve-file` |

#### Existing selection machinery

These functions already implement typed targets and aggregate dispatch. Give
the shared interaction its own namespace while retaining resource-specific
mutation code.

| Current helper | Target function |
| --- | --- |
| `project-select` | `picker/read-target` |
| `project-targets` | `collect/resolve-targets` |
| `project-register-actions` | `collect/register-actions` |
| `project-explicit-selection-p` | `collect/explicitly-marked-p` |
| `project-managed-category-p` | `collect/owned-category-p` |
| `project-guard-act-all` | `collect/guard-act-all` |
| `project-collect-setup` | `collect/enable-owned-mode` |

#### Project mutation helpers

| Current helper | Target function |
| --- | --- |
| `project-path-within-p` | `project/path/within-p` |
| `project-path-exists-p` | `project/path/entry-exists-p` |
| `project-check-directory` | `project/path/require-real-directory` |
| `project-archive-paths` | `project/archive/resolve-paths` |
| `project-check-processes` | `project/operation/check-no-active-processes` |
| `project-buffer-paths-in` | `project/operation/buffer-paths-in` |
| `project-check-visited-version` | `project/operation/check-visited-version` |
| `project-check-clean-buffers` | `project/operation/check-clean-buffers` |
| `project-rebase-path` | `project/path/rebase` |
| `project-affected-roots` | `project/index/roots-under` |
| `project-update-tabs` | `project/context/rebase-tabs` |
| `project-move-directories` | `project/operation/move-directories` |
| `project-drop-directory` | `project/operation/delete-directory` |
| `project-orphan-overview-p` | `project/overview/orphan-p` |
| `project-legacy-notes-p` | `project/notes/legacy-p` |
| `project-check-operation` | `project/operation/preflight` |
| `project-apply-operations` | `project/operation/confirm-and-apply` |
| `project-operation-items` | `project/operation/plan` |

#### Worktree helpers

| Current helper | Target function |
| --- | --- |
| `project-check-worktree` | `worktree/check` |
| `project-git-worktrees` | `worktree/git/registered-paths` |
| `project-worktrees` | `worktree/project/registered-paths` |
| `project-enclosing-worktree` | `worktree/find-enclosing` |
| `project-worktree` | `worktree/current` |
| `project-read-worktree` | `picker/worktree/read` |
| `project-require-worktree` | `worktree/require-current` |
| `project-show-worktree` | `worktree/show` |
| `project-read-start` | `worktree/read-start-commit` |
| `project-repair-move` | `worktree/repair-after-move` |
| `project-check-clean-checkout` | `worktree/check-clean-checkout` |

#### Note and task helpers

| Current helper | Target function |
| --- | --- |
| `project-note-directory` | `note/resolve-directory` |
| `project-note-target` | `note/require-project` |
| `project-note-select` | `picker/note/read` |
| `project-note-destination` | `note/require-unused-path` |
| `project-note-read-name` | `note/read-path` |
| `project-note-change` | `note/confirm-and-apply-operation` |
| `project-note-search-paths` | `note/search-projects` |
| `work-store-directory` | `note/store/directory` |
| `work-store-read` | `picker/note/store/read` |
| `work-store-for-file` | `note/store/resolve-for-file` |
| `workflow-current-store` | `note/store/resolve-current` |
| `workflow-validate-one-line` | `note/validate-single-line` |
| `workflow-validate-project-key` | `note/validate-path-component` |
| `work-roam-update-current-file` | `note/roam/update-saved-note` |
| `work-roam-capture-note` | `note/roam/capture-note` |
| `project-task-section` | `task/section-position` |
| `project-task-at-heading-p` | `task/at-heading-p` |
| `project-task-marker` | `task/marker-at-point` |
| `project-task-target` | `task/require-project` |
| `project-task-label` | `task/format-label` |
| `project-task-select` | `picker/task/read` |
| `project-task-capture-target` | `task/capture-target` |
| `project-task-change` | `task/confirm-and-apply-operation` |
| `project-task-with-agenda-files` | `task/agenda/with-project-files` |

#### Org, Markdown, and code helpers

| Current helper | Target function |
| --- | --- |
| `project-org-confirm` | `org/selection/confirm` |
| `org-summary-todo` | `org/todo/update-parent-from-children` |
| `org-summary-checkbox-cookie` | `org/todo/update-parent-from-checkboxes` |
| `workflow-journal-file` | `org/journal/file` |
| `workflow-journal-capture-file` | `org/journal/prepare-capture-file` |
| `workflow-reflections-capture-file` | `org/reflections/prepare-capture-file` |
| `workflow-life-capture-file` | `org/life/ensure-capture-file` |
| `markdown-structural-command` | `markdown/dispatch-structural-command` |
| `markdown-swap-paragraphs` | `markdown/paragraph/swap` |
| `markdown-fenced-code-body` | `markdown/fenced-code-body` |
| `parser-tools-mode` | `code/treesit/setup` |

The journal/reflections preparation functions create parent directories. The
life function also creates the initial file and headings. Preserve those
different effects. `parser-tools-mode` is a setup hook, not a mode.

#### Terms, sending, review, and tab helpers

| Current helper | Target function |
| --- | --- |
| `read-zmx-session-entry` | `picker/term/zmx/read` |
| `ghostel-target-live-p` | `term/ghostel/target-live-p` |
| `cwd-terminal-directory` | `term/context-directory` |
| `cwd-terminal-workspace-label` | `term/tab-label` |
| `cwd-terminal-name` | `term/name` |
| `next-project-ghostel-id` | `term/ghostel/next-project-id` |
| `toggle-project-terminal` | `term/toggle-cached` |
| `create-cwd-zmx-terminal` | `term/zmx/create-for-directory` |
| `create-project-ghostel` | `term/ghostel/create-for-project-tab` |
| `create-zmx-terminal-in-split` | `term/zmx/create-in-split` |
| `ghostel-close-pane-on-exit` | `term/ghostel/close-pane-on-exit` |
| `evil-ghostel-insert-state-entry-when-cursor-ready` | `term/ghostel/evil/enter-insert-when-cursor-ready` |
| `send-text-save-last-target` | `send/target/remember` |
| `send-text-deliver` | `send/target/deliver` |
| `send-text-to-target` | `send/text` |
| `send-text-send-to-last-target` | `send/text-to-last-target` |
| `annotations-render` | `review/render` |
| `annotations-current-item` | `review/annotation-at-point` |
| `tab-current-property` | `tab/current-property` |
| `tab-set-current-property` | `tab/set-current-property` |

#### Provisioning helpers

| Current helper | Target |
| --- | --- |
| `provision-reviewed-completion-vc-packages` | Fold package installation and Git pins into the individual `use-package` declarations |
| `install-packages` | Fold package installation, Git pins, and Ghostel module setup into the corresponding `use-package` declarations |

### Generated APIs, methods, and state

The three structs generate another 46 public functions. Set explicit
`:constructor`, `:copier`, `:predicate`, and `:conc-name` options.

| Current struct family | Target entity | Slots |
| --- | --- | --- |
| `my/file-picker-ivy-fzf-session` | `picker/file/fzf/session` | `root`, `generation`, `fd-process`, `fzf-process`, `fd-buffer`, `fzf-buffer`, `tail`, `candidates`, `minibuffer`, `origin-buffer`, `origin-window`, `origin-window-start`, `origin-point`, `active`, `export-buffer` |
| `my/search-rg-session` | `search/rg/session` | `root`, `args`, `generation`, `process`, `buffer`, `tail`, `candidates`, `minibuffer`, `origin-buffer`, `origin-marker`, `origin-window`, `origin-window-start`, `preview-candidate`, `active`, `stopping`, `visited`, `export-buffer` |
| `my/search-rg-candidate` | `search/rg/candidate` | `file`, `line`, `column`, `text`, `matched` |

For each entity use `/create`, `/copy`, `/instance-p`, and `/<slot>`. The
preview operation is `/preview-match`, distinct from the `/preview-candidate`
accessor. Update setter forms and candidate-property readers along with their
definitions. Keep the upstream `project-root` and `org-roam-node-slug` generic
method names because they specialize upstream protocols.

Use names from the owning entity for configuration variables and update the
repository's `.dir-locals.el` to `project/commands`. Preserve scoped root
values, the existing Savehist preference, and tab property keys. The existing
`my/project` category differs from stock `project`. Associated mode maps and
hooks follow their mode commands.

Renamed Transient prefixes use new saved-option identities and defaults. Keep
the callbacks and structs for asynchronous generation, cancellation, preview
restoration, and cleanup.

### Resource commands and marked actions

Commands work from `M-x` and their documented keys. An action invoked with a
typed row or marked rows uses those targets directly. `project/archive/open`
opens the archived code directory for the exact selected row in Dired. From
`M-x`, it selects from archived projects. Apply the same exact-row rule to
archived notes and tasks.

#### Listing and direct snapshots

- Use the existing candidate sources for quick open, active List, and archived
  List. Project index membership stays stock `project.el` state. Do not scan
  forgotten repositories back into the index.
- Use public `embark-candidate-collectors` and `embark-collect` for nonempty
  snapshots. `embark-collect` returns `nil` outside the minibuffer, so install
  the typed default action and rerun function with a scoped Collect mode hook.
  The default action uses the typed row directly. For an empty result, show an
  empty view with `g r` and no actionable rows. `embark-collect` errors on an
  empty candidate set.
- Store the rerun function and original scope in the list buffer so `g r`
  reconstructs the same list after mutations.
- Bind `C-q` in Dired, the zmx list, and the review view to collect typed rows
  from that list. In Dired, build owned file rows from the exact absolute
  names of marked files or, with no marks, all visible files. Use an owned
  category so literal `$` names bypass Embark's file substitution. Keep
  Dired and grep export on `C-c C-o` in the custom readers.
- Keep exact identities through collection, preview, action dispatch, and
  refresh. Revalidate the selected resource at the action boundary. Do not
  reconstruct a target from a title, the current tab, or a later picker run.

#### Existing-target bulk actions

| Resource | Aggregate operations | Important boundary |
| --- | --- | --- |
| Projects/index | Open in tabs, rename, remember/forget, archive/restore, selected code/notes/reset deletion | Scoped container ownership and exact stored index roots |
| Worktrees | Open, move, remove | Original repository and exact checkout path, unforced Git operations, move destinations outside registered checkouts |
| Managed notes | Open, rename/move, archive/restore, delete | Original project plus validated file path |
| Tasks | Open, rename/state, archive/restore, delete | Captured source freshness and live heading markers, normalize overlapping subtree selection |
| Files | Open, delete, copy/move to common destination, individually prompted rename | Exact local/TRAMP path and native file/buffer behavior |
| Buffers | Open, save, kill, individually prompted rename | Original live buffer object and native modified/process queries |
| Kill-ring entries | Delete or copy marked entries, yank/edit one exact entry | Original ring cells and strings, valid yank pointer, full original text |
| zmx sessions | Attach after liveness check, confirmed stop, deliberate shared send/link operations | Original local or TRAMP backend directory and exact session name |
| Local Ghostel | Select, close views, confirmed PTY/buffer stop, individually prompted display-name rename | Original buffer/process pair, standalone PTYs only for stop |
| Windows | Select and close marked views | Current frame/tab and live window objects, retain an ordinary pane |
| Tabs | Open, rename with individual names, close | Stable frame-scoped identity, resolve live index before action |
| Annotations | Visit, edit, delete, send selected as one ordered payload | Stable queue IDs and captured source data, including the live buffer object for non-file sources |
| Roam nodes | Open/edit, delete eligible nodes, refile eligible file nodes | Original store and Org ID, with file and heading nodes handled separately |

Keep the paired project-directory executor for project changes. Use each
resource's own mutation operations for worktrees and terminals. Reuse existing
selection and action registration where their contracts fit.

#### Required failure behavior

- Preserve existing managed preflight, review, per-item recheck, overlap
  rejection, buffer/process blockers, and partial-failure reporting. A project
  move, Git repair, title update, or index persistence failure is not hidden by
  a generic success message.
- If project setup fails, clean up the code and notes directories created by
  that operation. Preserve reused notes and report cleanup errors. If
  registration fails after setup, keep the created paths and report the
  registration failure.
- `worktree/create` derives the checkout name from the branch, replacing `/`
  with `-`. An empty repository can have one orphan worktree before its initial
  commit.
- Worktree move/delete uses unforced Git `worktree move`/`worktree remove`.
  Verify ownership and cleanliness. A move destination must be unused and a
  proper descendant of the original code container outside `.bare` and all
  registered checkouts, including the source. Use canonical containment
  against Git's current registrations before moving. Retain branches and
  preserve the corresponding file position on open. Update only affected
  buffers, tab checkout fields, and exact remembered roots. Notes and tasks
  stay with the project.
- For collected active and archived tasks, capture the original Org buffer's
  character modification tick with its heading markers. Before open, copy,
  or mutation, require `g r` if a selected source buffer is gone or its tick
  has changed through editing or Auto Revert. Check the selected sources
  before review and again before applying a confirmed mutation. Keep the
  existing per-item marker and Org checks as an accepted batch edits its source.
- Preserve native buffer save/kill queries. A stale collected buffer must not
  kill a new buffer that happens to reuse its name.
- A stale tab row must not create a new tab. Preserve native last-tab and
  pre-close behavior. A window close removes a view, not its buffer or a zmx
  session. Revalidate the remaining-pane constraint while closing a marked set.
- Capture the original local or TRAMP backend entry in native List and
  Collect rows. Route native List and Collect `RET` and `o` through
  `term/zmx/open`. Before opening or reusing a cached frontend, check for the
  exact session name on the captured route. Report a stale row if the session
  is absent at the check. Call `term-sessions-open-with-frontend` with
  `allow-create` nil. With zmx 0.7.0, `attach` can still create a session if
  it exits after the check and before attachment. Defer custom `ZMX_DIR` and
  `ZMX_SESSION_PREFIX` identity support. Ghostel Stop accepts standalone
  PTYs only. Persistent zmx frontends use window close or zmx Stop.
- Sending marked annotations produces one ordered payload, prompts once for a
  target, and removes only delivered IDs after success. Preserve unmarked and
  newly added annotations. Cancellation or failure retains the queue. Store the
  source buffer object along with the annotation ID for a non-file source.
  Visit the original buffer if live, or report it unavailable.
- Roam deletion distinguishes a file node from a heading node. A heading row
  cannot delete its entire file. Deduplicate overlapping file/heading deletion,
  refresh the owning database and Org ID state, and preserve store/capture and
  managed-note/task boundaries. Refile eligible file nodes with one destination
  prompt per file.

## Evidence and implementation scope

Repository paths below are relative to the repository root. The pinned package
sources are identified by file and function.

| Current code | Required behavior |
| --- | --- |
| `common/config/.config/emacs/init.el:75`, `:447`, `:449`, `:452`, `:508`, `:1920`, `:2053` | Move the six loaded runtime modules into `init.el` and reload that file directly. |
| `common/config/.config/emacs/install-packages.el:6`, `:33`, `:91`, `:132`, `:183`, `:202` and `common/config/.config/emacs/init.el:1935`, `:2123` | Move guarded VC installation and Ghostel module setup into the corresponding declarations. Keep existing pins, optional conditions, and isolation of package source and selection metadata from the active init. Delete the package installer and remove gptel from configuration, bindings, and package declarations. |
| `common/config/.config/emacs/my-file-picker.el:10`, `common/config/.config/emacs/my-completion-stack.el:4`, `common/config/.config/emacs/my-search.el:10` and Emacs 31.1's `use-package-vc-install` | Activate pinned Transient before these early loads and Magit's dependency resolution. Keep Ivy, Swiper, and Counsel on the pinned Swiper source. Stock `:vc` checks installation by package name, and VC installs can pull archive dependencies. |
| `package-vc--unpack` and `package--save-selected-packages` in Emacs 31.1 | Guard both VC source and package selection Customize writes during installation, including selection saves deferred to `after-init-hook`. |
| `common/config/.config/emacs/init.el:657` and `common/config/.config/emacs/my-completion-stack.el:94` | Initialize Savehist before completion activation. Preserve backend rollback and the native completion-at-point path. |
| `common/config/.config/emacs/my-projects.el:275`, `:308`, `:335`, `:347`, `:359` | Reuse typed selection and the marked dispatcher. The current managed categories omit worktrees, and the ordinary minor-mode map alone leaves Evil's direct `A` active. |
| `common/config/.config/emacs/my-projects.el:50`, `:174`, `:185`, `:199`, `:717`, `:788`, `:824`, `:1012`, `:1114` | Use worktree-specific Git operations and reuse the applicable ownership, process, visited-file, and checkout checks. Use the existing canonical containment check and fresh Git registrations to keep move destinations inside the original container and outside registered checkouts. Project discovery chooses the deepest containing registered checkout. |
| `common/config/.config/emacs/my-projects.el:631`, `:652`, `:697` | Preserve cleanup during project creation. On error or quit before scaffolding finishes, remove the newly created code and notes paths and report any cleanup failures. Keep existing notes. If stock index registration fails after creation, keep and report the new directories. |
| `common/config/.config/emacs/my-projects.el:1270`, `:1342`, `:1450`, `:1737`, `:1972` | Project restore lacks an interactive form. Invoking marked reset through M-x supplies no targets, even in a collection with marks. Use typed archived selectors for archive actions, have interactive marked reset read the actual marks, and expose direct List commands alongside data enumerators. |
| `common/config/.config/emacs/my-projects.el:1708`, `:1715`, `:1737`, `:1799` and `common/config/.config/emacs/init.el:109` | Tasks are identified by markers inside the heading stars. The existing validator accepts any qualifying task at the marker. Ordinary Auto Revert after removal of the selected heading can leave that marker inside an adjacent qualifying heading. Reject changed source snapshots before interpreting their markers. |
| `common/config/.config/emacs/my-file-picker.el:39`, `:72`, `:164`, `:238`, `:475` | Preserve async state and exact file paths. Carry the target type in mixed pickers and keep fzf export separately available from Embark Collect. |
| `common/config/.config/emacs/my-search.el:55`, `:98`, `:133`, `:176`, `:196`, `:202`, `:243`, `:362`, `:576`, `:675` and `common/config/.config/emacs/my-completion-stack.el:90`, `:194`, `:214` | Preserve each buffer scope and source location. Keep Ivy export and Embark Collect distinct. Under Ivy, retain native Consult for project-scoped line search, Isearch history, and remote rg. |
| `common/config/.config/emacs/my-projects.el:1639` | Preserve native Consult for managed-note search, including under Ivy. |
| `common/config/.config/emacs/my-send-text.el:43`, `:47`, `:140`, `:213`, `:397`, `:558`, `:612`, `:664` | Preserve tab-local target replay, Ghostel buffer/process identity, fenced-code validation, captured annotations, send order, and clearing after success. |
| `common/config/.config/emacs/init.el:1577`, `:1650`, `:1678` | Preserve Roam store switching, editable capture, and collision checks. Existing refile moves an ordinary saved Org file and rejects `index.org`, `project.org`, and symbolic links. Limit file refile to eligible file nodes. Delete a selected heading as a subtree and a selected eligible file node as a file. |
| `common/config/.config/emacs/init.el:2178`, `:2205`, `:2395`, `:2408` and `common/config/.tmux.conf:1` | Preserve the 14 single-key leader leaves and their scopes. Keep tab shortcuts and bind braces under the shared `C-b` map to pane swaps. |

The installed Embark, Evil Collection, Magit, and term-sessions sources were
used to check the package APIs. These behaviors affect the implementation.

- In a managed Collect buffer with two stub rows and no marks, direct Evil
  normal-state `A` invoked `embark-act-all` on both rows. With one mark, the
  guarded dispatcher acted only on that row. An Evil binding on the owned mode
  map took precedence and preserved an unrelated collection's key behavior.
  Install `m` and `A` explicitly on the owned map for ordinary, Evil normal,
  and Evil visual use. Keep the `C-c . A` guard scoped to owned categories.
  Evil Collection installs its own normal-state bindings in
  `evil-collection-embark.el`.
- Embark strips candidate text properties when injecting into ordinary
  interactive actions. Registering an aggregate action preserves the candidate
  strings and passes a one-element list for a single target. Keep typed
  identities through both single-row and marked dispatch. See `embark.el` and
  `embark-multitarget-actions`.
- `embark--collect` sets up rows and type before running the mode hook. It
  rejects an empty candidate set, falls back to a location-based default for a
  collection outside the minibuffer, and captures a rerun function at creation.
  Check for an empty source before opening Collect. Install the typed default
  action and store the original scope with a rerun function that rebuilds the
  list when `g r` refreshes it. See `embark.el` and `embark--collect`.
- Embark's Ivy collector returns raw candidates. `swiper-isearch` supplies
  integer positions without category metadata. `swiper-all` supplies strings
  with source properties. The owned collectors must convert both to typed
  source locations before Embark constructs rows. See `embark--ivy-candidates`,
  `swiper-isearch-function`, and `swiper-all-function`.
- Embark's stock `file` category applies `substitute-in-file-name` when
  collecting and transforming targets, so a literal Dired name can resolve
  to an expanded sibling. See `embark--maybe-transform-candidates` and
  `embark--simplify-path`.
- Native tab select by name can create a missing tab. Resolve a collected tab
  to its live frame and index before opening it.
- Native `term-sessions-list-open` calls `term-sessions-open`, which allows
  creation. `term-sessions-open-with-frontend` tries cached frontends before
  checking the backend even with `allow-create` set to nil. It then launches
  zmx `attach`, which can create a missing session in zmx 0.7.0. Check the
  exact name on the captured route before calling the opener. The check
  rejects already absent sessions and leaves the check-to-attach window.
  See `term-sessions-list.el`, `term-sessions-frontends.el`, and
  `term-sessions-zmx.el`.

Tmux defines the brace keys and swap behavior in these sources.

- <https://github.com/tmux/tmux/blob/3.5a/key-bindings.c#L403-L404>
- <https://github.com/tmux/tmux/blob/3.5a/cmd-swap-pane.c#L62-L73>

### Implementation scope

- Implement the plan in the Emacs runtime and update the affected current usage
  guidance. Consolidate the runtime in `init.el`. The grammar installer and
  theme file can remain separate. Keep historical plans and the existing user
  edit in `common/config/.codex/AGENTS.md` intact.
- Install missing packages automatically on first startup and use the declared
  Git revision for each pinned library. Reuse matching checkouts and report
  revision mismatches while preserving the installed checkout. Keep package
  source and selection metadata out of the active init. Install the Ghostel
  native module when needed and reuse compatible modules and installed
  packages without routine upgrades. Keep the Codex terminal agent, review,
  and text sending workflows after removing gptel.
- Preserve scoped project storage and stock `project.el` index ownership,
  existing note formats and Org IDs, remote routes, async cleanup, native
  capture and logging, and terminal lifecycles. Use the existing user data
  in place without a migration.
- Bind interactive List and CRUD commands and bulk actions on existing
  targets as described in the outline. Name selection commands
  `picker/<entity-or-scope>/list`. Put scope before the operation, as in
  `picker/file/hierarchical/list`, `picker/file/project/list`,
  `picker/buffer/context/list`, and `picker/project/archive/list`. Keep the
  documented completion routes, native views, and direct typed snapshots.
  Use `C-q` for Embark Collect from supported views. Keep file picker backends
  under `picker/file/` and resource actions under their entity, such as
  `project/create`. Keep `term/` and `search/rg/` for their workflows.
- Preserve the fast keys, common two-key commands, and verbose fallbacks
  regardless of command name depth. Keep `j` and `s j` bound to
  `picker/jumplist/list`.
- Use existing checks and disposable probes for validation. Leave test files and
  live user projects, notes, terminals, and sessions untouched. The planning
  task commits and pushes only this document on `master`. Runtime implementation
  remains unstarted for review. Exclude the unrelated `common/config/.codex/AGENTS.md`
  edit from the commit. Future implementation must be validated and reviewed
  before it is published.
  Work directly on the repository without creating a pull or merge request.

### Planning checks

- The outline accounts for all 322 named configuration functions in the source
  snapshot, including explicit removals and promotions. The 14 fast leader
  shortcuts have documented fallbacks.
- Subagent reviews checked resource coverage, helper promotions, selection
  naming, file-copy bases, identifier fields, kill-ring entry behavior, and
  state-specific bindings against the current source and pinned packages.
- Disposable package probes established the Collect mark-precedence defect,
  duplicate kill-ring behavior, clipboard-hook ordering, and relative-path
  context limitations. No live user resources were mutated.
- Runtime changes are not implemented by this planning task. The checks in the
  phases below remain required before declaring the implementation complete.

## Implementation phases

### Phase 1 - Consolidate startup, names, and existing keys

Status is implemented. Cold startup and reload passed with verified pins,
competing archives, and the Ghostel module. Probes checked mismatch rejection,
deferred and immediate package state isolation, the standalone grammar
installer, both completion backends, retained keys, and editor and Ghostel
panes. Normal startup also passed with empty package and module directories.
The disposable early init skipped a host man-page lookup during Evil
Collection compilation. The existing older Magit and newer magit-section
archive pair showed a package skew in a copied profile.

**Actions**

1. Move the six runtime modules into `common/config/.config/emacs/init.el`.
   Inline them at their current load sites before arranging them under the
   planned outline headings. Preserve lexical binding, early Org requirements,
   load order, package deferral, and one-time guards. Remove redundant module
   declarations and make `config/reload` load the active init file once.
2. Keep the existing package sources, Git revisions, optional conditions, and
   settings in their `use-package` declarations. For each pin, use the existing
   VC descriptor and commit checks. Install at the declared commit when the VC
   checkout is missing and verify the descriptor and commit after installation.
   Reuse a matching checkout. On a mismatch, stop with an error naming the
   package and both commits. Keep the installed checkout intact.
   - Activate the verified VC libraries before their first dependent load,
     including Transient before the inlined `require` and Magit installation.
     Archive copies pulled in while resolving Ivy, Swiper, and Counsel
     dependencies cannot satisfy the pin or take precedence at startup.
   - Keep Customize saves of `package-vc-selected-packages` and
     `package-selected-packages` out of the active init, including selection
     saves that `after-init-hook` runs after provisioning.
   - Install Ghostel's native module during startup when the module or its
     version record is missing or the version is below Ghostel's minimum.
     Reuse a compatible module and keep terminal use free of implicit installs.
     Install missing archive packages and skip routine upgrades. Remove
     `install-packages.el` and its callers after moving the installation
     logic. Keep the standalone grammar installer and theme asset.
3. Remove gptel configuration, commands, and keys. Keep the Codex agent,
   review annotations, and text delivery. Apply the command, helper, and
   generated name changes in the inventory. Update callers and registrations,
   including hooks, advice, keys, Org capture targets, Transient menus, Which
   Key, and tab callbacks. Replace the remaining anonymous user commands with
   named commands. Make setup-only Markdown key installation a function.
4. Name all picker entry points `picker/<entity-or-scope>/list`. Put scopes
   before `list`, as in `picker/buffer/context/list` and
   `picker/project/archive/list`. Keep existing quick selection behavior,
   backend matching, and selectable native views. Do not add a second
   `<entity>/list` UI command or confuse a data enumerator with a picker.
   Keep picker-specific helpers with the selection they support,
   such as `picker/file/fzf/session/...`, and resource actions under the
   resource's namespace.
5. Keep all 14 single-key leader commands and add their verbose fallbacks.
   Preserve existing two-key commands as leaves, including `s g`, `q g`,
   `p w`, and `p b`. Bind `picker/jumplist/list` to the existing `j` and
   `s j` keys. Use the planned shallow keys regardless of
   command name depth. Bind `C-b {` and `C-b }` in the shared window map
   to swap panes within the current frame and tab, with focus following the
   moved contents. Keep existing Ghostel overrides and Super tab keys.

**Validation**

- Read the combined Elisp and use applicable existing checks. Use normal
  Emacs 31.1 startup with a disposable active init to exercise package
  installation and `after-init-hook`. Check the VC descriptors and the files
  actually loaded on first startup and a cold restart, with competing built-in
  or archive copies present. Check that startup installs a missing Ghostel
  module and reload reuses a compatible module and installed revisions. Try a
  mismatched VC checkout and verify the error and unchanged checkout.
- Compare the active init bytes before and after startup, including after
  `after-init-hook`, and after `config/reload`. Exercise the reload while
  a dependency still needs installation to reach the immediate save path.
  A plain `-Q -l` load can miss writes to the active init. Check that the
  grammar installer and theme work through their own entry points.
- Check renamed commands and effective keys in Evil normal, visual, and
  insert state, Ghostel input modes, Magit, Dired, completion, Org capture,
  and Markdown. Verify the fast/verbose pairs, two-key leaves, global/Super
  keys, native bindings, the full current-file copy keys, picker list entry
  points, and the removal of gptel keys. Check the active backend in ordinary
  pickers and preserve the native views' selection behavior. With Ivy active,
  verify native Consult for Isearch history, project-scoped lines, managed-note
  search, and remote rg. Check that the next ordinary picker still uses Ivy.
- Exercise both completion stacks, native completion-in-region, cancellation,
  preview restoration, picker toggling, remote routing, Markdown editing,
  and successful and failed text delivery with disposable resources.
- Exercise both brace keys in editor and Ghostel panes. Check focus after a
  swap, a single pane, a second visible frame, both behaviors of `C-b C-b`,
  and Super tab navigation.

**Completion criteria**

Phase 2 starts once the combined `init.el` starts and reloads unchanged,
missing dependencies install, and the pinned libraries load from the verified
commits on first startup and cold restart. Mismatched VC checkouts produce a
clear error and stay intact. The old runtime modules and installer have no
remaining callers, and the preserved commands and pane keys work. Record
which existing checks and disposable probes ran and what remains unverified.

### Phase 2 - Complete resource commands and marked operations

Status is complete. The integrated batch checks and final correctness review
passed.

#### Copy-key follow-up

Status is implemented and batch-validated. The current inventory
supersedes the earlier `f i`, `b I`, and `o K` keys and the `b y` full-path
alias. File and buffer copies now use their entity commands on `f y` and
`b y`. The directory- and project-relative copies stay on `b Y` and `b P`.
`o y` copies a citekey, and `C-c w` copies the queue ID in the native review
list alongside `r y`. Recent-file typed actions and the existing native and
Embark copy keys remain available.

The Emacs 31.1 disposable batch probe resolved the copy keys in Evil normal
and visual state, including the removed keys, and checked native copy maps.
It invoked the file, buffer, relative-path, citation, and review keys and
checked both kill-ring text and clipboard hook output. It also exercised
single and marked recent-file copy in Embark and verified that a stale row
left the kill ring intact. The graphical clipboard was outside this probe.

#### Binding list readability follow-up

The leader binding list and Which Key descriptions are grouped by entity,
with blank lines between related groups and aliases kept together. Batch Emacs
confirmed parity for all 254 leader bindings and 55 Which Key descriptions.

#### Entity variable names follow-up

Rename each `my/` variable for its owning entity, including keymaps, constants,
Customize options, and buffer-local state. Update all uses and the repository's
`.dir-locals.el`. Use `review/annotations` for the review queue. Load a previous
Savehist stack preference into `completion/stack-saved` and save future values
under that name. Exercise startup, reload, both completion stacks, directory
locals, and binding checks in batch Emacs. Existing external Customize and
directory-local overrides use the new variable names.

**Actions**

1. Review the full noninteractive function inventory for operations a user
   could use directly. Add context readers and interactive forms where a
   user can perform the operation independently, then give those commands
   reachable keys. Check read-only operations, including copying file paths and
   entity names or IDs, alongside lifecycle operations. Keep validators, data
   enumerators, process callbacks, and setup functions noninteractive. Record
   the chosen command promotions in the inventory.
2. Add interactive picker lists for active and archived projects, notes, and
   tasks, plus scoped worktree and tab lists. Use names such as
   `picker/project/list`, `picker/project/archive/list`, `picker/note/list`,
   `picker/task/list`, `picker/worktree/list`, and `picker/tab/list`.
   Keep quick pickers interactive and use `C-q` to collect their candidates.
   Use exact typed rows for collections, install a default open action and a
   buffer-local rerun function, and retain the original scope. Archived
   project rows open the existing archived project. Use archived selectors
   for note and task archive commands. For lists that directly open Collect,
   handle empty results first and configure the buffer from a scoped Collect
   mode hook, since `embark-collect` returns `nil` outside a minibuffer.
3. Bind `m`, `A`, and `g r` on owned collections in Evil normal and visual
   state and in the ordinary mode map. Both `A` and `C-c . A` require marked
   rows. Make marked commands interactive and read the actual marks at
   invocation. Preserve typed identities through Embark single and aggregate
   dispatch and leave unrelated collections on their native bindings.
4. Complete the bound single-item and marked operations in the command
   inventory. Worktree move uses unforced Git operations. Use canonical
   containment and current Git registrations to require an unused destination
   inside the original project container and outside `.bare` and registered
   checkouts. Removal keeps the branch, notes, and tasks. Update only the
   affected checkout context and exact remembered roots. Keep the
   branch-derived path and initial orphan prompt in single worktree creation.
   Preserve project creation's existing failure cleanup. Reject stale task
   snapshots at the action boundary and use `g r` to rebuild them. Keep the
   existing task review, per-item checks, and partial-failure reporting.
5. Add real Embark Collect from the supported file, buffer, search, terminal,
   window, tab, review, and Roam commands. Use the owned Dired file rows and
   Swiper source rows above. Keep Dired, grep, and Ivy Occur exports on
   `C-c C-o` and put `C-q` in the native zmx list. For native zmx List
   and Collect `RET` and `o`, check the exact name on its captured local or
   TRAMP route before opening or using a cached frontend. Reject a session
   absent at the check and keep the package's existing attach path with its
   check-to-attach limit. Local Ghostel stop applies only to local PTYs.
   Preserve separate commands for stopping persistent sessions, killing
   buffers, and closing panes.
6. Add marked review send and delete. Retain buffer objects for non-file
   sources and queue IDs for annotations. Keep `r s` for sending the entire
   queue and preserve single annotation creation from a region or hunk.
   Restrict Roam refile to file nodes and keep edit and delete scoped to the
   exact file or heading node. Install the shallow `W` and `T` groups, update
   Which Key, and bring current usage guidance in line with the completed commands.
   Reuse existing selection and action registration where they fit each
   concrete operation. Keep resource mutations in their own commands.
7. Implement and bind the copy commands in the command inventory, with
   interactive entry points for the current context, single typed rows, and
   explicitly marked rows. Copy file paths relative to the originating
   buffer's `default-directory` or active project directory, using the active
   managed worktree or the stock project root as applicable. Resolve local bases
   through the existing context readers without changing tab or buffer state.
   Use only an already captured root for a remote project. Apply the local
   filesystem case rule and case-sensitive lexical TRAMP comparison specified
   above. Report missing bases and incompatible local or TRAMP locations before
   copying. Derive each identifier from its existing resource data. Offer
   names and existing IDs that identify the resource for the user, and keep
   internal row identity within selection and dispatch. Do not create Org IDs
   or add an identifier registry. Resolve every requested value before calling
   `kill-new`. For marked rows, copy the chosen field in collection order as one
   newline-separated entry. Use one `kill-new` call and Emacs's clipboard
   integration. An error or quit during resolution leaves the kill ring and
   clipboard untouched. These commands leave resources and their data as they
   found them.
8. Implement the exact-entry kill-ring source and its yank/edit/delete/copy
   commands, preserving `s k`. Validate original list cells and strings and keep
   the yank pointer on a surviving tail. Add the configured research keys,
   citekey copy, and existing-only journal/reflections/life opens specified in
   the entity coverage section. Keep their native workflows instead of adding
   new bibliography, capture-template, or store CRUD.

**Validation**

- Verify `commandp` and reachable keys for the advertised picker lists,
  promoted operations, single create, open, update, delete, archive, restore,
  copy, Collect, and marked operations. Invoke representative commands both by
  key and through `M-x`. Exercise promoted context readers through their keys
  and check that each command operates on the chosen scope or target.
- In actual Embark Collect buffers, exercise `RET`, single `a`, mark and
  unmark, `A`, `C-c . A`, and `g r` with and without Evil. Check one mark,
  multiple marks, zero marks, empty lists, archived project open, refresh in
  the original scope, and the bindings of an unrelated native collection.
- Use disposable Git and Org fixtures for active/archive lists, single
  lifecycle actions, and actions on marked existing resources. Check
  shared/private scope, exact remembered roots, branch-derived checkout
  paths, initial orphan creation, branch retention, modified buffers and
  processes, and failed project creation cleanup. Move to an unused nested
  path outside all checkouts and verify a move into a registered checkout
  is rejected with the source and remembered roots intact. Check task capture
  abort/finalize, TODO logging, overlapping subtrees, and buffer-local context.
- Collect active and archived tasks. In separate attempts, edit a heading in
  its buffer and remove a selected heading on disk before Auto Revert. Verify
  old rows require refresh for open, copy, and mutation. Check actions after
  `g r` and a successful marked mutation on multiple tasks from one source.
- Check duplicate destinations, cancellation before effects, and an error after
  one successful item in a marked action. Verify its partial results and report.
  Exercise native file operations with spaces, literal `$`, local and TRAMP
  paths, live visiting buffers, and occupied destinations. Collect a Dired
  listing containing both a literal `$NAME` file and its sibling `expanded`,
  with `NAME=expanded`. Check that `RET`, copy, and marked file actions use the
  exact selected paths.
- Under Ivy, use `C-q` and `C-c C-o` from current-buffer and incremental
  `swiper-isearch` and all-buffer `swiper-all`. Check that Collect `RET`
  and source copy resolve exact matches, including identical display text at
  different positions in a buffer or across buffers. Check that `C-c C-o`
  still opens Ivy Occur.
- Check full and relative path text for a visiting buffer and typed file rows.
  Exercise a different `default-directory`, a managed worktree with and
  without a valid tab checkout, and a stock project root. On a case-sensitive
  filesystem, use base `/repo/Dir/` and file `/repo/dir/$NAME` with
  `read-file-name-completion-ignore-case` enabled and expect
  `../dir/$NAME`. Check same-connection TRAMP with a captured root and
  differently cased components, mismatched local and remote bases, different
  connections or hops, and an uncached remote root. Verify that these copies
  make no remote requests.
  Copy project names, task titles, existing Org IDs, and the other fields in the
  command inventory. Verify that typed actions use the selected resource when
  display names collide. Check that one and multiple marks produce one kill-ring
  entry in collection order and clipboard text where available. Verify that zero
  marks, a missing base, an unavailable field or stale target, and quit preserve
  the previous kill ring and clipboard. Check that copying changes no project
  context, resource data, or Org ID properties.
- Rename, close, or replace buffers, panes, and tabs after collecting them.
  Verify actions use the original resources, reject stale rows, and retain an
  ordinary pane. In disposable sessions on default local and TRAMP zmx
  routes, use the same name on both routes and change the invoking context.
  Check that native List and Collect open use the captured route. Stop one
  session before opening while its frontend is still cached. Verify both
  views reject the stale row without reusing the frontend or recreating an
  already absent session. Verify local Ghostel stop excludes persistent
  frontends and marked sends use one reviewed payload and the selected targets.
- Verify selected annotation send prompts once, sends in order, and removes
  only delivered IDs. Check failure, quit, unmarked/new items, and a killed
  non-file source buffer. For Roam, check file and
  heading deletion, file-only refile, overlapping rows, store and capture
  boundaries, destination collisions, and database and Org ID refresh.
- In a disposable kill ring, include duplicate text and blank entries. Check
  that listing does not modify history, exact-row edit/delete does not affect
  equal siblings, marked copy/delete uses only the selected cells, stale rows
  reject, and the yank pointer remains valid after deleting its current entry
  or the entire ring. Yank into the original editing buffer with native yank
  state, prefix, and text-property behavior. Check citation keys and native
  research entry points without inventing IDs or writing data during copy.
- Run final Emacs startup and reload checks, exercise both completion stacks
  and the preserved aliases, and check new picker lists, CRUD, and actions on
  marked rows. Use existing checks and disposable probes. Leave the test
  suite and user data untouched.

**Completion criteria**

The advertised commands work through their keys and `M-x`. The planned
picker lists, CRUD, Collect, and marked actions work for the specified
resources. Full and relative path copy and entity identifier copy work from
their documented contexts. Marked copy writes one entry after every selected
value resolves. Existing aliases, package revisions, and stored formats are
preserved. Record phase status, checks, and remaining validation limits.
Review the diff for scope. Publish the implementation through the requested
pull request from `emacs/19-emacs-simplification-and-by-entity`. Exclude
unrelated edits.

