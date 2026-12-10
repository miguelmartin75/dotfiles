# Emacs project and worktree follow-ups

## Problem and motivation

Worktree creation and deletion can materialize or remove an entire checkout. The existing project commands also run full cleanliness scans synchronously. Branch selection also fetches before showing choices, even when Git already has the refs locally. [Plan 19](../done/19-emacs-simplification-and-by-entity.md)

## Goals and non-goals

### Goals

- Keep the synchronous, checked Git helper for cheap reads and metadata operations.
- Use one asynchronous launcher built on Emacs process primitives, with a completion callback for checkout and a built-in iterator for multi-command safety checks.
- Start branch selection from stored refs and fetch on explicit refresh. Open a populated worktree in Emacs after Git succeeds.

### Non-goals

- Changes to the machine catalog, setup terminal naming, or managed repository layout.
- Swapping Git's safety checks or destination rules for a different API.
- Asynchronous execution of the separate filesystem deletion primitive used for whole projects.

## Final state

`SPC W c` opens the branch picker from stored refs on the selected machine. `C-c C-r` fetches in the project shell and returns to the picker with its input intact. When an asynchronous checkout succeeds, Emacs opens it in the invoking project view if it is still current. `Cmd+j` uses that worktree context. Git checks continue while a minibuffer prompt is open. A pending confirmation runs after the prompt exits.

The audit found 29 calls to `project/git/run` in 13 definitions at `a8be26f`. The proposed code changes nine existing definitions and adds four. This comparison includes all 13 audited definitions, the direct origin lookup, the shared runner, and the control flow around the calls.

```text
./
    common/
        config/
            .config/
                emacs/
                    init.el  # modified: run expensive Git operations asynchronously and refresh refs on request
    README.md  # modified: document the revised worktree command
```

## Phase 1 - Worktree picker and checkout

Read refs already on disk. Use the existing Ghostel fetch for an explicit refresh, then resume the same picker with its input. Use a checkout-specific completion callback for a populated add. The callback opens the verified checkout in the invoking project view. An empty orphan checkout finishes synchronously. Update the README to describe the picker and refresh key.

Validate with batch Emacs and disposable local managed and attached repositories. The picker must accept stored refs without initiating fetch, refresh must restore the same prompt and input, and successful add must be the only path that opens the target. Check those results before exercising the workflow over TRAMP.

### `project/git/run`

[Current definition](../../../../common/config/.config/emacs/init.el#L1039)

**Before and after**

```elisp
(defun project/git/run (directory &rest arguments)
  "Run Git in DIRECTORY with ARGUMENTS and return its output."
  (let ((default-directory (file-name-as-directory directory)))
    (with-temp-buffer
      (let ((status (apply #'process-file "git" nil '(t t) nil arguments))
            (output (buffer-string)))
        (unless (eq status 0)
          (user-error "Git %s failed in %s (%s): %s"
                      (car arguments) directory status (string-trim output)))
        output))))
```


### `project/git/start`

**After (new definition)**

```elisp
(defun project/git/start (directory arguments callback &optional output-buffer)
  "Run Git in DIRECTORY with ARGUMENTS and pass its status and output to CALLBACK.
Retain OUTPUT-BUFFER when supplied. Otherwise capture output in a temporary buffer."
  (let* ((default-directory (file-name-as-directory directory))
         (buffer (or output-buffer (generate-new-buffer " *project Git*")))
         (process
          (condition-case err
              (progn
                (with-current-buffer buffer
                  (setq default-directory (file-name-as-directory directory)))
                (or (make-process
                     :name "project-git"
                     :buffer buffer
                     :command (cons "git" arguments)
                     :file-handler t
                     :connection-type 'pipe
                     :sentinel
                     (lambda (job event)
                       (let ((state (process-status job)))
                         (when (memq state '(exit signal))
                           (let ((status (if (eq state 'exit)
                                             (process-exit-status job)
                                           (string-trim event)))
                                 (output (if (buffer-live-p buffer)
                                             (with-current-buffer buffer (buffer-string))
                                           "")))
                             (unless output-buffer
                               (kill-buffer buffer))
                             (funcall callback status output))))))
                    (user-error "Could not start Git in %s" directory)))
            ((error quit)
             (unless output-buffer
               (kill-buffer buffer))
             (signal (car err) (cdr err))))))
    (when (process-live-p process)
      (ignore-errors (process-send-eof process)))
    process))
```


### `worktree/read-ref`

**After (new definition)**

```elisp
(defun worktree/read-ref (prompt candidates require-match default refresh select)
  "Read from CANDIDATES and call SELECT with the choice and its rows.
REFRESH, when supplied, takes a callback to reopen this prompt after a fetch."
  (let ((map (make-sparse-keymap)))
    (cl-labels
        ((read-again
          (input)
          (let ((rows (funcall candidates))
                refresh-input
                choice)
            (when refresh
              (keymap-set map "C-c C-r"
                          (lambda ()
                            (interactive)
                            (setq refresh-input (minibuffer-contents-no-properties))
                            (abort-recursive-edit))))
            (if (and require-match (null rows))
                (funcall select nil rows)
              (condition-case err
                  (setq choice
                        (minibuffer-with-setup-hook
                            (lambda ()
                              (use-local-map
                               (make-composed-keymap map (current-local-map))))
                          (completing-read prompt rows nil require-match input nil default)))
                (quit
                 (unless refresh-input
                   (signal (car err) (cdr err)))))
              (if refresh-input
                  (funcall refresh (lambda () (read-again refresh-input)))
                (funcall select choice rows))))))
      (read-again nil))))
```


### `worktree/read-start-commit`

[Current definition](../../../../common/config/.config/emacs/init.el#L1807)

**Before**

```elisp
(defun worktree/read-start-commit (directory git-options)
  "Read a commit, branch, or tag for DIRECTORY with GIT-OPTIONS."
  (let* ((refs (mapcar (lambda (row)
                         (let ((fields (split-string row "\t")))
                           (cons (car fields) (cadr fields))))
                       (split-string
                        (apply #'project/git/run directory
                               (append git-options '("-c" "core.warnAmbiguousRefs=true"
                                                     "for-each-ref"
                                                     "--format=%(refname:short)%09%(refname)"
                                                     "refs/heads" "refs/remotes" "refs/tags")))
                        "\n" t)))
         (start (completing-read "Starting point: " refs nil nil nil nil "HEAD")))
    (string-trim
     (apply #'project/git/run directory
            (append git-options (list "rev-parse" "--verify" "--end-of-options"
                                      (concat (or (cdr (assoc start refs)) start) "^{commit}")))))))
```

**After**

```elisp
(defun worktree/read-start-commit (directory git-options refresh select)
  "Read a commit in DIRECTORY and call SELECT with its object ID."
  (worktree/read-ref
   "Starting point: "
   (lambda ()
     (cl-loop for row in
              (split-string
               (apply #'project/git/run directory
                      (append git-options '("-c" "core.warnAmbiguousRefs=true"
                                            "for-each-ref"
                                            "--format=%(refname:short)%09%(refname)"
                                            "refs/heads" "refs/remotes" "refs/tags")))
               "\n" t)
              for (label ref) = (split-string row "\t")
              collect (cons label ref)))
   nil "HEAD" refresh
   (lambda (start refs)
     (funcall select
              (string-trim
               (apply #'project/git/run directory
                      (append git-options
                              (list "rev-parse" "--verify" "--end-of-options"
                                    (concat (or (cdr (assoc start refs)) start) "^{commit}")))))))))
```


### `worktree/fetch-branches`

[Current definition](../../../../common/config/.config/emacs/init.el#L3091)

Both excerpts use `sh` to represent the existing fixed POSIX shell executable on the selected machine.

**Before**

```elisp
(defun worktree/fetch-branches (container location directory git-options remotes continuation)
  "Fetch REMOTES in the project shell, then call CONTINUATION on success.
When CONTINUATION returns a worktree path, change the shell to that path."
  (require 'term-sessions-frontends)
  (let* ((origin (selected-window))
         (origin-buffer (window-buffer origin))
         (tab (tab/identity (assq 'current-tab (tab-bar-tabs))))
         (open-request (tab/current-property 'project/open-request))
         (entry (term/zmx/project-shell-entry container location
                                               (and (equal (cadr location) "checkout") directory)))
         (default-directory directory)
         (name (plist-get entry :name))
         (running (term-sessions--active-p name))
         (scratch (when remotes (make-nearby-temp-file "project-fetch-" t)))
         (script (when scratch (expand-file-name "fetch" scratch)))
         (status-file (when scratch (expand-file-name "status" scratch)))
         terminal process timer started
         (finish
          (lambda ()
            (let ((target (with-selected-window origin (funcall continuation))))
              (select-window origin)
              (when target
                (project/setup/send terminal (list "cd" "--" (file-local-name target)))
                (with-current-buffer terminal
                  (setq default-directory target)))))))
    (unwind-protect
        (progn
          (when remotes
            (with-temp-file script
              (insert "trap ':' INT\n"
                      "printf 'running\\n' > \"${0%/*}/status\" || exit\n"
                      "set -x\n")
              (dolist (remote remotes)
                (insert (mapconcat
                         (lambda (argument)
                           (concat "'" (string-replace "'" "'\"'\"'" argument) "'"))
                         (append (list "git" "-C" (file-local-name directory)) git-options
                                 (list "fetch" "--prune" "--refmap=" "--no-tags" "--no-prune-tags"
                                       "--no-write-fetch-head" "--" remote
                                       (format "+refs/heads/*:refs/remotes/%s/*" remote)))
                         " ")
                        " &&\n"))
              (insert ":\nstatus=$?\nset +x\n"
                      "printf '%s\\n' \"$status\" > \"${0%/*}/done\""
                      " && mv -f \"${0%/*}/done\" \"${0%/*}/status\"\n")))
          (let ((display-buffer-overriding-action window/right-split-action)
                (startup (when (and remotes (not running))
                           (combine-and-quote-strings
                            (list "sh" "-c"
                                  (concat (when (file-remote-p directory)
                                            (concat (term-sessions--login-shell-setup-command) "; "))
                                          "sh \"$1\"; exec \"${SHELL:-sh}\" -l")
                                  "sh" (file-local-name script))))))
            (term-sessions-open-with-frontend (plist-put entry :cwd (file-local-name directory))
                                              startup 'ghostel remotes)
            (setq terminal (current-buffer)
                  process (get-buffer-process terminal)))
          (unless (and (process-live-p process)
                       (with-current-buffer terminal (derived-mode-p 'ghostel-mode)))
            (user-error "Could not open the project's Ghostel shell"))
          (when (or running (not remotes))
            (unless (term-sessions--active-p name)
              (user-error "The project shell is unavailable at %s" directory)))
          (if (not remotes)
              (funcall finish)
            (when running
              (with-current-buffer terminal (term/ghostel/resume-input))
              (term-sessions-send-command name
                                          (concat "sh " (shell-quote-argument (file-local-name script) t))))
            (let ((deadline (+ (float-time) 60)))
              (setq timer
                    (run-at-time
                     1 1
                     (lambda ()
                       (unless (active-minibuffer-window)
                         (condition-case error-data
                             (let* ((remote-file-name-inhibit-cache t)
                                    (status (when (file-exists-p status-file)
                                              (with-temp-buffer
                                                (insert-file-contents status-file)
                                                (string-trim (buffer-string))))))
                               (when (equal status "running")
                                 (setq started t))
                               (cond
                                ((and (equal status "0")
                                      (window-live-p origin)
                                      (eq origin-buffer (window-buffer origin))
                                      (eq (window-frame origin) (selected-frame))
                                      (eq tab (tab/current-property 'tab/identity))
                                      (eq open-request (tab/current-property 'project/open-request)))
                                 (cancel-timer timer)
                                 (delete-directory scratch t)
                                 (funcall finish))
                                ((equal status "0")
                                 (user-error "Fetched branches in %s. Worktree selection was canceled after leaving its pane" directory))
                                ((and status (string-match-p "\\`[0-9]+\\'" status))
                                 (user-error "Git fetch exited with status %s. See the project shell" status))
                                ((not (process-live-p process))
                                 (user-error "Project shell detached during branch fetch"))
                                ((and (not started) (> (float-time) deadline))
                                 (user-error "Git fetch did not start. See the project shell"))))
                           ((error quit)
                            (cancel-timer timer)
                            (ignore-errors (delete-directory scratch t))
                            (message "%s" (error-message-string error-data)))))))))))
      (when (and scratch (not timer))
        (delete-directory scratch t)))))
```

**After**

```elisp
(defun worktree/fetch-branches (container location directory git-options remotes continuation)
  "Fetch REMOTES in the project shell and call CONTINUATION on success."
  (require 'term-sessions-frontends)
  (let* ((origin (selected-window))
         (origin-buffer (window-buffer origin))
         (tab (tab/identity (assq 'current-tab (tab-bar-tabs))))
         (open-request (tab/current-property 'project/open-request))
         (entry (term/zmx/project-shell-entry container location
                                               (and (equal (cadr location) "checkout") directory)))
         (default-directory directory)
         (name (plist-get entry :name))
         (running (term-sessions--active-p name))
         (scratch (make-nearby-temp-file "project-fetch-" t))
         (script (expand-file-name "fetch" scratch))
         (status-file (expand-file-name "status" scratch))
         terminal process timer started)
    (unwind-protect
        (progn
          (with-temp-file script
            (insert "trap ':' INT\n"
                    "printf 'running\\n' > \"${0%/*}/status\" || exit\n"
                    "set -x\n")
            (dolist (remote remotes)
              (insert (mapconcat
                       (lambda (argument)
                         (concat "'" (string-replace "'" "'\"'\"'" argument) "'"))
                       (append (list "git" "-C" (file-local-name directory)) git-options
                               (list "fetch" "--prune" "--refmap=" "--no-tags" "--no-prune-tags"
                                     "--no-write-fetch-head" "--" remote
                                     (format "+refs/heads/*:refs/remotes/%s/*" remote)))
                       " ")
                      " &&\n"))
            (insert ":\nstatus=$?\nset +x\n"
                    "printf '%s\\n' \"$status\" > \"${0%/*}/done\""
                    " && mv -f \"${0%/*}/done\" \"${0%/*}/status\"\n"))
          (let ((display-buffer-overriding-action window/right-split-action)
                (startup (unless running
                           (combine-and-quote-strings
                            (list "sh" "-c"
                                  (concat (when (file-remote-p directory)
                                            (concat (term-sessions--login-shell-setup-command) "; "))
                                          "sh \"$1\"; exec \"${SHELL:-sh}\" -l")
                                  "sh" (file-local-name script))))))
            (term-sessions-open-with-frontend (plist-put entry :cwd (file-local-name directory))
                                              startup 'ghostel t)
            (setq terminal (current-buffer)
                  process (get-buffer-process terminal)))
          (unless (and (process-live-p process)
                       (with-current-buffer terminal (derived-mode-p 'ghostel-mode)))
            (user-error "Could not open the project's Ghostel shell"))
          (when running
            (unless (term-sessions--active-p name)
              (user-error "The project shell is unavailable at %s" directory))
            (with-current-buffer terminal (term/ghostel/resume-input))
            (term-sessions-send-command name
                                        (concat "sh " (shell-quote-argument (file-local-name script) t))))
          (let ((deadline (+ (float-time) 60)))
            (setq timer
                  (run-at-time
                   1 1
                   (lambda ()
                     (unless (active-minibuffer-window)
                       (condition-case error-data
                           (let* ((remote-file-name-inhibit-cache t)
                                  (status (when (file-exists-p status-file)
                                            (with-temp-buffer
                                              (insert-file-contents status-file)
                                              (string-trim (buffer-string))))))
                             (when (equal status "running")
                               (setq started t))
                             (cond
                              ((and (equal status "0")
                                    (window-live-p origin)
                                    (eq origin-buffer (window-buffer origin))
                                    (eq (window-frame origin) (selected-frame))
                                    (eq tab (tab/current-property 'tab/identity))
                                    (eq open-request (tab/current-property 'project/open-request)))
                               (cancel-timer timer)
                               (delete-directory scratch t)
                               (select-window origin)
                               (funcall continuation))
                              ((equal status "0")
                               (user-error "Fetched branches in %s. Worktree selection was canceled after leaving its pane" directory))
                              ((and status (string-match-p "\\`[0-9]+\\'" status))
                               (user-error "Git fetch exited with status %s. See the project shell" status))
                              ((not (process-live-p process))
                               (user-error "Project shell detached during branch fetch"))
                              ((and (not started) (> (float-time) deadline))
                               (user-error "Git fetch did not start. See the project shell"))))
                         ((error quit)
                          (cancel-timer timer)
                          (ignore-errors (delete-directory scratch t))
                          (message "%s" (error-message-string error-data))))))))))
      (unless timer
        (delete-directory scratch t)))))
```


### `worktree/create`

[Current definition](../../../../common/config/.config/emacs/init.el#L3199)

**Before**

```elisp
(defun worktree/create ()
  "Create a worktree on a new branch or check out an existing initial branch."
  (interactive)
  (let* ((container (project/context/resolve nil t))
         (location (project/location-for-context container))
         (path (or (nth 2 location) container))
         (checkout (when-let* ((path (project/location/checkout location container)))
                     (project/attachment/require-checkout path)))
         (directory (or checkout (project/location/require-managed path)))
         (git-options (unless checkout '("--git-dir=.bare")))
         (initial (unless checkout
                    (let ((repository (expand-file-name ".bare" directory)))
                      (not (seq-some (lambda (tree)
                                       (ignore-error user-error (worktree/check tree repository)))
                                     (worktree/git/registered-paths directory "--git-dir=.bare"))))))
         (new-branch (unless initial (read-string "New branch: ")))
         (parent (if checkout (file-name-directory (directory-file-name checkout)) directory)))
    (let* ((remotes (split-string (apply #'project/git/run directory (append git-options '("remote"))) "\n" t))
          (create
           (lambda ()
             (let* ((branches (when initial
                                (cl-loop for row in
                                         (split-string
                                          (project/git/run directory "--git-dir=.bare" "for-each-ref"
                                                           "--format=%(refname)%09%(symref)"
                                                           "refs/heads" "refs/remotes")
                                          "\n" t)
                                         for (ref symref) = (split-string row "\t")
                                         for remote = (string-prefix-p "refs/remotes/" ref)
                                         unless (and remote (not (string-empty-p symref)))
                                         collect
                                         (cons (if remote
                                                   (concat (string-remove-prefix "refs/remotes/" ref) " (remote)")
                                                 (string-remove-prefix "refs/heads/" ref))
                                               ref))))
                    (selected (when branches
                                (let* ((new "Create a new branch")
                                       (choice (completing-read "Initial branch: " (cons (list new) branches)
                                                                nil t nil nil new)))
                                  (cdr (assoc choice branches)))))
                    (existing (and selected (string-prefix-p "refs/heads/" selected)))
                    (branch (cond
                             (existing (string-remove-prefix "refs/heads/" selected))
                             (selected
                              (let* ((name (string-remove-prefix "refs/remotes/" selected))
                                     (remote (seq-find (lambda (remote)
                                                         (string-prefix-p (concat remote "/") name))
                                                       (seq-sort-by #'length #'> remotes))))
                                (read-string "New branch: " nil nil
                                             (if remote (substring name (1+ (length remote))) name))))
                             (t (or new-branch (read-string "New branch: ")))))
                    (name (subst-char-in-string ?/ ?- branch))
                    (target (file-name-as-directory (expand-file-name (concat "./" name) parent)))
                    (destination (file-local-name (directory-file-name target)))
                    (args (append git-options '("worktree" "add"))))
               (unless (and (project/valid-name-p name)
                            (not (project/path/entry-exists-p target)))
                 (user-error "Worktree path is unavailable: %s" target))
               (cond
                (existing
                 (apply #'project/git/run directory (append args (list "--" destination branch))))
                (selected
                 (apply #'project/git/run directory (append args (list "-b" branch "--" destination selected))))
                ((string-empty-p (string-trim
                                  (apply #'project/git/run directory
                                         (append git-options '("for-each-ref" "--count=1")))))
                 (when (or checkout (worktree/project/registered-paths directory))
                   (user-error "Make an initial commit in an existing worktree first"))
                 (apply #'project/git/run directory
                        (append args (list "--orphan" "-b" branch "--" destination))))
                (t
                 (apply #'project/git/run directory
                        (append args (list "-b" branch "--" destination
                                           (worktree/read-start-commit directory git-options))))))
               (if checkout
                   (progn
                     (switch-to-buffer (dired-noselect target))
                     (project/context/set container target location))
                 (worktree/show container (worktree/check target (expand-file-name ".bare" directory))
                                t location))
               (and initial target)))))
      (if (or remotes
              (and initial
                   (require 'term-sessions-zmx nil t)
                   (let ((default-directory directory))
                     (executable-find term-sessions-zmx-program t))
                   (term/zmx/running-project-shell (term/zmx/project-shell-entry container location))))
          (worktree/fetch-branches container location directory git-options remotes create)
        (funcall create)))))
```

**After**

```elisp
(defun worktree/create ()
  "Create a worktree on a new branch or check out an existing initial branch."
  (interactive)
  (let* ((container (project/context/resolve nil t))
         (location (project/location-for-context container))
         (path (or (nth 2 location) container))
         (checkout (when-let* ((path (project/location/checkout location container)))
                     (project/attachment/require-checkout path)))
         (directory (or checkout (project/location/require-managed path)))
         (bare (unless checkout (expand-file-name ".bare" directory)))
         (git-options (when bare '("--git-dir=.bare")))
         (initial (and bare
                       (not (seq-some
                             (lambda (tree)
                               (ignore-error user-error (worktree/check tree bare)))
                             (worktree/git/registered-paths directory "--git-dir=.bare")))))
         (parent (if checkout (file-name-directory (directory-file-name checkout)) directory))
         (remotes (split-string (apply #'project/git/run directory (append git-options '("remote"))) "\n" t))
         (refresh (when remotes
                    (lambda (resume)
                      (worktree/fetch-branches
                       container location directory git-options remotes resume)))))
    (cl-labels
        ((open-worktree
          (target)
          (worktree/show container (if bare (worktree/check target bare) target)
                         (not checkout) location))
         (add-worktree
          (target arguments)
          (let* ((origin (selected-window))
                 (source (window-buffer origin))
                 (tab (tab/identity (assq 'current-tab (tab-bar-tabs))))
                 (open-request (tab/current-property 'project/open-request))
                 (default-directory directory)
                 (log (generate-new-buffer "*Git worktree add*")))
            (project/git/start
             directory arguments
             (lambda (status output)
               (cond
                ((not (eq status 0))
                 (when (buffer-live-p log)
                   (display-buffer log))
                 (message "Git worktree add failed in %s (%s): %s"
                          directory status (string-trim output)))
                ((and (window-live-p origin)
                      (eq (window-frame origin) (selected-frame))
                      (eq source (window-buffer origin))
                      (eq tab (tab/current-property 'tab/identity))
                      (eq open-request (tab/current-property 'project/open-request))
                      (not (active-minibuffer-window)))
                 (with-selected-window origin (open-worktree target)))
                (t (message "Created worktree at %s" target))))
             log)))
         (create
          (selected)
          (let* ((existing (and selected (string-prefix-p "refs/heads/" selected)))
                 (branch
                  (cond
                   (existing (string-remove-prefix "refs/heads/" selected))
                   (selected
                    (let* ((name (string-remove-prefix "refs/remotes/" selected))
                           (remote (seq-find (lambda (remote)
                                               (string-prefix-p (concat remote "/") name))
                                             (seq-sort-by #'length #'> remotes))))
                      (read-string "New branch: " nil nil
                                   (if remote (substring name (1+ (length remote))) name))))
                   (t (read-string "New branch: "))))
                 (name (subst-char-in-string ?/ ?- branch))
                 (target (file-name-as-directory (expand-file-name (concat "./" name) parent)))
                 (destination (file-local-name (directory-file-name target)))
                 (args (append git-options '("worktree" "add"))))
            (unless (and (project/valid-name-p name)
                         (not (project/path/entry-exists-p target)))
              (user-error "Worktree path is unavailable: %s" target))
            (cond
             (existing
              (add-worktree target (append args (list "--" destination branch))))
             (selected
              (add-worktree target (append args (list "-b" branch "--" destination selected))))
             ((string-empty-p
               (string-trim (apply #'project/git/run directory
                                   (append git-options '("for-each-ref" "--count=1")))))
              (when (or checkout (worktree/project/registered-paths directory))
                (user-error "Make an initial commit in an existing worktree first"))
              (apply #'project/git/run directory
                     (append args (list "--orphan" "-b" branch "--" destination)))
              (open-worktree target))
             (t
              (worktree/read-start-commit
               directory git-options refresh
               (lambda (commit)
                 (add-worktree target (append args (list "-b" branch "--" destination commit))))))))))
      (if initial
          (let ((new "Create a new branch"))
            (worktree/read-ref
             "Initial branch: "
             (lambda ()
               (let ((branches
                      (cl-loop for row in
                               (split-string
                                (project/git/run directory "--git-dir=.bare" "for-each-ref"
                                                 "--format=%(refname)%09%(symref)"
                                                 "refs/heads" "refs/remotes")
                                "\n" t)
                               for (ref symref) = (split-string row "\t")
                               for remote = (string-prefix-p "refs/remotes/" ref)
                               unless (and remote (not (string-empty-p symref)))
                               collect
                               (cons (if remote
                                         (concat (string-remove-prefix "refs/remotes/" ref) " (remote)")
                                       (string-remove-prefix "refs/heads/" ref))
                                     ref))))
                 (when (or branches refresh)
                   (cons (list new) branches))))
             t new refresh
             (lambda (choice branches) (create (cdr (assoc choice branches))))))
        (create nil)))))
```


## Phase 2 - Asynchronous safety scans and worktree removal

Preserve both preflight passes and apply selected mutations in order. Each expensive Git job resumes the iterator on completion. A confirmation that encounters an active minibuffer waits for its exit hook. The iterator handles errors and temporary-index cleanup in the same lexical scopes as the existing checks. Worktree removal keeps Git's unforced behavior. Scope save protection to the directory under deletion and the duration of the final check and apply.

Validate clean and dirty checkouts, hidden index flags, subprocess failure, saves during a deletion check, and sequential completion. Success requires the real index to remain intact during temporary-index checks, temporary resources to be released on failure, and state changes to follow successful Git exits. Check TRAMP separately because its connection setup can still wait.

### Standard library imports

**Before**

```elisp
(require 'cl-lib)
(require 'seq)
(require 'subr-x)
```

**After**

```elisp
(require 'cl-lib)
(require 'seq)
(require 'subr-x)
(require 'generator')
```

### `project/git/await`

**After (new definition)**

```elisp
(defmacro project/git/await (directory arguments)
  "Yield an expensive Git command from an iterator and return its output."
  (let ((result (make-symbol "git-result")))
    `(let ((,result
            (iter-yield
             (list ,directory ,arguments (copy-sequence process-environment)))))
       (when (car ,result)
         (signal (caar ,result) (cdar ,result)))
       (cdr ,result))))
```


### `project/git/drive`

**After (new definition)**

```elisp
(defun project/git/drive (operation)
  "Resume OPERATION after each Git command or confirmation it yields."
  (cl-labels
      ((confirm (prompt)
         (if (active-minibuffer-window)
             (let (after-exit)
               (setq after-exit
                     (lambda ()
                       (remove-hook 'minibuffer-exit-hook after-exit)
                       ;; The exit hook runs before the minibuffer unwinds.
                       (run-at-time 0 nil #'confirm prompt)))
               (add-hook 'minibuffer-exit-hook after-exit))
           (condition-case err
               (resume (funcall prompt))
             ((error quit)
              (iter-close operation)
              (message "%s" (error-message-string err))))))
       (resume (result)
         (condition-case err
             (let ((request (iter-next operation result)))
               (if (functionp request)
                   (confirm request)
                 (cl-destructuring-bind (directory arguments environment) request
                   (let ((process-environment environment))
                     (condition-case launch-error
                         (project/git/start
                          directory arguments
                          (lambda (status output)
                            (let ((failure
                                   (unless (eq status 0)
                                     (list 'user-error
                                           (format "Git %s failed in %s (%s): %s"
                                                   (car arguments) directory status
                                                   (string-trim output))))))
                              (run-at-time 0 nil #'resume (cons failure output)))))
                       ((error quit)
                        (run-at-time 0 nil #'resume (cons launch-error nil))))))))
           (iter-end-of-sequence nil)
           ((error quit)
            (message "%s" (error-message-string err))))))
    (resume nil)))
```


### `worktree/check-clean-checkout`

[Current definition](../../../../common/config/.config/emacs/init.el#L2495)

**Before**

```elisp
(defun worktree/check-clean-checkout (tree)
  "Verify tracked and untracked content before deleting TREE."
  (let* ((status '("-c" "core.fsmonitor=false" "status" "--porcelain=v1" "-z"
                   "--untracked-files=all" "--ignored" "--ignore-submodules=none"))
         flagged)
    (unless (string-empty-p (apply #'project/git/run tree status))
      (user-error "Commit changes and move untracked or ignored files out of %s first" tree))
    (dolist (entry (split-string (project/git/run tree "ls-files" "-v" "-z") "\0" t))
      (let* ((tag (aref entry 0))
             (path (substring entry 2))
             (file (expand-file-name (concat "./" path) tree)))
        ;; An absent skip-worktree entry is normal in a sparse checkout.
        (when (if (memq tag '(?s ?S))
                  (or (file-exists-p file) (file-symlink-p file))
                (and (>= tag ?a) (<= tag ?z)))
          (push path flagged))))
    (when flagged
      ;; Inspect suppressed paths without changing the checkout's real index.
      (let* ((default-directory tree)
             (index (concat (file-remote-p tree)
                            (string-remove-suffix
                             "\n" (project/git/run tree "rev-parse" "--path-format=absolute" "--git-path" "index"))))
             (copy (make-nearby-temp-file "project-check-index-"))
            (process-environment (copy-sequence process-environment)))
        (unwind-protect
            (progn
              (copy-file index copy t)
              (setenv "GIT_INDEX_FILE" (file-local-name copy))
              (dolist (flag '("--no-assume-unchanged" "--no-skip-worktree"))
                (apply #'project/git/run tree "update-index" flag "--" flagged))
              (unless (string-empty-p (apply #'project/git/run tree status))
                (user-error "Commit changes hidden by Git index flags in %s first" tree)))
          (delete-file copy))))))
```

**After**

```elisp
(iter-defun worktree/check-clean-checkout (tree)
  "Verify tracked and untracked content before deleting TREE."
  (let* ((status '("-c" "core.fsmonitor=false" "status" "--porcelain=v1" "-z"
                   "--untracked-files=all" "--ignored" "--ignore-submodules=none"))
         flagged)
    (unless (string-empty-p (project/git/await tree status))
      (user-error "Commit changes and move untracked or ignored files out of %s first" tree))
    (dolist (entry (split-string (project/git/await tree '("ls-files" "-v" "-z")) "\0" t))
      (let* ((tag (aref entry 0))
             (path (substring entry 2))
             (file (expand-file-name (concat "./" path) tree)))
        ;; An absent skip-worktree entry is normal in a sparse checkout.
        (when (if (memq tag '(?s ?S))
                  (or (file-exists-p file) (file-symlink-p file))
                (and (>= tag ?a) (<= tag ?z)))
          (push path flagged))))
    (when flagged
      ;; Inspect suppressed paths without changing the checkout's real index.
      (let* ((default-directory tree)
             (index (concat (file-remote-p tree)
                            (string-remove-suffix
                             "\n" (project/git/run tree "rev-parse" "--path-format=absolute" "--git-path" "index"))))
             (copy (make-nearby-temp-file "project-check-index-"))
             (process-environment (copy-sequence process-environment)))
        (unwind-protect
            (progn
              (copy-file index copy t)
              (setenv "GIT_INDEX_FILE" (file-local-name copy))
              (dolist (flag '("--no-assume-unchanged" "--no-skip-worktree"))
                (project/git/await tree (append (list "update-index" flag "--") flagged)))
              (unless (string-empty-p (project/git/await tree status))
                (user-error "Commit changes hidden by Git index flags in %s first" tree)))
          (delete-file copy))))))
```


### `project/operation/preflight`

[Current definition](../../../../common/config/.config/emacs/init.el#L2553)

**Before**

```elisp
(defun project/operation/preflight (operation item)
  "Preflight ITEM for OPERATION and return its verified Git worktrees."
  (pcase-let* ((`(,code ,notes ,new-code ,new-notes ,legacy) item)
               (moving (memq operation '(rename archive restore)))
               (delete-code (memq operation '(delete-code reset)))
               (delete-notes (memq operation '(delete-notes reset)))
               (has-code (project/path/entry-exists-p code))
               (has-notes (project/path/entry-exists-p notes))
               (check-code (or moving delete-code))
               (check-notes (or moving delete-notes))
               (bare (and has-code (expand-file-name ".bare" code)))
               (worktrees nil))
    (when (and code
               (or (memq operation '(rename archive))
                   (and (eq operation 'reset) (not has-code) (not legacy)))
               (project/locations code))
      (user-error "Detach the project's saved locations before %s" operation))
    (when (and (or moving (eq operation 'delete-code)) (not has-code))
      (user-error "Project code root is missing: %s" code))
    (when (and (eq operation 'delete-notes) (not has-notes))
      (user-error "Project notes folder is missing: %s" notes))
    (when (and (eq operation 'reset) (not legacy) has-notes (project/notes/legacy-p notes))
      (user-error "Select legacy notes through the legacy reset command: %s" notes))
    (when (and (eq operation 'reset) (not legacy) (not has-code) has-notes
               (not (project/overview/orphan-p notes)))
      (user-error "Orphan reset requires an ordinary project.org in %s" notes))
    (when (and (eq operation 'reset) (not (or has-code has-notes)))
      (user-error "Neither selected directory exists: %s / %s" code notes))
    (when (and code notes
               (or (project/path/within-p notes code) (project/path/within-p code notes)))
      (user-error "Code and notes paths overlap: %s and %s" code notes))
    (dolist (path (list (and check-code code) (and check-notes notes)))
      (when path
        (project/path/check-no-attached-checkouts path)
        (dolist (root (apply #'append (mapcar #'cdr project/roots)))
          (when (project/path/within-p root path)
            (user-error "Project directory %s contains configured root %s" path root)))))
    (when (and check-code has-code)
      (project/path/require-real-directory code)
      (let ((git-directory
             (cond
              ((project/path/entry-exists-p bare)
               (when (project/path/entry-exists-p (expand-file-name ".git" code))
                 (user-error "Ambiguous repository layout with both .git and .bare in %s" code))
               (if (and (not legacy) (not (eq operation 'restore)))
                   (project/code/require-container code)
                 (project/path/require-real-directory bare)
                 (unless (equal (string-trim (project/git/run code
                                                             (concat "--git-dir=" bare)
                                                             "rev-parse" "--is-bare-repository"))
                                "true")
                   (user-error "Expected a bare Git repository at %s" bare)))
               bare)
              (legacy
               (let ((top (string-remove-suffix "\n" (project/git/run code "rev-parse" "--show-toplevel")))
                     (common (string-remove-suffix "\n"
                              (project/git/run code "rev-parse" "--path-format=absolute"
                                              "--git-common-dir"))))
                 (unless (and (file-equal-p code top)
                              (file-in-directory-p common code))
                   (user-error "Unsupported checkout %s; Git common directory is %s" code common))
                 common))
              (t (user-error "Expected a bare Git repository at %s" bare)))))
        (setq worktrees (worktree/git/registered-paths code (concat "--git-dir=" git-directory)))
        (when delete-code (project/operation/check-clean-buffers code))
        (dolist (tree worktrees)
          (unless (project/path/under-truename-p tree code)
            (user-error "External registered worktree %s blocks %s" tree code))
          (project/path/require-real-directory tree)
          (worktree/check tree git-directory)
          (when delete-code
            (worktree/check-clean-checkout tree)
            (when (file-exists-p (expand-file-name ".gitmodules" tree))
              (dolist (submodule
                       (split-string (project/git/run tree "submodule" "foreach" "--quiet" "--recursive"
                                                     "printf '%s\\0' \"$PWD\"") "\0" t))
                (worktree/check-clean-checkout submodule)))))))
    (when (and check-notes has-notes)
      (project/path/require-real-directory notes)
      (when delete-notes (project/operation/check-clean-buffers notes)))
    (when moving
      (dolist (entry (append (project/operation/buffer-paths-in code)
                             (project/operation/buffer-paths-in notes)))
        (when (cadr entry) (project/operation/check-visited-version (car entry))))
      (dolist (destination (list new-code new-notes))
        (when (project/path/entry-exists-p destination)
          (user-error "Destination already exists: %s" destination)))
      (when (and (eq operation 'rename)
                 (file-symlink-p (expand-file-name "project.org" notes)))
        (user-error "Cannot update a linked overview at %s" notes)))
    (project/operation/check-no-active-processes (and check-code has-code code)
                                (and check-notes has-notes notes))
    worktrees))
```

**After**

```elisp
(iter-defun project/operation/preflight (operation item &optional metadata-only)
  "Preflight ITEM for OPERATION and return its verified Git worktrees.
With METADATA-ONLY, skip Git scans of checkout contents."
  (pcase-let* ((`(,code ,notes ,new-code ,new-notes ,legacy) item)
               (moving (memq operation '(rename archive restore)))
               (delete-code (memq operation '(delete-code reset)))
               (delete-notes (memq operation '(delete-notes reset)))
               (has-code (project/path/entry-exists-p code))
               (has-notes (project/path/entry-exists-p notes))
               (check-code (or moving delete-code))
               (check-notes (or moving delete-notes))
               (bare (and has-code (expand-file-name ".bare" code)))
               (worktrees nil))
    (when (and code
               (or (memq operation '(rename archive))
                   (and (eq operation 'reset) (not has-code) (not legacy)))
               (project/locations code))
      (user-error "Detach the project's saved locations before %s" operation))
    (when (and (or moving (eq operation 'delete-code)) (not has-code))
      (user-error "Project code root is missing: %s" code))
    (when (and (eq operation 'delete-notes) (not has-notes))
      (user-error "Project notes folder is missing: %s" notes))
    (when (and (eq operation 'reset) (not legacy) has-notes (project/notes/legacy-p notes))
      (user-error "Select legacy notes through the legacy reset command: %s" notes))
    (when (and (eq operation 'reset) (not legacy) (not has-code) has-notes
               (not (project/overview/orphan-p notes)))
      (user-error "Orphan reset requires an ordinary project.org in %s" notes))
    (when (and (eq operation 'reset) (not (or has-code has-notes)))
      (user-error "Neither selected directory exists: %s / %s" code notes))
    (when (and code notes
               (or (project/path/within-p notes code) (project/path/within-p code notes)))
      (user-error "Code and notes paths overlap: %s and %s" code notes))
    (dolist (path (list (and check-code code) (and check-notes notes)))
      (when path
        (project/path/check-no-attached-checkouts path)
        (dolist (root (apply #'append (mapcar #'cdr project/roots)))
          (when (project/path/within-p root path)
            (user-error "Project directory %s contains configured root %s" path root)))))
    (when (and check-code has-code)
      (project/path/require-real-directory code)
      (let ((git-directory
             (cond
              ((project/path/entry-exists-p bare)
               (when (project/path/entry-exists-p (expand-file-name ".git" code))
                 (user-error "Ambiguous repository layout with both .git and .bare in %s" code))
               (if (and (not legacy) (not (eq operation 'restore)))
                   (project/code/require-container code)
                 (project/path/require-real-directory bare)
                 (unless (equal (string-trim (project/git/run code
                                                             (concat "--git-dir=" bare)
                                                             "rev-parse" "--is-bare-repository"))
                                "true")
                   (user-error "Expected a bare Git repository at %s" bare)))
               bare)
              (legacy
               (let ((top (string-remove-suffix "\n" (project/git/run code "rev-parse" "--show-toplevel")))
                     (common (string-remove-suffix "\n"
                              (project/git/run code "rev-parse" "--path-format=absolute"
                                              "--git-common-dir"))))
                 (unless (and (file-equal-p code top)
                              (file-in-directory-p common code))
                   (user-error "Unsupported checkout %s; Git common directory is %s" code common))
                 common))
              (t (user-error "Expected a bare Git repository at %s" bare)))))
        (setq worktrees (worktree/git/registered-paths code (concat "--git-dir=" git-directory)))
        (when delete-code (project/operation/check-clean-buffers code))
        (dolist (tree worktrees)
          (unless (project/path/under-truename-p tree code)
            (user-error "External registered worktree %s blocks %s" tree code))
          (project/path/require-real-directory tree)
          (worktree/check tree git-directory)
          (when (and delete-code (not metadata-only))
            (iter-yield-from (worktree/check-clean-checkout tree))
            (when (file-exists-p (expand-file-name ".gitmodules" tree))
              (dolist (submodule
                       (split-string
                        (project/git/await tree '("submodule" "foreach" "--quiet" "--recursive"
                                                  "printf '%s\\0' \"$PWD\""))
                        "\0" t))
                (iter-yield-from (worktree/check-clean-checkout submodule))))))))
    (when (and check-notes has-notes)
      (project/path/require-real-directory notes)
      (when delete-notes (project/operation/check-clean-buffers notes)))
    (when moving
      (dolist (entry (append (project/operation/buffer-paths-in code)
                             (project/operation/buffer-paths-in notes)))
        (when (cadr entry) (project/operation/check-visited-version (car entry))))
      (dolist (destination (list new-code new-notes))
        (when (project/path/entry-exists-p destination)
          (user-error "Destination already exists: %s" destination)))
      (when (and (eq operation 'rename)
                 (file-symlink-p (expand-file-name "project.org" notes)))
        (user-error "Cannot update a linked overview at %s" notes)))
    (project/operation/check-no-active-processes (and check-code has-code code)
                                (and check-notes has-notes notes))
    worktrees))
```


### `project/operation/confirm-and-apply`

[Current definition](../../../../common/config/.config/emacs/init.el#L2647)

**Before**

```elisp
(defun project/operation/confirm-and-apply (operation items)
  "Review ITEMS together, then apply OPERATION in preview order."
  (let ((label (pcase operation
                 ('delete-code "Delete code and retain notes/tasks")
                 ('delete-notes "Delete notes, including project.org, tasks, and note files")
                 ('reset "Delete both code AND notes, including project.org and tasks")
                 ('rename "Rename projects")
                 ('archive "Archive projects")
                 ('restore "Restore projects")))
        (code-count 0) (notes-count 0) reviewed blockers paths)
    (unless items (user-error "Select project targets first"))
    (dolist (item items)
      (pcase-let ((`(,code ,notes ,new-code ,new-notes ,_ ,name) item))
        (dolist (path (pcase operation
                        ('delete-code (list code))
                        ('delete-notes (list notes))
                        (_ (list code notes new-code new-notes))))
          (when path
            (dolist (previous paths)
              (when (or (project/path/within-p path previous)
                        (project/path/within-p previous path))
                (user-error "Overlapping project paths: %s and %s" path previous)))
            (push path paths)))
        (condition-case failure
            (let ((trees (project/operation/preflight operation item))
                  (has-code (project/path/entry-exists-p code))
                  (has-notes (project/path/entry-exists-p notes)))
              (when (and has-code (memq operation '(delete-code reset))) (cl-incf code-count))
              (when (and has-notes (memq operation '(delete-notes reset))) (cl-incf notes-count))
              (push (concat name "\n"
                            (format "  Code: %s%s%s%s\n"
                                    (or code "none selected") (if (and code (not has-code)) " (absent)" "")
                                    (if (and has-code (not (eq operation 'delete-notes)))
                                        (format " (%d worktrees)" (length trees)) "")
                                    (if new-code (concat " -> " new-code) ""))
                            (format "  Notes: %s%s%s\n" notes (if has-notes "" " (absent)")
                                    (if new-notes (concat " -> " new-notes) ""))
                            (if (eq operation 'delete-notes)
                                (concat "  Contents: "
                                        (string-join (directory-files notes nil directory-files-no-dot-files-regexp t) ", ")
                                        "\n") ""))
                    reviewed))
          (error (push (format "%s: %s" name (error-message-string failure)) blockers)))))
    (when blockers
      (user-error "%s blocked:\n%s" label (string-join (nreverse blockers) "\n")))
    (when (save-window-excursion
            (with-current-buffer (get-buffer-create "*Project operation review*")
              (setq default-directory temporary-file-directory)
              (let ((inhibit-read-only t))
                (erase-buffer)
                (insert label "\n\n" (string-join (nreverse reviewed) "\n"))
                (when (memq operation '(delete-code delete-notes reset))
                  (insert (format "\nDirectories to delete: %d code, %d notes\n" code-count notes-count)))
                (insert "\nClose externally started processes using these directories before proceeding.\n")
                (goto-char (point-min))
                (special-mode))
              (display-buffer (current-buffer)))
            (y-or-n-p (format "%s (%d selected)? " label (length items))))
      (let ((pending items) completed)
        (while pending
          (let* ((item (pop pending))
                 (name (nth 5 item))
                 (code-deleted nil))
            (condition-case failure
                (pcase-let* ((`(,code ,notes ,new-code ,new-notes) (seq-take item 4))
                             (trees (project/operation/preflight operation item)))
                  (if (memq operation '(rename archive restore))
                      (project/operation/move-directories operation code notes new-code new-notes trees)
                    (when (and code (memq operation '(delete-code reset)) (file-directory-p code))
                      (project/operation/delete-directory code t)
                      (setq code-deleted t))
                    (when (and notes (memq operation '(delete-notes reset)) (file-directory-p notes))
                      (project/operation/delete-directory notes nil)))
                  (push name completed))
              ((error quit)
               (user-error "%s failed for %s: %s%s. Completed: %s. Unattempted: %s"
                           label name (if code-deleted (format "code removed at %s; " (car item)) "")
                           (error-message-string failure)
                           (or (and completed (string-join (reverse completed) ", ")) "none")
                           (or (and pending (string-join (mapcar (lambda (entry) (nth 5 entry)) pending) ", "))
                               "none"))))))
        (message "%s completed for %s" label (string-join (nreverse completed) ", "))))))
```

**After**

```elisp
(defun project/operation/confirm-and-apply (operation items)
  "Review ITEMS together, then apply OPERATION in preview order."
  (project/git/drive
   (iter-make
    (let ((label (pcase operation
                   ('delete-code "Delete code and retain notes/tasks")
                   ('delete-notes "Delete notes, including project.org, tasks, and note files")
                   ('reset "Delete both code AND notes, including project.org and tasks")
                   ('rename "Rename projects")
                   ('archive "Archive projects")
                   ('restore "Restore projects")))
          (code-count 0) (notes-count 0) reviewed blockers paths)
      (unless items (user-error "Select project targets first"))
      (dolist (item items)
        (pcase-let ((`(,code ,notes ,new-code ,new-notes ,_ ,name) item))
          (dolist (path (pcase operation
                          ('delete-code (list code))
                          ('delete-notes (list notes))
                          (_ (list code notes new-code new-notes))))
            (when path
              (dolist (previous paths)
                (when (or (project/path/within-p path previous)
                          (project/path/within-p previous path))
                  (user-error "Overlapping project paths: %s and %s" path previous)))
              (push path paths)))
          (condition-case failure
              (let ((trees (iter-yield-from (project/operation/preflight operation item)))
                    (has-code (project/path/entry-exists-p code))
                    (has-notes (project/path/entry-exists-p notes)))
                (when (and has-code (memq operation '(delete-code reset))) (cl-incf code-count))
                (when (and has-notes (memq operation '(delete-notes reset))) (cl-incf notes-count))
                (push (concat name "\n"
                              (format "  Code: %s%s%s%s\n"
                                      (or code "none selected") (if (and code (not has-code)) " (absent)" "")
                                      (if (and has-code (not (eq operation 'delete-notes)))
                                          (format " (%d worktrees)" (length trees)) "")
                                      (if new-code (concat " -> " new-code) ""))
                              (format "  Notes: %s%s%s\n" notes (if has-notes "" " (absent)")
                                      (if new-notes (concat " -> " new-notes) ""))
                              (if (eq operation 'delete-notes)
                                  (concat "  Contents: "
                                          (string-join (directory-files notes nil directory-files-no-dot-files-regexp t) ", ")
                                          "\n") ""))
                      reviewed))
            (error (push (format "%s: %s" name (error-message-string failure)) blockers)))))
      (when blockers
        (user-error "%s blocked:\n%s" label (string-join (nreverse blockers) "\n")))
      (when (iter-yield
             (lambda ()
               (save-window-excursion
                 (with-current-buffer (get-buffer-create "*Project operation review*")
                   (setq default-directory temporary-file-directory)
                   (let ((inhibit-read-only t))
                     (erase-buffer)
                     (insert label "\n\n" (string-join (nreverse reviewed) "\n"))
                     (when (memq operation '(delete-code delete-notes reset))
                       (insert (format "\nDirectories to delete: %d code, %d notes\n" code-count notes-count)))
                     (insert "\nClose externally started processes using these directories before proceeding.\n")
                     (goto-char (point-min))
                     (special-mode))
                   (display-buffer (current-buffer)))
                 (y-or-n-p (format "%s (%d selected)? " label (length items))))))
        (let ((pending items) completed)
          (while pending
            (let* ((item (pop pending))
                   (name (nth 5 item))
                   (code-deleted nil))
              (condition-case failure
                  (pcase-let* ((`(,code ,notes ,new-code ,new-notes) (seq-take item 4))
                              (delete-code (and code (memq operation '(delete-code reset))))
                              (saved nil)
                              (record-save (lambda (&rest _)
                                             (when (project/path/within-p buffer-file-name code)
                                               (setq saved t)))))
                    (when delete-code
                      (advice-add 'basic-save-buffer :before record-save))
                    (unwind-protect
                        (let ((trees (iter-yield-from (project/operation/preflight operation item))))
                          (if (memq operation '(rename archive restore))
                              (project/operation/move-directories operation code notes new-code new-notes trees)
                            (when delete-code
                              (let ((current (iter-yield-from
                                              (project/operation/preflight operation item t))))
                                (when (or saved
                                          (not (equal (sort (copy-sequence trees) #'string<)
                                                      (sort (copy-sequence current) #'string<))))
                                  (user-error "Project changed during the deletion check: %s" code)))
                              (when (file-directory-p code)
                                (project/operation/delete-directory code t)
                                (setq code-deleted t)))
                            (when (and notes (memq operation '(delete-notes reset))
                                       (file-directory-p notes))
                              (project/operation/delete-directory notes nil))))
                      (when delete-code
                        (advice-remove 'basic-save-buffer record-save)))
                    (push name completed))
                ((error quit)
                 (user-error "%s failed for %s: %s%s. Completed: %s. Unattempted: %s"
                             label name (if code-deleted (format "code removed at %s; " (car item)) "")
                             (error-message-string failure)
                             (or (and completed (string-join (reverse completed) ", ")) "none")
                             (or (and pending (string-join (mapcar (lambda (entry) (nth 5 entry)) pending) ", "))
                                 "none"))))))
          (message "%s completed for %s" label (string-join (nreverse completed) ", "))))))))
```


### `worktree/confirm-and-apply`

[Current definition](../../../../common/config/.config/emacs/init.el#L3289)

**Before**

```elisp
(defun worktree/confirm-and-apply (targets move)
  "Review selected TARGETS, then move or remove each checkout with Git."
  (let* ((rows (delete-dups (worktree/resolve-targets targets)))
         (operation (if move "Move" "Remove"))
         plans)
    (pcase-dolist (`(,container ,tree ,location) rows)
      (let ((directory (or (nth 2 location) container)))
        (worktree/require-registered directory tree)
        (project/path/check-no-attached-checkouts tree)
        (let ((destination
               (when move
                 (let* ((prompt (format "Move %s to: " tree))
                        (path (if (file-remote-p directory)
                                  (completion/call-with-native #'read-directory-name prompt directory)
                                (read-directory-name prompt directory))))
                   (file-name-as-directory (expand-file-name path directory))))))
          (when move
            (worktree/require-registered directory tree destination))
          (when (and destination
                     (cl-some (lambda (plan)
                                (or (project/path/within-p destination (nth 2 plan))
                                    (project/path/within-p (nth 2 plan) destination)))
                              plans))
            (user-error "Worktree destinations overlap: %s" destination))
          (project/operation/check-no-active-processes tree)
          (project/operation/check-clean-buffers tree)
          (worktree/check-clean-checkout tree)
          (push (list container tree destination directory) plans))))
    (setq plans (nreverse plans))
    (when (org/selection/confirm
           (format "%s %d worktree(s)? " operation (length plans))
           (mapcar (lambda (plan)
                     (if move (concat (nth 1 plan) " -> " (nth 2 plan)) (nth 1 plan)))
                   plans))
      (let (completed)
        (while plans
          (pcase-let* ((`(,container ,tree ,destination ,directory) (pop plans))
                       (parent (file-name-directory (directory-file-name tree)))
                       (git-argument (if move "move" "remove"))
                       (applied nil))
            (condition-case err
                (progn
                  (worktree/require-registered directory tree destination)
                  (project/path/check-no-attached-checkouts tree)
                  (project/operation/check-no-active-processes tree)
                  (project/operation/check-clean-buffers tree)
                  (worktree/check-clean-checkout tree)
                  (let ((buffers (project/operation/buffer-paths-in tree))
                        (remembered (seq-filter (lambda (root)
                                                 (and (equal (file-remote-p root) (file-remote-p tree))
                                                      (file-equal-p root tree)))
                                               (project/index/remembered-roots)))
                        (new-tree (and destination (file-name-as-directory (file-truename destination)))))
                    (when move
                      (pcase-dolist (`(,buffer ,file ,_directory) buffers)
                        (when file (project/operation/check-visited-version buffer)))
                      (make-directory (file-name-directory (directory-file-name new-tree)) t))
                    (apply #'project/git/run directory "--git-dir=.bare" "worktree" git-argument
                           "--" (file-local-name (directory-file-name tree))
                           (when new-tree (list (file-local-name (directory-file-name new-tree)))))
                    (setq applied (if new-tree (concat "Git moved checkout to " new-tree)
                                    "Git removed checkout"))
                    (dolist (frame (frame-list))
                      (let ((tabs (tab-bar-tabs frame)))
                        (dolist (tab tabs)
                          (when (and (equal container (alist-get 'my/project-container (cdr tab)))
                                     (equal tree (alist-get 'worktree/current (cdr tab))))
                            (setf (alist-get 'worktree/current (cdr tab)) new-tree)))
                        (tab-bar-tabs-set tabs frame)))
                    (pcase-dolist (`(,buffer ,file ,directory) buffers)
                      (with-current-buffer buffer
                        (when directory
                          (setq default-directory
                                (if new-tree
                                    (file-name-as-directory
                                     (project/path/rebase directory tree new-tree))
                                  parent)))
                        (if new-tree
                            (progn
                              (when file
                                (set-visited-file-name (project/path/rebase file tree new-tree) t t))
                              (when (derived-mode-p 'dired-mode)
                                (setq dired-directory default-directory)
                                (revert-buffer)))
                          (when (or file (not buffer-file-name))
                            (unless (kill-buffer buffer)
                              (message "Worktree %s removed but buffer %s remains"
                                       tree (buffer-name buffer)))))))
                    (dolist (root remembered)
                      (project/index/forget-root root))
                    (when (and new-tree remembered)
                      (project/index/remember-root new-tree)))
                  (push tree completed))
              ((error quit)
               (user-error "Completed: %s. Failed: %s (%s%s). Unattempted: %s"
                           (or (reverse completed) "none") tree
                           (if applied (concat applied ". ") "") (error-message-string err)
                           (or (mapcar #'cadr plans) "none"))))))
        (message "%s: %d worktree(s)" operation (length completed))))))
```

**After**

```elisp
(iter-defun worktree/confirm-and-apply (targets move)
  "Review selected TARGETS, then move or remove each checkout with Git."
  (let* ((rows (delete-dups (worktree/resolve-targets targets)))
         (operation (if move "Move" "Remove"))
         plans)
    (pcase-dolist (`(,container ,tree ,location) rows)
      (let ((directory (or (nth 2 location) container)))
        (worktree/require-registered directory tree)
        (project/path/check-no-attached-checkouts tree)
        (let ((destination
               (when move
                 (let* ((prompt (format "Move %s to: " tree))
                        (path (if (file-remote-p directory)
                                  (completion/call-with-native #'read-directory-name prompt directory)
                                (read-directory-name prompt directory))))
                   (file-name-as-directory (expand-file-name path directory))))))
          (when move
            (worktree/require-registered directory tree destination))
          (when (and destination
                     (cl-some (lambda (plan)
                                (or (project/path/within-p destination (nth 2 plan))
                                    (project/path/within-p (nth 2 plan) destination)))
                              plans))
            (user-error "Worktree destinations overlap: %s" destination))
          (project/operation/check-no-active-processes tree)
          (project/operation/check-clean-buffers tree)
          (iter-yield-from (worktree/check-clean-checkout tree))
          (push (list container tree destination directory) plans))))
    (setq plans (nreverse plans))
    (when (iter-yield
           (lambda ()
             (org/selection/confirm
              (format "%s %d worktree(s)? " operation (length plans))
              (mapcar (lambda (plan)
                        (if move (concat (nth 1 plan) " -> " (nth 2 plan)) (nth 1 plan)))
                      plans))))
      (let (completed)
        (while plans
          (pcase-let* ((`(,container ,tree ,destination ,directory) (pop plans))
                       (parent (file-name-directory (directory-file-name tree)))
                       (git-argument (if move "move" "remove"))
                       (applied nil))
            (condition-case err
                (let ((prevent-save
                       (lambda (&rest _arguments)
                         (when (project/path/within-p buffer-file-name tree)
                           (user-error "Wait for worktree removal before saving files in %s" tree)))))
                  (unless move
                    (advice-add 'basic-save-buffer :before prevent-save))
                  (unwind-protect
                    (progn
                      (worktree/require-registered directory tree destination)
                      (iter-yield-from (worktree/check-clean-checkout tree))
                      (worktree/require-registered directory tree destination)
                      (project/path/check-no-attached-checkouts tree)
                      (project/operation/check-no-active-processes tree)
                      (project/operation/check-clean-buffers tree)
                      (let ((buffers (and move (project/operation/buffer-paths-in tree)))
                            (remembered (seq-filter (lambda (root)
                                                     (and (equal (file-remote-p root) (file-remote-p tree))
                                                          (file-equal-p root tree)))
                                                   (project/index/remembered-roots)))
                            (new-tree (and destination (file-name-as-directory (file-truename destination)))))
                        (when move
                          (pcase-dolist (`(,buffer ,file ,_directory) buffers)
                            (when file (project/operation/check-visited-version buffer)))
                          (make-directory (file-name-directory (directory-file-name new-tree)) t))
                        (let ((arguments (append
                                          (list "--git-dir=.bare" "worktree" git-argument
                                                "--" (file-local-name (directory-file-name tree)))
                                          (when new-tree
                                            (list (file-local-name (directory-file-name new-tree)))))))
                          (if move
                              (apply #'project/git/run directory arguments)
                            (project/git/await directory arguments)))
                        (setq applied (if new-tree (concat "Git moved checkout to " new-tree)
                                        "Git removed checkout"))
                        (dolist (frame (frame-list))
                          (let ((tabs (tab-bar-tabs frame)))
                            (dolist (tab tabs)
                              (when (and (equal container (alist-get 'my/project-container (cdr tab)))
                                         (equal tree (alist-get 'worktree/current (cdr tab))))
                                (setf (alist-get 'worktree/current (cdr tab)) new-tree)))
                            (tab-bar-tabs-set tabs frame)))
                        (pcase-dolist (`(,buffer ,file ,directory)
                                       (if move buffers (project/operation/buffer-paths-in tree)))
                          (with-current-buffer buffer
                            (when directory
                              (setq default-directory
                                    (if new-tree
                                        (file-name-as-directory
                                         (project/path/rebase directory tree new-tree))
                                      parent)))
                            (if new-tree
                                (progn
                                  (when file
                                    (set-visited-file-name (project/path/rebase file tree new-tree) t t))
                                  (when (derived-mode-p 'dired-mode)
                                    (setq dired-directory default-directory)
                                    (revert-buffer)))
                              (when (or file (not buffer-file-name))
                                (unless (and (not (buffer-modified-p))
                                             (kill-buffer buffer))
                                  (message "Worktree %s removed but buffer %s remains"
                                           tree (buffer-name buffer)))))))
                        (dolist (root remembered)
                          (project/index/forget-root root))
                        (when (and new-tree remembered)
                          (project/index/remember-root new-tree)))
                      (push tree completed))
                    (unless move
                      (advice-remove 'basic-save-buffer prevent-save))))
              ((error quit)
               (user-error "Completed: %s. Failed: %s (%s%s). Unattempted: %s"
                           (or (reverse completed) "none") tree
                           (if applied (concat applied ". ") "") (error-message-string err)
                           (or (mapcar #'cadr plans) "none"))))))
        (message "%s: %d worktree(s)" operation (length completed))))))
```


### `worktree/move`

[Current definition](../../../../common/config/.config/emacs/init.el#L3389)

**Before**

```elisp
(defun worktree/move (&optional targets)
  "Move existing selected worktrees, retaining their branches."
  (interactive)
  (worktree/confirm-and-apply targets t))
```

**After**

```elisp
(defun worktree/move (&optional targets)
  "Move existing selected worktrees, retaining their branches."
  (interactive)
  (project/git/drive (worktree/confirm-and-apply targets t)))
```


### `worktree/delete`

[Current definition](../../../../common/config/.config/emacs/init.el#L3394)

**Before**

```elisp
(defun worktree/delete (&optional targets)
  "Remove existing selected worktrees, retaining their branches and notes."
  (interactive)
  (worktree/confirm-and-apply targets nil))
```

**After**

```elisp
(defun worktree/delete (&optional targets)
  "Remove existing selected worktrees, retaining their branches and notes."
  (interactive)
  (project/git/drive (worktree/confirm-and-apply targets nil)))
```


## Complete audited call-site index

| Source call | Function | Proposed execution |
|---|---|---|
| [1150](../../../../common/config/.config/emacs/init.el#L1150) | `project/attachment/require-checkout` | Sync |
| [1169](../../../../common/config/.config/emacs/init.el#L1169) | `project/location/require-managed` | Sync |
| [1216](../../../../common/config/.config/emacs/init.el#L1216) | `worktree/check` | Sync |
| [1218](../../../../common/config/.config/emacs/init.el#L1218) | `worktree/check` | Sync |
| [1226](../../../../common/config/.config/emacs/init.el#L1226) | `worktree/git/registered-paths` | Sync |
| [1459](../../../../common/config/.config/emacs/init.el#L1459) | `worktree/require-current` | Sync |
| [1813](../../../../common/config/.config/emacs/init.el#L1813) | `worktree/read-start-commit` | Sync |
| [1821](../../../../common/config/.config/emacs/init.el#L1821) | `worktree/read-start-commit` | Sync |
| [1947](../../../../common/config/.config/emacs/init.el#L1947) | `project/setup/watch` | Sync |
| [2366](../../../../common/config/.config/emacs/init.el#L2366) | `worktree/repair-after-move` | Sync |
| [2500](../../../../common/config/.config/emacs/init.el#L2500) | `worktree/check-clean-checkout` | Async |
| [2502](../../../../common/config/.config/emacs/init.el#L2502) | `worktree/check-clean-checkout` | Async |
| [2516](../../../../common/config/.config/emacs/init.el#L2516) | `worktree/check-clean-checkout` | Sync |
| [2524](../../../../common/config/.config/emacs/init.el#L2524) | `worktree/check-clean-checkout` | Async |
| [2525](../../../../common/config/.config/emacs/init.el#L2525) | `worktree/check-clean-checkout` | Async |
| [2600](../../../../common/config/.config/emacs/init.el#L2600) | `project/operation/preflight` | Sync |
| [2607](../../../../common/config/.config/emacs/init.el#L2607) | `project/operation/preflight` | Sync |
| [2609](../../../../common/config/.config/emacs/init.el#L2609) | `project/operation/preflight` | Sync |
| [2627](../../../../common/config/.config/emacs/init.el#L2627) | `project/operation/preflight` | Async |
| [3216](../../../../common/config/.config/emacs/init.el#L3216) | `worktree/create` | Sync |
| [3222](../../../../common/config/.config/emacs/init.el#L3222) | `worktree/create` | Sync |
| [3259](../../../../common/config/.config/emacs/init.el#L3259) | `worktree/create` | Async |
| [3261](../../../../common/config/.config/emacs/init.el#L3261) | `worktree/create` | Async |
| [3263](../../../../common/config/.config/emacs/init.el#L3263) | `worktree/create` | Sync |
| [3267](../../../../common/config/.config/emacs/init.el#L3267) | `worktree/create` | Sync |
| [3270](../../../../common/config/.config/emacs/init.el#L3270) | `worktree/create` | Async |
| [3346](../../../../common/config/.config/emacs/init.el#L3346) | `worktree/confirm-and-apply` | Sync move, async remove |
| [3408](../../../../common/config/.config/emacs/init.el#L3408) | `worktree/copy-identifier` | Sync |
| [3413](../../../../common/config/.config/emacs/init.el#L3413) | `worktree/copy-identifier` | Sync |
| [1561](../../../../common/config/.config/emacs/init.el#L1561) | `project/local-origin` | Direct sync origin lookup |

## Full metadata definitions

These complete forms cover the rest of the audited call sites and the direct local origin lookup.

### `project/attachment/require-checkout`

[Current definition](../../../../common/config/.config/emacs/init.el#L1138)

**Before and after**

```elisp
(defun project/attachment/require-checkout (checkout)
  "Return the exact Git top-level directory at CHECKOUT."
  (unless (file-accessible-directory-p checkout)
    (user-error "Checkout is inaccessible: %s" checkout))
  (let ((git (expand-file-name ".git" checkout)))
    (when (and (file-exists-p git)
               (not (if (file-directory-p git)
                        (file-accessible-directory-p git)
                      (file-readable-p git))))
      (user-error "Permission denied accessing Git metadata: %s" git)))
  (let ((root (concat (file-remote-p checkout)
                      (string-remove-suffix "\n"
                                            (project/git/run checkout "rev-parse" "--show-toplevel")))))
    (unless (file-equal-p checkout root)
      (user-error "Select the Git checkout root: %s" root))
    (file-name-as-directory root)))
```


### `project/location/require-managed`

[Current definition](../../../../common/config/.config/emacs/init.el#L1161)

**Before and after**

```elisp
(defun project/location/require-managed (path)
  "Return PATH if it contains a managed .bare repository."
  (let ((bare (expand-file-name ".bare" path)))
    (when (and (file-directory-p bare) (not (file-accessible-directory-p bare)))
      (user-error "Permission denied accessing Git metadata: %s" bare))
    (unless (and (file-directory-p bare)
                 (not (file-symlink-p bare))
                 (equal "true" (string-trim
                                (project/git/run path "--git-dir=.bare"
                                                "rev-parse" "--is-bare-repository"))))
      (user-error "No managed bare repository in %s" path))
    path))
```


### `worktree/check`

[Current definition](../../../../common/config/.config/emacs/init.el#L1211)

**Before and after**

```elisp
(defun worktree/check (tree repository)
  "Return the registered TREE if the actual checkout belongs to REPOSITORY."
  (let ((remote (file-remote-p tree)))
    (unless (and (file-accessible-directory-p tree)
                 (file-equal-p tree (concat remote (string-remove-suffix "\n"
                                                    (project/git/run tree "rev-parse" "--show-toplevel"))))
                 (file-equal-p repository (concat remote (string-remove-suffix "\n"
                                                          (project/git/run tree "rev-parse" "--path-format=absolute"
                                                                           "--git-common-dir")))))
      (user-error "Registered checkout %s is inaccessible or does not belong to %s" tree repository)))
  tree)
```


### `worktree/git/registered-paths`

[Current definition](../../../../common/config/.config/emacs/init.el#L1223)

**Before and after**

```elisp
(defun worktree/git/registered-paths (directory &rest options)
  "Read all registered non-bare worktrees in DIRECTORY with Git OPTIONS."
  (let ((remote (file-remote-p directory))
        (output (apply #'project/git/run directory
                       (append options '("worktree" "list" "--porcelain" "-z")))))
    (cl-loop for entry in (split-string output "\0\0" t)
             for fields = (split-string entry "\0" t)
             for path = (string-remove-prefix "worktree " (car fields))
             unless (member "bare" (cdr fields))
             collect (file-name-as-directory (file-truename (concat remote path))))))
```


### `worktree/require-current`

[Current definition](../../../../common/config/.config/emacs/init.el#L1445)

**Before and after**

```elisp
(defun worktree/require-current (&optional container)
  "Return or select a usable checkout for CONTAINER or the active project."
  (let* ((container (or container (project/context/resolve)))
         (current (worktree/current))
         (location (project/location-for-context container))
         (directory (or (nth 2 location) container)))
    (if (equal (nth 1 location) "checkout")
        (let* ((checkout (project/attachment/require-checkout directory))
               (target
                (when (and current (member current (worktree/git/registered-paths checkout)))
                  (ignore-error user-error
                    (worktree/check
                     current (concat (file-remote-p checkout)
                                     (string-remove-suffix
                                      "\n" (project/git/run checkout "rev-parse" "--path-format=absolute"
                                                             "--git-common-dir"))))))))
          (project/context/set container target location)
          (or target checkout))
      (let ((worktrees (worktree/project/registered-paths directory))
            (repository (expand-file-name ".bare" directory)))
        (unless (and (member current worktrees)
                     (ignore-error user-error (worktree/check current repository)))
          (let ((usable (seq-filter (lambda (tree)
                                      (ignore-error user-error (worktree/check tree repository)))
                                    worktrees)))
            (unless usable
              (user-error "A usable worktree is required for %s" directory))
            (setq current
                  (worktree/check (picker/worktree/read usable container location) repository))))
        (project/context/set container current location)
        current))))
```


### `project/local-origin`

[Current definition](../../../../common/config/.config/emacs/init.el#L1547)

**Before and after**

```elisp
(defun project/local-origin (container)
  "Return the raw local Git origin for CONTAINER, if configured."
  (let ((local (assoc "Local" (project/locations container))))
    (cl-loop for (kind path) in (list (cond
                                       ((project/local-project-p container) (list "managed" container))
                                       ((and (file-exists-p (expand-file-name ".git" container))
                                             (ignore-error user-error
                                               (project/attachment/require-checkout container)))
                                        (list "checkout" container)))
                                     (cdr local))
             for origin =
             (when (and path (not (file-remote-p path)) (file-accessible-directory-p path))
               (let ((default-directory path))
                 (with-temp-buffer
                   (when (eq 0 (apply #'process-file "git" nil t nil
                                      (append (when (equal kind "managed") '("--git-dir=.bare"))
                                              '("config" "--local" "--get" "remote.origin.url"))))
                     (string-remove-suffix "\n" (buffer-string))))))
             when origin return origin)))
```


### `project/setup/watch`

[Current definition](../../../../common/config/.config/emacs/init.el#L1880)

**Before and after**

```elisp
(defun project/setup/watch (container entry terminal origin view tab)
  "Register completed setup and offer a checkout when its project view is current."
  (when-let ((timer (cdr (assoc container project/setup/pending))))
    (cancel-timer timer))
  (let (timer busy target checkout-deadline)
    (setq timer
          (run-at-time
           0.2 0.3
           (lambda ()
             (unless busy
               (setq busy t)
               (unwind-protect
                   (unless
                       (condition-case err
                           (let* ((status (project/setup/status container))
                                  (name (plist-get entry :name))
                                  (attached (and (buffer-live-p terminal)
                                                 (process-live-p (get-buffer-process terminal))))
                                  (visible (and (window-live-p origin)
                                                (eq (window-frame origin) (selected-frame))
                                                (eq tab (tab/current-property 'tab/identity))
                                                (eq (window-buffer origin) view)
                                                (memq (window-buffer
                                                       (or (minibuffer-selected-window) (selected-window)))
                                                      (list view terminal)))))
                             (when (equal status "prepared")
                               (project/code/require-container container)
                               (project/notes/scaffold container)
                               (let ((project-prune-zombie-projects nil)
                                     (stored (abbreviate-file-name container)))
                                 (unless (seq-some (lambda (root) (equal container (expand-file-name root)))
                                                   (project/index/remembered-roots))
                                   (condition-case err
                                       (project-remember-project (cons 'my/project container))
                                     ((error quit)
                                      ;; Stock adds the runtime entry before writing the index.
                                      (let ((inhibit-quit t))
                                        (when (member stored (project/index/remembered-roots))
                                          (ignore-errors (project-forget-project stored))))
                                      (signal (car err) (cdr err))))
                                   (unless (member stored (project/index/remembered-roots))
                                     (user-error "Stock project.el did not remember %s" container))))
                               (project/setup/write-status container "checkout-pending")
                               (setq status "checkout-pending")
                               (term/zmx/project-setup-report
                                name container (format "Registered project at %s" container)))
                             (pcase status
                               ((or "pending" "preparing" "checking-out")
                                (or attached (term/zmx/running-project-shell entry)
                                    (user-error "Setup shell ended")))
                               ("checkout-pending"
                                (cond
                                 (target
                                  (unless (< (float-time) checkout-deadline)
                                    (user-error "Git checkout did not start"))
                                  t)
                                 ((seq-some
                                   (lambda (tree)
                                     (ignore-error user-error
                                       (worktree/check tree (expand-file-name ".bare" container))))
                                   (worktree/project/registered-paths container))
                                  (project/setup/write-status container "complete")
                                  nil)
                                 ((and visible (active-minibuffer-window)) t)
                                 ((and visible attached)
                                  (let* ((branches
                                          (split-string
                                           (project/git/run container "--git-dir=.bare" "for-each-ref"
                                                            "--format=%(refname:strip=2)" "refs/heads")
                                           "\n" t))
                                         (skip "Skip initial checkout")
                                         (choice (completing-read
                                                  "Initial checkout: "
                                                  (cons skip (or branches '("Create an orphan branch")))
                                                  nil t))
                                         (branch (unless (equal choice skip)
                                                   (if branches choice
                                                     (read-string "Initial branch: " "main")))))
                                    (if branch
                                        (let* ((directory (subst-char-in-string ?/ ?- branch))
                                               (path (expand-file-name (concat "./" directory) container))
                                               (bash (or (executable-find "bash")
                                                         (user-error "Bash is required for project setup"))))
                                          (unless (and (project/valid-name-p directory)
                                                       (not (project/path/entry-exists-p path)))
                                            (user-error "Worktree path is unavailable: %s" path))
                                          (setq target (file-name-as-directory path))
                                          (setq checkout-deadline (+ (float-time) 15))
                                          (project/setup/send
                                           terminal
                                           (list bash "-c" "source \"$0\" && project_setup_checkout \"$@\""
                                                 (expand-file-name "project-setup.bash" config/directory)
                                                 container path branch (if branches "0" "1"))
                                           target))
                                      (project/setup/write-status container "complete"))
                                    t))
                                 (t
                                  (message "Project registered. Use SPC p c to choose an initial checkout")
                                  nil)))
                               ((guard (and (equal status "complete")
                                            visible (active-minibuffer-window))) t)
                               ("complete"
                                (when (and (buffer-live-p terminal) target)
                                  (with-current-buffer terminal
                                    (setq default-directory target)))
                                (when visible
                                  (select-window origin)
                                  (if target
                                      (worktree/show container
                                                     (worktree/check target (expand-file-name ".bare" container)))
                                    (project/open-overview container)))
                                nil)
                               ("prepare-failed" (user-error "Git repository setup failed"))
                               ("checkout-failed" (user-error "Git worktree add failed"))))
                         (quit
                          (message "Use SPC p c to resume project setup")
                          nil)
                         (error
                          (term/zmx/project-setup-report
                           (plist-get entry :name) container
                           (format "%s. Use SPC p c to resume project setup" (error-message-string err)))
                          nil))
                     (cancel-timer timer)
                     (setq project/setup/pending (assoc-delete-all container project/setup/pending)))
                 (setq busy nil))))))
    (setf (alist-get container project/setup/pending nil nil #'equal) timer)))
```


### `worktree/repair-after-move`

[Current definition](../../../../common/config/.config/emacs/init.el#L2360)

**Before and after**

```elisp
(defun worktree/repair-after-move (code worktrees)
  "Repair Git paths in CODE and verify exactly WORKTREES are registered."
  (let* ((parent (file-name-directory (directory-file-name code)))
         (repository (expand-file-name ".bare" code))
         (argument (concat "--git-dir=" repository)))
    (when worktrees
      (apply #'project/git/run parent argument "worktree" "repair" worktrees))
    (unless (equal (sort (mapcar #'file-truename worktrees) #'string<)
                   (sort (mapcar #'file-truename (worktree/git/registered-paths parent argument)) #'string<))
      (error "Git registrations do not match the worktrees under %s" code))
    (dolist (tree worktrees)
      (worktree/check tree repository))))
```


### `worktree/copy-identifier`

[Current definition](../../../../common/config/.config/emacs/init.el#L3399)

**Before and after**

```elisp
(defun worktree/copy-identifier (&optional targets field)
  "Copy the path or branch FIELD of TARGETS or the current worktree."
  (interactive)
  (let ((field (collect/read-copy-field field "Worktree field: " '("Path" "Branch" "Branch ref"))))
    (collect/copy-strings
     (cl-loop for (container tree location) in (worktree/resolve-targets targets t)
              do (worktree/require-registered (or (nth 2 location) container) tree)
              collect
              (if (member field '("Branch" "Branch ref"))
                  (let ((ref (string-trim-right (project/git/run tree "symbolic-ref" "HEAD") "\n")))
                    (unless (string-prefix-p "refs/heads/" ref)
                      (user-error "No attached branch in %s" tree))
                    (if (equal field "Branch")
                        (string-remove-prefix "refs/heads/" ref)
                      (project/git/run tree "show-ref" "--verify" "--quiet" ref)
                      ref))
                tree)))))
```


## Worktree usage documentation

[Current README](../../../../README.md#L125)

**Before**

```markdown
To create a worktree later, use `SPC W c`. Leave the project shell at an empty
prompt while the command runs. Repositories with a remote fetch in that shell.
For the first worktree, you can check out an existing branch or create a new
one. Use `SPC q d` to stop a zmx session.
```

**After**

```markdown
Use `SPC W c` to create a worktree from stored branch refs. Press `C-c C-r`
in the branch picker to fetch in the project shell and return to the picker.
When Git finishes creating the checkout, Emacs opens it if the invoking
project view is still current. Use `SPC q d` to stop a zmx session.
```

## Validation of this proposal

- Batch Emacs parsed the complete Lisp definitions and loaded the combined proposal. A subprocess probe verified status and output delivery, including a nonzero Git result returned into the existing error path.
- Local fixtures exercised populated worktree creation in a managed bare repository and an attached checkout. A simulated picker refresh preserved the selected stage and typed input.
- A real local Git fixture exercised the copied-index check for a hidden modification. A separate simulated project-deletion fixture exercised the two passes, save detection, changed worktree registrations, and cleanup.
- Two real asynchronous Git commands completed with a simulated active minibuffer. Confirmation waited through nested minibuffer exits and ran once after the outer prompt closed.
- Integrated GUI interaction and live SSH or Ghostel behavior remain unverified.

## Execution history

Current classification is `planned`. Phase 1 and Phase 2 are pending. No implementation or validation commits exist. The checks above exercised draft definitions against revision `a8be26f`.
