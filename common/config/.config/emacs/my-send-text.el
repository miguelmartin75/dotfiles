;;; my-send-text.el --- Text target delivery and annotation queues -*- lexical-binding: t; -*-

;;; Commentary:

;; Target selection, delivery, replay, split creation, and annotation queues.

;;; Code:

(require 'cl-lib)
(require 'my-projects)
(require 'project)
(require 'subr-x)

(declare-function ghostel-buffer-list "ghostel")
(declare-function ghostel-create "ghostel" (name action))
(declare-function ghostel-paste-string "ghostel" (text))
(declare-function ghostel-send-key "ghostel" (key &optional modifier))
(declare-function my/ghostel-enter-terminal-input "init")
(declare-function term-sessions-open "term-sessions-frontends" (entry &optional command))
(declare-function term-sessions-send "term-sessions-zmx" (name text))
(declare-function term-sessions--read-session-entry "term-sessions-frontends"
                  (&optional prompt require-existing))

(defun my/read-zmx-session-entry (prompt &optional require-existing)
  "Read a zmx session entry with PROMPT.

When REQUIRE-EXISTING is non-nil, reject names that are not running sessions."
  (require 'term-sessions-frontends)
  (term-sessions--read-session-entry prompt require-existing))

(defconst my/right-split-action
  '((display-buffer-in-direction)
    (direction . right)
    (window-width . 0.5))
  "Display action for equal-width right-hand splits.")

(defconst my/below-split-action
  '((display-buffer-in-direction)
    (direction . below)
    (window-height . 0.5))
  "Display action for equal-height below splits.")

(defun my/send-text-save-last-target (target)
  "Save TARGET as the current tab's last successful text target."
  (my/tab-set-current-property 'my/send-text-last-target target))

(defun my/ghostel-target-live-p (target)
  "Return non-nil when TARGET retains its live Ghostel buffer and process pair."
  (let ((buffer (plist-get target :buffer))
        (process (plist-get target :process)))
    (and (buffer-live-p buffer)
         (memq buffer (ghostel-buffer-list))
         (eq process (get-buffer-process buffer))
         (process-live-p process))))

(defvar my/cwd-terminal-targets nil
  "Persistent zmx target descriptors cached by normalized directories.")

(defvar my/project-ghostel-id-sequences nil
  "Next Ghostel terminal ID by project-root and workspace-label pair.")

(defvar my/project-ghostel-targets nil
  "Ghostel targets cached by project-root and workspace-label pair.")

(defun my/cwd-terminal-directory ()
  "Return the project root or current buffer directory for a terminal."
  (if (my/project-context t)
      (my/project-require-worktree)
    (let* ((directory (or (and buffer-file-name (file-name-directory buffer-file-name))
                          default-directory))
           (project (project-current nil directory)))
      (if project (project-root project) directory))))

(defun my/project-terminal ()
  "Open the native project Ghostel for the selected worktree."
  (interactive)
  (let ((default-directory (my/project-command-directory)))
    (call-interactively #'ghostel-project)))

(defun my/project-zmx ()
  "Select a zmx session, starting new shells in the selected worktree."
  (interactive)
  (let ((default-directory (my/project-command-directory)))
    (call-interactively #'term-sessions-open)))

(defcustom my/project-index-directory "~/projects/"
  "Initial directory of the shared projects-index shell."
  :type 'directory
  :group 'project)

(defun my/project-index-terminal ()
  "Show the shared projects-index shell in this pane and return its buffer."
  (interactive)
  (condition-case err
      (let ((directory (file-name-as-directory (expand-file-name my/project-index-directory)))
            (display-buffer-overriding-action '(display-buffer-same-window)))
        (make-directory directory t)
        (get-buffer (term-sessions-open-with-frontend
                     (list :name "projects-index" :directory directory)
                     nil 'ghostel t)))
    (error
     (message "Project index terminal unavailable: %s" (error-message-string err))
     (switch-to-buffer (get-scratch-buffer-create)))))

(defun my/project-agent ()
  "Launch or focus Codex in the selected checkout or current project."
  (interactive)
  (let* ((directory (my/cwd-terminal-directory))
         (name (format "codex-%s" (substring (secure-hash 'sha1 directory) 0 12)))
         (target (list :type 'zmx :name name :directory directory)))
    (term-sessions-open-with-frontend target "codex" 'ghostel t)
    (my/send-text-save-last-target target)
    (my/ghostel-enter-terminal-input)))

(defun my/cwd-terminal-workspace-label ()
  "Return the current tab name in a form safe for terminal names."
  (let* ((name (or (my/tab-current-property 'name) "default"))
         (label (replace-regexp-in-string "[^[:alnum:]_.-]+" "-" name))
         (label (string-trim label "-+" "-+")))
    (if (string-empty-p label) "default" label)))

(defun my/cwd-terminal-name (directory kind id &optional workspace-label)
  "Return a readable terminal name for DIRECTORY of KIND and ID."
  (let* ((project (file-name-nondirectory (directory-file-name directory)))
         (project (replace-regexp-in-string "[^[:alnum:]_.-]+" "-" project))
         (project (string-trim project "-+" "-+"))
         (project (if (string-empty-p project) "root" project))
         (hash (substring (secure-hash 'sha1 directory) 0 8))
         (label (or workspace-label (my/cwd-terminal-workspace-label))))
    (format "%s--%s--%s-%s-%d" project hash kind label id)))

(defun my/next-project-ghostel-id (directory workspace-label)
  "Return the next Ghostel ID for DIRECTORY and WORKSPACE-LABEL."
  (let* ((key (cons directory workspace-label))
         (id (1+ (or (alist-get key my/project-ghostel-id-sequences nil nil #'equal)
                     0))))
    (setf (alist-get key my/project-ghostel-id-sequences nil nil #'equal) id)
    id))

(defun my/toggle-project-terminal (cache-symbol key create target-live-p)
  "Toggle the terminal in CACHE-SYMBOL selected by KEY.

CREATE receives KEY and returns its target descriptor.  TARGET-LIVE-P receives
a target descriptor and returns non-nil when its backing terminal is live."
  (let* ((entry
          (cl-find-if
           (lambda (candidate)
             (eq (plist-get (cdr candidate) :buffer) (current-buffer)))
           (symbol-value cache-symbol)))
         (key (if entry (car entry) key))
         (target (if entry
                     (cdr entry)
                   (alist-get key (symbol-value cache-symbol) nil nil #'equal)))
         (buffer (plist-get target :buffer))
         (live (funcall target-live-p target))
         (window (and live (get-buffer-window buffer (selected-frame)))))
    (if window
        (quit-window nil window)
      (with-temp-message (unless live (format "Opening terminal in %s..." key))
        (unless live (redisplay))
        (unless live
          (setq target (funcall create key)
                buffer (plist-get target :buffer))
          (setf (alist-get key (symbol-value cache-symbol) nil nil #'equal) target))
        (pop-to-buffer buffer)
        (with-current-buffer buffer
          (my/ghostel-enter-terminal-input))))
    (my/send-text-save-last-target target)))

(defun my/create-cwd-zmx-terminal (directory)
  "Create the persistent zmx terminal for DIRECTORY."
  (let* ((name (my/cwd-terminal-name directory "z" 1))
         (default-directory directory)
         (descriptor (list :type 'zmx
                           :name name
                           :directory directory
                           :cwd (or (file-remote-p directory 'localname)
                                    directory)))
         (display-buffer-overriding-action my/right-split-action))
    (term-sessions-open descriptor nil)
    (let ((buffer (current-buffer)))
      (unless (buffer-live-p buffer)
        (user-error "Opened zmx terminal did not return a live buffer"))
      (plist-put descriptor :buffer buffer))))

(defun my/open-cwd-terminal ()
  "Toggle the persistent zmx terminal for the current project or directory."
  (interactive)
  (my/toggle-project-terminal
   'my/cwd-terminal-targets
   (my/cwd-terminal-directory)
   #'my/create-cwd-zmx-terminal
   (lambda (target) (buffer-live-p (plist-get target :buffer)))))

(defun my/create-project-ghostel (key)
  "Create the Ghostel terminal selected by project/workspace KEY."
  (let* ((directory (car key))
         (label (cdr key))
         (id (my/next-project-ghostel-id directory label))
         (name (my/cwd-terminal-name directory "g" id label)))
    (my/create-ghostel-terminal-in-split name directory my/right-split-action)))

(defun my/open-project-ghostel ()
  "Toggle the Ghostel terminal for the current project or directory."
  (interactive)
  (require 'ghostel)
  (my/toggle-project-terminal
   'my/project-ghostel-targets
   (cons (my/cwd-terminal-directory) (my/cwd-terminal-workspace-label))
   #'my/create-project-ghostel
   #'my/ghostel-target-live-p))

(defun my/send-text-deliver (target text replay)
  "Deliver TEXT to TARGET, clearing stale object targets during REPLAY."
  (pcase (plist-get target :type)
    ('zmx
     (let ((default-directory (plist-get target :directory)))
       (term-sessions-send (plist-get target :name) (concat text "\r"))))
    ('ghostel
     (require 'ghostel)
     (let ((buffer (plist-get target :buffer)))
       (unless
           (condition-case error-data
               (when (my/ghostel-target-live-p target)
                 (with-current-buffer buffer
                   (ghostel-paste-string text))
                 (when (my/ghostel-target-live-p target)
                   (with-current-buffer buffer
                     (ghostel-send-key "return"))
                   (my/ghostel-target-live-p target)))
             (error
              (when (and replay (not (my/ghostel-target-live-p target)))
                (my/send-text-save-last-target nil))
              (signal (car error-data) (cdr error-data))))
         (when replay
           (my/send-text-save-last-target nil))
         (user-error "Ghostel target is no longer available"))))
    ('process
     (let ((buffer (plist-get target :buffer))
           (process (plist-get target :process)))
       (unless (and (buffer-live-p buffer)
                    (process-live-p process)
                    (eq process (get-buffer-process buffer)))
         (when replay
           (my/send-text-save-last-target nil))
         (user-error "Process target is no longer available"))
       (process-send-string process text)))
    ('buffer
     (let ((buffer (plist-get target :buffer)))
       (unless (buffer-live-p buffer)
         (when replay
           (my/send-text-save-last-target nil))
         (user-error "Writable buffer target is no longer available"))
       (with-current-buffer buffer
         (when buffer-read-only
           (user-error "Writable buffer target is now read-only"))
         (insert text))))
    (_
     (user-error "Unknown text target descriptor"))))

(defun my/send-text-to-target (text)
  "Prompt for a target, then deliver TEXT."
  (let ((source-directory default-directory)
        (target-class
         (completing-read
          "Target: "
          '("zmx" "buffer" "ghostty")
          nil t))
        target)
    (pcase target-class
      ("zmx"
       (let* ((default-directory source-directory)
              (selection
               (completing-read
                "zmx target: "
                '("existing session" "create new")
                nil t))
              (entry
               (if (string= selection "existing session")
                   (my/read-zmx-session-entry "zmx session: " t)
                 (let ((name (read-string "New zmx session name: "))
                       (directory (my/project-command-directory)))
                   (list :name name
                         :directory directory
                         :cwd (or (file-remote-p directory 'localname) directory))))))
         (when (string-empty-p (plist-get entry :name))
           (user-error "zmx session name cannot be empty"))
         (when (string= selection "create new")
           (let ((display-buffer-overriding-action my/right-split-action))
             (term-sessions-open entry nil)
             (let ((buffer (current-buffer)))
               (with-current-buffer buffer
                 (my/ghostel-enter-terminal-input)))))
         (setq target (plist-put (copy-sequence entry) :type 'zmx))))
      ("buffer"
       (require 'ghostel)
       (let ((ghostel-buffers (ghostel-buffer-list))
             candidates
             ambiguous-buffers)
         (dolist (buffer (buffer-list))
           (let ((process (get-buffer-process buffer)))
             (cond
              ((memq buffer ghostel-buffers)
               (when (process-live-p process)
                 (push (cons (buffer-name buffer)
                             (list :type 'ghostel
                                   :buffer buffer
                                   :process process))
                       candidates)))
              ((process-live-p process)
               (with-current-buffer buffer
                 (push (cons (buffer-name buffer)
                             (list :type 'process
                                   :buffer buffer
                                   :process process))
                       candidates)
                 (unless buffer-read-only
                   (push buffer ambiguous-buffers))))
              (t
               (with-current-buffer buffer
                 (unless buffer-read-only
                   (push (cons (buffer-name buffer)
                               (list :type 'buffer :buffer buffer))
                         candidates)))))))
         (setq candidates (nreverse candidates))
         (unless candidates
           (user-error "No buffers can accept input"))
         (let ((name (completing-read "Buffer: " candidates nil t)))
           (setq target (alist-get name candidates nil nil #'string=))
           (when (memq (plist-get target :buffer) ambiguous-buffers)
             (pcase (completing-read
                     "Buffer operation: "
                     '("send raw text" "insert at point")
                     nil t)
               ("send raw text")
               ("insert at point"
                (setq target (list :type 'buffer
                                   :buffer (plist-get target :buffer))))
               (_
                (user-error "Unknown buffer operation")))))))
      ("ghostty"
       (require 'ghostel)
       (let (candidates)
         (dolist (buffer (ghostel-buffer-list))
           (let ((target (list :type 'ghostel
                               :buffer buffer
                               :process (get-buffer-process buffer))))
             (when (my/ghostel-target-live-p target)
               (push (cons (format "buffer: %s" (buffer-name buffer)) target)
                     candidates))))
         (setq candidates
               (append (nreverse candidates)
                       (list (cons "create new" 'create-new))))
         (let ((selection (completing-read "Ghostty: " candidates nil t)))
           (if (string= selection "create new")
               (let ((name (read-string "Ghostty buffer name (optional): "))
                     buffer)
                 (let ((default-directory (my/project-command-directory)))
                   (setq buffer
                         (ghostel-create name my/right-split-action)))
                 (setq target (list :type 'ghostel
                                    :buffer buffer
                                    :process (get-buffer-process buffer)))
                 (unless (my/ghostel-target-live-p target)
                   (user-error "Created Ghostty buffer cannot accept input")))
             (setq target (alist-get selection candidates nil nil #'string=))))))
      (_
       (user-error "Unknown text target selection")))
    (my/send-text-deliver target text nil)
    (my/send-text-save-last-target target)))

(defun my/send-text-send-to-last-target (text)
  "Replay the current tab's last successful target with TEXT, or choose one."
  (let ((target (my/tab-current-property 'my/send-text-last-target)))
    (if target
        (my/send-text-deliver target text t)
      (my/send-text-to-target text))))

(defun my/send-region-or-buffer ()
  "Choose a target for the active region or accessible buffer contents."
  (interactive)
  (my/send-text-to-target
   (if (use-region-p)
       (buffer-substring-no-properties (region-beginning) (region-end))
     (buffer-substring-no-properties (point-min) (point-max)))))

(defun my/send-region-or-buffer-to-last-target ()
  "Replay active text to this tab's last target, or choose one when absent."
  (interactive)
  (my/send-text-send-to-last-target
   (string-remove-suffix
    "\n"
    (if (use-region-p)
        (buffer-substring-no-properties (region-beginning) (region-end))
      (buffer-substring-no-properties (point-min) (point-max))))))

(defun my/markdown-fenced-code-body ()
  "Return the complete fenced Markdown code body at point.
Signal a user error when point is not in a complete fenced code block."
  (cond
   ((eq major-mode 'markdown-ts-mode)
    (let* ((node (treesit-node-at (point) 'markdown))
           (block
            (and node
                 (treesit-parent-until
                  node
                  (lambda (candidate)
                    (string= (treesit-node-type candidate)
                             "fenced_code_block"))
                  t))))
      (unless block
        (user-error "Point is not in a fenced Markdown code block"))
      (let (delimiters content)
        (dolist (child (treesit-node-children block))
          (cond
           ((string= (treesit-node-type child)
                     "fenced_code_block_delimiter")
            (push child delimiters))
           ((string= (treesit-node-type child) "code_fence_content")
            (setq content child))))
        (unless (= (length delimiters) 2)
          (user-error "Markdown fenced code block is incomplete"))
        (if content
            (buffer-substring-no-properties (treesit-node-start content)
                                            (treesit-node-end content))
          ""))))
   ((derived-mode-p 'markdown-mode)
    (let ((bounds (markdown-get-enclosing-fenced-block-construct)))
      (unless bounds
        (user-error "Point is not in a complete fenced Markdown code block"))
      (save-excursion
        (goto-char (car bounds))
        (unless (looking-at "^[ \\t]*\\(`\\{3,\\}\\|~\\{3,\\}\\).*$")
          (user-error "Point is not in a backtick or tilde fenced code block"))
        (let* ((fence (match-string-no-properties 1))
               (fence-character (aref fence 0))
               (fence-length (length fence))
               (content-start (progn (forward-line 1) (point)))
               (closing-regexp
                (format "^[ \\t]*%c\\{%d,\\}[ \\t]*$"
                        fence-character fence-length))
               closing)
          (while (and (< (point) (cadr bounds)) (not closing))
            (if (looking-at closing-regexp)
                (setq closing (line-beginning-position))
              (forward-line 1)))
          (unless closing
            (user-error "Markdown fenced code block is incomplete"))
          (buffer-substring-no-properties content-start closing)))))
   (t
    (user-error "Not in a Markdown buffer"))))

(defun my/send-markdown-fenced-code-to-last-target ()
  "Send fenced Markdown code to the last terminal target.
Execution occurs in the target terminal's current shell or REPL and needs a
suitable interpreter.  No results are written back to the Markdown file."
  (interactive)
  (my/send-text-send-to-last-target (my/markdown-fenced-code-body)))

(defun my/send-markdown-fenced-code-to-target ()
  "Choose a terminal target and send fenced Markdown code to it.
Execution occurs in the target terminal's current shell or REPL and needs a
suitable interpreter.  No results are written back to the Markdown file."
  (interactive)
  (my/send-text-to-target (my/markdown-fenced-code-body)))

(defun my/create-ghostel-terminal-in-split (&optional name directory display-action)
  "Create a nonpersistent Ghostel terminal and save it for this tab.
NAME remains explicit, DIRECTORY defaults to `default-directory', and
DISPLAY-ACTION defaults to `my/right-split-action'."
  (interactive
   (let ((directory (my/project-command-directory)))
     (list (read-string "Ghostel buffer name (optional): ") directory)))
  (unless directory
    (setq directory (my/project-command-directory)))
  (unless display-action
    (setq display-action my/right-split-action))
  (require 'ghostel)
  (let* ((default-directory directory)
         (buffer
          (ghostel-create name display-action))
         (target (list :type 'ghostel
                       :directory directory
                       :buffer buffer
                       :process (get-buffer-process buffer))))
    (unless (my/ghostel-target-live-p target)
      (user-error "Created Ghostel buffer cannot accept input"))
    (my/send-text-save-last-target target)))

(defun my/open-or-create-zmx-session-in-split
    (&optional entry command display-action)
  "Open or create zmx session ENTRY in a split and save it for this tab.
COMMAND is passed to `term-sessions-open'.  DISPLAY-ACTION defaults to
`my/right-split-action'."
  (interactive
   (let* ((directory (my/project-command-directory))
          (default-directory directory)
          (entry (progn
                   (require 'term-sessions-list)
                   (my/read-zmx-session-entry "zmx session: " nil)))
          (name (plist-get entry :name))
          (command
           (when (and current-prefix-arg
                      (not (plist-member entry :session)))
             (read-string "Command for new session (optional): "))))
     (when (string-empty-p name)
       (user-error "zmx session name cannot be empty"))
     (list entry
           (unless (string-empty-p (or command "")) command)
           my/right-split-action)))
  (unless display-action
    (setq display-action my/right-split-action))
  (let ((default-directory (plist-get entry :directory))
        (display-buffer-overriding-action display-action))
    (when (string-empty-p (plist-get entry :name))
      (user-error "zmx session name cannot be empty"))
    (term-sessions-open entry command)
    (let ((buffer (current-buffer)))
      (my/send-text-save-last-target
       (plist-put (copy-sequence entry) :type 'zmx))
      (with-current-buffer buffer
        (my/ghostel-enter-terminal-input)))))

(defvar my/zmx-terminal-name-sequence 0
  "Sequence used to keep generated zmx terminal names unique.")

(defun my/create-zmx-terminal-in-split (display-action)
  "Create a fresh persistent zmx terminal using DISPLAY-ACTION."
  (let* ((directory (my/project-command-directory))
         (directory-name
          (file-name-nondirectory
           (directory-file-name (expand-file-name directory))))
         (readable-name
          (replace-regexp-in-string
           "[^[:alnum:]_.-]+" "-"
           (if (string-empty-p directory-name) "root" directory-name)))
         (name (format "emacs-%s-%s-%d-%d"
                       readable-name
                       (format-time-string "%Y%m%d-%H%M%S")
                       (emacs-pid)
                       (cl-incf my/zmx-terminal-name-sequence)))
         (entry (list :name name
                      :directory directory
                      :cwd (or (file-remote-p directory 'localname)
                               directory))))
    (my/open-or-create-zmx-session-in-split entry nil display-action)))

(defun my/create-zmx-terminal-right ()
  "Create a fresh persistent zmx terminal in a right-side split."
  (interactive)
  (my/create-zmx-terminal-in-split my/right-split-action))

(defun my/create-zmx-terminal-below ()
  "Create a fresh persistent zmx terminal in a below split."
  (interactive)
  (my/create-zmx-terminal-in-split my/below-split-action))

(defvar my/annotations nil
  "Queued source annotations awaiting explicit target selection.")

(defvar my/annotation-next-id 0
  "Next session-local identifier for queued source annotations.")

(defun my/annotate-region (begin end annotation)
  "Queue the region from BEGIN to END with ANNOTATION."
  (interactive
   (if (use-region-p)
       (list (region-beginning) (region-end)
             (read-string "Annotation: "))
     (user-error "Select a region to annotate")))
  (push (list :source (or buffer-file-name (buffer-name))
              :id (cl-incf my/annotation-next-id)
              :start-line (line-number-at-pos begin t)
              :end-line (line-number-at-pos (max begin (1- end)) t)
              :mode major-mode
              :annotation annotation
              :text (buffer-substring-no-properties begin end))
        my/annotations)
  (message "Queued annotation %d" (length my/annotations)))

(defun my/annotate-current-hunk (annotation)
  "Queue the current diff-hl hunk with ANNOTATION."
  (interactive (list (read-string "Annotation: ")))
  (let (begin end patch text)
    (save-mark-and-excursion
      (diff-hl-mark-hunk)
      (setq begin (point)
            end (mark)
            text (buffer-substring-no-properties begin end))
      (let ((hunk (diff-hl-show-hunk-buffer)))
        (with-current-buffer (car hunk)
          (let ((hunk-begin (point-min))
                (hunk-end (point-max)))
            (save-restriction
              (widen)
              (save-excursion
                (goto-char hunk-begin)
                (re-search-backward "^@@" nil t)
                (setq patch
                      (buffer-substring-no-properties (point) hunk-end))))))))
    (push (list :source (or buffer-file-name (buffer-name))
                :id (cl-incf my/annotation-next-id)
                :start-line (line-number-at-pos begin t)
                :end-line (line-number-at-pos (max begin (1- end)) t)
                :mode major-mode
                :annotation annotation
                :patch patch
                :text text)
          my/annotations)
    (message "Queued annotation %d" (length my/annotations))))

(defun my/annotate-send-all (request)
  "Send queued annotations with optional overall REQUEST."
  (interactive (list (read-string "Overall request (optional): ")))
  (unless my/annotations
    (user-error "No annotations are queued"))
  (let ((prompt "# Review annotations\n"))
    (unless (string-empty-p request)
      (setq prompt (concat prompt "\n## Overall request\n\n" request "\n")))
    (dolist (item (reverse my/annotations))
      (let ((patch (plist-get item :patch))
            (text (plist-get item :text))
            (language (string-remove-suffix
                       "-ts"
                       (string-remove-suffix
                        "-mode" (symbol-name (plist-get item :mode))))))
        (setq language
              (pcase language
                ("c++" "cpp")
                ("js" "javascript")
                ("emacs-lisp" "elisp")
                ((or "text" "fundamental") "")
                (_ language)))
        (setq prompt
              (concat prompt
                      "\n## " (plist-get item :source)
                      ":" (number-to-string (plist-get item :start-line))
                      "-" (number-to-string (plist-get item :end-line))
                      "\n\n"
                      (plist-get item :annotation) "\n\n"))
        (dolist (section (append (and patch (list (list patch "diff")))
                                 (list (list text language))))
          (let ((content (car section))
                (language (cadr section))
                (fence "```")
                (start 0))
            (while (string-match "`+" content start)
              (setq fence
                    (make-string (max (length fence)
                                      (1+ (length (match-string 0 content)))) ?`)
                    start (match-end 0)))
            (setq prompt (concat prompt fence language "\n" content "\n" fence "\n"))
            (when (string= language "diff")
              (setq prompt (concat prompt "\n")))))))
    (my/send-text-to-target prompt)
    (setq my/annotations nil)))

(define-derived-mode my/annotations-mode special-mode "Review Annotations"
  "Major mode for reviewing queued source annotations.")

(defconst my/annotations-buffer-name "*Review Annotations*"
  "Buffer name for the annotation review queue.")

(defun my/annotations-render ()
  "Render `my/annotations' in the current review buffer."
  (let ((inhibit-read-only t))
    (erase-buffer)
    (if my/annotations
        (dolist (item (reverse my/annotations))
          (let ((begin (point))
                (patch (plist-get item :patch)))
            (insert (format "[%s] %s:%d-%d queued\n"
                            (plist-get item :id)
                            (plist-get item :source)
                            (plist-get item :start-line)
                            (plist-get item :end-line)))
            (insert "Note: " (plist-get item :annotation) "\n")
            (when patch
              (insert "\nPatch:\n" patch "\n"))
            (insert "\nSource:\n" (plist-get item :text) "\n\n")
            (add-text-properties begin (point)
                                 (list 'my/annotation-id
                                       (plist-get item :id)))))
      (insert "No annotations are queued.\n"))
    (goto-char (point-min))))

(defun my/annotations-current-item ()
  "Return the queued annotation rendered at point."
  (let ((id (get-text-property (point) 'my/annotation-id)))
    (or (cl-find id my/annotations :key (lambda (item) (plist-get item :id)))
        (user-error "No annotation at point"))))

(defun my/annotations-next ()
  "Move to the next annotation in the review queue."
  (interactive)
  (let ((id (get-text-property (point) 'my/annotation-id))
        (position (point)))
    (while (and (< position (point-max))
                (or (not (get-text-property position 'my/annotation-id))
                    (equal (get-text-property position 'my/annotation-id) id)))
      (setq position
            (next-single-property-change position 'my/annotation-id
                                         nil (point-max))))
    (if (< position (point-max))
        (goto-char position)
      (user-error "No next annotation"))))

(defun my/annotations-previous ()
  "Move to the previous annotation in the review queue."
  (interactive)
  (let ((id (get-text-property (point) 'my/annotation-id))
        (position (point))
        result)
    (while (and (> position (point-min)) (not result))
      (setq position
            (previous-single-property-change position 'my/annotation-id
                                             nil (point-min)))
      (when (and (get-text-property position 'my/annotation-id)
                 (not (equal (get-text-property position 'my/annotation-id) id)))
        (setq result position)))
    (if result
        (goto-char result)
      (user-error "No previous annotation"))))

(defun my/annotations-visit ()
  "Visit the source location for the annotation at point."
  (interactive)
  (let* ((item (my/annotations-current-item))
         (source (plist-get item :source))
         (buffer (get-buffer source)))
    (if buffer
        (pop-to-buffer buffer)
      (find-file source))
    (goto-char (point-min))
    (forward-line (1- (plist-get item :start-line)))))

(defun my/annotations-edit ()
  "Edit the note for the annotation at point."
  (interactive)
  (let ((item (my/annotations-current-item)))
    (setf (plist-get item :annotation)
          (read-string "Annotation: " (plist-get item :annotation)))
    (my/annotations-refresh)))

(defun my/annotations-delete ()
  "Delete the annotation at point from the queue."
  (interactive)
  (let ((item (my/annotations-current-item)))
    (setq my/annotations (delq item my/annotations))
    (my/annotations-render)
    (message "Deleted annotation")))

(defun my/annotations-refresh ()
  "Refresh the review queue while preserving the current annotation."
  (interactive)
  (let ((id (plist-get (my/annotations-current-item) :id)))
    (my/annotations-render)
    (while (and (< (point) (point-max))
                (not (equal (get-text-property (point) 'my/annotation-id) id)))
      (goto-char (next-single-property-change
                  (point) 'my/annotation-id nil (point-max))))))

(defun my/annotations-send ()
  "Prompt for an overall request and explicitly send the review queue."
  (interactive)
  (call-interactively #'my/annotate-send-all)
  (my/annotations-render))

(defun my/annotations-show ()
  "Display the queued source annotations for review."
  (interactive)
  (let ((buffer (get-buffer-create my/annotations-buffer-name)))
    (with-current-buffer buffer
      (unless (derived-mode-p 'my/annotations-mode)
        (my/annotations-mode))
      (my/annotations-render))
    (pop-to-buffer buffer)))

(keymap-set my/annotations-mode-map "n" #'my/annotations-next)
(keymap-set my/annotations-mode-map "p" #'my/annotations-previous)
(keymap-set my/annotations-mode-map "RET" #'my/annotations-visit)
(keymap-set my/annotations-mode-map "e" #'my/annotations-edit)
(keymap-set my/annotations-mode-map "d" #'my/annotations-delete)
(keymap-set my/annotations-mode-map "g" #'my/annotations-refresh)
(keymap-set my/annotations-mode-map "s" #'my/annotations-send)
(keymap-set my/annotations-mode-map "q" #'quit-window)

(provide 'my-send-text)

;;; my-send-text.el ends here
