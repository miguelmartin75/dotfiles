;;; my-projects.el --- Managed Git projects and Org notes -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'project)
(require 'seq)
(require 'subr-x)
(require 'tab-bar)

(defvar embark-around-action-hooks)
(defvar embark-candidate-collectors)
(defvar embark-confirm-act-all)
(defvar embark-general-map)
(defvar embark-keymap-alist)
(defvar embark-multitarget-actions)
(defvar project-prune-zombie-projects)
(defvar term-sessions-current-name)

(declare-function consult-ripgrep "consult" (&optional dir initial))
(declare-function my/call-with-native-completion "my-completion-stack" (function &rest arguments))
(declare-function embark-act-all "embark")
(declare-function embark-embark-collect-candidates "embark")
(declare-function embark-selected-candidates "embark")

(defgroup my/projects nil
  "Scoped projects and their separately stored notes."
  :group 'project)

(defcustom my/project-roots
  '(("shared" "~/projects/shared/" "~/morg/shared/projects/")
    ("private" "~/projects/private/" "~/morg/private/projects/"))
  "Alist of scope names, each followed by its code and notes roots."
  :type '(repeat (list (string :tag "Scope")
                       (directory :tag "Code root")
                       (directory :tag "Notes root"))))

(defcustom my/project-archive-roots
  '(("shared" "~/projects/archive/shared/" "~/morg/shared/archive/projects/")
    ("private" "~/projects/archive/private/" "~/morg/private/archive/projects/"))
  "Alist of scope names, each followed by its archived code and notes roots."
  :type '(repeat (list (string :tag "Scope")
                       (directory :tag "Code root")
                       (directory :tag "Notes root"))))

(defun my/project-name-p (name)
  "Return non-nil if NAME is a single project directory name."
  (and (not (member name '("" "." "..")))
       (not (string-prefix-p "~" name))
       (not (string-match-p "[/\n\r\0]" name))))

(defun my/project-path-under-p (path directory)
  "Return non-nil if PATH resolves to or under DIRECTORY, even when missing."
  (let* ((root (file-name-as-directory (file-truename directory)))
         (existing (locate-dominating-file root #'file-directory-p)))
    (string-prefix-p root (file-name-as-directory (file-truename path))
                     (and existing (file-name-case-insensitive-p existing)))))

(defun my/project-separate-roots-p (entry)
  "Return non-nil when ENTRY's directories are disjoint from all other roots."
  (let ((others (cl-loop for other in (append my/project-roots my/project-archive-roots)
                         unless (eq entry other) append (cdr other))))
    (cl-loop for (root . rest) on (cdr entry)
             always (and (not (file-remote-p root))
                         (cl-loop for other in (append rest others)
                                  never (or (file-remote-p other)
                                            (my/project-path-under-p root other)
                                            (my/project-path-under-p other root)))))))

(defun my/project-paths (container)
  "Return (SCOPE NAME CODE NOTES) for scoped CONTAINER, or nil.
CODE and NOTES are absolute directory names. A path need not exist."
  (when (and (stringp container) (file-name-absolute-p container)
             (not (file-remote-p container)))
    (let* ((path (directory-file-name (expand-file-name container)))
           (parent (file-name-directory path))
           (name (file-name-nondirectory path)))
      (cl-loop
       for entry in my/project-roots
       for (scope code-root notes-root) = entry
       for code-directory = (file-name-as-directory (expand-file-name code-root))
       for canonical-root = (file-name-as-directory (file-truename code-directory))
       when (and (my/project-name-p name)
                 (or (member parent (list code-directory canonical-root))
                     (file-equal-p parent canonical-root))
                 (not (file-symlink-p path))
                 (my/project-separate-roots-p entry))
       return
       (let* ((store (if (file-directory-p path) canonical-root (file-truename notes-root)))
              (existing (expand-file-name (concat "./" name) store))
              ;; Preserve the directory entry's spelling across independent stores.
              (name (if (file-name-case-insensitive-p existing)
                        (let ((completion-ignore-case t))
                          (or (assoc-string name (mapcar #'directory-file-name
                                                         (file-name-all-completions name store)) t)
                              name))
                      name)))
         (list scope name
               (file-name-as-directory (expand-file-name (concat "./" name) canonical-root))
               (file-name-as-directory
                (expand-file-name (concat "./" name) (file-truename notes-root)))))))))

(defun my/project-valid-notes (container)
  "Return CONTAINER's notes directory, rejecting aliases and scope escapes."
  (let ((notes (nth 3 (my/project-paths container))))
    (unless (and notes
                 (equal (file-truename (directory-file-name notes))
                        (directory-file-name notes))
                 (or (not (file-exists-p (directory-file-name notes)))
                     (file-directory-p notes)))
      (user-error "Invalid project notes directory for %s" container))
    notes))

(defun my/project-git (directory &rest arguments)
  "Run Git in DIRECTORY with ARGUMENTS and return its output."
  (let ((default-directory (file-name-as-directory directory)))
    (with-temp-buffer
      (let ((status (apply #'process-file "git" nil '(t t) nil arguments))
            (output (buffer-string)))
        (unless (eq status 0)
          (user-error "Git %s failed in %s (%s): %s"
                      (car arguments) directory status (string-trim output)))
        output))))

(defun my/project-valid-code (container)
  "Return the managed bare repository's conventional CONTAINER or signal."
  (let* ((code (nth 2 (my/project-paths container)))
         (bare (and code (expand-file-name ".bare" code))))
    (unless (and bare (file-directory-p bare)
                 (not (file-symlink-p bare))
                 (equal "true" (string-trim
                                (my/project-git code (concat "--git-dir=" bare)
                                                "rev-parse" "--is-bare-repository"))))
      (user-error "No managed bare repository in %s" container))
    code))

(defun my/project-find-container (directory)
  "Recognize a managed code container only when DIRECTORY is its root."
  (when-let* ((code (condition-case nil
                       (my/project-valid-code directory)
                     ((file-error user-error) nil))))
    (cons 'my/project code)))

(cl-defmethod project-root ((project (head my/project)))
  (cdr project))

(add-hook 'project-find-functions #'my/project-find-container)

(defun my/project-known-roots ()
  "Return the complete stock remembered roots without pruning missing entries."
  (let ((project-prune-zombie-projects nil))
    (project-known-project-roots)))

(defun my/project-known ()
  "Return exact stored roots for valid managed containers."
  (let (seen)
    (cl-loop for root in (my/project-known-roots)
             for code = (cdr (my/project-find-container root))
             when (and code (not (member code seen)))
             collect root and do (push code seen))))

(defun my/project-remember-root (root)
  "Remember ROOT through stock project.el without pruning other entries.
ROOT can also be a worktree root found by the stock VC backend."
  (let ((project-prune-zombie-projects nil)
        (project (project-current nil root)))
    (unless project
      (user-error "No project at %s" root))
    (project-remember-project project)))

(defun my/project-forget-root (root)
  "Forget exact stored ROOT through stock project.el without pruning."
  (let ((project-prune-zombie-projects nil))
    (project-forget-project root)))

(defun my/project-check-worktree (tree repository)
  "Return the registered TREE if the actual checkout belongs to REPOSITORY."
  (unless (and (file-accessible-directory-p tree)
               (file-equal-p tree (string-remove-suffix "\n"
                                   (my/project-git tree "rev-parse" "--show-toplevel")))
               (file-equal-p repository (string-remove-suffix "\n"
                                         (my/project-git tree "rev-parse" "--path-format=absolute"
                                                         "--git-common-dir"))))
    (user-error "Registered checkout %s is inaccessible or does not belong to %s" tree repository))
  tree)

(defun my/project-git-worktrees (directory &rest options)
  "Read all registered non-bare worktrees in DIRECTORY with Git OPTIONS."
  (let ((output (apply #'my/project-git directory
                       (append options '("worktree" "list" "--porcelain" "-z")))))
    (cl-loop for entry in (split-string output "\0\0" t)
             for fields = (split-string entry "\0" t)
             for path = (string-remove-prefix "worktree " (car fields))
             unless (member "bare" (cdr fields))
             collect (file-name-as-directory (file-truename path)))))

(defun my/project-worktrees (container)
  "Return all registered non-bare worktree paths of CONTAINER."
  (my/project-git-worktrees (my/project-valid-code container) "--git-dir=.bare"))

(defun my/project-enclosing-worktree (container path)
  "Find the deepest live registered checkout of CONTAINER containing PATH."
  (let ((repository (expand-file-name ".bare" container)))
    (seq-find (lambda (tree)
                (and (my/project-path-under-p path tree)
                     (ignore-error user-error (my/project-check-worktree tree repository))))
              (seq-sort-by #'length #'> (my/project-worktrees container)))))

(defun my/tab-current-property (property)
  "Return PROPERTY from the current tab's public property alist."
  (let (result)
    (dolist (tab (tab-bar-tabs))
      (when (eq (car tab) 'current-tab)
        (setq result (alist-get property (cdr tab)))))
    result))

(defun my/tab-set-current-property (property value)
  "Set current tab PROPERTY to VALUE, removing it when VALUE is nil."
  (let (tabs)
    (dolist (tab (tab-bar-tabs))
      (if (eq (car tab) 'current-tab)
          (let ((properties (assq-delete-all property (copy-sequence (cdr tab)))))
            (when value
              (push (cons property value) properties))
            (push (cons 'current-tab properties) tabs))
        (push tab tabs)))
    (tab-bar-tabs-set (nreverse tabs))
    value))

(defun my/project-set-context (container worktree)
  "Set the current tab's CONTAINER and optional WORKTREE."
  (my/tab-set-current-property 'my/project-container container)
  (my/tab-set-current-property 'my/project-worktree worktree))

(defun my/project-worktree ()
  "Return the selected worktree of the current tab."
  (my/tab-current-property 'my/project-worktree))

(defun my/project-location (path)
  "Resolve PATH to a list (CONTAINER WORKTREE), or nil outside managed paths.
Notes can identify their project even if its code container is missing."
  (when (and path (not (file-remote-p path)))
    (let ((absolute (expand-file-name path)))
      (catch 'located
        (dolist (scope my/project-roots)
          (dolist (configured (cdr scope))
            (let* ((notes-p (equal configured (nth 2 scope)))
                   (roots (list (expand-file-name configured) (file-truename configured)))
                   (parent (seq-find (lambda (root)
                                       (string-prefix-p root absolute (file-name-case-insensitive-p root)))
                                     (mapcar #'file-name-as-directory roots)))
                   (relative (and parent (substring absolute (length parent))))
                   (name (and relative (car (split-string relative "/" t))))
                   (container (and name (expand-file-name (concat "./" name) (cadr scope)))))
              (when-let* ((paths (my/project-paths container)))
                (let ((code (nth 2 paths))
                      (notes (nth 3 paths)))
                  (cond
                   ((and notes-p
                         (equal notes (file-name-as-directory (file-truename notes)))
                         (my/project-path-under-p absolute notes)
                         (or (let ((overview (expand-file-name "project.org" notes)))
                               (and (file-regular-p overview)
                                    (my/project-path-under-p overview notes)))
                             (my/project-find-container code)
                             (and (not (file-exists-p (expand-file-name "index.org" notes)))
                                  (or (file-directory-p (expand-file-name "notes" notes))
                                      (file-directory-p (expand-file-name "archived-notes" notes))))))
                    (throw 'located (list code nil)))
                   ((and (not notes-p)
                         (my/project-path-under-p absolute code)
                         (my/project-find-container code))
                    (if (equal (file-name-as-directory relative) (file-name-as-directory name))
                        (throw 'located (list code nil))
                      (throw 'located (list code (my/project-enclosing-worktree code absolute)))))))))))))))

(defun my/project-select (category prompt candidates)
  "Select one typed CANDIDATES entry using PROMPT and return its identity.
CANDIDATES maps unique display labels to real identities."
  (unless candidates
    (user-error "No candidates for %s" (string-trim-right prompt "[: ]+")))
  (let* ((completion-ignore-case nil)
         (choices (mapcar (lambda (candidate)
                            (propertize (car candidate) 'my/project-identity (cdr candidate)))
                          candidates))
         (table (lambda (input predicate action)
                  (if (eq action 'metadata)
                      (list 'metadata (cons 'category category))
                    (complete-with-action action choices input predicate))))
         (label (completing-read prompt table nil t)))
    (or (cdr (assoc-string label candidates))
        (user-error "No target selected"))))

(defun my/project-targets (targets)
  "Resolve Embark candidate identities or use directly supplied TARGETS."
  (mapcar (lambda (target)
            (if (and (stringp target) (not (string-empty-p target)))
                (or (get-text-property 0 'my/project-identity target) target)
              target))
          (ensure-list targets)))

(defun my/project-register-actions (category map &rest commands)
  "Register typed Embark CATEGORY with keymap symbol MAP and aggregate COMMANDS."
  (with-eval-after-load 'embark
    (set-keymap-parent (symbol-value map) embark-general-map)
    (setf (alist-get category embark-keymap-alist) (list map))
    (dolist (command commands)
      (add-to-list 'embark-multitarget-actions command))))

(defun my/project-act-all (&optional argument)
  "Run Embark's aggregate action on an explicitly marked managed selection."
  (interactive "P")
  (let ((selection (embark-selected-candidates)))
    (unless (cdr selection)
      (user-error "Mark targets first with m in an Embark Collect buffer"))
    (let ((embark-confirm-act-all nil)
          (embark-candidate-collectors
           (list (lambda ()
                   (cons (car selection)
                         (mapcar
                          (lambda (entry)
                            (if (consp entry)
                                (cons (propertize (car entry) 'my/project-explicit-selection t)
                                      (cdr entry))
                              (propertize entry 'my/project-explicit-selection t)))
                          (cdr selection)))))))
      (embark-act-all argument))))

(defun my/project-explicit-selection-p (targets)
  "Return non-nil if all TARGETS came through the managed marked dispatcher."
  (and targets
       (seq-every-p (lambda (target)
                      (and (stringp target)
                           (get-text-property 0 'my/project-explicit-selection target)))
                    (ensure-list targets))))

(defun my/project-managed-category-p (category)
  "Return non-nil if CATEGORY belongs to the managed workflow."
  (memq category '(my/project my/project-existing my/project-archived
                   my/project-note my/project-archived-note
                   my/project-task my/project-archived-task)))

(cl-defun my/project-guard-act-all (&rest args &key type run &allow-other-keys)
  "Require marks when the Embark action menu dispatches A for a managed TYPE."
  (if (my/project-managed-category-p type)
      (my/project-act-all)
    (apply run args)))

(defvar-keymap my/project-collect-mode-map
  "A" #'my/project-act-all)

(define-minor-mode my/project-collect-mode
  "Require explicit marks for managed targets in Embark Collect."
  :keymap my/project-collect-mode-map)

(defun my/project-collect-setup ()
  "Enable the guarded A key for managed Embark collections."
  (when (my/project-managed-category-p (car (embark-embark-collect-candidates)))
    (my/project-collect-mode 1)))

(with-eval-after-load 'embark
  (add-hook 'embark-collect-mode-hook #'my/project-collect-setup)
  (add-to-list 'embark-around-action-hooks
               '(embark-act-all my/project-guard-act-all)))

(defun my/project-labels (roots)
  "Make scope/name labels for validated project ROOTS."
  (mapcar (lambda (root)
            (let ((paths (my/project-paths root)))
              (cons (concat (car paths) "/" (cadr paths)) root)))
          roots))

(defun my/project-read-scope (&optional both)
  "Read a configured scope. Allow the choice of both when BOTH is non-nil."
  (let ((scopes (mapcar #'car my/project-roots)))
    (completing-read "Scope: " (if both (append scopes '("both")) scopes) nil t)))

(defun my/project-context (&optional no-prompt no-update)
  "Return the active project's code container.
Resolve the current buffer's managed path first. If no project is active,
ask for an indexed project unless NO-PROMPT is non-nil.
With NO-UPDATE, defer tab changes until the caller completes its operation."
  (let* ((selected (my/tab-current-property 'my/project-container))
         (worktree (my/project-worktree))
         (location (unless (equal (bound-and-true-p term-sessions-current-name) "projects-index")
                     (my/project-location (or buffer-file-name default-directory))))
         (container (car location)))
    (cond
     ((and container (not no-update))
      (my/project-set-context container
                              (or (cadr location)
                                  (and (equal selected container) worktree))))
     (container)
     (selected (setq container selected))
     ((not no-prompt)
      (setq container
            (my/project-valid-code
             (my/project-select 'my/project "Project: "
                                (my/project-labels (my/project-known)))))
      (unless no-update
        (my/project-set-context container nil))))
    container))

(defun my/project-read-worktree (worktrees)
  "Select one registered directory from WORKTREES."
  (my/project-select 'my/project-worktree "Worktree: "
                     (mapcar (lambda (tree) (cons (abbreviate-file-name tree) tree))
                             worktrees)))

(defun my/project-require-worktree ()
  "Return or select a usable worktree for the active managed project."
  (let* ((container (my/project-context))
         (worktrees (my/project-worktrees container))
         (repository (expand-file-name ".bare" container))
         (current (my/project-worktree)))
    (unless (and (member current worktrees)
                 (ignore-error user-error (my/project-check-worktree current repository)))
      (let ((usable (seq-filter (lambda (tree)
                                  (ignore-error user-error (my/project-check-worktree tree repository)))
                                worktrees)))
        (unless usable
          (user-error "A usable worktree is required for %s" container))
        (setq current (my/project-check-worktree (my/project-read-worktree usable) repository))))
    (my/project-set-context container current)
    current))

(defun my/project-command-directory ()
  "Return the required managed worktree, or cwd in an unmanaged context."
  (if (my/project-context t)
      (my/project-require-worktree)
    default-directory))

(defun my/project-show-worktree (container target &optional preserve)
  "Show TARGET in the current pane and commit CONTAINER context.
With PRESERVE, visit the source file's counterpart and numeric position."
  (my/project-check-worktree target (expand-file-name ".bare" container))
  (let* ((file (and preserve buffer-file-name))
         (root (and file (my/project-enclosing-worktree container file)))
         (relative (and root (file-relative-name
                              (if (string-prefix-p root (expand-file-name file)) file
                                (file-truename file))
                              root)))
         (counterpart (and relative (expand-file-name (concat "./" relative) target)))
         (line (and relative (line-number-at-pos nil t)))
         (column (and relative (current-column))))
    (cond
     ((and counterpart (file-regular-p counterpart)
           (my/project-path-under-p counterpart target))
      (switch-to-buffer (find-file-noselect counterpart))
      (widen)
      (goto-char (point-min))
      (forward-line (1- line))
      (move-to-column column))
     (t
      (switch-to-buffer (dired-noselect target))
      (when relative
        (message "No counterpart for %s in %s" relative target))))
    (my/project-set-context container target)))

(defun my/project-open (&optional root new-tab)
  "Select an indexed project ROOT and open it in this pane or a NEW-TAB."
  (interactive)
  (let* ((container (my/project-valid-code
                     (or root (my/project-select 'my/project "Open project: "
                                                 (my/project-labels (my/project-known))))))
         (repository (expand-file-name ".bare" container))
         (worktrees (seq-filter (lambda (tree)
                                  (ignore-error user-error (my/project-check-worktree tree repository)))
                                (my/project-worktrees container)))
         (target (and worktrees (my/project-read-worktree worktrees)))
         (buffer
          (if target
              (dired-noselect (my/project-check-worktree target repository))
            (let* ((notes (my/project-valid-notes container))
                   (overview (expand-file-name "project.org" notes)))
              (if (and (file-regular-p overview) (my/project-path-under-p overview notes))
                  (find-file-noselect overview)
                (dired-noselect container))))))
    (when new-tab
      (let ((tab-bar-new-tab-choice "*scratch*"))
        (tab-bar-new-tab)))
    (switch-to-buffer buffer)
    (my/project-set-context container target)))

(defun my/project-open-targets (targets)
  "Open each selected project in a separate tab."
  (interactive (list (my/project-select 'my/project "Open project: "
                                       (my/project-labels (my/project-known)))))
  (let ((roots (mapcar #'my/project-valid-code (my/project-targets targets))))
    (when (or (and (length< roots 2)
                   (not (my/project-explicit-selection-p targets)))
              (yes-or-no-p (concat "Open each of these projects in a separate tab?\n"
                                    (mapconcat #'identity roots "\n") "\n")))
      (dolist (root roots)
        (my/project-open root t)))))

(defun my/project-overview (&optional targets)
  "Visit the overview of this project or each selected project in this tab."
  (interactive)
  (let ((overviews
         (cl-loop for root in (or (my/project-targets targets) (list (my/project-context)))
                  for container = (nth 2 (my/project-paths root))
                  for notes = (my/project-valid-notes container)
                  for overview = (expand-file-name "project.org" notes)
                  unless (and (file-regular-p overview) (my/project-path-under-p overview notes))
                  do (user-error "Project overview is missing or inaccessible: %s" overview)
                  collect (cons container overview))))
    (when (or (and (length< overviews 2)
                   (not (my/project-explicit-selection-p targets)))
              (yes-or-no-p (concat "Open these project overviews?\n"
                                    (mapconcat #'cdr overviews "\n") "\n")))
      (dolist (entry overviews)
        (let ((container (car entry)))
          (switch-to-buffer (find-file-noselect (cdr entry)))
          (my/project-set-context container
                                  (and (equal container (my/tab-current-property 'my/project-container))
                                       (my/project-worktree))))))))

(defun my/project-scaffold (container &optional check-only)
  "Validate CONTAINER's notes paths, creating missing ones unless CHECK-ONLY."
  (let* ((notes (my/project-valid-notes container))
         (directory (expand-file-name "notes" notes))
         (overview (expand-file-name "project.org" notes))
         (name (nth 1 (my/project-paths container))))
    (when (or (file-symlink-p directory)
              (and (file-exists-p directory) (not (file-directory-p directory))))
      (user-error "Expected a notes directory at %s" directory))
    (when (or (file-symlink-p overview)
              (and (file-exists-p overview) (not (file-regular-p overview))))
      (user-error "Expected an ordinary overview at %s" overview))
    (unless check-only
      (make-directory directory t)
      (unless (file-exists-p overview)
        (with-temp-buffer
          (insert "#+title: " name "\n\n* Overview\n\n* Tasks\n\n* Notes\n")
          (write-region (point-min) (point-max) overview nil 'silent nil 'excl))))
    notes))

(defun my/project-remember (&optional targets)
  "Remember explicitly selected existing project containers."
  (interactive)
  (let* ((known (mapcar (lambda (root) (nth 2 (my/project-paths root))) (my/project-known)))
         (targets
          (or (my/project-targets targets)
              (let* ((scope (my/project-read-scope))
                     (root (expand-file-name (cadr (assoc scope my/project-roots))))
                     (available (and (file-directory-p root)
                                     (cl-loop for file in (directory-files root t directory-files-no-dot-files-regexp)
                                              for code = (cdr (my/project-find-container file))
                                              when (and code (not (member code known)))
                                              collect code))))
                (list (my/project-select 'my/project-existing "Remember project: "
                                         (my/project-labels available))))))
         (code (delete-dups (mapcar #'my/project-valid-code targets)))
         (missing (cl-loop for root in code
                           for notes = (my/project-valid-notes root)
                           unless (and (file-directory-p (expand-file-name "notes" notes))
                                       (file-regular-p (expand-file-name "project.org" notes)))
                           collect (cons root notes)))
         scaffold completed)
    (when (seq-intersection code known #'equal)
      (user-error "A selected container is already remembered"))
    (when missing
      (setq scaffold (equal (completing-read "Missing notes scaffolding: "
                                           '("Remember only" "Create missing notes") nil t)
                            "Create missing notes")))
    (when scaffold
      (dolist (entry missing) (my/project-scaffold (car entry) t)))
    (when (yes-or-no-p
           (concat "Remember these projects?\n" (mapconcat #'identity code "\n")
                   (when scaffold
                     (concat "\nCreate missing notes at:\n" (mapconcat #'cdr missing "\n")))
                   "\n"))
      (while code
        (let ((root (pop code)))
          (condition-case err
              (progn
                (my/project-valid-code root)
                (when (and scaffold (assoc root missing))
                  (my/project-scaffold root))
                (my/project-remember-root root)
                (unless (seq-some (lambda (entry) (equal root (nth 2 (my/project-paths entry))))
                                  (my/project-known))
                  (user-error "Stock project.el did not remember %s" root))
                (push root completed))
            ((error quit)
             (user-error "Remember failed for %s: %s. Completed: %S. Unattempted: %S. The runtime list may have changed"
                         root (error-message-string err) (nreverse completed) code)))))
      (message "Remembered %d projects" (length completed)))))

(defun my/project-forget (&optional targets)
  "Forget selected exact stock project entries and retain their files."
  (interactive)
  (let* ((known (my/project-known))
         (targets (or (my/project-targets targets)
                      (list (my/project-select 'my/project "Forget project: "
                                               (my/project-labels known)))))
         (containers (mapcar (lambda (root) (nth 2 (my/project-paths root))) targets))
         (remaining (cl-loop for root in (my/project-known-roots)
                             for paths = (my/project-paths root)
                             when (and paths (member (nth 2 paths) containers))
                             collect root))
         completed)
    (unless (seq-every-p (lambda (root) (member root known)) targets)
      (user-error "A selected root is no longer a remembered managed project"))
    (when (yes-or-no-p (concat "Forget these entries and keep their files?\n"
                               (mapconcat #'identity remaining "\n") "\n"))
      (while remaining
        (let ((root (pop remaining)))
          (condition-case err
              (progn
                (my/project-valid-code root)
                (unless (member root (my/project-known-roots))
                  (user-error "Root is no longer remembered: %s" root))
                (my/project-forget-root root)
                (push root completed))
            ((error quit)
             (user-error "Forget failed for %s: %s. Completed: %S. Unattempted: %S. The runtime list may have changed"
                         root (error-message-string err) (nreverse completed) remaining)))))
      (message "Forgot %d project entries" (length completed)))))

(defun my/project-read-start (container)
  "Read a commit, branch, or tag for a new worktree in CONTAINER."
  (let* ((refs (split-string
                (my/project-git container "--git-dir=.bare" "for-each-ref"
                                "--format=%(refname:short)" "refs/heads" "refs/remotes" "refs/tags")
                "\n" t))
         (start (completing-read "Starting point: " refs nil nil nil nil "HEAD")))
    (string-trim
     (my/project-git container "--git-dir=.bare" "rev-parse" "--verify"
                     "--end-of-options" (concat start "^{commit}")))))

(defun my/project-create ()
  "Create a scoped project with a bare repository and separate notes."
  (interactive)
  (let* ((scope (my/project-read-scope))
         (code-root (expand-file-name (cadr (assoc scope my/project-roots))))
         (name (read-string "Project directory name: "))
         (container (and (my/project-name-p name)
                         (nth 2 (my/project-paths (expand-file-name (concat "./" name) code-root))))))
    (unless container
      (user-error "Invalid project directory name: %s" name))
    (let* ((notes (my/project-valid-notes container))
           (bare (expand-file-name ".bare" container))
           (reused (file-directory-p notes))
           created-code created-notes target)
      (when (or (file-exists-p (directory-file-name container))
                (file-symlink-p (directory-file-name container)))
        (user-error "Code path already exists: %s" container))
      (when (and reused (not (yes-or-no-p (format "Reuse existing notes at %s? " notes))))
        (user-error "Project creation canceled"))
      (let ((url (read-string "Git URL (leave blank for an empty repository): "))
            failure cleanup-failures)
        (unwind-protect
            (condition-case err
                (progn
                  (make-directory code-root t)
                  (make-directory container)
                  (setq created-code t)
                  (if (string-empty-p url)
                      (my/project-git container "init" "--bare" "--" bare)
                    (my/project-git container "clone" "--bare" "--" url bare))
                  (let* ((branches (split-string
                                    (my/project-git container "--git-dir=.bare" "for-each-ref"
                                                    "--format=%(refname:short)" "refs/heads")
                                    "\n" t))
                         (branch (cond
                                  (branches (completing-read "Initial branch: " branches nil t))
                                  ((y-or-n-p "Create an initial orphan worktree? ")
                                   (read-string "Initial branch: " "main")))))
                    (when branch
                      (let ((name (subst-char-in-string ?/ ?- branch)))
                        (unless (my/project-name-p name)
                          (user-error "Invalid worktree directory name: %s" name))
                        (setq target (expand-file-name (concat "./" name) container)))
                      (if branches
                          (my/project-git container "--git-dir=.bare" "worktree" "add"
                                          "--" target branch)
                        (my/project-git container "--git-dir=.bare" "worktree" "add"
                                        "--orphan" "-b" branch "--" target))))
                  (unless reused
                    (make-directory (file-name-directory (directory-file-name notes)) t)
                    (make-directory notes)
                    (setq created-notes t))
                  (my/project-scaffold container))
              ((error quit) (setq failure err)))
          (when failure
            (dolist (directory (delq nil (list (and created-notes notes)
                                              (and created-code container))))
              (condition-case err
                  (delete-directory directory t)
                (error (push (format "%s (%s)" directory (error-message-string err))
                             cleanup-failures))))))
        (when failure
          (if cleanup-failures
              (user-error "Creation failed: %s. Could not remove incomplete paths: %s"
                          (error-message-string failure) (mapconcat #'identity cleanup-failures ", "))
            (signal (car failure) (cdr failure)))))
      (condition-case err
          (progn
            (my/project-remember-root container)
            (unless (seq-some (lambda (root) (equal container (nth 2 (my/project-paths root))))
                              (my/project-known))
              (user-error "Stock project.el did not remember the new container")))
        ((error quit)
         (user-error "Created code at %s and notes at %s. Could not register project: %s. The runtime list may have changed"
                     container notes (error-message-string err))))
      (if target
          (my/project-show-worktree container (file-name-as-directory target))
        (my/project-open container)))))

(defun my/project-switch-worktree ()
  "Select a registered worktree and preserve the current code position."
  (interactive)
  (let* ((container (my/project-context nil t))
         (target (my/project-read-worktree (my/project-worktrees container))))
    (my/project-show-worktree container target t)))

(defun my/project-create-branch ()
  "Create a new branch and worktree, then visit the corresponding code position."
  (interactive)
  (let* ((container (my/project-valid-code (my/project-context nil t)))
         (branch (read-string "New branch: "))
         (name (subst-char-in-string ?/ ?- branch))
         (target (file-name-as-directory (expand-file-name (concat "./" name) container))))
    (unless (and (my/project-name-p name)
                 (not (or (file-exists-p (directory-file-name target))
                          (file-symlink-p (directory-file-name target)))))
      (user-error "Worktree path is unavailable: %s" target))
    (if (string-empty-p (string-trim (my/project-git container "--git-dir=.bare"
                                                     "for-each-ref" "--count=1")))
        (progn
          (when (my/project-worktrees container)
            (user-error "Make an initial commit in an existing worktree first"))
          (unless (y-or-n-p "Create an initial orphan worktree? ")
            (user-error "Worktree creation canceled"))
          (my/project-git container "--git-dir=.bare" "worktree" "add"
                          "--orphan" "-b" branch "--" (directory-file-name target)))
      (my/project-git container "--git-dir=.bare" "worktree" "add"
                      "-b" branch "--" (directory-file-name target)
                      (my/project-read-start container)))
    (my/project-show-worktree container target t)))

(defvar-keymap my/project-action-map
  "o" #'my/project-open-targets
  "e" #'my/project-overview
  "u" #'my/project-forget)

(defvar-keymap my/project-existing-action-map
  "a" #'my/project-remember)

(my/project-register-actions 'my/project 'my/project-action-map
                             #'my/project-open-targets #'my/project-overview #'my/project-forget)
(my/project-register-actions 'my/project-existing 'my/project-existing-action-map
                             #'my/project-remember)

(defvar term-sessions-zmx-program)
(defvar term-sessions-zmx-enrich-process-info)
(declare-function term-sessions--zmx-list-sessions "term-sessions-zmx")

(defun my/project-path-within-p (path directory)
  "Return non-nil if local PATH is DIRECTORY or below it."
  (and path directory (not (file-remote-p path))
       (let ((path (file-name-as-directory (expand-file-name path)))
             (directory (file-name-as-directory (expand-file-name directory))))
         (or (string-prefix-p directory path)
             (my/project-path-under-p path directory)))))

(defun my/project-path-exists-p (path)
  "Return non-nil for an existing file or dangling symlink at PATH."
  (and path
       (let ((path (directory-file-name path)))
         (or (file-exists-p path) (file-symlink-p path)))))

(defun my/project-check-directory (path)
  "Reject a link or non-directory at PATH."
  (unless (and (file-directory-p path)
               (not (file-symlink-p (directory-file-name path))))
    (user-error "Expected an actual directory at %s" path)))

(defun my/project-archive-paths (scope name)
  "Return the archived code and notes paths for SCOPE and NAME."
  (let ((entry (assoc scope my/project-archive-roots)))
    (unless (and entry (my/project-separate-roots-p entry))
      (user-error "Archive roots for %s must be local and separate from all other roots" scope))
    (mapcar (lambda (root)
              (file-name-as-directory (expand-file-name (concat "./" name) (file-truename root))))
            (cdr entry))))

(defun my/project-check-processes (&rest directories)
  "Refuse to operate while an identifiable process uses DIRECTORIES."
  (dolist (process (process-list))
    (when-let* (((process-live-p process))
                (buffer (process-buffer process))
                ((buffer-live-p buffer)))
      (let* ((identity (when (boundp 'ghostel-identity)
                         (buffer-local-value 'ghostel-identity buffer)))
             (paths (list (alist-get 'project-root identity)
                          (alist-get 'directory identity)
                          (buffer-local-value 'default-directory buffer))))
        (dolist (path paths)
          (when (cl-some (lambda (root) (my/project-path-within-p path root)) directories)
            (user-error "Close process %s in %s first" (process-name process) path))))))
  (when (and (require 'term-sessions-zmx nil t)
             (executable-find term-sessions-zmx-program))
    (let ((default-directory temporary-file-directory)
          (term-sessions-zmx-enrich-process-info t))
      (dolist (session (term-sessions--zmx-list-sessions))
        (dolist (path (list (plist-get session :cwd) (plist-get session :start_dir)))
          (when (cl-some (lambda (root) (my/project-path-within-p path root)) directories)
            (user-error "Close zmx session %s in %s first"
                        (plist-get session :name) path)))))))

(defun my/project-buffer-paths-in (directory)
  "Return visiting and directory buffer paths within DIRECTORY."
  (when directory
    (cl-loop for buffer in (buffer-list)
             for file = (buffer-local-value 'buffer-file-name buffer)
             for cwd = (buffer-local-value 'default-directory buffer)
             for inside-file = (my/project-path-within-p file directory)
             for inside-cwd = (my/project-path-within-p cwd directory)
             when (or inside-file
                      (and inside-cwd (not (string-prefix-p " " (buffer-name buffer)))))
             collect (list buffer (and inside-file file) (and inside-cwd cwd)))))

(defun my/project-check-visited-version (buffer)
  "Refuse to move a visited file whose contents changed on disk."
  (when (and buffer (not (verify-visited-file-modtime buffer)))
    (user-error "Reconcile external changes to %s before moving it" (buffer-file-name buffer))))

(defun my/project-check-clean-buffers (directory)
  "Refuse deletion while a buffer under DIRECTORY has unsaved edits."
  (dolist (entry (my/project-buffer-paths-in directory))
    (when (and (buffer-modified-p (car entry))
               (or (cadr entry) (not (buffer-local-value 'buffer-file-name (car entry)))))
      (user-error "Save modified buffer %s before deleting %s"
                  (buffer-name (car entry)) directory))))

(defun my/project-rebase-path (path source destination)
  "Map PATH from SOURCE to DESTINATION, keeping its relative spelling."
  (when path
    (let ((source (file-name-as-directory (expand-file-name source))))
      (expand-file-name
       (concat "./" (if (string-prefix-p source (file-name-as-directory (expand-file-name path)))
                        (file-relative-name path source)
                      (file-relative-name (file-truename path) (file-truename source))))
       destination))))

(defun my/project-affected-roots (code)
  "Return the exact remembered roots at or below CODE."
  (seq-filter (lambda (root) (my/project-path-within-p root code))
              (my/project-known-roots)))

(defun my/project-update-tabs (source destination)
  "Move tab context from SOURCE to DESTINATION, or clear it if absent."
  (dolist (frame (frame-list))
    (let ((tabs (tab-bar-tabs frame)))
      (dolist (tab tabs)
        (when (equal (alist-get 'my/project-container (cdr tab)) source)
          (let ((tree (alist-get 'my/project-worktree (cdr tab))))
            (setf (alist-get 'my/project-container (cdr tab)) destination
                  (alist-get 'my/project-worktree (cdr tab))
                  (and destination (my/project-rebase-path tree source destination))))))
      (tab-bar-tabs-set tabs frame))))

(defun my/project-set-org-title (title)
  "Set the document TITLE in the current buffer."
  (save-excursion
    (save-restriction
      (widen)
      (goto-char (point-min))
      (let ((case-fold-search t)
            (end (save-excursion
                   (when (re-search-forward "^\\*+ " nil t) (line-beginning-position)))))
        (if (re-search-forward "^#\\+title:.*$" end t)
            (replace-match (concat "#+title: " title) t t)
          (goto-char (point-min))
          (insert "#+title: " title "\n\n"))))))

(defun my/project-repair-move (code worktrees)
  "Repair Git paths in CODE and verify exactly WORKTREES are registered."
  (let* ((parent (file-name-directory (directory-file-name code)))
         (repository (expand-file-name ".bare" code))
         (argument (concat "--git-dir=" repository)))
    (when worktrees
      (apply #'my/project-git parent argument "worktree" "repair" worktrees))
    (unless (equal (sort (mapcar #'file-truename worktrees) #'string<)
                   (sort (mapcar #'file-truename (my/project-git-worktrees parent argument)) #'string<))
      (error "Git registrations do not match the worktrees under %s" code))
    (dolist (tree worktrees)
      (my/project-check-worktree tree repository))))

(defun my/project-move-directories (operation code notes new-code new-notes worktrees)
  "Move project directories for OPERATION, repairing Git and runtime paths."
  (let* ((has-notes (file-directory-p notes))
         (code-buffers (my/project-buffer-paths-in code))
         (notes-buffers (and has-notes (my/project-buffer-paths-in notes)))
         (remembered
          (seq-filter
           (lambda (root)
             (cl-member root (cons code worktrees) :test #'file-equal-p))
           (my/project-affected-roots code)))
         (new-worktrees (mapcar (lambda (tree) (my/project-rebase-path tree code new-code))
                                worktrees))
         (new-roots (and (eq operation 'rename)
                         (mapcar (lambda (root) (my/project-rebase-path root code new-code))
                                 remembered)))
         (overview (expand-file-name "project.org" new-notes))
         (title (and (eq operation 'rename)
                     (file-name-nondirectory (directory-file-name new-code))))
         code-moved notes-moved)
    (condition-case failure
        (progn
          (make-directory (file-name-directory (directory-file-name new-code)) t)
          (rename-file (directory-file-name code) (directory-file-name new-code))
          (setq code-moved t)
          (when has-notes
            (make-directory (file-name-directory (directory-file-name new-notes)) t)
            (rename-file (directory-file-name notes) (directory-file-name new-notes))
            (setq notes-moved t))
          (my/project-repair-move new-code new-worktrees)
          (when (and title (file-exists-p overview))
            (let ((temp (make-temp-file (expand-file-name ".project-title-" new-notes))))
              (unwind-protect
                  (with-temp-buffer
                    (insert-file-contents overview)
                    (my/project-set-org-title title)
                    (write-region nil nil temp nil 'silent)
                    (set-file-modes temp (file-modes overview))
                    (rename-file temp overview t))
                (when (file-exists-p temp) (delete-file temp))))))
      ((error quit)
       (let ((inhibit-quit t) recovery)
         (when notes-moved
           (condition-case err
               (rename-file (directory-file-name new-notes) (directory-file-name notes))
             (error (push (error-message-string err) recovery))))
         (when code-moved
           (condition-case err
               (rename-file (directory-file-name new-code) (directory-file-name code))
             (error (push (error-message-string err) recovery)))
           (condition-case err
               (if (file-directory-p code)
                   (my/project-repair-move code worktrees)
                 (my/project-repair-move new-code new-worktrees))
             (error (push (format "Git repair required: %s" (error-message-string err))
                          recovery))))
         (error "%s. Code at %s. Notes at %s.%s" (error-message-string failure)
                (if (file-directory-p new-code) new-code code)
                (cond ((file-directory-p new-notes) new-notes)
                      ((file-directory-p notes) notes)
                      (t "absent"))
                (if recovery (concat " Recovery: " (string-join (nreverse recovery) "; ")) "")))))
    (condition-case failure
        (progn
          (dolist (root remembered) (my/project-forget-root root))
          (dolist (root new-roots)
            (my/project-remember-root root))
          (when (eq operation 'restore)
            (my/project-remember-root new-code)))
      ((error quit)
       (error "Moved code to %s and notes to %s; Git repair succeeded. Remembered-list write failed: %s. Runtime roots under affected paths: %S. Reload the saved project list before retrying stock remember/forget"
              new-code (if notes-moved new-notes "no notes to move")
              (error-message-string failure)
              (append (my/project-affected-roots code) (my/project-affected-roots new-code)))))
    (dolist (move (list (list code-buffers code new-code) (list notes-buffers notes new-notes)))
      (pcase-let ((`(,buffers ,from ,to) move))
        (dolist (entry buffers)
          (pcase-let ((`(,buffer ,file ,directory) entry))
            (with-current-buffer buffer
              (let ((modified (buffer-modified-p))
                    (new-file (my/project-rebase-path file from to)))
                (when new-file
                  (set-visited-file-name new-file t t)
                  (when (and title (file-equal-p new-file overview))
                    (let ((inhibit-read-only t)) (my/project-set-org-title title))
                    (set-visited-file-modtime))
                  (set-buffer-modified-p modified))
                (when directory
                  (setq default-directory
                        (file-name-as-directory (my/project-rebase-path directory from to))))
                (when (derived-mode-p 'dired-mode)
                  (setq dired-directory default-directory)
                  (revert-buffer))))))))
    (my/project-update-tabs code (and (eq operation 'rename) new-code))))

(defun my/project-drop-directory (directory code-p)
  "Delete DIRECTORY and update buffers, index, and tabs for CODE-P."
  (let ((buffers (my/project-buffer-paths-in directory))
        (remembered (and code-p (my/project-affected-roots directory)))
        (parent (file-name-directory (directory-file-name directory))))
    (condition-case failure
        (delete-directory (directory-file-name directory) t)
      ((error quit) (error "Deletion failed at %s (%s): %s" directory
                    (if (file-directory-p directory) "directory still exists and may be partially removed"
                      "directory is absent")
                    (error-message-string failure))))
    (dolist (entry buffers)
      (pcase-let ((`(,buffer ,file ,cwd) entry))
        (with-current-buffer buffer
          (when cwd (setq default-directory parent))
          (when (or file (not buffer-file-name))
            (unless (kill-buffer buffer)
              (message "Directory %s was deleted; buffer %s could not be closed"
                       directory (buffer-name buffer)))))))
    (when code-p
      (my/project-update-tabs directory nil)
      (condition-case failure
          (dolist (root remembered) (my/project-forget-root root))
        ((error quit)
         (error "Code deleted at %s. Remembered-list write failed: %s. Runtime roots still present: %S. Reload the saved project list before retrying stock forget"
                directory (error-message-string failure) (my/project-affected-roots directory)))))))

(defun my/project-check-clean-checkout (tree)
  "Verify tracked and untracked content before deleting TREE."
  (let* ((status '("-c" "core.fsmonitor=false" "status" "--porcelain=v1" "-z"
                   "--untracked-files=all" "--ignored" "--ignore-submodules=none"))
         (entries (split-string (my/project-git tree "ls-files" "-v" "-z") "\0" t))
         flagged)
    (unless (string-empty-p (apply #'my/project-git tree status))
      (user-error "Commit changes and move untracked or ignored files out of %s first" tree))
    (dolist (entry entries)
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
      (let ((index (string-remove-suffix
                    "\n" (my/project-git tree "rev-parse" "--path-format=absolute" "--git-path" "index")))
            (copy (make-temp-file "project-check-index-"))
            (process-environment (copy-sequence process-environment)))
        (unwind-protect
            (progn
              (copy-file index copy t)
              (setenv "GIT_INDEX_FILE" copy)
              (dolist (flag '("--no-assume-unchanged" "--no-skip-worktree"))
                (apply #'my/project-git tree "update-index" flag "--" flagged))
              (unless (string-empty-p (apply #'my/project-git tree status))
                (user-error "Commit changes hidden by Git index flags in %s first" tree)))
          (delete-file copy))))))

(defun my/project-orphan-overview-p (notes)
  "Return non-nil when NOTES has its own conventional overview."
  (let ((overview (expand-file-name "project.org" notes)))
    (and (not (file-symlink-p (directory-file-name notes)))
         (not (file-symlink-p overview))
         (file-regular-p overview))))

(defun my/project-legacy-notes-p (notes)
  "Return non-nil for an index.org folder without a managed overview."
  (and (my/project-path-exists-p (expand-file-name "index.org" notes))
       (not (my/project-orphan-overview-p notes))))

(defun my/project-check-operation (operation item)
  "Preflight ITEM for OPERATION and return its verified Git worktrees."
  (pcase-let* ((`(,code ,notes ,new-code ,new-notes ,legacy) item)
               (moving (memq operation '(rename archive restore)))
               (delete-code (memq operation '(delete-code reset)))
               (delete-notes (memq operation '(delete-notes reset)))
               (has-code (my/project-path-exists-p code))
               (has-notes (my/project-path-exists-p notes))
               (check-code (or moving delete-code))
               (check-notes (or moving delete-notes))
               (bare (and has-code (expand-file-name ".bare" code)))
               (worktrees nil))
    (when (and (or moving (eq operation 'delete-code)) (not has-code))
      (user-error "Project code root is missing: %s" code))
    (when (and (eq operation 'delete-notes) (not has-notes))
      (user-error "Project notes folder is missing: %s" notes))
    (when (and (eq operation 'reset) (not legacy) has-notes (my/project-legacy-notes-p notes))
      (user-error "Select legacy notes through the legacy reset command: %s" notes))
    (when (and (eq operation 'reset) (not legacy) (not has-code) has-notes
               (not (my/project-orphan-overview-p notes)))
      (user-error "Orphan reset requires an ordinary project.org in %s" notes))
    (when (and (eq operation 'reset) (not (or has-code has-notes)))
      (user-error "Neither selected directory exists: %s / %s" code notes))
    (when (and code notes
               (or (my/project-path-within-p notes code) (my/project-path-within-p code notes)))
      (user-error "Code and notes paths overlap: %s and %s" code notes))
    (dolist (path (list (and check-code code) (and check-notes notes)))
      (when path
        (dolist (root (apply #'append (mapcar #'cdr my/project-roots)))
          (when (my/project-path-within-p root path)
            (user-error "Project directory %s contains configured root %s" path root)))))
    (when (and check-code has-code)
      (my/project-check-directory code)
      (let ((git-directory
             (cond
              ((my/project-path-exists-p bare)
               (when (my/project-path-exists-p (expand-file-name ".git" code))
                 (user-error "Ambiguous repository layout with both .git and .bare in %s" code))
               (if (and (not legacy) (not (eq operation 'restore)))
                   (my/project-valid-code code)
                 (my/project-check-directory bare)
                 (unless (equal (string-trim (my/project-git code
                                                             (concat "--git-dir=" bare)
                                                             "rev-parse" "--is-bare-repository"))
                                "true")
                   (user-error "Expected a bare Git repository at %s" bare)))
               bare)
              (legacy
               (let ((top (string-remove-suffix "\n" (my/project-git code "rev-parse" "--show-toplevel")))
                     (common (string-remove-suffix "\n"
                              (my/project-git code "rev-parse" "--path-format=absolute"
                                              "--git-common-dir"))))
                 (unless (and (file-equal-p code top)
                              (file-in-directory-p common code))
                   (user-error "Unsupported checkout %s; Git common directory is %s" code common))
                 common))
              (t (user-error "Expected a bare Git repository at %s" bare)))))
        (setq worktrees (my/project-git-worktrees code (concat "--git-dir=" git-directory)))
        (when delete-code (my/project-check-clean-buffers code))
        (dolist (tree worktrees)
          (unless (my/project-path-under-p tree code)
            (user-error "External registered worktree %s blocks %s" tree code))
          (my/project-check-directory tree)
          (my/project-check-worktree tree git-directory)
          (when delete-code
            (my/project-check-clean-checkout tree)
            (when (file-exists-p (expand-file-name ".gitmodules" tree))
              (dolist (submodule
                       (split-string (my/project-git tree "submodule" "foreach" "--quiet" "--recursive"
                                                     "printf '%s\\0' \"$PWD\"") "\0" t))
                (my/project-check-clean-checkout submodule)))))))
    (when (and check-notes has-notes)
      (my/project-check-directory notes)
      (when delete-notes (my/project-check-clean-buffers notes)))
    (when moving
      (dolist (entry (append (my/project-buffer-paths-in code)
                             (my/project-buffer-paths-in notes)))
        (when (cadr entry) (my/project-check-visited-version (car entry))))
      (dolist (destination (list new-code new-notes))
        (when (my/project-path-exists-p destination)
          (user-error "Destination already exists: %s" destination)))
      (when (and (eq operation 'rename)
                 (file-symlink-p (expand-file-name "project.org" notes)))
        (user-error "Cannot update a linked overview at %s" notes)))
    (my/project-check-processes (and check-code has-code code)
                                (and check-notes has-notes notes))
    worktrees))

(defun my/project-apply-operations (operation items)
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
              (when (or (my/project-path-within-p path previous)
                        (my/project-path-within-p previous path))
                (user-error "Overlapping project paths: %s and %s" path previous)))
            (push path paths)))
        (condition-case failure
            (let ((trees (my/project-check-operation operation item))
                  (has-code (my/project-path-exists-p code))
                  (has-notes (my/project-path-exists-p notes)))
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
                             (trees (my/project-check-operation operation item)))
                  (if (memq operation '(rename archive restore))
                      (my/project-move-directories operation code notes new-code new-notes trees)
                    (when (and code (memq operation '(delete-code reset)) (file-directory-p code))
                      (my/project-drop-directory code t)
                      (setq code-deleted t))
                    (when (and notes (memq operation '(delete-notes reset)) (file-directory-p notes))
                      (my/project-drop-directory notes nil)))
                  (push name completed))
              ((error quit)
               (user-error "%s failed for %s: %s%s. Completed: %s. Unattempted: %s"
                           label name (if code-deleted (format "code removed at %s; " (car item)) "")
                           (error-message-string failure)
                           (or (and completed (string-join (reverse completed) ", ")) "none")
                           (or (and pending (string-join (mapcar (lambda (entry) (nth 5 entry)) pending) ", "))
                               "none"))))))
        (message "%s completed for %s" label (string-join (nreverse completed) ", "))))))

(defun my/project-operation-items (operation targets)
  "Resolve active TARGETS and destinations for OPERATION."
  (mapcar
   (lambda (container)
     (pcase-let* ((`(,scope ,name ,code ,notes)
                   (or (my/project-paths container)
                       (user-error "Outside scoped project roots: %s" container)))
                  (label (concat scope "/" name))
                  (destinations
                   (pcase operation
                     ('rename
                      (let* ((name (read-string (format "New name for %s: " label) name))
                             (roots (cdr (assoc scope my/project-roots))))
                        (unless (my/project-name-p name)
                          (user-error "Expected one project directory name: %s" name))
                        (mapcar (lambda (root)
                                  (file-name-as-directory (expand-file-name (concat "./" name) (file-truename root))))
                                roots)))
                     ('archive (my/project-archive-paths scope name)))))
       (list code notes (car destinations) (cadr destinations) nil label)))
   (delete-dups (my/project-targets (or targets (my/project-context))))))

(defun my/project-rename (&optional targets)
  "Rename the current project or selected TARGETS within their scopes."
  (interactive)
  (my/project-apply-operations 'rename (my/project-operation-items 'rename targets)))

(defun my/project-delete-code (&optional targets)
  "Delete local code for the current project or selected TARGETS."
  (interactive)
  (my/project-apply-operations 'delete-code (my/project-operation-items 'delete-code targets)))

(defun my/project-delete-notes (&optional targets)
  "Delete notes and tasks for the current project or selected TARGETS."
  (interactive)
  (my/project-apply-operations 'delete-notes (my/project-operation-items 'delete-notes targets)))

(defun my/project-archive (&optional targets)
  "Archive the current project or selected TARGETS within their scopes."
  (interactive)
  (my/project-apply-operations 'archive (my/project-operation-items 'archive targets)))

(defun my/project-restore (targets)
  "Restore archived TARGETS to the corresponding active scope."
  (my/project-apply-operations
   'restore
   (mapcar
    (lambda (target)
      (let* ((name (file-name-nondirectory (directory-file-name target)))
             (scope
              (cl-loop for (scope root) in my/project-archive-roots
                       when (equal (file-name-as-directory (file-truename root))
                                   (file-name-directory (directory-file-name target)))
                       return scope)))
        (unless scope (user-error "Outside scoped archive roots: %s" target))
        (unless (and (assoc scope my/project-roots)
                     (my/project-separate-roots-p (assoc scope my/project-roots)))
          (user-error "Restore requires disjoint local project roots for %s" scope))
        (pcase-let* ((`(,code ,notes) (my/project-archive-paths scope name))
                     (`(,active-code ,active-notes)
                      (mapcar (lambda (root) (file-name-as-directory (expand-file-name (concat "./" name) (file-truename root))))
                              (cdr (assoc scope my/project-roots)))))
          (list code notes active-code active-notes nil (concat scope "/" name)))))
    (delete-dups (my/project-targets targets)))))

(defvar my/project-archived-action-map (make-sparse-keymap)
  "Embark actions for archived projects.")

(defun my/project-browse-archive ()
  "Browse archived projects and restore entries through Embark R."
  (interactive)
  (let (choices)
    (dolist (entry my/project-archive-roots)
      (let* ((scope (car entry))
             (root (file-name-directory
                    (directory-file-name (car (my/project-archive-paths scope "preview"))))))
        (when (file-directory-p root)
          (dolist (path (directory-files root t directory-files-no-dot-files-regexp t))
            (when (file-directory-p (expand-file-name ".bare" path))
              (push (cons (concat scope "/" (file-name-nondirectory path))
                          (file-name-as-directory path))
                    choices))))))
    (when-let* ((path (my/project-select 'my/project-archived "Archived project (Embark R to restore): "
                                        (nreverse choices))))
      (dired path))))

(defun my/project-reset (&optional targets)
  "Delete code and notes for selected managed projects or orphan notes."
  (interactive)
  (unless targets
    (let* ((scope (completing-read "Reset in scope: " my/project-roots nil t))
           (entry (assoc scope my/project-roots))
           (roots (cdr entry))
           choices)
      (unless (my/project-separate-roots-p entry)
        (user-error "Reset requires disjoint local project roots for %s" scope))
      (dolist (root roots)
        (when (file-directory-p root)
          (dolist (path (directory-files root t directory-files-no-dot-files-regexp t))
            (when (if (equal root (car roots))
                      (and (my/project-find-container path)
                           (not (my/project-legacy-notes-p
                                 (expand-file-name (concat "./" (file-name-nondirectory path)) (cadr roots)))))
                    (and (my/project-orphan-overview-p path)
                         (not (my/project-path-exists-p
                               (expand-file-name (concat "./" (file-name-nondirectory path)) (car roots))))))
              (cl-pushnew (file-name-nondirectory path) choices :test #'equal)))))
      (setq targets
            (mapcar (lambda (name) (expand-file-name (concat "./" name) (car roots)))
                    (completing-read-multiple "Projects to delete (comma-separated): "
                                              (sort choices #'string<) nil t)))))
  (unless targets (user-error "Select project targets first"))
  (my/project-apply-operations 'reset (my/project-operation-items 'reset targets)))

(defun my/project-reset-marked (&optional targets)
  "Review code and notes deletion for explicitly marked Embark TARGETS."
  (interactive)
  (unless (my/project-explicit-selection-p targets)
    (user-error "Mark projects with m in Embark Collect, then use A x"))
  (my/project-reset targets))

(defun my/project-reset-existing ()
  "Review exact legacy notes and explicitly chosen local code directories."
  (interactive)
  (let* ((scope (completing-read "Legacy notes scope: " my/project-roots nil t))
         (entry (assoc scope my/project-roots))
         (root (nth 2 entry))
         choices items)
    (unless (my/project-separate-roots-p entry)
      (user-error "Legacy reset requires disjoint local project roots for %s" scope))
    (when (file-directory-p root)
      (setq choices
            (cl-loop for path in (directory-files root t directory-files-no-dot-files-regexp t)
                     for name = (file-name-nondirectory path)
                     when (and (file-regular-p (expand-file-name "index.org" path))
                               (not (and (equal scope "private") (equal name "imported"))))
                     collect name)))
    (dolist (name (delete-dups (completing-read-multiple
                               "Legacy notes folders (comma-separated): " choices nil t)))
      (let* ((notes (file-name-as-directory (expand-file-name (concat "./" name) (file-truename root))))
             (code (when (equal (completing-read (format "Delete for %s/%s: " scope name)
                                                '("Notes only" "Choose code and notes") nil t)
                                "Choose code and notes")
                     (file-name-as-directory
                      (expand-file-name (read-directory-name "Exact code root: "))))))
        (when (and code (file-remote-p code)) (user-error "Expected a local checkout: %s" code))
        (dolist (path (delq nil (list code notes)))
          (dolist (protected (append (list "~/" "/" "~/projects/" "~/morg/")
                                     (apply #'append (mapcar #'cdr my/project-roots))
                                     (apply #'append (mapcar #'cdr my/project-archive-roots))))
            (when (my/project-path-within-p protected path)
              (user-error "Selected directory %s contains protected root %s" path protected))))
        (push (list code notes nil nil t (concat scope "/" name)) items)))
    (my/project-apply-operations 'reset (nreverse items))))

(keymap-set my/project-action-map "r" #'my/project-rename)
(keymap-set my/project-action-map "d" #'my/project-delete-code)
(keymap-set my/project-action-map "D" #'my/project-delete-notes)
(keymap-set my/project-action-map "h" #'my/project-archive)
(keymap-set my/project-action-map "x" #'my/project-reset-marked)
(keymap-set my/project-archived-action-map "R" #'my/project-restore)
(my/project-register-actions 'my/project 'my/project-action-map
                             #'my/project-rename #'my/project-delete-code
                             #'my/project-delete-notes #'my/project-archive #'my/project-reset-marked)
(my/project-register-actions 'my/project-archived 'my/project-archived-action-map
                             #'my/project-restore)

;;; Notes and tasks

(require 'org)
(require 'org-capture)
(require 'org-refile)

(defun my/project-org-visit-context (container origin)
  "Select CONTAINER after an Org visit, preserving its worktree."
  (unless (equal container (my/tab-current-property 'my/project-container))
    (let ((location (with-current-buffer origin
                      (my/project-location (or buffer-file-name default-directory)))))
      (my/project-set-context container
                              (and (equal container (car location)) (cadr location))))))

(defun my/project-org-confirm (prompt descriptions)
  "Display the full selection DESCRIPTIONS, then ask for confirmation."
  (save-window-excursion
    (with-output-to-temp-buffer "*Project Org review*"
      (princ (string-join descriptions "\n"))
      (terpri))
    (yes-or-no-p prompt)))

(defun my/project-overview-file (container &optional create)
  "Return CONTAINER's overview, offering to scaffold it when CREATE is set."
  (let* ((notes (my/project-valid-notes container))
         (file (expand-file-name "project.org" notes)))
    (unless (and (my/project-path-under-p file notes)
                 (not (file-symlink-p file))
                 (or (not (file-exists-p file)) (file-regular-p file)))
      (user-error "Invalid project overview path: %s" file))
    (when (and create (not (file-exists-p file)))
      (unless (yes-or-no-p (format "Create project notes and overview at %s? " notes))
        (user-error "Project notes creation canceled"))
      (my/project-scaffold container))
    file))

(defun my/project-note-directory (container archived)
  (let* ((notes (my/project-valid-notes container))
         (directory (expand-file-name (if archived "archived-notes/" "notes/") notes)))
    (unless (and (my/project-path-under-p directory notes)
                 (not (file-symlink-p (directory-file-name directory)))
                 (or (not (file-exists-p directory)) (file-directory-p directory)))
      (user-error "Invalid project note directory: %s" directory))
    directory))

(defun my/project-note-target (file archived)
  "Validate note FILE against its active or archived notes directory."
  (let* ((container (car (my/project-location file)))
         (directory (and container (my/project-note-directory container archived))))
    (unless (and directory (my/project-path-under-p file directory)
                 (string-suffix-p ".org" file)
                 (file-regular-p file) (not (file-symlink-p file)))
      (user-error "Unavailable project note: %s" file))
    container))

(defun my/project-note-select (archived)
  (let* ((container (my/project-context nil t))
         (directory (my/project-note-directory container archived))
         (files (when (file-directory-p directory)
                  (directory-files-recursively directory "\\.org\\'")))
         (candidates
          (cl-loop for file in files
                   when (and (my/project-path-under-p file directory)
                             (not (file-symlink-p file)) (file-regular-p file))
                   collect (cons (file-relative-name file directory) file))))
    (pcase-let ((`(,scope ,name . ,_) (my/project-paths container)))
      (my/project-select
       (if archived 'my/project-archived-note 'my/project-note)
       (format "%s for %s/%s: " (if archived "Archived note" "Note") scope name)
       candidates))))

(defun my/project-note-destination (file directory)
  "Validate a new path FILE under DIRECTORY, including symlink boundaries."
  (unless (and (my/project-path-under-p file directory)
               (not (file-exists-p file)) (not (file-symlink-p file))
               (not (find-buffer-visiting file)))
    (user-error "Note destination is outside %s or already in use: %s" directory file))
  (let ((parent (file-name-directory file)))
    (while (and (not (file-directory-p parent)) (not (equal parent directory)))
      (when (or (file-exists-p parent)
                (file-symlink-p (directory-file-name parent)))
        (user-error "Note parent is not a directory: %s" parent))
      (setq parent (file-name-directory (directory-file-name parent)))))
  file)

(defun my/project-note-read-name (directory &optional current)
  (let ((name (string-trim (read-string "Note path: " current))))
    (when (or (string-empty-p name) (file-name-absolute-p name)
              (string-suffix-p "/" name) (string-match-p "[\n\r]" name))
      (user-error "Enter a relative note filename"))
    (let ((file (expand-file-name
                 (if (string-suffix-p ".org" name) name (concat name ".org"))
                 directory)))
      (my/project-note-destination file directory))))

(defun my/project-note-open (targets &optional archived)
  "Visit selected notes in the current tab."
  (interactive (list (list (my/project-note-select nil))))
  (let ((origin (current-buffer))
        (files (my/project-targets targets)))
    (when (or (not (or (cdr files) (my/project-explicit-selection-p targets)))
              (my/project-org-confirm (format "Visit %d selected notes? " (length files)) files))
      (dolist (file files)
        (let ((container (my/project-note-target file archived)))
          (find-file file)
          (my/project-org-visit-context container origin))))))

(defun my/project-note-open-archived (targets)
  (interactive "s")
  (my/project-note-open targets t))

(defun my/project-note-browse-archive ()
  (interactive)
  (my/project-note-open (list (my/project-note-select t)) t))

(defun my/project-note-create ()
  "Create a project note and visit it in the current tab."
  (interactive)
  (let* ((origin (current-buffer))
         (container (my/project-context nil t))
         (directory (my/project-note-directory container nil))
         (file (my/project-note-read-name directory))
         (title (string-trim (read-string "Note title: " (file-name-base file)))))
    (when (or (string-empty-p title) (string-match-p "[\n\r]" title))
      (user-error "Enter a nonempty single-line note title"))
    (my/project-overview-file container t)
    (my/project-note-destination file (my/project-note-directory container nil))
    (make-directory (file-name-directory file) t)
    (write-region (format "#+title: %s\n\n" title) nil file nil 'silent nil 'excl)
    (find-file file)
    (my/project-org-visit-context container origin)))

(defun my/project-note-change (operation targets)
  "Plan and apply a note OPERATION only to TARGETS."
  (let* ((files (delete-dups (my/project-targets targets)))
         (archived (eq operation 'restore))
         plans destinations)
    (dolist (file files)
      (let* ((container (my/project-note-target file archived))
             (source (my/project-note-directory container archived))
             (buffer (find-buffer-visiting file))
             (directory (unless (eq operation 'delete)
                          (my/project-note-directory container (eq operation 'archive))))
             (destination
              (pcase operation
                ('rename (my/project-note-read-name directory (file-relative-name file source)))
                ((or 'restore 'archive)
                 (my/project-note-destination
                  (expand-file-name (concat "./" (file-relative-name file source)) directory) directory))))
             (title (when (eq operation 'rename)
                      (string-trim (read-string "Note title: " (file-name-base destination))))))
        (when (and (eq operation 'delete) buffer (buffer-modified-p buffer))
          (user-error "Save the modified note before deleting it: %s" file))
        (when title
          (when (or (string-empty-p title) (string-match-p "[\n\r]" title))
            (user-error "Enter a nonempty single-line note title"))
          (when buffer
            (with-current-buffer buffer (barf-if-buffer-read-only))))
        (when destination
          (my/project-check-visited-version buffer)
          (let* ((true (file-truename destination))
                 (ignore-case (file-name-case-insensitive-p directory))
                 (key (if ignore-case (downcase true) true)))
            (when (cl-some (lambda (other)
                             (or (equal key other)
                                 (string-prefix-p (file-name-as-directory key) other)
                                 (string-prefix-p (file-name-as-directory other) key)))
                           destinations)
              (user-error "Conflicting note destination: %s" destination))
            (push key destinations)))
        (push (list file destination title) plans)))
    (setq plans (nreverse plans))
    (when (my/project-org-confirm
           (format "%s %d note(s)? " (capitalize (symbol-name operation)) (length plans))
           (mapcar (lambda (plan)
                     (if (cadr plan) (concat (car plan) " -> " (cadr plan)) (car plan)))
                   plans))
      (let (completed)
        (while plans
          (pcase-let ((`(,file ,destination ,title) (pop plans)))
            (condition-case err
                (let ((buffer (find-buffer-visiting file))
                      (container (my/project-note-target file archived)))
                  (when (and title buffer)
                    (with-current-buffer buffer (barf-if-buffer-read-only)))
                  (if (eq operation 'delete)
                      (progn
                        (when (and buffer (buffer-modified-p buffer))
                          (user-error "Note now has unsaved edits: %s" file))
                        (delete-file file)
                        (when buffer (kill-buffer buffer)))
                    (my/project-check-visited-version buffer)
                    (my/project-note-destination
                     destination (my/project-note-directory container (eq operation 'archive)))
                    (make-directory (file-name-directory destination) t)
                    (rename-file file destination)
                    (when buffer
                      (with-current-buffer buffer
                        (let ((modified (buffer-modified-p)))
                          (set-visited-file-name destination t t)
                          (set-buffer-modified-p modified)
                          (set-visited-file-modtime))))
                    (when title
                      ;; Keep unsaved edits in the visiting buffer and rename the
                      ;; title in the saved version independently.
                      (if (and buffer (not (buffer-modified-p buffer)))
                          (with-current-buffer buffer
                            (my/project-set-org-title title)
                            (save-buffer))
                        (with-temp-buffer
                          (insert-file-contents destination)
                          (let ((coding-system-for-write last-coding-system-used))
                            (my/project-set-org-title title)
                            (write-region (point-min) (point-max) destination nil 'silent)))
                        (when buffer
                          (with-current-buffer buffer
                            (my/project-set-org-title title)
                            (set-visited-file-modtime))))))
                  (push file completed))
              ((error quit)
               (user-error "Completed: %s\nFailed: %s (%s)\nUnattempted: %s%s"
                           (or (reverse completed) "none") file (error-message-string err)
                           (or (mapcar #'car plans) "none")
                           (if (and destination (not (file-exists-p file))
                                    (file-exists-p destination))
                               (format "\nFile moved to %s" destination) ""))))))
        (message "%s %d note(s)" (capitalize (symbol-name operation)) (length completed))))))

(defun my/project-note-rename (targets)
  (interactive (list (list (my/project-note-select nil))))
  (my/project-note-change 'rename targets))

(defun my/project-note-delete (targets)
  (interactive (list (list (my/project-note-select nil))))
  (my/project-note-change 'delete targets))

(defun my/project-note-archive (targets)
  (interactive (list (list (my/project-note-select nil))))
  (my/project-note-change 'archive targets))

(defun my/project-note-restore (targets)
  (interactive (list (list (my/project-note-select t))))
  (my/project-note-change 'restore targets))

(defun my/project-note-search-paths (containers)
  "Search active Org notes belonging to CONTAINERS."
  (require 'consult)
  (let ((origin (current-buffer))
        (paths
         (cl-loop for container in containers
                  for notes = (my/project-note-directory container nil)
                  when (file-directory-p notes)
                  append (cl-loop for file in (directory-files-recursively notes "\\.org\\'")
                                  when (and (file-regular-p file)
                                            (not (file-symlink-p file))
                                            (my/project-path-under-p file notes))
                                  collect file))))
    (unless paths (user-error "No project notes to search"))
    ;; Consult makes file arguments relative to the search directory.
    ;; Keep that directory in the minibuffer even while previewing other files.
    (when-let* ((match (let ((base (file-name-directory (car paths))))
                        (let ((default-directory base))
                          (minibuffer-with-setup-hook (lambda () (setq-local default-directory base))
                            (my/call-with-native-completion #'consult-ripgrep paths)))))
                (file (buffer-file-name))
                (container (my/project-note-target file nil)))
      (my/project-org-visit-context container origin))))

(defun my/project-note-search ()
  (interactive)
  (my/project-note-search-paths (list (my/project-context nil t))))

(defun my/project-note-search-all ()
  (interactive)
  (let ((scope (my/project-read-scope t)))
    (my/project-note-search-paths
     (cl-remove-if-not (lambda (container)
                         (or (equal scope "both")
                             (equal scope (car (my/project-paths container)))))
                       (my/project-known)))))

(defun my/project-task-section (archived &optional create)
  "Return the position of the top-level task section in the current Org buffer."
  (let ((name (if archived "Archive" "Tasks")))
    (save-excursion
      (goto-char (point-min))
      (let ((position
             (catch 'found
               (while (re-search-forward "^\\* " nil t)
                 (beginning-of-line)
                 (when (and (equal name (org-get-heading t t t t))
                            (or (not archived)
                                (member org-archive-tag (org-get-tags nil t))))
                   (throw 'found (point)))
                 (forward-line 1)))))
        (when (and (not position) create)
          (goto-char (point-max))
          (unless (bolp) (insert "\n"))
          (unless (= (point) (point-min)) (insert "\n"))
          (setq position (point))
          (insert "* " name (if archived " :ARCHIVE:" "") "\n"))
        position))))

(defun my/project-task-at-heading-p (archived)
  "Whether point is at a TODO heading in the requested project task section."
  (and (org-at-heading-p) (org-get-todo-state)
       (eq (not (null (org-in-archived-heading-p))) (not (null archived)))
       (save-excursion
         (and (org-up-heading-safe)
              (progn
                (while (org-up-heading-safe))
                (equal (point) (my/project-task-section archived)))))))

(defun my/project-task-marker (archived)
  "Return a marker for a matching task at point, anchored inside its stars."
  (save-excursion
    (when (and (ignore-errors (org-back-to-heading t))
               (my/project-task-at-heading-p archived))
      (copy-marker (1+ (point))))))

(defun my/project-task-target (marker archived)
  "Recheck the selected task MARKER and return its project container."
  (unless (and (markerp marker) (marker-buffer marker))
    (user-error "Task selection is no longer live"))
  (org-with-point-at marker
    (let* ((file buffer-file-name)
           (container (and file (car (my/project-location file)))))
      (unless (and container (file-equal-p file (my/project-overview-file container))
                   (file-regular-p file) (derived-mode-p 'org-mode)
                   (= (point) (1+ (line-beginning-position)))
                   (progn (beginning-of-line) (my/project-task-at-heading-p archived)))
        (user-error "Task is no longer available at the selected heading"))
      container)))

(defun my/project-task-label (marker container)
  (pcase-let ((`(,scope ,name . ,_) (my/project-paths container)))
    (org-with-point-at marker
      (beginning-of-line)
      (format "%s/%s %s:%d [%s] %s"
              scope name buffer-file-name (line-number-at-pos) (org-get-todo-state)
              (string-join (org-get-outline-path t) " / ")))))

(defun my/project-task-select (archived)
  (let* ((container (my/project-context nil t))
         (file (my/project-overview-file container))
         candidates)
    (unless (file-regular-p file)
      (user-error "Project overview is missing: %s" file))
    (with-current-buffer (find-file-noselect file)
      (org-with-wide-buffer
       (when-let* ((section (my/project-task-section archived)))
         (goto-char section)
         (let ((end (save-excursion (org-end-of-subtree t t))))
           (while (progn (outline-next-heading) (< (point) end))
             (when-let* ((marker (my/project-task-marker archived)))
               (push (cons (my/project-task-label marker container) marker) candidates)))))))
    (my/project-select (if archived 'my/project-archived-task 'my/project-task)
                       (if archived "Archived task: " "Task: ")
                       (nreverse candidates))))

(defun my/project-task-open (targets &optional archived)
  "Visit selected task headings, leaving the last task displayed."
  (interactive (list (list (my/project-task-select nil))))
  (let ((origin (current-buffer))
        (markers (my/project-targets targets)))
    (when (or (not (or (cdr markers) (my/project-explicit-selection-p targets)))
              (my/project-org-confirm
               (format "Visit %d selected tasks? " (length markers))
               (mapcar (lambda (marker)
                         (my/project-task-label marker (my/project-task-target marker archived)))
                       markers)))
      (dolist (marker markers)
        (let ((container (my/project-task-target marker archived)))
          (switch-to-buffer (marker-buffer marker))
          (widen)
          (goto-char marker)
          (beginning-of-line)
          (org-fold-show-context 'org-goto)
          (my/project-org-visit-context container origin))))))

(defun my/project-task-open-archived (targets)
  (interactive "s")
  (my/project-task-open targets t))

(defun my/project-task-browse-archive ()
  (interactive)
  (my/project-task-open (list (my/project-task-select t)) t))

(defun my/project-task-capture-target ()
  "Place Org capture at the managed project's Tasks heading."
  (let ((file (my/project-overview-file (my/project-context nil t) t)))
    (set-buffer (find-file-noselect file))
    (org-capture-put-target-region-and-position)
    (widen)
    (goto-char (my/project-task-section nil t))))

(defun my/project-task-create ()
  "Capture an ordinary TODO into the current managed project."
  (interactive)
  (let ((org-capture-templates
         '(("T" "Project task" entry (function my/project-task-capture-target)
            "* TODO %?" :empty-lines 1))))
    (org-capture nil "T")))

(defun my/project-task-change (operation targets)
  "Apply heading OPERATION to current Org markers from TARGETS."
  (let* ((markers (delete-dups (my/project-targets targets)))
         (archived (eq operation 'restore))
         (subtree (memq operation '(delete archive restore)))
         plans state)
    (dolist (marker markers)
      (let* ((container (my/project-task-target marker archived))
             (label (my/project-task-label marker container))
             (end (org-with-point-at marker
                    (barf-if-buffer-read-only)
                    (beginning-of-line)
                    (when subtree (org-end-of-subtree t t)))))
        (push (list marker label end) plans)))
    (setq plans (nreverse plans))
    (when subtree
      ;; Moving or deleting a parent already handles every descendant.
      (setq plans
            (cl-remove-if
             (lambda (plan)
               (let ((marker (car plan)))
                 (cl-some (lambda (other)
                            (let ((parent (car other)))
                              (and (eq (marker-buffer marker) (marker-buffer parent))
                                   (< parent marker (nth 2 other)))))
                          plans)))
             plans)))
    (pcase operation
      ('rename
       (dolist (plan plans)
         (let* ((title (org-with-point-at (car plan) (org-get-heading t t t t)))
                (name (string-trim (read-string (format "Rename %s: " (nth 1 plan)) title))))
           (when (or (string-empty-p name) (string-match-p "[\n\r]" name))
             (user-error "Enter a nonempty single-line task title"))
           (setf (nth 2 plan) name))))
      ('state
       (setq state
             (org-with-point-at (caar plans)
               (or (org-fast-todo-selection (org-get-todo-state)) 'none)))
       (dolist (plan plans)
         (org-with-point-at (car plan)
           (unless (or (eq state 'none) (member state org-todo-keywords-1))
             (user-error "State %s is unavailable for %s" state (nth 1 plan)))))))
    (when (my/project-org-confirm
           (format "%s %d task(s)? "
                   (if state (format "Set state to %s for" state)
                     (capitalize (symbol-name operation)))
                   (length plans))
           (mapcar (lambda (plan)
                     (if (eq operation 'rename)
                         (concat (nth 1 plan) " -> " (nth 2 plan))
                       (nth 1 plan)))
                   plans))
      (let (completed)
        (while plans
          (pcase-let ((`(,marker ,label ,value) (pop plans)))
            (condition-case err
                (progn
                  (my/project-task-target marker archived)
                  (org-with-point-at marker
                    (beginning-of-line)
                    (atomic-change-group
                      (pcase operation
                        ('rename (org-edit-headline value))
                        ('delete (org-cut-subtree 1))
                        ('state
                         (unless (equal (org-get-todo-state) (unless (eq state 'none) state))
                           (let ((tick (buffer-chars-modified-tick))
                                 (mark-active nil)
                                 (org-log-post-message nil))
                             (org-todo state)
                             (when (= tick (buffer-chars-modified-tick))
                               (user-error "Org blocked the task state change"))
                             ;; Org queues one log per command. Let the user finish
                             ;; each native log note before changing the next task.
                             (when org-log-setup
                               (let* (note-buffer log-finished
                                      (finish-note
                                       (lambda ()
                                         (setq note-buffer (current-buffer))
                                         (let ((finish org-finish-function)
                                               (command (make-symbol "my/project-finish-task-log")))
                                           (fset command
                                                 (lambda ()
                                                   (funcall finish)
                                                   (setq log-finished (not org-note-abort))
                                                   (exit-recursive-edit)))
                                           (setq-local org-finish-function command))))
                                      (org-log-buffer-setup-hook
                                       (append org-log-buffer-setup-hook (list finish-note))))
                                 (save-window-excursion
                                   (unwind-protect
                                       (progn
                                         (org-add-log-note)
                                         (when note-buffer (recursive-edit)))
                                     (when (buffer-live-p note-buffer)
                                       (kill-buffer note-buffer))))
                                 (when (and note-buffer (not log-finished))
                                   (user-error "Canceled the Org state change note")))))))
                        ((or 'archive 'restore)
                         (let* ((archive (eq operation 'archive))
                                (destination (my/project-task-section archive t))
                                (mark-active nil)
                                (org-refile-keep nil)
                                (org-log-refile nil))
                           (org-refile nil nil (list (if archive "Archive" "Tasks")
                                                     buffer-file-name nil destination)))))))
                  (when subtree (set-marker marker nil))
                  (push label completed))
              ((error quit)
               (user-error "Completed: %s\nFailed: %s (%s)\nUnattempted: %s"
                           (or (reverse completed) "none") label (error-message-string err)
                           (or (mapcar #'cadr plans) "none"))))))
        (message "%s %d task(s)" (capitalize (symbol-name operation)) (length completed))))))

(defun my/project-task-rename (targets)
  (interactive (list (list (my/project-task-select nil))))
  (my/project-task-change 'rename targets))

(defun my/project-task-delete (targets)
  (interactive (list (list (my/project-task-select nil))))
  (my/project-task-change 'delete targets))

(defun my/project-task-state (targets)
  "Run Org TODO selection at point or choose a project task."
  (interactive
   (list
    (list
     (or (when (and (derived-mode-p 'org-mode) buffer-file-name
                    (when-let* ((container (car (my/project-location buffer-file-name))))
                      (file-equal-p buffer-file-name (my/project-overview-file container))))
           (org-with-wide-buffer (my/project-task-marker nil)))
         (my/project-task-select nil)))))
  (let ((markers (my/project-targets targets)))
    (if (or (cdr markers) (my/project-explicit-selection-p targets))
        (my/project-task-change 'state markers)
      (my/project-task-open markers)
      (let ((org-todo-key-trigger t)
            (org-use-fast-todo-selection (or org-use-fast-todo-selection t))
            (current-prefix-arg nil)
            (mark-active nil))
        (call-interactively #'org-todo)))))

(defun my/project-task-archive (targets)
  (interactive (list (list (my/project-task-select nil))))
  (my/project-task-change 'archive targets))

(defun my/project-task-restore (targets)
  (interactive (list (list (my/project-task-select t))))
  (my/project-task-change 'restore targets))

(defvar my/workflow-life-file)

(defun my/project-task-with-agenda-files (function &rest args)
  "Supply indexed overviews while FUNCTION builds or refreshes an agenda."
  (let ((org-agenda-files
         (delete-dups
          (append (org-agenda-files t)
                  (when (and (boundp 'my/workflow-life-file)
                             (file-readable-p my/workflow-life-file))
                    (list my/workflow-life-file))
                  (cl-loop for container in (my/project-known)
                           for file = (condition-case nil
                                          (my/project-overview-file container)
                                        (user-error nil))
                           when (and file (file-regular-p file) (file-readable-p file))
                           collect file)))))
    (apply function args)))

(with-eval-after-load 'org-agenda
  (advice-add 'org-agenda :around #'my/project-task-with-agenda-files)
  (advice-add 'org-agenda-redo :around #'my/project-task-with-agenda-files))

(defvar my/project-note-actions
  (define-keymap "o" #'my/project-note-open "r" #'my/project-note-rename
                 "d" #'my/project-note-delete "h" #'my/project-note-archive))
(defvar my/project-archived-note-actions
  (define-keymap "o" #'my/project-note-open-archived "R" #'my/project-note-restore))
(defvar my/project-task-actions
  (define-keymap "o" #'my/project-task-open "r" #'my/project-task-rename
                 "d" #'my/project-task-delete "s" #'my/project-task-state
                 "h" #'my/project-task-archive))
(defvar my/project-archived-task-actions
  (define-keymap "o" #'my/project-task-open-archived "R" #'my/project-task-restore))

(with-eval-after-load 'embark
  (my/project-register-actions 'my/project-note 'my/project-note-actions
                               #'my/project-note-open #'my/project-note-rename
                               #'my/project-note-delete #'my/project-note-archive)
  (my/project-register-actions 'my/project-archived-note 'my/project-archived-note-actions
                               #'my/project-note-open-archived #'my/project-note-restore)
  (my/project-register-actions 'my/project-task 'my/project-task-actions
                               #'my/project-task-open #'my/project-task-rename
                               #'my/project-task-delete #'my/project-task-state
                               #'my/project-task-archive)
  (my/project-register-actions 'my/project-archived-task 'my/project-archived-task-actions
                               #'my/project-task-open-archived #'my/project-task-restore))

(provide 'my-projects)
;;; my-projects.el ends here
