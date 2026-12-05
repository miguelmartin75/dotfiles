# KISS Emacs projects, notes, tasks, and workflows

## Execution history

Current classification: `done`.

All three phases are implemented. The final ripgrep correction passed focused verification, but did not receive a fresh final review.

Implementation and validation commits:

- [9048ea1](https://github.com/miguelmartin75/dotfiles/commit/9048ea1d5112c46a39a1683b21b2a8facbead412) Replace Emacs workspaces with scoped Git projects and Org notes

All three phases are implemented. The final ripgrep correction passed focused
validation. The review loop ended before a fresh review of that correction.

## Objective and scope

Build a small project workflow around directories, Git worktrees, and ordinary
Org files. Support create, read, update/rename, and delete for four entities:
project index, project, note, and task. Keep notes and code together in the same
tab and preserve file position when changing worktrees.

Design the replacement without compatibility with the old workflow's schemas,
task IDs, workspace IDs, or saved state. Replace only the configuration that
implements the superseded workflow. Preserve unrelated editor features,
completion-stack toggling, terminal behavior, research tools, and appearance. Do
not reset the entire Emacs configuration.

This document authorizes no implementation, project deletion, or migration of
existing user data. Installer scripts are outside scope. Do not add or modify
tests; validate using existing checks and disposable fixtures.

## Detailed design

### Storage and relationships

Use this initial local filesystem convention:

```text
~/projects/
  shared/widget/                # Shared project's code container
    .bare/                      # Bare Git repository
    main/                       # Worktree
    fix-login/                  # Worktree
  private/personal-tool/        # Private project's code container
    .bare/
    main/

~/morg/
  shared/projects/widget/       # Shared project's synced notes folder
    project.org                 # Overview and tasks
    notes/
      architecture.org
      login-investigation.org
  private/projects/personal-tool/
    project.org
    notes/
```

Configure a code root and notes root for each scope, `shared` and `private`.
Code containers are direct children of their scoped code root. Their notes live
under the corresponding scoped notes root, using the same project directory
name. The association is `(scope, name)`, derived from paths, not another
registry or a property schema. The same name can exist in different scopes;
pickers show both scope and name. All worktrees of one project share its notes
and tasks.

Git owns branches, remotes, and worktree registrations. Notes are outside the
code repository and must be synchronized independently: the notes roots can live
in a Git-tracked notes store or an iCloud-synced location. This plan configures
paths only; it does not create cloud synchronization, auto-commit, or auto-push.
Shared/private is an explicit storage classification, not an access-control
mechanism. It does not mean the code's hosted Git repository is public/private.

```text
Project index --lists-----------> Projects
Project       --owns------------> Notes
Project       --contains--------> Tasks
Project       --has Git repo----> Worktrees
Task / Note   --can link to------> Notes, tasks, or code
```

The project index is stock `project.el`'s remembered-project list, persisted by
Emacs in `project-list-file`. There is no custom `index.org`, list title,
Org-link parser, ordering editor, or second registry. Use
`project-known-project-roots`, `project-remember-project`, and
`project-forget-project`; do not access or edit `project--list` or hand-write
its persistence file.

Remember the project container (`~/projects/shared/widget/`), not one branch's
worktree, as the managed project entry. A small `project-find-functions` backend
recognizes the code container itself and supplies `project-root`. Resolve notes
separately through their scoped path back to the code container; do not register
the notes store as the code project or override its own Git backend. Return nil
for worktrees and `.bare/` so this finder cannot mask Git discovery. Keep the
stock VC backend authoritative inside each Git worktree so native Git/Magit
operations still see its checkout root. The managed context resolver connects
that checkout to its containing project; it does not replace Git's project
implementation.

The stock list may also contain ordinary repositories and worktree roots
remembered by unrelated Emacs commands. Preserve those entries. Managed-project
selection, global managed-note search, and managed agenda assembly filter known
roots to the conventional direct-child containers under either scoped code root;
do not treat every remembered directory as a managed project or delete
duplicate-looking worktree entries automatically.

Validate a selected root before managed mutation: it must resolve to a
direct-child container under a configured scoped code root with its `.bare/`
repository. Reject escapes, including symlink escapes. A stock
remembered-project entry alone does not authorize managed rename/deletion of an
arbitrary directory. Do not silently scan the filesystem to recreate forgotten
memberships. Project directories remain usable through direct navigation and can
be remembered explicitly again.

The associated notes folder contains `project.org`, an ordinary Org overview:

```org
#+title: Widget

* Overview
A small widget service.

* Tasks
** TODO Fix login redirect
See [[file:notes/login-investigation.org][investigation]].

* Notes
[[file:notes/architecture.org][Architecture]]
```

Only the conventional paths and the `Tasks` capture heading are needed. The
overview is in the notes store, not the code container. Do not require an
ordered Docs/Tasks/Active/Archive/Log schema. A missing Tasks heading can be
created by the explicit task-capture operation. Tasks have normal Org TODO
states, titles, and bodies; duplicate titles are allowed. Use heading
positions/markers during an operation rather than introducing persistent IDs.

### Project index operations through stock project.el

The index remains the fourth logical entity, but it is a built-in collection,
not an independently named user document. Its CRUD operates on remembered
entries: create means remember a project, read means list/select, update follows
a project rename, and delete means forget an entry. Do not invent
create/rename/delete commands for the collection itself or delete
`project-list-file`.

Project-list operations live under `SPC p` with the other project commands: `SPC
p o` lists/selects, `SPC p a` remembers, and `SPC p u` forgets.

Unfiltered native project.el commands remain available for ordinary projects.
Opening/remembering managed containers can use normal stock remembering
behavior; forgetting is not a permanent exclusion policy and a subsequent
explicit remember/open may add the entry again. Renaming a remembered project
replaces its remembered old root with its new root through public APIs; renaming
an unremembered project must not register it implicitly. Build managed
completion from `project-known-project-roots` to avoid native prompting that can
prune unrelated missing roots. Preserve unrelated roots and use stock
persistence and ordering semantics. There is no index-initialization step or
separate index name. Pass the exact stored root returned by
`project-known-project-roots` when forgetting, rather than assuming its spelling
matches an expanded directory.

### Project CRUD and worktrees

| Key | Operation | Effect |
| --- | --- | --- |
| `SPC p o` | Open project | Select an indexed project, then a worktree |
| `SPC p c` | Create project | Choose shared/private; create code, notes, and membership |
| `SPC p a` | Remember project | Add an existing scoped code container |
| `SPC p u` | Forget project | Remove its stock index entry; retain code and notes |
| `SPC p e` | Edit overview | Open associated notes-store `project.org` |
| `SPC p r` | Rename project | Rename code/notes folders and title; repair Git paths |
| `SPC p d` | Delete project code | Confirm removal of code container; retain notes/tasks |
| `SPC p D` | Delete project notes | Explicitly remove its notes folder and tasks; retain code |
| `SPC p w` | Switch worktree | Preserve relative file, line, and column |
| `SPC p b` | Create branch/worktree | Create both and enter the new worktree |
| `SPC p i` | Index terminal | Open/reuse zmx terminal initially rooted at ~/projects/ |
| `SPC p h` | Archive project | Move code and existing notes to scoped archives |
| `SPC p H` | Browse project archive | Select archived projects and restore with Embark R |
| `SPC p x` | Reset selected projects | Explicit combined code-and-notes deletion |

Project creation asks for shared/private scope, directory name, and optional Git
URL. Clone a bare repository when given a URL; otherwise initialize one. Create
the conventional overview and notes directory in the associated notes store. For
an existing populated repository, ask for the initial branch and create its
worktree. A new empty repository may have no usable worktree until its initial
commit exists; notes and tasks still work. Offer an initial orphan worktree
through Git's supported worktree operation when the user wants to start code in
the empty repository; do not invent a commit silently.

Remember the container with `project-remember-project` after project creation
succeeds; project.el creates/persists its list as needed. No pre-existing index
is required. Existing unremembered projects can be accessed through Dired, their
overview, or current tab context and remembered explicitly later. Reject names
that escape the selected scoped roots or collide with existing
files/directories. If a retained notes folder already exists for that
scope/name, offer to reuse it explicitly rather than overwriting it or silently
attaching another project. If creation fails, clean up only code/notes paths
newly created by that operation, never reused notes; report any incomplete
container that cannot be removed. If stock persistence fails after creation,
report the created path and failed registration without claiming the project is
remembered. Do not add custom persistence recovery machinery.

Rename means renaming both associated code and notes directories within their
current scope, not only a label change. Keep the shared/private classification
unchanged during rename; moving between scopes is outside this plan. Before code
rename/delete, inspect all Git-registered worktrees and refuse the operation if
any checkout is outside the managed container: its shared repository must not be
moved/deleted as if that external checkout did not exist. Check both code and
notes destinations and prepare remembered-root changes before moving either
directory. After moving, use Git's worktree repair operation and verify
registrations; update the notes-store overview title, remembered roots through
public project.el APIs, visiting buffer filenames/default directories, and
affected tab contexts. Remove only remembered worktree roots inside the old
container and remember their corresponding new roots; retain all unrelated
entries. Do not create worktree entries that were not already remembered. Rebase
Git registrations within the renamed code container and note-buffer paths within
the renamed notes folder, not arbitrary matching text in notes. Do not claim
arbitrary incoming Org links are rewritten. Require identifiable project
terminals/processes to be closed before moving or deleting their directories.
Use existing Emacs/Ghostel target metadata and term-sessions listing for zmx
sessions; do not introduce a process registry or claim to detect arbitrary
external shell cwd. Explain that externally started processes must also be
closed before the move/delete. Do not pretend to change running shells' cwd.
Preserve modified buffer contents when updating paths. Run Git repair from a
stable existing parent directory with explicit repository paths, since the
invoking buffer's old directory disappears during the move. Commit
visiting-buffer and tab path changes after disk, Git, and remembered roots
agree.

`SPC p d` deletes only the local code container: bare repository and worktrees.
Show its exact path and explicitly say that associated notes/tasks are retained.
Require confirmation. Refuse modified code buffers and worktrees with
uncommitted or untracked files; do not add a force-discard path. After
successful deletion, forget its container and any previously remembered roots
within it, close clean code buffers, and clear affected worktree context. Leave
unrelated roots alone. Do not delete the hosted remote or its associated notes
store. Forgetting index membership and closing a tab remain separate
non-destructive operations.

`SPC p D` explicitly deletes the associated notes folder, including
`project.org`, tasks, and note files. Show its scope/path and contents, require
confirmation, and refuse modified note buffers. It never deletes code or changes
project index membership. This command remains usable from an orphaned notes
folder after code has been deleted/forgotten. Notes in that state remain
ordinary readable Org files; do not silently attach them to another project or
erase them through code cleanup. Note/task commands can operate on the orphaned
folder, but code commands must report the missing code root. Validate the
notes-root boundary independently.

If a filesystem, Git, or project-list persistence operation fails, report the
actual completed step and actual paths. Do not claim success or remove
membership before disk deletion succeeds. For a rename, undo completed
code/notes moves and Git repair when that is safe; if recovery fails, report the
remaining path and repair needed. Use direct operation-specific handling, not a
generic transaction or rollback framework. Stock remember/forget may change
Emacs's cached list before a persistence error; do not claim those APIs are
transactional. Report disk and runtime-list state truthfully and let the user
retry the stock operation when persistence fails.

### Note CRUD

Missing notes after `SPC p D` are a valid state. Project rename moves the notes
folder and updates its overview only if they exist. Opening a project without a
usable worktree or overview shows code-container Dired. Global note search and
managed agenda skip absent notes/overviews. Opening a missing overview or note
reports its absence; explicit note/task creation can recreate the associated
notes folder/overview after confirming the intended scope and path. Do not
recreate deleted notes merely by opening the code project.

A note is an Org file under the associated notes-store folder's `notes/`
directory. Choose a note by relative path so duplicate titles are unambiguous.

| Key | Operation | Effect |
| --- | --- | --- |
| `SPC n o` | Open note | Select a project note |
| `SPC n c` | Create note | Create a named Org file with a title |
| `SPC n r` | Rename note | Rename its file and update its title |
| `SPC n d` | Delete note | Confirm and delete the selected file |
| `SPC n s` | Search project notes | Search this project's note contents |
| `SPC n S` | Search all notes | Choose shared/private/both; search indexed projects |
| `SPC n z` | Toggle subtree narrowing | Preserve the existing Org narrowing command |
| `SPC n h` | Archive notes | Move selected notes out of active notes |
| `SPC n H` | Browse archived notes | Select notes and restore with Embark R |

Edit and save content normally. Creation/rename rejects escaping paths and
collisions. Rename updates a visiting buffer's file path without losing edits.
Deletion refuses unsaved modifications unless saved first and closes the deleted
file's buffer. Cancellation leaves data and context unchanged.

Use ordinary file links initially. Renaming or deleting a note does not promise
automatic rewriting of every incoming link. Durable rename-safe links would
require an explicit later decision to use stock Org IDs; do not build a backlink
database or link migration layer for this plan.

### Task CRUD

A task is a TODO subtree beneath `Tasks` in the notes-store `project.org`, not a
workspace or agent session. Completion changes state to DONE; it does not delete
the task.

| Key | Operation | Effect |
| --- | --- | --- |
| `SPC t o` | Open task | Select and visit a heading |
| `SPC t c` | Create task | Capture a TODO into this project |
| `SPC t r` | Rename task | Edit its heading title |
| `SPC t e` | Edit task | Visit its heading/body |
| `SPC t d` | Delete task | Confirm and remove its entire subtree |
| `SPC t s` | Set task state | Use Org TODO-state selection |
| `SPC t a` | Agenda | View tasks across indexed projects |
| `SPC t h` | Archive tasks | Move selected subtrees to Archive :ARCHIVE: |
| `SPC t H` | Browse archived tasks | Select tasks and restore with Embark R |

Task choices show outline/location context for duplicate titles. Editing and
deletion use current Org markers, not cached offsets. Task deletion is an
ordinary undoable buffer edit; saving persists it. Capture finalization uses
`C-c C-c`; cancellation uses `C-c C-k`. Neither changes worktree or launches an
agent. Generate agenda paths from indexed projects' associated notes-store
`project.org` files; retain unrelated existing agenda files instead of
overwriting their configuration.

### Tab context, code navigation, and terminals

Keep two runtime directory values on each tab: scoped project code-container
path and selected worktree, if any. Derive scope/name and the notes folder from
that path; do not introduce a project ID or persisted note-path mapping. Do not
persist them across Emacs restarts. Opening/selecting a project sets that tab's
context; a new plain tab starts unbound and displays the shared project index terminal. File selection inside another managed
project must establish that project's context explicitly or prompt before
changing it; never combine a file from one worktree with another project's
context silently. Within one project, notes/overview commands retain the tab's
selected worktree. With no context, resolve a managed buffer's container or
resolve a note path to its scope/name, then prompt if still unknown. Retain that
note context when code is missing; report the missing root for code commands
instead of falling back to another project.

| Key | Operation |
| --- | --- |
| `SPC f f` | Find code in selected worktree, including when invoked from notes |
| `SPC s g` | Search selected worktree using the existing search UI |
| `SPC ,` | Select buffers under code container or its associated notes folder |
| `SPC .` | Select all buffers |
| `SPC g g` | Magit status for selected worktree |
| `SPC w v` / `SPC w s` | Split side by side / top-bottom |
| `SPC w h/j/k/l` | Move among panes |

For an unbound unmanaged buffer, retain the existing project/cwd fallback for
`SPC ,`. Do not maintain an explicit project buffer-membership registry. Keep
existing file/search menus and completion backend toggling; pass them the chosen
worktree root instead of replacing their implementations. Apply
selected-worktree root overrides only within a bound managed workflow. Retain
existing file/search/Magit behavior for unmanaged contexts. A managed project
with no selected usable worktree must prompt for one or report that a worktree
is required for code commands; do not run those commands in `.bare/` or the
notes directory as an accidental fallback.

Notes and code open in the current tab by default. Project selection displays
worktree Dired; with no worktree it displays the overview. Do not reset the
whole window arrangement when selecting a project. Other tabs retain their own
context.

Switching worktrees means changing directories. Capture source file's path
relative to its worktree, one-based line, and display column. Open the
counterpart in the selected target and clamp line/column without inserting
spaces. If the source is a note/non-code buffer or the counterpart is absent,
open target Dired; report a missing counterpart. Failed enumeration,
inaccessible targets, and cancellation leave the source view/context unchanged.
Source edits are never copied between branches. Position means numeric position,
not diff-based code mapping. Use Git's registered worktrees, not a filesystem
guess.

Scope and associated notes do not change when switching worktrees. New project
terminals use the selected worktree directory. Existing shells keep their own
cwd and require explicit `cd`; tab selection cannot change it. Keep existing
Ghostel, zmx, text sending, and standalone AI features. Remove task- and
workspace-derived agent identity; any retained agent shortcut is a direct launch
in the selected directory, not a session reconstruction service.

### Common workflows

1. **Start a project:** `SPC p c` asks for shared/private scope, name, and Git URL;
   creates the associated code and notes directories; then remembers the
   code container through project.el. No index setup is
   needed. Failure does not add a successful-looking entry for an incomplete clone.
2. **Open a project:** `SPC p o`, choose shared/widget, choose main. `SPC f f` opens code.
   Split with `SPC w v`, then `SPC p e` opens the overview beside it. No separate
   notes tab is required.
3. **Write a note:** `SPC n c`, enter login-investigation, write/save normally.
   `SPC n s` searches that project's notes; selecting a result stays in this tab.
4. **Add a task:** `SPC t c`, enter Fix login redirect, finalize with `C-c C-c`.
   Add ordinary links to relevant notes/code. `SPC t s` completes it; `SPC t a`
   reviews tasks across indexed projects.
5. **Create a branch/worktree:** from main/src/login.py:120 use `SPC p b`, name
   fix-login and select a starting point. Create the branch/worktree and open
   fix-login/src/login.py:120. Notes/tasks remain shared.
6. **Switch worktree:** `SPC p w`, choose main. Keep the relative file and
   numeric position when available; otherwise show target Dired. New terminal
   launches use main; running shells remain unchanged.
7. **Update or delete:** edit overview/note/task normally. Use entity rename
   commands for filename/container changes. Remove membership to stop listing a
   project. `SPC p d` removes code while retaining notes/tasks; `SPC p D`
   separately removes the notes folder when explicitly intended.

## Bulk operations through Embark

Use the existing Embark integration for all entity selectors. Keep `C-c .` as
`embark-act`, the current collect shortcut `C-q`, and Collect `m` as
`embark-select`. `C-c . S` is the stock snapshot/collect route if using the
Embark action menu. Keep this usable with both completion stacks.

### Select once, act on the selected set

For example, forget multiple projects without deleting files:

1. `SPC p o` opens the managed-project selector; filter by scope/name if useful.
2. Press `C-q` (or `C-c . S`) to collect the visible candidates in a buffer.
3. Move through the collection and press `m` to mark each project. `m` toggles a
   mark; review the selected count before acting.
4. Press `A`, then `u` for the proposed Forget action.
5. Review the exact remembered roots; confirm the set. Call stock
   `project-forget-project` with each stored root. Code, notes, and tasks remain.
6. Refresh/reopen the selector to see the remaining remembered projects.

The current config already supplies `C-c .`, Collect `m`, and a stock-project
forget action on `f`. Preserve that general stock `f` action. The new managed
project action map uses `u` consistently with `SPC p u`; it must not replace the
unrelated stock project action map.

Stock Embark acts on all candidates if none are marked. For these managed
collections, make `A` require an explicit nonempty selection using public
`embark-selected-candidates` before delegating to `embark-act-all`. No marks means
"mark targets first", not "act on everything". Single-target `a` / `C-c .`
continues to act on the item at point. Make this mode-local for the managed
collections; do not change unrelated Embark collections or the SPC leader.
Guard the typed action menu's `A` route too: `C-c . A` must require explicit marks
or direct the user to Collect for marking. Guarding only Collect's direct `A`
would leave a second unmarked act-all route available in the minibuffer.

Register the workflow's aggregate mutations in `embark-multitarget-actions` so
one call receives the complete selected set, rather than running an independently
confirmed destructive command repeatedly. Retain typed candidates and real
identities: exact remembered root, scoped code/notes pair, full note path, or Org
marker. Display labels alone must never determine destructive targets.
Locally disable Embark's separate `embark-confirm-act-all` prompt inside this
guarded managed dispatch, since the aggregate action supplies the full preview
and confirmation. Leave that option unchanged globally. Read-many actions that
preview an entire set must also receive the full set through multitarget dispatch.

`SPC p a` has a separate typed existing-container selector: choose scope and list
eligible direct-child code containers not already remembered, then collect with
`C-q`, mark with `m`, and use `A a` to remember them. Explicit enumeration for
registration is not automatic reconstruction of the index. Preview each selected
container and any optional missing-notes scaffolding before creating anything.
The already-remembered project picker alone cannot supply new registration targets.

These public capabilities are documented in the [Embark manual](https://github.com/oantolin/embark#working-with-sets-of-possible-targets).
Keep typed selectors/collectors and action maps small; reuse the same entity
operations for leader commands and Embark instead of implementing CRUD twice.

### Apply the same interface to every entity

The following action keys are proposed within the corresponding Embark action
menu, not new global leader bindings. `a` acts on one target and `A` on explicitly
marked targets. A batch action previews the selected set first.

| Target type | Read | Create | Update | Delete | Archive/restore |
| --- | --- | --- | --- | --- | --- |
| Managed projects | `o` open selected projects in separate tabs; `e` open overviews | Use `SPC p c` repeatedly, with independent scope/name/URL input | `r` prompts for a distinct new name per selected project | `u` forget only; `d` code only; `D` notes only; `x` code and notes | `h` archive paired code/notes; `R` restore from archive |
| Project-index entries | `o` select/open | `a` remember explicitly selected existing containers | Project `r` updates only remembered affected roots | `u` forget selected entries, never delete files | Forget is not archive; use project `h` to archive data |
| Notes | `o` visit selected files in current tab without creating tabs | Use `SPC n c` repeatedly with a distinct filename/title | `r` asks for a separate destination/name per note | `d` delete selected files | `h` archive; `R` restore from archived-note collection |
| Tasks | `o` visit selected headings; last visited is displayed | Use `SPC t c` repeatedly, finalizing/aborting each capture | `r` asks for each title; `s` applies one selected TODO state to the marked tasks | `d` cut selected subtrees | `h` archive; `R` refile back to Tasks |

Read-many opens all requested file buffers or visits task locations; it does not
promise simultaneous visibility. Explicit project open-many creates one tab per
project; each asks for a worktree. Canceled later selections leave earlier tabs
open. Other operations do not spawn tabs. Creation is deliberately not a
meaningless "apply create to existing candidates" action. Repeated capture/new
file creation is sufficient; no import format or batch-creation wizard is needed.

For batch rename, gather distinct destinations before mutation and reject
collisions among the selected destinations or with existing paths. Do not rename
several targets to the same name. For task operations, hold markers, avoid acting
twice on a parent/child subtree selection, and operate in a buffer-safe order.

For aggregate mutation, resolve targets and run existing per-item guards before
changing anything. Present the complete scope/path/count summary and required
confirmation once. Recheck each target immediately before its operation. Process
sequentially; stop on the first runtime failure and report completed, failed, and
unattempted targets. Do not claim cross-project atomicity, silently force past
blockers, or roll back unrelated successful operations. Stock persistence errors
may leave changed runtime membership and must be reported as such.

## Archive and restore

Archive means retaining data outside active lists, not deleting it or changing
TODO state. Keep shared/private separation through every archive/restore action.

| Key | Operation |
| --- | --- |
| `SPC p h` | Archive selected project code and existing associated notes |
| `SPC p H` | Browse archived projects; use Embark `R` to restore selected entries |
| `SPC n h` | Archive selected project notes |
| `SPC n H` | Browse this project's archived notes; `R` restores |
| `SPC t h` | Archive selected tasks |
| `SPC t H` | Browse archived tasks; `R` restores |
| `SPC p x` | Explicit reset/delete of selected code and associated notes |

These descendants were not previously bound because p/n/t were leaf commands.
Uppercase `H` lists archives and does not collide with lowercase `h`. Existing
window `SPC w h` is unrelated and stays unchanged.

Project archive layout:

```text
~/projects/archive/shared/widget/            # .bare/ and worktrees
~/morg/shared/archive/projects/widget/       # project.org and notes
```

Use corresponding private paths for private projects. Keep archive roots outside
the active scoped code/notes roots. Reserve the archive container path so it
cannot also be configured as an active project scope. Archive existing associated
notes when present; preserve valid missing-notes states. Project archiving reuses
the coordinated move/Git-repair operation, process guards, and buffer/tab path
updates. It preserves working files, including changes, rather than forcing a
clean commit or discarding data. Forget the moved active roots after success.
Archive paths are not automatically registered as active managed projects.
Update visiting buffer paths but clear affected active tab context after archive.
Opening an archived code/note buffer must not establish an active project context;
use the archive picker and restore action rather than treating archive paths as
active scoped roots.

Browse archive roots by the same scope/name convention; there is no archive
registry or new saved state. Restore to the same scope/name only after checking
both destinations for collisions, repair Git paths, update buffers, and remember
the restored container. Never merge/overwrite an existing active project. Source
notes may be synced; moving them can propagate that move through the configured
sync service, but this configuration does not commit/push or control that service.

For individual notes, move `notes/<relative-path>` to
`archived-notes/<relative-path>` inside that project's notes-store folder. Restore
reverses that move, refusing collisions. Active note pickers/search skip
`archived-notes/`; the archive picker shows it. Ordinary file-link caveats from
note rename also apply to archive/restore.

For tasks, use one top-level `Archive :ARCHIVE:` section in `project.org`. Move
selected task subtrees there with Org refile/subtree APIs. Create that section
only on explicit archive, exclude it from active task selectors/agenda, and
restore subtrees under Tasks. Archiving keeps TODO state and body intact; restore
does not mark a completed task TODO automatically. No task IDs or lifecycle
binding are introduced.

## Explicit reset workflow: delete many projects and their notes

This section is an operation the eventual implementation must support. Writing
or implementing the plan does not authorize running it against existing data.
Project delete stays code-only on `SPC p d`; combined removal is the separately
named `SPC p x` / Embark `x` action, never an implicit consequence of forgetting.
Direct `SPC p x` asks for scope, then explicitly multi-selects existing managed
code containers and orphaned managed notes folders with `project.org` under that
scope's configured roots. Derive the paired paths by scope/name and deduplicate
the pairs. This explicit reset selector does not auto-register discoveries or
include legacy-shaped folders; those use the separate reviewed legacy workflow.
The project picker's Embark `x` uses only its explicitly marked code entries.

For projects already following the managed convention:

1. `SPC p o`, collect with `C-q`, then mark the exact projects with `m`.
2. Optionally choose `A h` to archive them first instead of deleting.
3. For an intentional reset, choose `A x` (or invoke `SPC p x` and multi-select).
4. Show a review buffer listing every scope/name, exact code path, exact notes
   path, worktree count, and whether either half is absent. List project.org/tasks
   as included in notes deletion. Display how many code and notes directories
   will actually be removed. Shared/private entries are clearly distinguished.
5. Run the code and note deletion guards for the entire selected set. Block
   modified buffers, dirty/untracked code, identifiable running project processes,
   external worktrees, root/ancestor paths, and invalid associations. With blockers,
   change nothing and list what must be resolved; no force-discard shortcut.
6. Require an explicit confirmation naming deletion of both code AND notes.
   Execute sequentially, update remembered roots/context only for successful
   deletions, and stop/report partial results on failure. The preview order is
   the execution order. If code is deleted but notes deletion fails, say so and
   retain the notes for retry; never claim the pair was deleted atomically.
7. Refresh project selection/agenda. Hosted Git remotes, unrelated notes,
   unrelated project.el entries, and unselected projects remain untouched.

### Selecting existing legacy projects for reset

Existing data may not follow the new convention. Do not automatically migrate,
register, reinterpret, or recursively delete it. Provide a separately invoked
`M-x my/project-reset-existing` review workflow for this explicit use case:

- Choose shared/private scope and a set of exact existing project-note folders.
  The old convention used `~/morg/<scope>/projects/<name>/index.org`; identify it
  for display, not as proof that the entire notes-store root is disposable.
- For each selected folder, choose its exact associated code root separately, or
  explicitly choose notes-only. An old PROJECT_ROOT property is a suggestion for
  review, never deletion authority. Do not infer arbitrary code roots from names.
- Show reviewed code/notes pairs, including missing paths, before mutation. Reject
  overlapping/ancestor targets, scope roots, filesystem/home roots, and duplicate
  targets. Require each legacy project folder to be explicitly selected; do not
  include imported/general notes or all of ~/morg implicitly.
- Inspect Git registration/status for the explicitly selected code layout. If its
  ownership/layout cannot be established, report it unsupported and do not guess
  or delete its code. Offer notes-only selection as a separate explicit choice.
- Support a reviewed ordinary Git checkout whose common Git directory is owned
  inside that checkout, provided all its registered worktrees are also inside the
  selected deletion root. Also support the new managed bare/container layout.
  Reject linked checkouts sharing an external common directory and external
  registered worktrees. Validate a successful legacy checkout-plus-notes deletion
  on a disposable fixture, not only unsupported and notes-only cases.
- Apply the same aggregate preview, guards, confirmation, and partial-result
  reporting as managed reset. A legacy target does not become a managed project
  or acquire compatibility support by being reviewed for deletion.

Use disposable legacy-shaped fixtures to validate this workflow. No real cleanup
is performed as part of configuration implementation or plan maintenance.

## Project index terminal and new tabs

`SPC p i` opens a reusable **project index terminal** in the current tab. This is
a terminal buffer rooted initially at the configured projects parent directory
(default `~/projects/`), not another project list database or an Org index file.
Use existing zmx/term-sessions with Ghostel to create/attach one durable session
named `projects-index`; reuse its terminal buffer where possible. No task or agent
session identity is involved. An attached existing shell keeps its actual cwd;
show it truthfully and use `cd ~/projects/` when the user wants to return to the
index root rather than silently interrupting a running command with injected cd.

New ordinary tabs, including `SPC w t c` / `tab-bar-new-tab`, show this same project
index terminal buffer by default. Set the built-in `tab-bar-new-tab-choice`
variable to a zero-argument function that resolves/opens the terminal and returns
its live buffer, not a custom tab-creation/persistence system. New tabs start
with no selected managed project/worktree, even though they display
this shared terminal buffer. The initial startup tab is not changed by this
new-tab rule. Multiple tabs may display the same terminal/session; they are not
independent shells. Selecting a project later replaces the selected pane's view.

Opening `SPC p i` in an existing bound tab does not clear or change that tab's
project/worktree context. The terminal's cwd is its own index context; shell
commands typed there operate in its actual cwd. Handle a zmx/provider failure
without committing a managed context change; leave the new tab available with a
clear error/fallback scratch buffer rather than requiring terminal success to
create a tab. Do not silently switch to a different terminal backend.

Example: create a tab, see the index terminal, run Git commands to create
`shared/widget/.bare` and its worktree, create/choose the associated notes folder
when registering via `SPC p a`, then `SPC p o` selects shared/widget and main.
Registration does not run a clone or overwrite existing notes. It must validate
scope/name and explicitly offer creation of missing associated notes scaffolding.
`SPC p c` remains the guided alternative to manual shell initialization.

## Binding cross-check and intentional replacements

Use direct `SPC p` (projects/worktrees/index), `SPC n` (notes), and `SPC t`
(tasks) submaps. There is no extra `SPC o` layer or separate project-index
prefix. This intentionally replaces three existing leaf commands:

| Existing key | Existing command | Replacement/access |
| --- | --- | --- |
| `SPC p` | `my/workspace-select` | `SPC p o` opens the new project selector |
| `SPC n` | `my/org-toggle-subtree-narrowing` | `SPC n z` preserves narrowing |
| `SPC t` | `org-todo` | `SPC t s` changes task state; native `C-c C-t` remains |

### Proposed operation keys versus current configuration

The following table compares the proposed leaf keys with the current configuration.
Currently `SPC p`, `SPC n`, and `SPC t` are complete commands, so none of their
proposed descendants is an existing binding. The old functional equivalent is
listed separately; it is not an assertion that the new key already works.

| Proposed key | Proposed operation | Current functional equivalent and disposition |
| --- | --- | --- |
| `SPC p o` | Open project/worktree | Replaces `SPC p` (`my/workspace-select`); also supersedes managed project browsing on `SPC o p` / `SPC o B` |
| `SPC p c` | Create shared/private project | Replaces `SPC o S` (`my/work-project-create`) / `SPC o P` (`my/work-project-create-select-store`); new command also creates the code container |
| `SPC p a` | Remember project | New leader binding; stock `project-remember-project` remains available by M-x |
| `SPC p u` | Forget project | New leader binding; stock `project-forget-project` remains available by M-x |
| `SPC p e` | Open project overview | Replaces overview access through `SPC o p` / `SPC o B`, using the new separate notes path |
| `SPC p r` | Rename code/notes project | New operation; no current dedicated project rename binding |
| `SPC p d` | Delete code, retain notes | New operation; no current dedicated project deletion binding |
| `SPC p D` | Delete project notes/tasks | New operation; no current dedicated project-notes deletion binding |
| `SPC p w` | Switch worktree at current file/position | New operation; old workspace selection does not preserve the corresponding file/position this way |
| `SPC p b` | Create branch and worktree | New convenience binding; Magit's native branch/worktree operations remain available |
| `SPC p i` | Open index terminal | New binding; reuses existing zmx/Ghostel machinery at projects parent rather than selected project |
| `SPC p h` / `SPC p H` | Archive/browse archived projects | New bindings, no old managed-project archive command |
| `SPC p x` | Combined reset/delete | New explicit binding; does not replace or broaden code-only p d |
| `SPC n o` | Open project note | Replaces the project-note lookup part of the old workflow; general shared Roam lookup on `SPC o n` remains accessible through `SPC o F` with shared selected |
| `SPC n c` | Create project note | Replaces `SPC o N` (`my/work-project-note-create`); unrelated shared-inbox creation on `SPC o I` stays |
| `SPC n r` | Rename note file/title | New dedicated binding; file operations remain available through Dired |
| `SPC n d` | Delete note | New dedicated binding; file operations remain available through Dired |
| `SPC n s` | Search this project's notes | New scoped entry point to the existing search implementation |
| `SPC n S` | Search shared/private/both project notes | New scoped entry point; does not replace general Roam lookup or code search |
| `SPC n z` | Toggle subtree narrowing | Moves the current `SPC n` command (`my/org-toggle-subtree-narrowing`) |
| `SPC n h` / `SPC n H` | Archive/browse archived notes | New bindings; no existing dedicated project-note archive keys |
| `SPC t o` | Select/open project task | Replaces task-opening access through `SPC o w` (`my/work-start`); drops start/log/tab-binding side effects |
| `SPC t c` | Capture project task | Replaces the managed-work-task capture target currently selected by `SPC o c T` or `SPC x T`; retarget that existing capture template too |
| `SPC t r` | Rename task heading | New dedicated binding; ordinary Org heading editing remains available |
| `SPC t e` | Edit task heading/body | New explicit entry point; no task-start side effects |
| `SPC t d` | Delete task subtree | New dedicated binding using Org subtree editing |
| `SPC t s` | Set task state | Moves the current `SPC t` (`org-todo`); native `C-c C-t` remains |
| `SPC t a` | Agenda | Additional entry point to Org agenda; retain `SPC o a` |
| `SPC t h` / `SPC t H` | Archive/browse archived tasks | New bindings using ordinary Org subtree archiving; replace no existing leader leaf |

### Existing workflow bindings removed or reimplemented

Remove superseded bindings rather than retaining compatibility aliases.

| Current binding | Current operation | Planned disposition |
| --- | --- | --- |
| `SPC o p` / `SPC o B` | Shared / selected-store project browsing | Remove; use `SPC p o` for code/worktree or `SPC p e` for overview |
| `SPC o S` / `SPC o P` | Shared / selected-store project creation | Remove; use `SPC p c` and choose scope |
| `SPC o N` | Create project note | Remove; use `SPC n c` |
| `SPC o n` | Find/create shared Roam note | Remove this alias; retain `SPC o F` and explicitly select shared |
| `SPC o w` | Start/resume task and bind tab | Remove; `SPC t o` opens tasks without the removed lifecycle |
| `SPC o l` | Task-linked work log | Remove with the custom lifecycle; retained ordinary journal capture is available through `SPC o c l` |
| `SPC o u` | Generate task-derived update draft | Remove; no replacement generator is proposed |
| `SPC P` | Named workspace configuration | Remove; project selector does not recreate named workspace configurations |
| `SPC W` | Managed layout catalog | Remove; ordinary window commands remain |
| `SPC E/T/A/G/M` | Focus/terminal/agent/Gptel/Magit layout recipes | Remove these recipe aliases; retain underlying terminal, AI, and Magit commands |
| `SPC w t s` / `SPC w t r` | Save/restore custom workspaces | Remove; no custom persistence replacement |
| `SPC w z` | Later override applies focus layout | Rebind to `delete-other-windows`; it no longer invokes the layout module |
| `SPC a a` / `s-a` | Agent layout / agent layout and focus | Retain keys with narrow direct-agent launch/focus commands, using selected worktree without task/session identity; update global and Ghostel maps |

General shared/private inbox, Roam insertion/find, whole-note move, reflection,
journal, and research operations are not removed just because their helpers
currently live in `my-workflow.el`. In particular retain `SPC o I`, `SPC o F`,
`SPC i`, `SPC o i`, and `SPC o R` with their independent behavior.

### Existing keys retained with context-aware behavior

| Key | Current behavior | Planned change |
| --- | --- | --- |
| `SPC f f` | `my/find-file-project`, using current buffer's detected project | In a bound managed tab, use selected code worktree even from notes; otherwise preserve current behavior |
| `SPC s g` | `my/search-ripgrep`, using configured search root | In a bound managed tab, use selected worktree; preserve search UI and unmanaged behavior |
| `SPC ,` | `my/select-context-buffer`, detected project buffers or cwd fallback | Managed context includes code container and associated notes folder; preserve unmanaged fallback |
| `SPC .` | `my/select-all-buffers` | Unchanged |
| `SPC g g` | `magit-status` for current directory/project | Use selected worktree in managed context; preserve unmanaged behavior |
| `SPC g s` | `diff-hl-stage-current-hunk` | Unchanged; do not repurpose as Magit status |
| `SPC /` | `my/search-line` | Unchanged; do not repurpose as project search |
| `SPC o t` | `org-set-tags-command` | Unchanged; independent of the new `SPC t` prefix |
| `SPC o a` / `SPC o c` / `SPC x` | Org agenda / capture / capture alias | Retain; update only managed agenda sources and managed task capture destination |
| `SPC w v/s/h/j/k/l` | Existing split/focus commands | Unchanged |
| `SPC w t c` | tab-bar-new-tab using existing default buffer choice | Keep command; configure new-tab choice to show shared project index terminal |
| `s-t` | tab-bar-new-tab, currently showing *scratch* | Keep key/command; new tabs show the shared index terminal |
| `C-c .` / Collect `m` / Collect `A` | Embark act / select / act-all | Retain keys; add typed actions and marks-only A dispatch for managed collections |

Install `SPC p`, `SPC n`, and `SPC t` as keymaps before their descendants and
remove all later writes that would turn them back into commands. Update labels
and the normal/visual inherited maps together. The old and new operations above
are intentionally not equivalent where the old task/workspace lifecycle is being
removed. No unrelated binding is to be displaced without being documented here.

`SPC t s` uses the heading at point in an Org task buffer; otherwise it selects
a managed project's task before changing state. Keep ordinary `org-todo` usable
outside managed project files through its native binding.

Add `SPC n z` for the existing subtree-narrowing command. Preserve `SPC i` and
`SPC o i` for general note-link insertion; preserve `SPC o t` for tags, `SPC o
a` for agenda, and `SPC o c` for capture. Preserve `SPC /` as line search, `SPC
g g` as Magit status, and `SPC g s` as stage hunk. Keep `SPC o F` as the general
note finder with explicit shared/private store selection, including shared Roam
lookup/new-note capture. Managed project-note commands use the project's
explicit scope and must not silently change the general Roam store.

Remove old leaf writes for `p`, `n`, and `t` before installing the three
submaps; remove the later `p` override and update Which Key labels. Do not add
command aliases on those prefixes. Remove superseded project/note/task workflow
aliases under `SPC o`; retain unrelated Org commands there. Remove `SPC P`, `SPC
W`, old layout E/T/A/G/M bindings, and custom workspace save/restore keys when
their implementation is removed. Retain ordinary tab create/close/switch and
window bindings; restore `SPC w z` to delete-other-windows rather than its
layout override.

All proposed leaf keys are distinct and none is a prefix of another leaf.
Remember/forget shares the `SPC p` map as `a`/`u`; it has no separate index map.

Stock Evil/evil-org supports native Org `C-c C-c`, `C-c C-k`, `C-c C-t`, and
`C-c C-o`. Existing global eval/visual terminal-send `C-c C-c` bindings can
override those. Give Org and capture modes explicit precedence for their native
commands while preserving eval/send behavior in other modes. Capture finish and
abort must be checked in the actual active Evil states, not just the global map.
Keep leader access in existing normal/visual states and Ghostel's existing
`M-SPC` access; do not change terminal insert-mode behavior.

Repository evidence for this audit: `init.el` leader construction at lines
1950-2113 and Evil maps at 2199-2218. Check effective normal/visual,
Org/capture, Magit, Dired, and Ghostel maps again after integration. Prefixes
must remain keymaps and each requested leaf must resolve to one intended
command.

## Code to introduce and reuse

Keep the current `init.el` and focused existing modules. Add one public-symbol
module, `common/config/.config/emacs/my-projects.el`, containing:

- A small project.el backend for managed containers, filtered stock project
  selection, and public remember/forget calls. No custom index storage or parser.
- Shared/private code and independently synced notes-root options, conventional
  scope/name path association, and the two tab directory values.
- Project/container CRUD and direct Git worktree operations.
- Same-file/position worktree selection and the reusable project index terminal
  wired through stock tab-bar-new-tab-choice.
- Note file CRUD and task Org entry points/capture destinations.
- Typed Embark action maps, marks-only aggregate dispatch, archive/restore, and
  explicit combined reset using the existing per-entity operations.
- A separately invoked exact-path legacy reset review, without legacy runtime
  compatibility or automatic migration.
- Scope-aware agenda path assembly and adapters to existing search/file/buffer
  selectors. Global managed-note search explicitly chooses shared/private/both;
  agenda can include both locally, with scope visible in selection.

Use public `project.el` APIs, Emacs file APIs, `org-capture`, TODO/subtree
operations, `tab-bar`, Git, and the current completion/search interfaces. Pass
Git argument vectors without shell interpolation and parse its machine-readable
worktree output. Keep native Magit available for ordinary branch, commit, and
remote operations. Managed code selection/search delegates to the selected
worktree's native VC project, not generic recursive file listing at the
container. Note selection uses the associated notes-store directory. No custom
`project-files` implementation is needed for these entry points, and they must
not enumerate `.bare/` internals as code.

Do not introduce a custom serializer, task database, provider catalog,
persistent workspace IDs, agent identity, runtime process registry,
compatibility aliases, schema migration, or general transaction framework. Add
helpers only where their contracts and actual reuse meet repository guidance.
Keep the implementation in one module until concrete behavior justifies another.

## Code that can be removed

Only remove code replaced by this design. Physical LOC below includes blanks and
comments and is a baseline, not a promised net reduction.

| Existing file | Current LOC | Planned treatment |
| --- | ---: | --- |
| `my-workflow.el` | 1,409 | Replace project/schema/task/workspace logic; first retain independent note-store, journal, reflection, and Roam behavior still called elsewhere |
| `my-window-layouts.el` | 783 | Remove managed layout/workspace catalog, task-based identity, provider reconstruction and transaction machinery; replace retained direct launch conveniences narrowly |
| `my-workspace-state.el` | 196 | Delete entirely; remove startup/shutdown/manual save/restore wiring |
| `init.el` | 2,309 | Edit only affected loads, captures, agenda, bindings, labels, and context adapters |
| `my-send-text.el` | 745 | Retain transport/annotation functionality; detach old workflow root/tab/workspace-name dependencies |
| `my-search.el` | 742 | Retain; adapt project-context roots and project-buffer filtering |
| `my-file-picker.el` | 712 | Retain; adapt selected-worktree root entry point |

The three old workflow/layout/persistence files total 2,388 lines, but
independent behavior from them must survive in a small appropriate retained
location before their files can disappear. Do not retain their old schemas or
task/workspace contracts merely for compatibility.

Remove managed project schema parsing; task start/resume/tab binding; generated
work keys; automatic start logs; task-derived update drafts; custom task state
and archive wrappers; named workspace configurations; companion caches tied to
task/workspace identity; saved workspace descriptors and reconstruction hooks.
Remove old project/workflow bindings whose functionality is replaced, including
old project create/open/store aliases and start/log/draft commands. Preserve
independent inbox/private-store/global note lookup and move functionality if not
replaced by the new project's note CRUD. Rehome those helpers rather than
silently dropping them. Update `my/soft-reload` and feature requires
accordingly.

Keep unchanged except for a demonstrated integration dependency:

- `my-completion-stack.el` (255 lines), including both backends and toggle.
- `my-org-datetree.el` (45 lines), including existing journal refile behavior.
- `themes/mig-zenbones-light-theme.el` (880 lines).
- Other editing, Markdown, language tooling, TRAMP, research/bibliography,
  Gptel, Ghostel, zmx, window zoom, server/client, and shell integration.
- Both installer scripts, root `.dir-locals.el`, and historical plan documents.

During implementation, do not migrate/delete existing `~/morg` data, change
shared/private scope silently, uninstall packages, or remove deployed files
outside the authorized source patch. New project data uses the separate scoped
code/notes convention. Do not reorganize existing files automatically to fit it.
Existing general notes remain accessible through their retained commands.

## Implementation steps

Phases 1, 2 and 3 are integrated. The stock backend, scoped association,
tab context, Git branch/worktree lifecycle, file moves and recovery, deletion
guards, legacy reset, note/task operations, capture, and agenda have passed
disposable fixture checks. Interactive Emacs 31.1 checks covered shared zmx
reuse and text delivery, private/shared Roam lookup (including new shared
capture), Evil capture finalize/abort, and normal/visual project prefixes.
Native and Ivy Collect checks verified marks-only dispatch. The first combined
review identified three scope/ownership defects and one missing aggregate
preview. Scoped roots now reject overlap across archives, registered checkouts
must match their actual Git common directory before mutation, the buffer picker
omits invalid notes roots, and read-many previews also cover one marked item.
The foundation, failure and lifecycle fixtures pass after these corrections.
An isolated clean Emacs reproduces the installed Magit/Magit-Section version
mismatch when rendering status. The selected-worktree adapter and Magit-mode
keys were verified separately. Live Org checks passed for scoped search,
single and bulk state changes, per-task log notes, and canceling a later item.
The second review found case-only destination collisions, stale Git checkouts
on navigation, and interrupted move recovery. The corrected checks passed on
the local case-insensitive filesystem and with interrupted Git repair.
The third review found three more cases: orphan notes without an overview,
scaffolding failure on a later bulk remember target, and a stale visiting
buffer overwriting a synced note. Disposable fixtures verified orphan
resolution, preflight of the complete set, and refusal to move stale buffers.
The foundation and lifecycle fixtures passed again after these changes.
The fourth review found that Git omitted ignored files from the deletion
preflight. Code deletion and reset now refuse ignored files as well. An
ignored `.env` fixture verified refusal and the lifecycle checks still pass.
The fifth review extended that check to initialized submodules, where Git's
outer status omits ignored files. An initialized submodule with an ignored
file blocked deletion, and the same clean checkout passed. A separate Git
fixture verified that checkout paths ending in a space survive path parsing.
The sixth review reproduced edits hidden by Git index flags. Deletion checks
such files in a temporary copy of the index. Clean flagged files passed,
modified ones blocked deletion, and the original flags remained intact in an
initialized submodule for both assume-unchanged and skip-worktree.
The seventh review found that reset could offer orphan notes with a symlinked
overview and Open could offer an invalid registered checkout. Disposable
fixtures verified that reset excludes the alias and opening a project whose
only checkout is stale falls back to its overview.
The eighth review found that case aliases could duplicate one stock project
and leave its membership stale after rename. The correction uses the actual
directory spelling and file identity. A two-alias rename fixture passed.
Direct reset also now lists only verified code containers and ordinary orphan
overviews. A malformed bare directory was excluded from a mixed selection.
The ninth reviewer identified case aliases in the scope root itself and
home-directory expansion of literal names beginning with a tilde. Both were
reproduced and corrected. Fixtures verified tab resolution, path rebasing
and detection of changed tracked content below a literal tilde directory.
That review ended before its final assessment. The tenth reviewer found a
redundant case-sensitive containment check for registered worktrees. A real
case-aliased checkout passed after the correction. An Org fixture also
confirmed the need to compare visiting overview files by file identity.
The eleventh review found that forgetting a single managed project could
leave a second stock entry with different capitalization. The preview and
forget operation now cover each exact stored spelling of the selected
container. Both disappeared in the fixture, and the index checks passed.

The twelfth review found a managed code container could bring legacy notes
into managed reset. The selector now omits that pair and marked reset
rejects it before confirmation. Whole-note refile also excludes private
imports and resolves literal tilde names inside the selected store. A
disposable fixture verified both entry points and the refile destination.
The foundation, failure, lifecycle, and task-state checks passed again.

The thirteenth review found that a file in a nested registered worktree
could resolve to its outer checkout. Context and counterpart lookup now
prefer the deepest enclosing registered checkout. A nested Git fixture
verified both behaviors and the foundation fixture passed again. The review
also found the ripgrep menu ignored its directory choice in managed tabs.
An isolated profile verified the menu's directory and project settings
and the direct selected-worktree search.

The fourteenth review reproduced a stale nested registration masking a live
outer checkout. Context and counterpart lookup now share the deepest live
checkout check. The same fixture verified both paths with a live inner
worktree and again after its directory became ordinary outer-checkout content.
The foundation and failure fixtures passed and byte compilation was clean.

The fifteenth review found that general note refile could follow a managed
notes symlink into the other store. Both store directions now reject that
destination before mutation. The review also found that a stale selected
checkout blocked code commands from notes. A Git fixture replaced it with
an unrelated repository and verified the picker offered only the two live
checkouts and resumed in the chosen one.

The sixteenth review reproduced an ordinary checkout containing a separate
bare repository at `.bare`. Lifecycle preflight now rejects the ambiguous
layout before either repository can mask the other's changes. Disposable
checks passed for this refusal and for the ordinary legacy checkout lifecycle.
A separate selector check confirmed that private imports stay outside legacy
reset even when the imported folder has a top-level index.org.

The seventeenth review reproduced a private legacy selector listing shared
notes through overlapping configured roots. Legacy reset now checks scope
separation before listing folders. A symlinked-roots fixture verified the
refusal and the ordinary legacy lifecycle passed. The task agenda key now
calls the same advised Org command directly as the general agenda key.

The eighteenth review found managed reset could list orphan names from
another scope before rejecting overlapping roots. Both reset selectors now
reject overlap before discovery, and restore validates the active destination
scope. It also found that a committed file-picker selection left the old tab
context until another project command ran. A two-project Git fixture now
retains the selected file's project and checkout after switching to scratch.

The nineteenth review found that recursive file discovery still chose the
notes store's Git root from a managed notes pane. The direct and menu
project actions now share the selected-worktree path. Disposable checks
covered both commands, explicit directory scope and the unmanaged fallback.

The twentieth review reproduced a stock Git checkout with an unrelated
`.bare/` directory losing its unmanaged fallback. Context resolution now
uses the project backend's repository check. A disposable checkout retained
the stock VC backend and command directory, and the foundation check passed.

The twenty-first review found Ivy's in-session project-root shortcut still
resolved the notes store's Git project. It now resolves the launching buffer's
managed checkout. A live Ivy fixture used C-c p from directory mode, selected
a checkout in the nested prompt and verified fzf restarted in that checkout.

The twenty-second review reproduced a committed ripgrep match opening
another project's file without retaining its checkout in the tab. Both
Ivy and Consult now resolve context after accepting a match. A real Git
fixture verified both result handlers.

Physical source lines include blanks and comments.

| File | Before | After | Change |
| --- | ---: | ---: | ---: |
| `init.el` | 2,309 | 2,569 | +260 |
| `my-file-picker.el` | 712 | 718 | +6 |
| `my-search.el` | 742 | 764 | +22 |
| `my-send-text.el` | 745 | 790 | +45 |
| `my-projects.el` | 0 | 1,998 | +1,998 |
| `my-window-layouts.el` | 783 | 0 | -783 |
| `my-workflow.el` | 1,409 | 0 | -1,409 |
| `my-workspace-state.el` | 196 | 0 | -196 |
| **Total** | **6,896** | **6,839** | **-57** |

### Phase 1: Integrate stock project index, conventional paths, and tab context

Actions:

- Inspect affected code/callers and applicable repository instructions again.
- Add `my-projects.el`, scoped code/notes-root options, minimal project.el backend, filtered
  stock selection/remember/forget, conventional paths, and tab directory context.
- Use the container backend for code containers; resolve separate notes by scoped
  paths without overriding their own Git backend. Preserve the stock VC backend
  inside code worktrees. Keep only the managed container as this workflow's index entry;
  leave entries made independently by native project commands intact.
- Implement project opening from the index and direct managed-buffer resolution.
- Introduce the conflict-free entity submaps and selected-context adapters for
  file selection, search, Magit, and buffer selection. Preserve unrelated keys.
  Remove the three blocking p/n/t leaf writes and their later overrides in this
  phase, and update their labels now. Bind relocated narrowing and native org-todo
  on n z / t s initially; Phase 3 supplies managed task selection around org-todo.
- Wire SPC p i and stock new-tab choice to the reusable zmx index terminal;
  start new tabs with no managed context.
- Add typed managed-project Embark actions, collection/marking, and aggregate
  remember/forget. Do not change unrelated stock project actions.
- Keep existing modules loaded until dependent functionality is replaced.

Validation:

- Run `check-parens` and explicit module loading with the installed Emacs.
- Bind `project-list-file` to a disposable path. Exercise remember/list/select/
  forget and reload from stock persistence; verify forgetting retains files.
  Include an unrelated Git root and a remembered worktree: managed selection
  must filter them without removing their stock entries.
- Verify code-container detection returns the managed backend, code inside each
  worktree uses the stock VC backend, and separate notes resolve the right
  scope/name without changing their notes-store Git identity. Use same-name
  shared/private projects to verify that they cannot select each other's notes.
- Exercise two tabs with different containers, notes/code pane selection, fresh
  unbound tabs, canceled selection, and missing targets. Verify new tabs show the
  shared index terminal, zmx reuse, truthful cwd, and failure fallback. Verify
  manual registration can create missing notes only with explicit consent.
- Collect and mark several project entries under both completion backends; forget
  only selected entries. Verify managed A without marks refuses to act and leaves
  unrelated Embark collections unchanged.
  Verify aggregate dispatch has one full confirmation, not an extra Embark
  act-all confirmation. Check both Collect A and minibuffer C-c . A with no marks.
  Register multiple unremembered containers through SPC p a and A a, including
  the explicit missing-notes scaffolding choice.
- Check effective bindings in existing Evil state-specific maps. Verify `SPC p`,
  `SPC n`, and `SPC t` are prefixes; verify `SPC n z`, `SPC t s`, retained
  tags/insertion/stage/line search keys, and the completion toggle.

Success criteria:

- Stock index membership/persistence and backend precedence are correct; each tab
  resolves one explicit project and optional worktree; notes do not lose code
  context; no unrelated behavior is
  displaced. Proceed only after these paths work together.

### Phase 2: Implement project CRUD and Git worktree lifecycle

Actions:

- Implement explicit scope choice, clone/init, separate code/notes scaffolding,
  initial worktree, and registration. Do not configure cloud/Git sync implicitly.
- Implement new branch/worktree and corresponding-file switching.
- Implement coordinated code/notes rename within scope, Git repair, remembered-
  root/buffer/tab path updates, and operation-specific failure handling.
- Implement code-only deletion with modified-buffer/dirty-worktree/process guards
  and index/context cleanup, preserving notes/tasks. Implement separately confirmed
  project-notes deletion, including access from retained orphaned notes.
- Add paired project archive/restore and marks-based project bulk rename/delete.
  Add explicit combined code+notes reset and legacy exact-path reset review; reuse
  deletion guards without introducing migration or automatic cleanup.
- Make new terminal/direct-agent launches use the selected directory; keep running
  terminal sessions independent and keep text sending functional.

Validation:

- Use a disposable local Git source repository and managed root, never real user
  projects. Exercise populated clone and empty init/orphan-worktree paths.
- Create two branches/worktrees; inspect `git worktree list` after create, rename,
  and repair. Verify no operation changes or deletes the hosted source repository.
  Check that an external registered worktree blocks container rename/deletion.
- Switch an existing, shorter, and missing counterpart file; verify numeric
  position, Dired fallback, unchanged source edits, and canceled/error behavior.
- Exercise rename with open buffers/tabs, destination collision, Git failure, and
  project-list write failure. Check reported actual paths and recovery state.
  Verify container and previously remembered internal-worktree roots are updated
  on rename and forgotten on delete without touching unrelated remembered roots.
  Invoke rename from a buffer inside the moving worktree as well as from outside.
- Exercise canceled deletion and refusal for dirty/untracked worktrees, modified
  buffers, and running project processes. Delete clean code and verify notes/tasks
  remain readable with no implicit attachment to another project. Separately delete
  a notes fixture and confirm code remains. Inspect membership/context cleanup.
- Archive/restore multiple scoped projects; verify Git repair, collisions, missing
  notes, and index/context changes. Confirm archives are outside active selection.
- Preview combined reset of several fixtures, cancel it, then execute on clean
  fixtures. Verify exact selected paths, dirty-buffer/status blockers, no-mark
  refusal, and truthful partial results after a simulated filesystem failure.
- Exercise legacy-shaped exact-path selection, notes-only reset, overlapping/root
  rejection, unsupported code layouts, and unselected-data preservation.

Success criteria:

- Complete project CRUD changes actual local files and Git state as documented;
  failure reports are truthful and no unsafe forced deletion is used. Worktree
  changes also change command context while leaving running shell cwd unchanged.

### Phase 3: Implement notes/tasks and remove superseded integration

Actions:

- Add note CRUD, project/global note content search, task selection/capture,
  rename/edit/delete/state commands, and indexed-project agenda assembly.
- Add note/task archive collections and restore, scoped Embark actions, bulk
  rename/state/delete/archive with explicit marks and aggregate previews.
- Preserve independent agenda/capture/Roam/store/journal functionality; extract
  only the helpers still required before deleting old workflow code.
- Replace old layouts with ordinary windows and any narrowly retained direct
  launch commands. Remove workspace persistence and all stale runtime callers.
- Detach text sending/zoom from old workflow helpers. Remove obsolete loads,
  soft-reload entries, layout-generated bindings, overrides, and Which Key labels.
- Update current usage guidance only where behavior changes. Leave installers
  and historical records alone. Report actual per-file and total LOC changes.

Validation:

- In disposable fixtures, perform project/note/task CRUD, stock index entry
  remember/read/update/forget, and every
  common workflow described above, including duplicate task titles and canceled
  capture. Verify native Org finalize/abort under active Evil maps and unchanged
  non-Org send/eval bindings.
- Confirm searches stay in the current tab; project note search uses one notes
  folder in the correct scope; global search explicitly chooses shared, private,
  or both among indexed projects. Do not include private notes silently. Confirm unrelated agenda
  and general shared/private notes still work independently.
  Include unrelated remembered repositories and remembered checkout roots; global
  managed-note search and managed agenda must filter these roots without removing
  their stock entries or indexing one container multiple times.
  Exercise `SPC o F` in both stores, including shared find/new-note capture.
- Exercise note/task bulk CRUD, duplicate titles, parent/child subtree selections,
  archive exclusion/restore, rename collisions, and confirmation cancellation.
  Verify completed/failed/unattempted reporting and buffer-safe task markers.
- Run Lisp structural/load checks, inspect missing-symbol warnings, and search
  active source for removed workflow/layout/state callers.
- Start an isolated interactive Emacs profile with existing installed packages;
  validate real startup, completion toggle, Ghostel key behavior, text sending,
  ordinary window/tab operations, and server/client behavior without using real
  project data or colliding with the user's running server.
- Inspect the final keymaps for duplicate assignments, leaf/prefix conflicts,
  mode-specific shadows, and late overrides. Review the integrated patch for
  correctness and scope using a fresh read-only subagent.

Success criteria:

- All requested CRUD and workflows work with the small directory/Org model.
  No task/agent/workspace identity or persistence remains in the replaced paths.
  Unrelated config remains operational, the binding audit passes, and the final
  report states verification limits and actual LOC changes. The source patch
  contains only the requested replacement and its necessary integrations.
