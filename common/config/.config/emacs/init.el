;;; init.el  -*- lexical-binding: t; outline-regexp: ";; SECTION: \\|("; -*-

;; SECTION: Bootstrap and environment
;; Fresh machines require Emacs 31.1+ with modules and native Tree-sitter, Git,
;; a C/C++ compiler and linker, ripgrep (`rg'), fd, zmx, aspell, multimarkdown,
;; LaTeX, and dvisvgm.  Difftastic (`difft') is optional and enables structural
;; Magit diffs.  Eglot starts automatically in configured modes when the
;; project's language server is installed.  Language servers are optional.
;; Graphical Emacs also requires JetBrains Mono and Symbols Nerd Font Mono.  The
;; macOS provisioner installs Symbols Nerd Font Mono; other systems must install
;; the same font family through their system font installation path.
;; The first startup installs missing packages and Ghostel's native module.
;; After linking this profile into ~/.config, install Tree-sitter grammars with:
;; emacs --batch -Q -l ~/.config/emacs/install-tree-sitter-grammars.el

(require 'use-package)

(use-package package
  :catch nil
  :config
  (setq package-archives '(("melpa" . "https://melpa.org/packages/")
                           ("elpa" . "https://elpa.gnu.org/packages/"))))

(require 'package-vc)

(setq config/directory
      (file-name-directory (or load-file-name user-init-file))
      config-path (expand-file-name "init.el" config/directory))

;; Package installs can save selections immediately or from after-init-hook.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror 'nomessage)
(unless package--initialized
  (package-initialize))

(defun config/package/install-pinned (name spec revision)
  "Install NAME from SPEC at REVISION and activate the verified checkout."
  ;; Keep the declared source available for package-vc, including :lisp-dir
  ;; for checkouts provisioned before this configuration registered the spec.
  (setf (alist-get name package-vc-selected-packages nil nil #'string=) spec)
  (unless (package-get-descriptor name 'installed #'package-vc-p)
    (package-vc-install (cons name spec) revision))
  (let ((descriptors (seq-filter #'package-vc-p (alist-get name package-alist))))
    (unless descriptors
      (error "%s has no VC checkout at expected revision %s" name revision))
    (dolist (descriptor descriptors)
      ;; Reload must see checkout changes made outside this Emacs process.
      (let* ((vc-file-prop-obarray (obarray-make 17))
             (actual (package-vc-commit descriptor)))
        (unless (equal actual revision)
          (error "%s is checked out at %s, expected %s" name actual revision))))

    (let* ((descriptor (car descriptors))
           (directory (directory-file-name
                       (package-vc--checkout-dir descriptor 'lisp-dir))))
      ;; Initial package activation can favor a higher-version archive copy
      ;; or skip the checkout in favor of a built-in library.
      (unless (member directory load-path)
        (package-activate-1 descriptor))
      (setq load-path (cons directory (delete directory load-path))))))

(use-package transient
  :preface
  (config/package/install-pinned
   'transient '(:url "https://github.com/magit/transient.git")
   "03c8ccc6aab24021787aada2be12d64cb1f436e8"))

(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(custom-safe-themes
   '("5c7720c63b729140ed88cf35413f36c728ab7c70f8cd8422d9ee1cedeb618de5"
     "87fa3605a6501f9b90d337ed4d832213155e3a2e36a512984f83e847102a42f4"
     "b5fd9c7429d52190235f2383e47d340d7ff769f141cd8f9e7a4629a81abc6b19"
     "921f165deb8030167d44eaa82e85fcef0254b212439b550a9b6c924f281b5695"
     "7ec8fd456c0c117c99e3a3b16aaf09ed3fb91879f6601b1ea0eeaee9c6def5d9"
     "166a2faa9dc5b5b3359f7a31a09127ebf7a7926562710367086fcc8fc72145da"
     "a9eeab09d61fef94084a95f82557e147d9630fbbb82a837f971f83e66e21e5ad"
     "2ab8cb6d21d3aa5b821fa638c118892049796d693d1e6cd88cb0d3d7c3ed07fc"
     "e14289199861a5db890065fdc5f3d3c22c5bac607e0dbce7f35ce60e6b55fc52"
     "7e068da4ba88162324d9773ec066d93c447c76e9f4ae711ddd0c5d3863489c52"
     "1a1ac598737d0fcdc4dfab3af3d6f46ab2d5048b8e72bc22f50271fd6d393a00"
     "d268b67e0935b9ebc427cad88ded41e875abfcc27abd409726a92e55459e0d01"
     "1704976a1797342a1b4ea7a75bdbb3be1569f4619134341bd5a4c1cfb16abad4"
     "7a7b1d475b42c1a0b61f3b1d1225dd249ffa1abb1b7f726aec59ac7ca3bf4dae"
     "37768a79b479684b0756dec7c0fc7652082910c37d8863c35b702db3f16000f8"
     default))
 '(warning-suppress-log-types
   '((org-element org-element-cache) (org-element org-element-parser)
     (comp))))
(setq gc-cons-threshold (* 1000 1024 1024)
      read-process-output-max (* 1024 1024)
)

(use-package saveplace
  :config (save-place-mode 1))

;; https://www.fromkk.com/posts/preview-latex-in-org-mode-with-emacs-in-macos/
(use-package exec-path-from-shell
  :ensure t
  :config (exec-path-from-shell-initialize)
)
(use-package load-env-vars
  :ensure t
  :config
  (load-env-vars "~/.secrets")
  (load-env-vars "~/.zshrc")
)

(use-package server
  :catch nil
  :config
  (setq server-kill-new-buffers t
        server-use-tcp nil
        server-name "main")
  (setenv "EDITOR" "emacsclient")
  (setenv "EMACS_SOCKET_NAME" server-name)
  (unless (or noninteractive (daemonp) (server-running-p server-name))
    (server-start)))

;; SECTION: Help and configuration
;; Built-in operations use the leader help map:
;; h o customize, h h info, h m man, h f describe-function,
;; h v describe-variable, h c describe-command, h k describe-key,
;; h l display-line-numbers-mode, s H describe-face.

(defun config/reload ()
  "Reload the active Emacs configuration."
  (interactive)
  (load (or user-init-file config-path) nil nil t))

(defun config/open ()
  "Visit the active Emacs configuration."
  (interactive)
  (find-file (or user-init-file config-path)))

(use-package outline
  :hook (emacs-lisp-mode . outline-minor-mode))

;; SECTION: Editing
;; Global operations: keypad Delete delete-word, s-v yank, C-c C-c eval-region.

;; backup files
(let ((backup-dir "~/tmp/emacs/backups")
      (auto-saves-dir "~/tmp/emacs/auto-saves/"))
  (dolist (dir (list backup-dir auto-saves-dir))
    (make-directory dir t))
  (setq backup-directory-alist `(("." . ,backup-dir)) auto-save-file-name-transforms `((".*" ,auto-saves-dir t))
        auto-save-list-file-prefix (concat auto-saves-dir ".saves-")))

(setq backup-by-copying t    ; Don't delink hardlinks
      delete-old-versions t  ; Clean up the backups
      version-control t      ; Use version numbers on backups,
      kept-new-versions 5    ; keep some new versions
      kept-old-versions 3)   ; and some old ones, too

(add-hook 'before-save-hook 'delete-trailing-whitespace)
(setq require-final-newline t)

(use-package autorevert
  :config
  (setq auto-revert-remote-files nil)
  (global-auto-revert-mode 1))

(electric-indent-mode 1)

(use-package tramp
  :custom
  (tramp-completion-reread-directory-timeout nil)
  (tramp-default-method "sshx")
  (tramp-use-connection-share nil)
  :config
  (dolist (method '("ssh" "sshx"))
    ;; The bundled TRAMP parser does not follow SSH Include directives.
    (tramp-set-completion-function method
      (append '((tramp-parse-sconfig "/etc/ssh_config")
                (tramp-parse-sconfig "~/.ssh/config"))
              (mapcar (lambda (file) (list #'tramp-parse-sconfig file))
                      (file-expand-wildcards "~/.ssh/omnistation_config")))))

  (setq tramp-message-show-message nil)
  (add-to-list 'tramp-remote-path 'tramp-own-remote-path)

  ;; https://coredumped.dev/2025/06/18/making-tramp-go-brrrr./
  (setq remote-file-name-inhibit-locks t
        tramp-use-scp-direct-remote-copying t
        remote-file-name-inhibit-auto-save-visited t)

  (setq tramp-copy-size-limit (* 1024 1024) ;; 1MB
        tramp-verbose 2)

  (add-to-list 'tramp-connection-properties
    '("^/sshx:" "remote-shell" "/bin/bash"))

  (connection-local-set-profile-variables
   'remote-direct-async-process
   '((tramp-direct-async-process . t)))

  (connection-local-set-profiles
   '(:application tramp :protocol "scp")
   'remote-direct-async-process)

  ;; Speed up TRAMP
  (setq tramp-backup-directory-alist `((".*" . ,(cdar backup-directory-alist)))
        tramp-auto-save-directory "~/tmp/tramp-autosave"
        tramp-chunksize nil))

;; line numbers
(column-number-mode 1)
(use-package display-line-numbers
  :config
  (global-display-line-numbers-mode 0)
  (setq display-line-numbers-type 'relative)
  (add-hook 'prog-mode-hook #'display-line-numbers-mode))

(setopt kill-region-dwim 'unix-word)

(defun edit/cut-region-or-line () (interactive)
    (cond
          ((region-active-p) (kill-region (region-beginning) (region-end)))
          ('t (kill-whole-line))
    )
)

(defun edit/copy-region-or-line () (interactive)
    (cond
          ((region-active-p) (kill-ring-save (region-beginning) (region-end)))
          ('t (kill-ring-save (line-beginning-position)
                              (line-beginning-position 2)))
    )
)

(setq-default indent-tabs-mode nil)  ; Use spaces instead of tabs
(setq-default tab-width 2)           ; Set tab width to 2
(setq-default standard-indent 2)     ; Set standard indent to 2

;; SECTION: View

;; mode line
(setopt mode-line-compact 'long)
(setq-default mode-line-format
              '("%e"
                mode-line-front-space
                mode-line-modified
                mode-line-remote
                mode-line-window-dedicated
                mode-line-buffer-identification
                (project-mode-line project-mode-line-format)
                (vc-mode vc-mode)
                mode-line-format-right-align
                mode-line-misc-info
                mode-line-modes
                mode-line-position
                mode-line-end-spaces))

(add-to-list
 'custom-theme-load-path
 (expand-file-name "themes" (file-name-directory (or load-file-name user-init-file))))
(load-theme 'mig-zenbones-light t)

(use-package olivetti
  :ensure t
  :commands olivetti-mode
  :init (setq olivetti-body-width .67))

(defvar view/font/default-size 13.5)

(set-face-attribute 'default nil
  :font (font-spec :family "JetBrains Mono"
                   :size view/font/default-size
                   :fallback '("Apple Color Emoji"
                              "Apple Symbols"
                              "Menlo")))
(set-fontset-font t '(#xe000 . #xf8ff)
                  (font-spec :family "Symbols Nerd Font Mono") nil 'prepend)
(set-fontset-font t '(#xf0000 . #xffffd)
                  (font-spec :family "Symbols Nerd Font Mono") nil 'prepend)

(show-paren-mode 1)
(tool-bar-mode -1)          ; Disable the toolbar
(scroll-bar-mode -1)        ; Disable visible scrollbar
(set-fringe-mode 10)        ; Give some breathing room
(menu-bar-mode -1)          ; Disable the menu bar
(blink-cursor-mode 0)
(setq ring-bell-function 'ignore)
(winner-mode 1)

(setq mac-control-modifier 'control)
(setq mac-option-modifier 'meta)
(setq mac-command-modifier 'super)

(setq visual-line-fringe-indicators '(left-curly-arrow right-curly-arrow))

(defvar-local view/writing/mode-line-scale-cookie nil
  "Mode-line face remapping cookie set by `view/writing/enter'.")

(defun view/writing/update-mode-line-scale (enabled)
  "Replace the writing-mode mode-line remapping when ENABLED is non-nil."
  (when enabled
    (when view/writing/mode-line-scale-cookie
      (face-remap-remove-relative view/writing/mode-line-scale-cookie))
    (setq view/writing/mode-line-scale-cookie
          (face-remap-add-relative
           'mode-line
           :height (expt text-scale-mode-step text-scale-mode-amount)))))

(defun view/font/increase () (interactive)
   (text-scale-adjust 0.5)
   (view/writing/update-mode-line-scale view/writing/mode-line-scale-cookie)
)

(defun view/font/decrease () (interactive)
   (text-scale-adjust -0.5)
   (view/writing/update-mode-line-scale view/writing/mode-line-scale-cookie)
)

(defun view/font/reset () (interactive)
   (text-scale-adjust 0)
   (view/writing/update-mode-line-scale view/writing/mode-line-scale-cookie)
)

(defun view/writing/enter() (interactive)
   (setq olivetti-body-width 60)
   (olivetti-mode 1)
   (text-scale-set 3.0)
   (view/writing/update-mode-line-scale t)
   (display-line-numbers-mode 0)
)

(defun view/writing/enter-without-zoom() (interactive)
   (setq olivetti-body-width 120)
   (olivetti-mode 1)
   (text-scale-set 0.0)
   (when view/writing/mode-line-scale-cookie
     (face-remap-remove-relative view/writing/mode-line-scale-cookie))
   (setq view/writing/mode-line-scale-cookie nil)
   (display-line-numbers-mode 0)
)

(defun view/writing/exit() (interactive)
   (olivetti-mode 0)
   (text-scale-set 0.0)
   (when view/writing/mode-line-scale-cookie
     (face-remap-remove-relative view/writing/mode-line-scale-cookie))
   (setq view/writing/mode-line-scale-cookie nil)
   (display-line-numbers-mode 1)
)
(defun view/writing/center-buffer() (interactive) (olivetti-mode 1))

;; SECTION: Windows
;; The shared window map binds Evil movement (h/j/k/l), splitting (v/%/s/"),
;; resizing (H/J/K/L), window-swap-states (x), balance-windows (=),
;; maximize-window (|), delete-other-windows (z), winner-undo (u), and
;; winner-redo (r). C-b inherits this map with terminal split overrides.

(defun window/toggle-zoom ()
  "Toggle between the selected pane and the current tab's prior layout."
  (interactive)
  (let ((configuration
         (tab/current-property 'my/window-zoom-configuration)))
    (if (window-configuration-p configuration)
        (progn
          (tab/set-current-property 'my/window-zoom-configuration nil)
          (set-window-configuration configuration))
      (unless (one-window-p t)
        (tab/set-current-property 'my/window-zoom-configuration
                                     (current-window-configuration))
        (delete-other-windows)))))

(defun window/swap-previous ()
  "Swap the selected pane with the previous pane in this frame."
  (interactive)
  (let ((pane (previous-window nil 'no-minibuffer nil)))
    (unless (eq pane (selected-window))
      (window-swap-states (selected-window) pane)
      (select-window pane))))

(defun window/swap-next ()
  "Swap the selected pane with the next pane in this frame."
  (interactive)
  (let ((pane (next-window nil 'no-minibuffer nil)))
    (unless (eq pane (selected-window))
      (window-swap-states (selected-window) pane)
      (select-window pane))))

(defun window/layout-panes (frame)
  "Return FRAME's layout panes in order, omitting the pane list itself."
  (seq-remove (lambda (pane) (window-parameter pane 'window/collect-view))
              (window-list frame 'no-minibuffer (frame-first-window frame))))

(defun window/require-pane (target)
  "Return the exact pane in the current layout."
  (let* ((frame (selected-frame))
         (pane (if (windowp target) target
                 (and (eq frame (aref target 1))
                      (eq (tab/current-property 'tab/identity) (aref target 2))
                      (aref target 0)))))
    (unless (memq pane (window/layout-panes frame))
      (user-error "The pane is no longer in the current layout"))
    pane))

(defun picker/window/list ()
  "Select a pane in the current frame and tab."
  (interactive)
  (let* ((frame (selected-frame))
         (tab (tab/identity (assq 'current-tab (tab-bar-tabs))))
         (build (lambda ()
                  (when (and (eq frame (selected-frame))
                             (eq tab (tab/current-property 'tab/identity)))
                    (cl-loop for pane in (window/layout-panes frame)
                             for number from 1
                             collect (cons (format "%d %s" number
                                                   (buffer-name (window-buffer pane)))
                                           (vector pane frame tab)))))))
    (window/open (picker/read-source 'window/pane "Pane: " build))))

(add-to-list 'display-buffer-alist
             '((lambda (buffer-name _action)
                 (and (local-variable-p 'embark--type (get-buffer buffer-name))
                      (eq (buffer-local-value 'embark--type (get-buffer buffer-name))
                          'window/pane)))
               (display-buffer-in-side-window)
               (side . bottom)
               (window-parameters . ((window/collect-view . t)))))

(defun window/open (targets)
  "Select the exact panes in TARGETS in order."
  (interactive (list (selected-window)))
  (dolist (pane (mapcar #'window/require-pane (collect/resolve-targets targets))
                (selected-window))
    (select-window pane)))

(defun window/delete (targets)
  "Close the panes in TARGETS while keeping an ordinary pane."
  (interactive
   (list (or (collect/marked-targets 'window/pane)
             (selected-window))))
  (let* ((targets (collect/resolve-targets targets))
         (panes (mapcar #'window/require-pane targets))
         (frame (selected-frame))
         (remaining (lambda (closing)
                      (seq-some (lambda (pane)
                                  (and (not (memq pane closing))
                                       (not (window-parameter pane 'window-side))))
                                (window/layout-panes frame)))))
    (unless (funcall remaining panes)
      (user-error "Keep at least one ordinary pane"))
    (dolist (target targets)
      (let ((pane (window/require-pane target)))
        (unless (funcall remaining (list pane))
          (user-error "Keep at least one ordinary pane"))
        (delete-window pane)))))

(defun window/copy-identifier (targets &optional field)
  "Copy the displayed buffer name, pane position, or visited file of TARGETS."
  (interactive (list (selected-window)))
  (let ((field (collect/read-copy-field field "Copy pane field: "
                                        '("buffer" "position" "file") "buffer")))
    (collect/copy-strings
     (mapcar (lambda (target)
               (let* ((pane (window/require-pane target))
                      (frame (window-frame pane))
                      (buffer (window-buffer pane)))
                 (pcase field
                   ("buffer" (buffer-name buffer))
                   ("position"
                    (number-to-string
                     (1+ (seq-position (window/layout-panes frame) pane #'eq))))
                   ("file" (buffer-file-name buffer)))))
             (collect/resolve-targets targets)))))

(defvar-keymap window/pane-map
  "o" #'window/open
  "d" #'window/delete
  "w" #'window/copy-identifier)

;; SECTION: Tabs
;; Built-in operations: tab-bar-new-tab (T c), tab-bar-switch-to-prev-tab
;; (w t [), and tab-bar-switch-to-next-tab (w t ]).

(defun tab/select-ninth ()
  "Select the ninth tab."
  (interactive)
  (tab-select 9))

(defun tab/identity (tab)
  "Return TAB's session-local selection identity."
  (or (alist-get 'tab/identity tab)
      (setf (alist-get 'tab/identity (cdr tab)) (make-symbol "tab"))))

(defun tab/current-property (property)
  "Return PROPERTY from the current tab's public property alist."
  (let (result)
    (dolist (tab (tab-bar-tabs))
      (when (eq (car tab) 'current-tab)
        (setq result (alist-get property (cdr tab)))))
    result))

(defun tab/set-current-property (property value)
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

(defun tab/rows (frame)
  "Return selection rows for the live tabs in FRAME."
  (when (frame-live-p frame)
    (with-selected-frame frame
      (cl-loop for tab in (tab-bar-tabs frame)
               for number from 1
               collect (cons (format "%d %s" number (alist-get 'name tab))
                             (vector frame (tab/identity tab)))))))

(defun tab/require-index (target)
  "Return the one-based live index of TARGET in its original frame."
  (pcase-let ((`[,frame ,identity] target))
    (unless (frame-live-p frame)
      (user-error "The tab's frame is no longer live"))
    (with-selected-frame frame
      (or (cl-loop for tab in (tab-bar-tabs frame)
                   for number from 1
                   when (if identity (eq identity (alist-get 'tab/identity tab))
                          (eq (car tab) 'current-tab))
                   return number)
          (user-error "The selected tab is no longer open")))))

(defun picker/tab/list ()
  "Select an existing tab in the current frame."
  (interactive)
  (let ((frame (selected-frame)))
    (tab/open (picker/read-source 'tab/entry "Tab: " (lambda () (tab/rows frame))))))

(defun tab/open (targets)
  "Select the existing tabs in TARGETS in order."
  (interactive
   (let ((frame (selected-frame)))
     (list (picker/read-source 'tab/entry "Tab: " (lambda () (tab/rows frame))))))
  (dolist (target (collect/resolve-targets targets))
    (let ((index (tab/require-index target))
          (frame (aref target 0)))
      (unless (eq frame (selected-frame))
        (select-frame-set-input-focus frame))
      (tab-bar-select-tab index))))

(defun tab/rename (targets &optional name)
  "Rename each selected tab, prompting separately unless NAME is given."
  (interactive
   (list (vector (selected-frame)
                 (tab/identity (assq 'current-tab (tab-bar-tabs))))))
  (dolist (target (collect/resolve-targets targets))
    (let* ((frame (aref target 0))
           (index (tab/require-index target))
           (tab (nth (1- index) (tab-bar-tabs frame)))
           (label (alist-get 'name tab))
           (new-name (or name (read-string (format "New name for tab %s: " label)))))
      (with-selected-frame frame
        (tab-bar-rename-tab new-name (tab/require-index target))))))

(defun tab/delete (targets)
  "Close the selected tabs with native close hooks and last-tab behavior."
  (interactive
   (let* ((frame (selected-frame))
          (row (and (integerp current-prefix-arg)
                    (> current-prefix-arg 0)
                    (nth (1- current-prefix-arg) (tab-bar-tabs)))))
     (list (if (eq (bound-and-true-p embark--type) 'tab/entry)
               (collect/marked-targets)
             (when (and (integerp current-prefix-arg) (not row))
               (user-error "No tab at position %s" current-prefix-arg))
             (vector frame (and row (tab/identity row)))))))
  (dolist (target (collect/resolve-targets targets))
    (let ((index (tab/require-index target)))
      (with-selected-frame (aref target 0)
        (tab-bar-close-tab index)))))

(defun tab/copy-identifier (targets &optional field)
  "Copy names, positions, or last zmx session names from TARGETS."
  (interactive (list (vector (selected-frame) nil)))
  (let ((field (collect/read-copy-field field "Copy tab field: "
                                        '("name" "position" "session") "name")))
    (collect/copy-strings
     (mapcar (lambda (target)
               (let* ((index (tab/require-index target))
                      (tab (nth (1- index) (tab-bar-tabs (aref target 0)))))
                 (pcase field
                   ("name" (alist-get 'name tab))
                   ("position" (number-to-string index))
                   ("session"
                    (let ((session (alist-get 'my/send-text-last-target tab)))
                      (when (eq (plist-get session :type) 'zmx)
                        (plist-get session :name)))))))
             (collect/resolve-targets targets)))))

(defvar-keymap tab/entry-map
  "o" #'tab/open
  "r" #'tab/rename
  "d" #'tab/delete
  "w" #'tab/copy-identifier)

(defcustom project/index/directory "~/projects/"
  "Initial directory of the shared projects-index shell."
  :type 'directory
  :group 'project)

(defun project/open-index-terminal ()
  "Show the shared projects-index shell in this pane and return its buffer."
  (interactive)
  (condition-case err
      (let ((directory (file-name-as-directory (expand-file-name project/index/directory)))
            (display-buffer-overriding-action '(display-buffer-same-window)))
        (make-directory directory t)
        (get-buffer (term-sessions-open-with-frontend
                     (list :name "projects-index" :directory directory)
                     nil 'ghostel t)))
    (error
     (message "Project index terminal unavailable: %s" (error-message-string err))
     (switch-to-buffer (get-scratch-buffer-create)))))

(use-package tab-bar
  :config
  (setopt tab-bar-select-tab-modifiers '(super)
          tab-bar-tab-hints t)
  (setopt tab-bar-new-tab-choice #'project/open-index-terminal))

;; SECTION: Evil
;; Configured editing keys: insert C-g evil-normal-state, insert C-h
;; evil-delete-backward-char-and-join, C-c + / C-c - evil-numbers/inc-at-pt
;; and evil-numbers/dec-at-pt, C-b C-b evil-scroll-page-up.
;; Code navigation and diagnostics below index the remaining Evil aliases.

(use-package evil
   :ensure t
   :init
   (setq evil-want-integration t)
   (setq evil-want-keybinding nil)
   (setq evil-want-C-u-scroll t)
   (setq evil-want-C-i-jump t)
   (setq evil-want-C-w-delete t)
   (setq evil-want-C-w-in-emacs-state t)
   (setq evil-vsplit-window-right t)
   (setq evil-split-window-below t)
   (setq evil-undo-system 'undo-redo)
   (setq evil-mode-line-format '(after . mode-line-front-space)
         evil-normal-state-tag (propertize " NORMAL " 'face 'success)
         evil-insert-state-tag (propertize " INSERT " 'face 'mode-line-emphasis)
         evil-visual-state-tag (propertize " VISUAL " 'face 'warning)
         evil-visual-char-tag (propertize " VISUAL " 'face 'warning)
         evil-visual-line-tag (propertize " V-LINE " 'face 'warning)
         evil-visual-block-tag (propertize " V-BLOCK " 'face 'warning)
         evil-replace-state-tag (propertize " REPLACE " 'face 'error)
         evil-operator-state-tag (propertize " OPERATOR " 'face 'warning)
         evil-motion-state-tag (propertize " MOTION " 'face 'shadow)
         evil-emacs-state-tag (propertize " EMACS " 'face 'mode-line-emphasis))
   (setq-default evil-symbol-word-search t)

   :config
   (evil-mode 1)
   (defun config/server/finish-client-edit (&optional force)
     "Finish an Emacsclient edit before Evil closes its window."
     (when server-buffer-clients
       (if force
           (server-buffer-done (current-buffer))
         (server-edit))

       t))
   (advice-add 'evil-quit :before-until #'config/server/finish-client-edit)
   (define-key evil-insert-state-map (kbd "C-g") 'evil-normal-state)
   (define-key evil-insert-state-map (kbd "C-h") 'evil-delete-backward-char-and-join)
   (define-key evil-normal-state-map (kbd "gd") #'xref-find-definitions)
   (define-key evil-normal-state-map (kbd "gD") #'eglot-find-declaration)
   (define-key evil-normal-state-map (kbd "gi") #'eglot-find-implementation)
   (define-key evil-normal-state-map (kbd "K") #'eldoc-doc-buffer)
   (define-key evil-normal-state-map (kbd "[d") #'flymake-goto-prev-error)
   (define-key evil-normal-state-map (kbd "]d") #'flymake-goto-next-error)
   (evil-set-initial-state 'messages-buffer-mode 'normal)
   (setq evil-search-module 'evil-search
         evil-ex-search-case 'insensitive)
   (evil-select-search-module 'evil-search-module 'evil-search)
   (evil-set-undo-system 'undo-redo)

   (global-visual-line-mode 1)
)

(use-package evil-visualstar
  :ensure t
  :after evil
  :config (global-evil-visualstar-mode 1))

(use-package evil-surround
  :ensure t
  :after evil
  :config
  (global-evil-surround-mode 1))

(use-package evil-collection
  :ensure t
  :after evil
  :config
  (evil-collection-init))

(use-package dired-subtree
  :ensure t
  :after dired
  :demand t
  :bind (:map dired-mode-map
              ("TAB" . dired-subtree-toggle)))

(use-package evil-better-visual-line
  :ensure t
  :config
  (evil-better-visual-line-on)
)

(use-package evil-numbers
  :ensure t
  :config
  (evil-define-key '(normal visual) 'global (kbd "C-c +") 'evil-numbers/inc-at-pt)
  (evil-define-key '(normal visual) 'global (kbd "C-c -") 'evil-numbers/dec-at-pt)
)

(require 'cl-lib)
(require 'seq)
(require 'subr-x)
(require 'generator)

(use-package project
  :config
  (setopt project-mode-line 'non-remote)
  (add-hook 'project-find-functions #'project/find-container))

(defvar embark-around-action-hooks)
(defvar embark-candidate-collectors)
(defvar embark-confirm-act-all)
(defvar embark-general-map)
(defvar embark-keymap-alist)
(defvar embark-multitarget-actions)
(defvar project-prune-zombie-projects)
(defvar term-sessions-current-name)

(declare-function consult-ripgrep "consult" (&optional dir initial))
(declare-function embark-act-all "embark")
(declare-function embark-embark-collect-candidates "embark")
(declare-function embark-selected-candidates "embark")

;; SECTION: Collect
;; C-q invokes completion/collect in pickers or the view-specific Collect
;; command. C-c . invokes embark-act. Mark with m (embark-select), apply to
;; marked rows with A, and refresh with g r (embark-rerun-collect-or-export).

(defvar collect/action-maps nil
  "Action maps for configuration-owned Embark categories.")

(defvar collect/picker-context nil
  "Category, candidate rows, and rebuild function of a scoped picker.")

(defun picker/read-target (category prompt candidates &optional build allow-new history)
  "Select one typed CANDIDATES entry using PROMPT and return its identity.
CANDIDATES maps unique display labels to real identities.  BUILD, when
provided, regenerates the same scope when refreshing a collection.
ALLOW-NEW returns unmatched input as a string.  HISTORY is the reader's
minibuffer history variable."
  (unless (or candidates allow-new)
    (user-error "No candidates for %s" (string-trim-right prompt "[: ]+")))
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
        (user-error "No target selected"))))

(defun picker/read-source (category prompt build &optional allow-new history)
  "Read a typed selection from BUILD, keeping it as the refresh source."
  (picker/read-target category prompt (funcall build) build allow-new history))

(defun collect/resolve-targets (targets)
  "Resolve Embark candidate identities or use directly supplied TARGETS."
  (mapcar (lambda (target)
            (if (and (stringp target) (not (string-empty-p target)))
                (or (get-text-property 0 'my/project-identity target) target)
              target))
          (ensure-list targets)))

(defun collect/register-actions (category map &rest commands)
  "Register typed Embark CATEGORY with keymap symbol MAP and aggregate COMMANDS."
  (setf (alist-get category collect/action-maps) map)
  (with-eval-after-load 'embark
    (set-keymap-parent (symbol-value map) embark-general-map)
    (setf (alist-get category embark-keymap-alist) (list map))
    (dolist (command commands)
      (add-to-list 'embark-multitarget-actions command))
    (when-let* ((open (keymap-lookup (symbol-value map) "o")))
      (cl-pushnew #'collect/follow-action-window
                  (alist-get open embark-around-action-hooks)))))

(cl-defun collect/follow-action-window (&rest args &key run &allow-other-keys)
  "Keep the window chosen by a typed open action after Embark returns."
  (prog1 (apply run args)
    (let ((window (selected-window)))
      (embark--run-after-command
       (lambda ()
         (when (window-live-p window)
           (select-window window)))))))

(defun collect/marked-targets (&optional category)
  "Return explicitly marked rows in collection order.
With CATEGORY, return nil outside that Embark category."
  (when (or (null category) (eq (bound-and-true-p embark--type) category))
    (let ((rows (cdr (embark-selected-candidates))))
      (unless rows
        (user-error "Mark targets first with m in an Embark Collect buffer"))
      (mapcar (lambda (entry)
                (propertize (car entry) 'my/project-explicit-selection t))
              (sort (copy-sequence rows) :key #'cadr)))))

(defun collect/act-on-marked (&optional argument)
  "Run Embark's aggregate action on an explicitly marked selection."
  (interactive "P")
  (let* ((targets (collect/marked-targets))
         (category (car (embark-selected-candidates)))
         (embark-confirm-act-all nil)
         (embark-candidate-collectors
          (list (lambda () (cons category targets)))))
    (embark-act-all argument)))

(defun collect/explicitly-marked-p (targets)
  "Return non-nil if all TARGETS came through the managed marked dispatcher."
  (and targets
       (seq-every-p (lambda (target)
                      (and (stringp target)
                           (get-text-property 0 'my/project-explicit-selection target)))
                    (ensure-list targets))))

(defun collect/owned-category-p (category)
  "Return non-nil if CATEGORY belongs to this configuration."
  (assq category collect/action-maps))

(cl-defun collect/guard-act-all (&rest args &key type run &allow-other-keys)
  "Require marks when the Embark action menu dispatches A for a managed TYPE."
  (if (collect/owned-category-p type)
      (collect/act-on-marked)
    (apply run args)))

(defvar-keymap collect/owned-mode-map
  "m" #'embark-select
  "A" #'collect/act-on-marked
  "g r" #'embark-rerun-collect-or-export)

(define-minor-mode collect/owned-mode
  "Enable the configuration's typed Embark Collect interaction."
  :keymap collect/owned-mode-map)

(defun collect/enable-owned-mode ()
  "Enable owned keys and prefer the typed open action."
  (let* ((category (car (embark-embark-collect-candidates)))
         (map (alist-get category collect/action-maps)))
    (when map
      (collect/owned-mode 1)
      (when-let* ((open (keymap-lookup (symbol-value map) "o")))
        (setq-local embark-default-action-overrides
                    (cons (cons category open) embark-default-action-overrides))))))

(evil-define-key* '(normal visual) collect/owned-mode-map
  (kbd "m") #'embark-select
  (kbd "A") #'collect/act-on-marked
  (kbd "g r") #'embark-rerun-collect-or-export)

(cl-defun collect/show (category open build &optional (rows (funcall build)))
  "Collect typed rows in CATEGORY with default action OPEN.
BUILD returns an alist of labels to identities.  ROWS can supply the
initial alist when the rows are already available."
  (let* ((origin-directory default-directory)
         (rerun (lambda ()
                  (let* ((default-directory origin-directory)
                         (updated (funcall build)))
                    (quit-window 'kill-buffer)
                    (collect/show category open build updated))))
         collection
         (setup (lambda ()
                  (setq collection (current-buffer))
                  (setq-local embark--rerun-function rerun
                              embark-default-action-overrides
                              (cons (cons category open) embark-default-action-overrides))
                  (collect/owned-mode 1))))
    (if rows
        (let ((embark-candidate-collectors
               (list (lambda ()
                       (cons category
                             (mapcar (lambda (row)
                                       (propertize (car row) 'my/project-identity (cdr row)))
                                     rows)))))
              (embark-collect-mode-hook (append embark-collect-mode-hook (list setup))))
          (embark-collect)
          (unless (minibufferp)
            (pop-to-buffer collection)))
      (let ((buffer (generate-new-buffer (format "*Embark Collect: %s*" category))))
        (with-current-buffer buffer
          (embark-collect-mode)
          (setq-local embark--type category)
          (let ((inhibit-read-only t))
            (insert "No candidates.  Press g r to refresh.\n"))
          (funcall setup))
        (pop-to-buffer buffer)))))

(defun collect/read-copy-field (field prompt choices &optional default)
  "Use FIELD, or offer CHOICES with a prefix argument, or use DEFAULT.
A non-nil symbol DEFAULT makes the prompted selection a symbol."
  (or field
      (when current-prefix-arg
        (let ((choice (completing-read prompt choices nil t)))
          (if (and default (symbolp default)) (intern choice) choice)))
      default))

(defun collect/copy-strings (values)
  "Copy all resolved VALUES as one newline-separated kill."
  (unless values
    (user-error "No targets to copy"))
  (when (memq nil values)
    (user-error "The requested field is unavailable for a selected target"))
  (kill-new (string-join values "\n")))

(collect/register-actions 'window/pane 'window/pane-map
                          #'window/open #'window/delete #'window/copy-identifier)
(collect/register-actions 'tab/entry 'tab/entry-map
                          #'tab/open #'tab/rename #'tab/delete #'tab/copy-identifier)

;; SECTION: Projects
;; Stock project entries also expose project-forget-project in Embark (f).
;; p i uses project/open-index-terminal, also the default new-tab action.

(defgroup my/projects nil
  "Scoped projects and their separately stored notes."
  :group 'project)

(defcustom project/roots
  '(("shared" "~/projects/shared/" "~/morg/shared/projects/")
    ("private" "~/projects/private/" "~/morg/private/projects/"))
  "Alist of scope names, each followed by its code and notes roots."
  :type '(repeat (list (string :tag "Scope")
                       (directory :tag "Code root")
                       (directory :tag "Notes root"))))

(defcustom project/archive/roots
  '(("shared" "~/projects/archive/shared/" "~/morg/shared/archive/projects/")
    ("private" "~/projects/archive/private/" "~/morg/private/archive/projects/"))
  "Alist of scope names, each followed by its archived code and notes roots."
  :type '(repeat (list (string :tag "Scope")
                       (directory :tag "Code root")
                       (directory :tag "Notes root"))))

(defcustom project/attachment-file (locate-user-emacs-file "project-attachments.sqlite")
  "SQLite file for saved project locations."
  :type 'file)

(defun project/valid-name-p (name)
  "Return non-nil if NAME is a single project directory name."
  (and (not (member name '("" "." "..")))
       (not (string-prefix-p "~" name))
       (not (string-match-p "[/\n\r\0]" name))))

(defun project/path/under-truename-p (path directory)
  "Return non-nil if PATH resolves to or under DIRECTORY, even when missing."
  (let* ((root (file-name-as-directory (file-truename directory)))
         (existing (locate-dominating-file root #'file-directory-p)))
    (string-prefix-p root (file-name-as-directory (file-truename path))
                     (and existing (file-name-case-insensitive-p existing)))))

(defun project/roots/local-disjoint-p (entry)
  "Return non-nil when ENTRY's directories are disjoint from all other roots."
  (let ((others (cl-loop for other in (append project/roots project/archive/roots)
                         unless (eq entry other) append (cdr other))))
    (cl-loop for (root . rest) on (cdr entry)
             always (and (not (file-remote-p root))
                         (cl-loop for other in (append rest others)
                                  never (or (file-remote-p other)
                                            (project/path/under-truename-p root other)
                                            (project/path/under-truename-p other root)))))))

(defun project/resolve-paths (container)
  "Return (SCOPE NAME CODE NOTES) for scoped CONTAINER, or nil.
CODE and NOTES are absolute directory names. A path need not exist."
  (when (and (stringp container) (file-name-absolute-p container)
             (not (file-remote-p container)))
    (let* ((path (directory-file-name (expand-file-name container)))
           (parent (file-name-directory path))
           (name (file-name-nondirectory path)))
      (cl-loop
       for entry in project/roots
       for (scope code-root notes-root) = entry
       for code-directory = (file-name-as-directory (expand-file-name code-root))
       for canonical-root = (file-name-as-directory (file-truename code-directory))
       when (and (project/valid-name-p name)
                 (or (member parent (list code-directory canonical-root))
                     (file-equal-p parent canonical-root))
                 (not (file-symlink-p path))
                 (project/roots/local-disjoint-p entry))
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

(defun project/notes/require-directory (container)
  "Return CONTAINER's notes directory, rejecting aliases and scope escapes."
  (let ((notes (nth 3 (project/resolve-paths container))))
    (unless (and notes
                 (equal (file-truename (directory-file-name notes))
                        (directory-file-name notes))
                 (or (not (file-exists-p (directory-file-name notes)))
                     (file-directory-p notes)))
      (user-error "Invalid project notes directory for %s" container))
    notes))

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

(defun project/process/start (directory command callback &optional noquery)
  "Run COMMAND in DIRECTORY and call CALLBACK with its status and output.
COMMAND receives no input. Non-nil NOQUERY permits Emacs to exit while it runs."
  (let ((buffer (generate-new-buffer " *project command*" t))
        started result)
    (cl-labels
        ((finish ()
           (let ((inhibit-quit nil))
             (condition-case err
                 (progn
                   (when (buffer-live-p buffer)
                     (kill-buffer buffer))
                   (apply callback result))
               ((error quit)
                (message "%s" (error-message-string err)))))))
      (unwind-protect
          (let ((process
                 (with-current-buffer buffer
                   (setq default-directory (file-name-as-directory directory))
                   (make-process
                    :name "project-command"
                    :buffer buffer
                    :command (append (list "sh" "-c"
                                           "exec env GIT_TERMINAL_PROMPT=0 \"$@\" < \"$0\""
                                           (file-name-concat "/" "dev" "null"))
                                     command)
                    :coding 'utf-8-unix
                    :noquery noquery
                    :file-handler t
                    :connection-type 'pipe
                    :sentinel
                    (lambda (job event)
                      (let ((state (process-status job)))
                        (when (memq state '(exit signal))
                          (setq result
                                (list (if (eq state 'exit)
                                          (process-exit-status job)
                                        (string-trim event))
                                      (if (buffer-live-p buffer)
                                          (with-current-buffer buffer (buffer-string))
                                        "")))
                          (when started
                            (run-at-time 0 nil #'finish)))))))))
            (unless process
              (user-error "Could not start %s in %s" (car command) directory))
            (setq started t)
            (when result
              (run-at-time 0 nil #'finish))
            process)
        (unless started
          (kill-buffer buffer))))))

(defun project/process/when-minibuffer-free (callback)
  "Call CALLBACK once after any active minibuffer unwinds."
  (if (active-minibuffer-window)
      (let (after-exit)
        (setq after-exit
              (lambda ()
                (remove-hook 'minibuffer-exit-hook after-exit)
                ;; The exit hook runs before Emacs unwinds the minibuffer.
                (run-at-time
                 0 nil
                 (lambda ()
                   (condition-case err
                       (project/process/when-minibuffer-free callback)
                     ((error quit)
                      (message "%s" (error-message-string err))))))))
        (add-hook 'minibuffer-exit-hook after-exit))
    (let ((inhibit-quit nil)
          (use-dialog-box nil)
          (use-dialog-box-override nil))
      (funcall callback))))

(defvar project/operation/reservations nil
  "Canonical paths held by in-flight project and worktree operations.")

(defun project/operation/reserve (paths)
  "Reserve PATHS against overlapping operations and return their token."
  (let ((token (delete-dups
                (mapcar (lambda (path)
                          (let* ((directory (file-name-as-directory (file-truename path)))
                                 (existing (locate-dominating-file directory #'file-directory-p)))
                            (cons directory (and existing (file-name-case-insensitive-p existing)))))
                        (delq nil (copy-sequence paths))))))
    (pcase-dolist (`(,path . ,ignore-case) token)
      (dolist (active project/operation/reservations)
        (pcase-dolist (`(,other . ,other-ignore-case) active)
          (when (and (equal (file-remote-p path) (file-remote-p other))
                     (or (string-prefix-p path other ignore-case)
                         (string-prefix-p other path other-ignore-case)))
            (user-error "An operation is already running at %s" other)))))
    (push token project/operation/reservations)
    token))

(defun project/operation/release (token)
  "Release the reservation identified by TOKEN."
  (setq project/operation/reservations
        (delq token project/operation/reservations)))

(defmacro project/process/await (directory command &optional synchronous noquery)
  "Yield COMMAND from an iterator and return its output.
With SYNCHRONOUS, run COMMAND before resuming. NOQUERY allows an async command to exit with Emacs."
  (let ((result (make-symbol "process-result")))
    `(let ((,result
            (iter-yield
             (list ,directory ,command (copy-sequence process-environment)
                   ,synchronous ,noquery))))
       (when (car ,result)
         (signal (caar ,result) (cdar ,result)))
       (cdr ,result))))

(defun project/process/drive (operation)
  "Resume OPERATION after each command or prompt it yields."
  (cl-labels
      ((resume (result)
         (condition-case err
             (let ((request (iter-next operation result)))
               (if (functionp request)
                   (project/process/when-minibuffer-free
                    (lambda ()
                      (condition-case prompt-error
                          (resume (funcall request))
                        ((error quit)
                         (iter-close operation)
                         (message "%s" (error-message-string prompt-error))))))
                 (cl-destructuring-bind (directory command environment synchronous noquery) request
                   (let ((process-environment environment)
                         task-result)
                     (condition-case launch-error
                         (if synchronous
                             (with-temp-buffer
                               (let* ((default-directory (file-name-as-directory directory))
                                      (coding-system-for-read 'utf-8-unix)
                                      (status (apply #'process-file "env" nil '(t t) nil
                                                     "GIT_TERMINAL_PROMPT=0" command)))
                                 (setq task-result
                                       (list status (buffer-string)))))
                           (project/process/start
                            directory command
                            (lambda (status output)
                              (accept-result directory command status output))
                            noquery))
                       ((error quit)
                        (setq task-result (cons launch-error nil))))
                     (when task-result
                       (if (consp (car task-result))
                           (resume task-result)
                         (apply #'accept-result directory command task-result)))))))
           (iter-end-of-sequence nil)
           ((error quit)
            (message "%s" (error-message-string err)))))
       (accept-result (directory command status output)
         (let ((failure
                (unless (eq status 0)
                  (list 'user-error
                        (format "%s failed in %s (%s): %s"
                                (car command) directory status
                                (string-trim output))))))
           (resume (cons failure output)))))
    (resume nil)))

(defun project/location/database ()
  "Open the local location database and migrate any saved attachments."
  (let ((database (with-file-modes #o600 (sqlite-open project/attachment-file))))
    (condition-case err
        (progn
          (unless (sqlite-select database
                                 "SELECT name FROM sqlite_schema
                                  WHERE type = 'table' AND name = 'locations'")
            ;; Closing the database rolls back an interrupted migration.
            (sqlite-execute database "BEGIN IMMEDIATE")
            (sqlite-execute database
                            "CREATE TABLE IF NOT EXISTS locations (
                               scope TEXT NOT NULL, name TEXT NOT NULL,
                               machine TEXT NOT NULL, kind TEXT NOT NULL, path TEXT NOT NULL,
                               PRIMARY KEY (scope, name, machine))")
            (when (sqlite-select database
                                 "SELECT name FROM sqlite_schema
                                  WHERE type = 'table' AND name = 'attachments'")
              (sqlite-execute database
                              "INSERT INTO locations (scope, name, machine, kind, path)
                               SELECT scope, name, machine, 'checkout', checkout FROM attachments")
              (sqlite-execute database "DROP TABLE attachments"))
            (sqlite-commit database))
          database)
      ((error quit)
       (sqlite-close database)
       (signal (car err) (cdr err))))))

(defun project/locations (container)
  "Return saved (MACHINE KIND PATH) rows for logical CONTAINER."
  (when-let* ((paths (project/resolve-paths container))
              ((file-exists-p project/attachment-file))
              (database (project/location/database)))
    (unwind-protect
        (sqlite-select database
                       "SELECT machine, kind, path FROM locations
                        WHERE scope = ? AND name = ? ORDER BY machine"
                       (seq-take paths 2))
      (sqlite-close database))))

(defun project/location/save (container location)
  "Save LOCATION for CONTAINER, keeping any other path already on that machine."
  (let ((database (project/location/database)))
    (unwind-protect
        (unless (= 1 (sqlite-execute database
                                     "INSERT INTO locations (scope, name, machine, kind, path)
                                      VALUES (?, ?, ?, ?, ?)
                                      ON CONFLICT (scope, name, machine) DO UPDATE SET kind = excluded.kind
                                      WHERE locations.path = excluded.path"
                                     (append (seq-take (project/resolve-paths container) 2) location)))
          (user-error "Detach the location on %s before saving another path" (car location)))
      (sqlite-close database))))

(defun project/projects-with-locations ()
  "Return canonical logical anchors for projects with saved locations."
  (when (file-exists-p project/attachment-file)
    (let ((database (project/location/database)))
      (unwind-protect
          (cl-loop for (scope name) in
                   (sqlite-select database "SELECT DISTINCT scope, name FROM locations")
                   for code-root = (cadr (assoc scope project/roots))
                   for paths = (and code-root (project/valid-name-p name)
                                    (project/resolve-paths
                                     (expand-file-name (concat "./" name) code-root)))
                   when paths collect (nth 2 paths))
        (sqlite-close database)))))

(defun project/ssh-destinations ()
  "Return SSH destinations offered by the configured TRAMP completion sources."
  (require 'tramp)
  (let (destinations)
    (dolist (source (tramp-get-completion-function "sshx"))
      (dolist (destination (funcall (car source) (cadr source)))
        (when (cadr destination)
          (push (if (car destination)
                    (concat (car destination) "@" (cadr destination))
                  (cadr destination))
                destinations))))
    (delete-dups (nreverse destinations))))

(defun project/machine-prefix (machine)
  "Return the SSH path prefix for MACHINE, or nil for Local."
  (unless (equal machine "Local")
    (unless (string-match-p
             "\\`\\(?:[[:alnum:]_.-]+@\\)?[[:alnum:]_][[:alnum:]_.-]*\\'" machine)
      (user-error "Enter Local, an SSH alias, hostname, or user@host"))
    (concat "/sshx:" machine ":")))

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

(defun project/code/require-container (container)
  "Return the managed bare repository's conventional CONTAINER or signal."
  (project/location/require-managed
   (or (nth 2 (project/resolve-paths container))
       (user-error "No managed bare repository in %s" container))))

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

(defun project/find-container (directory)
  "Recognize a managed code container only when DIRECTORY is its root."
  (when-let* ((code (condition-case nil
                       (project/code/require-container directory)
                     ((file-error user-error) nil))))
    (cons 'my/project code)))

(cl-defmethod project-root ((project (head my/project)))
  (cdr project))

(defun project/index/remembered-roots ()
  "Return the complete stock remembered roots without pruning missing entries."
  (let ((project-prune-zombie-projects nil))
    (project-known-project-roots)))

(defun project/index/managed-roots (&optional canonical)
  "Return stored roots for valid managed containers, canonicalized if requested."
  (let (seen)
    (cl-loop for root in (project/index/remembered-roots)
             for code = (cdr (project/find-container root))
             when (and code (not (member code seen)))
             collect (if canonical code root) and do (push code seen))))

(defun project/index/remember-root (root)
  "Remember ROOT through stock project.el without pruning other entries.
ROOT can also be a worktree root found by the stock VC backend."
  (let ((project-prune-zombie-projects nil)
        (project (project-current nil root)))
    (unless project
      (user-error "No project at %s" root))
    (project-remember-project project)))

(defun project/index/forget-root (root)
  "Forget exact stored ROOT through stock project.el without pruning."
  (let ((project-prune-zombie-projects nil))
    (project-forget-project root)))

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

(defun worktree/project/registered-paths (directory)
  "Return all registered non-bare worktree paths of managed DIRECTORY."
  (worktree/git/registered-paths (project/location/require-managed directory) "--git-dir=.bare"))

(defun worktree/find-enclosing (directory path)
  "Find the deepest live registered checkout of managed DIRECTORY containing PATH."
  (when (equal (file-remote-p path) (file-remote-p directory))
    (let ((repository (expand-file-name ".bare" directory)))
      (seq-find (lambda (tree)
                  (and (project/path/under-truename-p path tree)
                       (ignore-error user-error (worktree/check tree repository))))
                (seq-sort-by #'length #'> (worktree/project/registered-paths directory))))))

(defun project/context/set (container worktree &optional location)
  "Set the tab's logical CONTAINER, optional WORKTREE, and selected LOCATION."
  (tab/set-current-property 'my/project-container container)
  (tab/set-current-property 'worktree/current worktree)
  (tab/set-current-property 'project/location location)
  (or worktree (and (equal (cadr location) "checkout") (nth 2 location))))

(defun project/current-location (&optional container)
  "Return the tab's saved location, if it belongs to CONTAINER when given."
  (when (or (not container) (equal container (tab/current-property 'my/project-container)))
    (tab/current-property 'project/location)))

(defun project/location/checkout (location &optional container)
  "Return the active checkout of attached LOCATION, or its saved path."
  (when (equal (cadr location) "checkout")
    (or (and (equal location (project/current-location container))
             (worktree/current))
        (nth 2 location))))

(defun worktree/current ()
  "Return the selected worktree of the current tab."
  (tab/current-property 'worktree/current))

(defun project/resolve-location (path)
  "Resolve PATH to a list (CONTAINER WORKTREE), or nil outside managed paths.
Notes can identify their project even if its code container is missing."
  (when (and path (not (file-remote-p path)))
    (let ((absolute (expand-file-name path)))
      (catch 'located
        (dolist (scope project/roots)
          (dolist (configured (cdr scope))
            (let* ((notes-p (equal configured (nth 2 scope)))
                   (roots (list (expand-file-name configured) (file-truename configured)))
                   (parent (seq-find (lambda (root)
                                       (string-prefix-p root absolute (file-name-case-insensitive-p root)))
                                     (mapcar #'file-name-as-directory roots)))
                   (relative (and parent (substring absolute (length parent))))
                   (name (and relative (car (split-string relative "/" t))))
                   (container (and name (expand-file-name (concat "./" name) (cadr scope)))))
              (when-let* ((paths (project/resolve-paths container)))
                (let ((code (nth 2 paths))
                      (notes (nth 3 paths)))
                  (cond
                   ((and notes-p
                         (equal notes (file-name-as-directory (file-truename notes)))
                         (project/path/under-truename-p absolute notes)
                         (or (let ((overview (expand-file-name "project.org" notes)))
                               (and (file-regular-p overview)
                                    (project/path/under-truename-p overview notes)))
                             (project/find-container code)
                             (and (not (file-exists-p (expand-file-name "index.org" notes)))
                                  (or (file-directory-p (expand-file-name "notes" notes))
                                      (file-directory-p (expand-file-name "archived-notes" notes))))))
                    (throw 'located (list code nil)))
                   ((and (not notes-p)
                         (project/path/under-truename-p absolute code)
                         (project/find-container code))
                    (if (equal (file-name-as-directory relative) (file-name-as-directory name))
                        (throw 'located (list code nil))
                      (throw 'located (list code (worktree/find-enclosing code absolute)))))))))))))))

(defun project/format-labels (roots)
  "Make scope/name labels for validated project ROOTS."
  (mapcar (lambda (root)
            (let ((paths (project/resolve-paths root)))
              (cons (concat (car paths) "/" (cadr paths)) root)))
          roots))

(defun project/active-candidates ()
  "Return typed rows for remembered active managed projects."
  (project/format-labels (project/index/managed-roots)))

(defun project/local-project-p (container)
  "Recognize a ready conventional repository by its local layout."
  (let ((bare (expand-file-name ".bare" container)))
    (and (not (file-symlink-p (directory-file-name container)))
         (file-directory-p bare)
         (not (file-symlink-p bare))
         (file-regular-p (expand-file-name "HEAD" bare))
         (file-directory-p (expand-file-name "objects" bare))
         (project/setup/ready-p container))))

(defun project/open-candidates ()
  "Return local discoveries and saved locations grouped by logical project."
  (let ((candidates (project/format-labels (project/projects-with-locations))))
    (dolist (scope project/roots)
      (let ((root (expand-file-name (cadr scope))))
        (when (and (not (file-remote-p root))
                   (file-directory-p root)
                   (project/roots/local-disjoint-p scope))
          (let ((canonical-root (file-truename root)))
            (dolist (name (directory-files canonical-root nil directory-files-no-dot-files-regexp t))
              (let ((directory (expand-file-name (concat "./" name) canonical-root)))
                (when (and (project/valid-name-p name) (project/local-project-p directory))
                  (push (cons (concat (car scope) "/" name) (file-name-as-directory directory))
                        candidates))))))))
    (sort (delete-dups candidates)
          (lambda (left right) (string< (car left) (car right))))))

(defun picker/project/list ()
  "Select a logical project and open it in a tab."
  (interactive)
  (project/open-in-tabs
   (picker/read-source 'my/project-open "Open project: " #'project/open-candidates)))

(defun project/read-scope (&optional both)
  "Read a configured scope. Allow the choice of both when BOTH is non-nil."
  (let ((scopes (mapcar #'car project/roots)))
    (completing-read "Scope: " (if both (append scopes '("both")) scopes) nil t)))

(defun project/context/resolve (&optional no-prompt no-update)
  "Return the active project's logical container anchor.
Resolve the current buffer's project path first. If no project is active,
ask for a project unless NO-PROMPT is non-nil.
With NO-UPDATE, defer tab changes until the caller completes its operation."
  (let* ((selected (tab/current-property 'my/project-container))
         (worktree (worktree/current))
         (selected-location (project/current-location))
         (directory (or (project/location/checkout selected-location) (nth 2 selected-location)))
         (path (or buffer-file-name default-directory))
         (location (unless (equal (bound-and-true-p term-sessions-current-name) "projects-index")
                     (if (and directory (string-prefix-p directory (file-name-as-directory path)))
                         (list selected nil)
                       (project/resolve-location path))))
         (container (car location)))
    (cond
     ((and container (not no-update))
      (let ((same-project (equal selected container))
            (actual-worktree (cadr location)))
        (project/context/set container
                             (if (and same-project selected-location)
                                 worktree
                               (or actual-worktree (and same-project worktree)))
                             (and same-project selected-location))))
     (container)
     (selected (setq container selected))
     ((not no-prompt)
      (setq container
            (picker/read-source 'my/project-open "Project: " #'project/open-candidates))
      (unless no-update
        (project/context/set container nil))))
    container))

(defun worktree/candidates (container worktrees &optional location)
  "Label WORKTREES, associating them with CONTAINER and LOCATION when available."
  (mapcar (lambda (tree)
            (cons (abbreviate-file-name tree)
                  (if container (list container tree location) tree)))
          worktrees))

(defun picker/worktree/read (worktrees &optional container location)
  "Select a registered directory from WORKTREES at CONTAINER's LOCATION."
  (let ((selection
         (picker/read-target
          (if container 'my/worktree 'worktree/current) "Worktree: "
          (worktree/candidates container worktrees location)
          (when container
            (lambda ()
              (worktree/candidates
               container (worktree/project/registered-paths (or (nth 2 location) container))
               location))))))
    (if container (cadr selection) selection)))

(defun project/location-for-context (container)
  "Return CONTAINER's selected or saved location, or nil for conventional Local."
  (or (project/current-location container)
      (unless (or (project/local-project-p container) (project/setup/status container))
        (let ((locations (project/locations container)))
          (if (cdr locations)
              (picker/read-target 'my/project-location "Machine: "
                                  (mapcar (lambda (row) (cons (car row) row)) locations))
            (car locations))))))

(defun project/read-location (container)
  "Read a saved or new location of CONTAINER, contacting only the selected machine."
  (let* ((locations (project/locations container))
         (local (if (and (assoc "Local" locations) (project/local-project-p container))
                    (list "Local (managed)" "managed" container)
                  (list "Local" "managed" container)))
         (choices (if (assoc (car local) locations) locations (cons local locations)))
         (machine (completing-read "Machine: "
                                   (delete-dups (append (mapcar #'car choices)
                                                        (project/ssh-destinations)))
                                   nil nil nil nil
                                   (or (car (project/current-location container))
                                       (caar choices)))))
    (or (assoc machine choices)
        (let* ((prefix (project/machine-prefix machine))
               (paths (project/resolve-paths container))
               (default (format "%s~/projects/%s/%s/" (or prefix "") (car paths) (cadr paths)))
               (prompt (format "Project directory on %s: " machine))
               (path (if prefix
                         ;; Input can interrupt an eager TRAMP check while its reply is in flight.
                         (let ((completion-eager-display nil)
                               (completion-eager-update nil))
                           (completion/call-with-native #'read-directory-name prompt default))
                       (read-directory-name prompt default))))
          (unless (equal prefix (file-remote-p path))
            (user-error "Select a project directory on %s" machine))
          (list machine nil (file-name-as-directory (expand-file-name path)))))))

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

(defun project/command-directory ()
  "Return the project's selected checkout, or cwd outside a project."
  (if-let* ((container (project/context/resolve t)))
      (worktree/require-current container)
    default-directory))

(defun worktree/show (container target &optional preserve location)
  "Show verified TARGET in the current pane and commit CONTAINER and LOCATION.
With PRESERVE, visit the source file's counterpart and numeric position."
  (let* ((directory (or (nth 2 location) container))
         (file (and preserve buffer-file-name))
         (root (and file (worktree/find-enclosing directory file)))
         (relative (and root (file-relative-name
                              (if (string-prefix-p root (expand-file-name file)) file
                                (file-truename file))
                              root)))
         (counterpart (and relative (expand-file-name (concat "./" relative) target)))
         (line (and relative (line-number-at-pos nil t)))
         (column (and relative (current-column))))
    (cond
     ((and counterpart (file-regular-p counterpart)
           (project/path/under-truename-p counterpart target))
      (switch-to-buffer (find-file-noselect counterpart))
      (widen)
      (goto-char (point-min))
      (forward-line (1- line))
      (move-to-column column))
     (t
      (switch-to-buffer (dired-noselect target))
      (when relative
        (message "No counterpart for %s in %s" relative target))))
    (project/context/set container target location)))

(defun project/probe-location (path)
  "Return (KIND STATUS CLAIM) for PATH.
KIND is managed, checkout, or missing.  For interrupted setup, STATUS
is a string and CLAIM is ordinary, linked, or nil."
  (with-temp-buffer
    (let* ((default-directory (concat (file-remote-p path) "/"))
           ;; TRAMP file predicates can return nil for both denied and missing paths.
           (result (process-file
                    "sh" nil t nil "-c"
                    "node=$1
while ! [ -e \"$node\" ] && ! [ -L \"$node\" ]; do
    node=${node%/*}
    node=${node:-/}
done
[ -d \"$node\" ] || exit 10
[ -x \"$node\" ] || exit 11
[ \"$node\" = \"$1\" ] || exit 12
[ -r \"$node\" ] || exit 11

base=${node%/}
bare=$base/.bare
git=$base/.git
setup=$base/.project-setup

if [ -e \"$bare\" ] || [ -L \"$bare\" ]; then
    if [ -e \"$git\" ] || [ -L \"$git\" ] || [ -L \"$node\" ]; then
        exit 15
    fi
    exit 13
fi
if [ -e \"$git\" ] || [ -L \"$git\" ]; then
    exit 14
fi

[ ! -L \"$node\" ] && [ -d \"$setup\" ] && [ ! -L \"$setup\" ] || exit 15
other=$(find \"$base/.\" ! -name . -prune ! -name .project-setup -print) || exit 17
[ -z \"$other\" ] || exit 15

claim=$setup/prepare.claim
if [ -d \"$claim\" ]; then
    if [ -L \"$claim\" ]; then
        printf 'linked\\n'
    else
        printf 'ordinary\\n'
    fi
else
    printf 'none\\n'
fi

status=$setup/status
if [ -f \"$status\" ] && [ ! -L \"$status\" ] &&
   value=$(head -c 64 2>/dev/null < \"$status\"); then
    printf '%s\\n' \"$value\"
else
    printf 'pending\\n'
fi
exit 16"
                    "sh" (file-local-name (directory-file-name path)))))
      (pcase result
        (10 (user-error "Project path is occupied by a non-directory: %s" path))
        (11 (user-error "Permission denied accessing project directory: %s" path))
        (12 '(missing nil nil))
        (13 '(managed nil nil))
        (14 '(checkout nil nil))
        (15 (user-error "Project path is occupied without a usable repository: %s" path))
        (16
         (goto-char (point-min))
         (let ((claim (pcase (buffer-substring-no-properties (point) (line-end-position))
                        ("ordinary" 'ordinary)
                        ("linked" 'linked)
                        ("none" nil))))
           (forward-line 1)
           (list 'missing (string-trim (buffer-substring-no-properties (point) (point-max))) claim)))
        (_ (user-error "Could not inspect %s on the selected machine (status %s)" path result))))))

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

(defun project/save-and-open-location (container location new-tab &optional save-only prepared)
  "Validate and save LOCATION, then show it in this pane or a NEW-TAB.
With SAVE-ONLY, leave the current pane untouched. PREPARED opens the overview
of a freshly prepared repository without choosing a worktree."
  (pcase-let* ((`(,machine ,kind ,path) location)
               (managed (equal kind "managed"))
               (conventional (and managed (equal path container)
                                  (member machine '("Local" "Local (managed)"))))
               (directory (if managed
                              (project/location/require-managed path)
                            (project/attachment/require-checkout path)))
               (selected (unless conventional (list machine kind directory))))
    (when (or prepared selected)
      (project/notes/scaffold container))
    (when selected
      (project/location/save container selected))
    (unless save-only
      (let* ((repository (and managed (expand-file-name ".bare" directory)))
             (worktrees (when (and managed (not prepared))
                          (seq-filter (lambda (tree)
                                        (ignore-error user-error (worktree/check tree repository)))
                                      (worktree/git/registered-paths directory "--git-dir=.bare"))))
             (target (when worktrees
                       (worktree/check (picker/worktree/read worktrees container selected) repository)))
             (buffer (cond
                      (target (dired-noselect target))
                      (managed
                       (let* ((notes (project/notes/require-directory container))
                              (overview (expand-file-name "project.org" notes)))
                         (if (and (file-regular-p overview) (project/path/under-truename-p overview notes))
                             (find-file-noselect overview)
                           (dired-noselect directory))))
                      (t (dired-noselect directory)))))
        (when new-tab
          (let ((tab-bar-new-tab-choice "*scratch*"))
            (tab-bar-new-tab)))
        (switch-to-buffer buffer)
        (project/context/set container target selected)))))

(defun project/open (&optional root new-tab)
  "Open logical project ROOT on the selected machine, preparing it if needed."
  (interactive)
  (let* ((root (or root (picker/read-source 'my/project-open "Open project: " #'project/open-candidates)))
         (container (or (nth 2 (project/resolve-paths root))
                        (user-error "Invalid logical project: %s" root)))
         (location (project/read-location container))
         (machine (car location))
         (path (nth 2 location)))
    (cl-destructuring-bind (kind status claim) (project/probe-location path)
      (if (eq kind 'missing)
          (project/setup/open-location container machine path new-tab status claim)
        (project/save-and-open-location container (list machine (symbol-name kind) path) new-tab)
        (tab/set-current-property 'project/open-request (gensym))))))

(defun project/open-in-tabs (targets)
  "Open each selected project in a separate tab."
  (interactive (list (picker/read-source 'my/project-open "Open project: " #'project/open-candidates)))
  (dolist (root (collect/resolve-targets targets))
    (project/open root t)))

(defun project/open-overview (&optional targets)
  "Visit the overview of this project or each selected project in this tab."
  (interactive)
  (let ((overviews
         (cl-loop for root in (or (collect/resolve-targets targets) (list (project/context/resolve)))
                  for container = (nth 2 (project/resolve-paths root))
                  for notes = (project/notes/require-directory container)
                  for overview = (expand-file-name "project.org" notes)
                  unless (and (file-regular-p overview) (project/path/under-truename-p overview notes))
                  do (user-error "Project overview is missing or inaccessible: %s" overview)
                  collect (cons container overview))))
    (dolist (entry overviews)
      (let* ((container (car entry))
             (same-project (equal container (tab/current-property 'my/project-container))))
        (switch-to-buffer (find-file-noselect (cdr entry)))
        (project/context/set container
                             (and same-project (worktree/current))
                             (and same-project (project/current-location)))))))

(defun project/notes/scaffold (container &optional check-only)
  "Validate CONTAINER's notes paths, creating missing ones unless CHECK-ONLY."
  (let* ((notes (project/notes/require-directory container))
         (directory (expand-file-name "notes" notes))
         (overview (expand-file-name "project.org" notes)))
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
          (insert "#+title: " (file-name-nondirectory (directory-file-name notes))
                  "\n\n* Overview\n\n* Tasks\n\n* Notes\n")
          (write-region (point-min) (point-max) overview nil 'silent nil 'excl))))
    notes))

(defun project/attach (container)
  "Attach an existing local or SSH Git checkout to logical CONTAINER."
  (let* ((paths (or (project/resolve-paths container)
                    (user-error "Invalid logical project: %s" container)))
         (machine (completing-read "Machine: " (cons "Local" (project/ssh-destinations)) nil nil))
         (prefix (project/machine-prefix machine))
         (directory (if prefix
                        (completion/call-with-native #'read-directory-name
                                                     "Git checkout: " (concat prefix "~/") nil t)
                      (read-directory-name "Git checkout: " (expand-file-name "~/" "/") nil t)))
         (anchor (nth 2 paths)))
    (unless (equal prefix (file-remote-p directory))
      (user-error "Select a checkout on %s" machine))
    (let* ((checkout (project/attachment/require-checkout directory))
           (buffer (dired-noselect checkout))
           (location (list machine "checkout" checkout)))
      (project/notes/scaffold anchor)
      (project/location/save anchor location)
      (switch-to-buffer buffer)
      (project/context/set anchor nil location))))

(defun project/detach (&optional targets)
  "Remove a saved location of one selected project, preserving its files and notes."
  (interactive)
  (let* ((roots (collect/resolve-targets targets))
         (container (if (cdr roots)
                        (user-error "Select one project to detach a location")
                      (or (car roots) (project/context/resolve))))
         (paths (project/resolve-paths container))
         (locations (project/locations container))
         (location (if (cdr locations)
                       (picker/read-target 'my/project-location "Detach machine: "
                                           (mapcar (lambda (entry) (cons (car entry) entry)) locations))
                     (car locations))))
    (unless location
      (user-error "No saved locations for %s" container))
    (let ((database (project/location/database)))
      (unwind-protect
          (unless (= 1 (sqlite-execute database
                                       "DELETE FROM locations
                                        WHERE scope = ? AND name = ? AND machine = ?
                                          AND kind = ? AND path = ?"
                                       (append (seq-take paths 2) location)))
            (user-error "Location changed while selecting %s" (car location)))
        (sqlite-close database)))
    (dolist (frame (frame-list))
      (let ((tabs (tab-bar-tabs frame)))
        (dolist (tab tabs)
          (when (and (equal (alist-get 'my/project-container (cdr tab)) (nth 2 paths))
                     (equal (alist-get 'project/location (cdr tab)) location))
            (dolist (property '(my/project-container worktree/current project/location))
              (setcdr tab (assq-delete-all property (cdr tab))))))
        (tab-bar-tabs-set tabs frame)))))

(defvar-keymap project/open-actions-map
  "o" #'project/open-in-tabs
  "e" #'project/open-overview
  "u" #'project/detach)

(collect/register-actions 'my/project-open 'project/open-actions-map
                          #'project/open-in-tabs #'project/open-overview #'project/detach)

(defun project/notes/initialize ()
  "Create missing notes and overview for a selected managed project."
  (interactive)
  (let ((container (project/code/require-container
                    (picker/read-target 'my/project "Initialize project notes: "
                                        (project/active-candidates)))))
    (project/notes/scaffold container)))

(defun project/remember (&optional targets)
  "Remember explicitly selected existing project containers."
  (interactive)
  (let* ((known (project/index/managed-roots t))
         (targets
          (or (collect/resolve-targets targets)
              (let* ((scope (project/read-scope))
                     (root (expand-file-name (cadr (assoc scope project/roots))))
                     (available (and (file-directory-p root)
                                     (cl-loop for file in (directory-files root t directory-files-no-dot-files-regexp)
                                              for code = (cdr (project/find-container file))
                                              when (and code (not (member code known)))
                                              collect code))))
                (list (picker/read-target 'my/project-existing "Remember project: "
                                         (project/format-labels available))))))
         (code (delete-dups (mapcar #'project/code/require-container targets)))
         (missing (cl-loop for root in code
                           for notes = (project/notes/require-directory root)
                           unless (and (file-directory-p (expand-file-name "notes" notes))
                                       (file-regular-p (expand-file-name "project.org" notes)))
                           collect root))
         scaffold completed)
    (when (seq-intersection code known #'equal)
      (user-error "A selected container is already remembered"))
    (when missing
      (setq scaffold (equal (completing-read "Missing notes scaffolding: "
                                           '("Remember only" "Create missing notes") nil t)
                            "Create missing notes")))
    (when scaffold
      (dolist (root missing) (project/notes/scaffold root t)))
    (while code
      (let ((root (pop code))
            (project-prune-zombie-projects nil))
        (condition-case err
            (progn
              (when missing (project/code/require-container root))
              (when (and scaffold (member root missing))
                (project/notes/scaffold root))
              (project-remember-project (cons 'my/project root))
              (unless (member (abbreviate-file-name root) (project/index/remembered-roots))
                (user-error "Stock project.el did not remember %s" root))
              (push root completed))
          ((error quit)
           (user-error "Remember failed for %s: %s. Completed: %S. Unattempted: %S. The runtime list may have changed"
                       root (error-message-string err) (nreverse completed) code)))))
    (message "Remembered %d projects" (length completed))))

(defun project/forget (&optional targets)
  "Forget selected exact stock project entries and retain their files."
  (interactive)
  (let* ((remaining
          (delete-dups
           (or (collect/resolve-targets targets)
               (list (picker/read-target
                      'my/project "Forget project: "
                      (project/active-candidates))))))
         (known (project/index/remembered-roots))
         completed)
    (unless (seq-every-p (lambda (root) (member root known)) remaining)
      (user-error "A selected root is no longer remembered"))
    (while remaining
      (let ((root (pop remaining)))
        (condition-case err
            (progn
              (project/index/forget-root root)
              (push root completed))
          ((error quit)
           (user-error "Forget failed for %s: %s. Completed: %S. Unattempted: %S. The runtime list may have changed"
                       root (error-message-string err) (nreverse completed) remaining)))))
    (message "Forgot %d project entries" (length completed))))

(defun worktree/read-ref (directory arguments parse prompt require-match default refresh select)
  "Read refs from DIRECTORY and call SELECT with the choice and its rows.
PARSE turns Git output into completion rows. REFRESH reopens the same prompt."
  (let ((origin (selected-window))
        (source (window-buffer))
        (tab (tab/identity (assq 'current-tab (tab-bar-tabs))))
        (open-request (tab/current-property 'project/open-request))
        (location (tab/current-property 'project/location))
        (worktree (tab/current-property 'worktree/current)))
    (cl-labels
        ((read-again
          (input)
          (message "Reading Git refs in %s" directory)
          (project/process/start
           directory (cons "git" arguments)
           (lambda (status output)
             (if (not (eq status 0))
                 (message "Could not read Git refs in %s: %s" directory (string-trim output))
               (project/process/when-minibuffer-free
                (lambda ()
                  (when (and (window-live-p origin)
                             (eq (window-frame origin) (selected-frame))
                             (eq source (window-buffer origin))
                             (eq tab (tab/current-property 'tab/identity))
                             (eq open-request (tab/current-property 'project/open-request))
                             (equal location (tab/current-property 'project/location))
                             (equal worktree (tab/current-property 'worktree/current)))
                    (with-selected-window origin (read-rows (funcall parse output) input)))))))
           t))
         (read-rows
          (rows input)
          (let ((map (make-sparse-keymap))
                refresh-input choice)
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

(defun worktree/read-start-commit (directory git-options refresh select)
  "Read a commit in DIRECTORY and call SELECT with its object ID."
  (worktree/read-ref
   directory (append git-options '("-c" "core.warnAmbiguousRefs=true" "for-each-ref"
                                   "--format=%(refname:short)%09%(refname)"
                                   "refs/heads" "refs/remotes" "refs/tags"))
   (lambda (output)
     (cl-loop for row in (split-string output "\n" t)
              for (label ref) = (split-string row "\t")
              collect (cons label ref)))
   "Starting point: " nil "HEAD" refresh
   (lambda (start refs)
     (funcall select
              (string-trim
               (apply #'project/git/run directory
                      (append git-options
                              (list "rev-parse" "--verify" "--end-of-options"
                                    (concat (or (cdr (assoc start refs)) start) "^{commit}")))))))))

(defvar project/setup/pending nil
  "Timers watching project setup by project shell cache key.")

(defun project/setup/status (container)
  "Read CONTAINER's setup state, or nil when no setup was started."
  (let* ((directory (expand-file-name ".project-setup" container))
         (file (expand-file-name "status" directory)))
    (when (or (file-exists-p directory) (file-symlink-p directory))
      (or (and (not (file-symlink-p directory))
               (not (file-symlink-p file))
               (file-regular-p file)
               (ignore-error file-error
                 (with-temp-buffer
                   (insert-file-contents file nil 0 64)
                   (string-trim (buffer-string)))))
          "pending"))))

(defun project/setup/ready-p (container)
  "Return non-nil if CONTAINER has no unfinished repository setup."
  (member (project/setup/status container)
          '(nil "prepared" "checkout-pending" "checking-out" "checkout-failed" "complete")))

(defun project/setup/write-status (container status)
  "Atomically publish setup STATUS in CONTAINER."
  (let* ((file (expand-file-name ".project-setup/status" container))
         (temporary (make-temp-file (concat file "."))))
    (unwind-protect
        (progn
          (write-region (concat status "\n") nil temporary nil 'silent)
          (rename-file temporary file t))
      (when (file-exists-p temporary)
        (delete-file temporary)))))

(defun project/setup/send (terminal arguments &optional directory)
  "Run ARGUMENTS in TERMINAL, then change to DIRECTORY on success."
  (with-current-buffer terminal
    (unless (and (derived-mode-p 'ghostel-mode)
                 (process-live-p (get-buffer-process terminal)))
      (user-error "The setup shell is no longer attached"))
    (let* ((fish (equal (file-name-nondirectory (or (getenv "SHELL") "")) "fish"))
           (quote-argument
            (lambda (arg)
              ;; Keep control characters out of the terminal input.
              (if (string-match-p "[[:cntrl:]]" arg)
                  (let ((bytes (encode-coding-string arg 'utf-8)))
                    (if fish
                        (mapconcat (lambda (byte) (format "\\X%02x" byte)) bytes "")
                      (format "\"$(command printf '%%b' '%s')\""
                              (mapconcat (lambda (byte) (format "\\0%03o" byte)) bytes ""))))
                (shell-quote-argument arg t)))))
      (ghostel-paste-string
       (concat (mapconcat quote-argument arguments " ")
               (when directory (concat " && cd -- " (funcall quote-argument directory)))))
      (ghostel-send-key "return"))))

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

(defun project/setup/watch-location (container location new-tab entry terminal origin tab key)
  "Save LOCATION when setup completes and open it in the invoking tab."
  (when-let ((timer (cdr (assoc key project/setup/pending))))
    (cancel-timer timer))
  (let ((path (nth 2 location))
        (name (plist-get entry :name))
        (frame (window-frame origin))
        (deadline (+ (float-time) 15))
        (pane (selected-window))
        (view (and (window-live-p origin) (window-buffer origin)))
        (request (tab/current-property 'project/open-request))
        timer busy)
    (setq timer
          (run-at-time
           0.2 0.5
           (lambda ()
             (unless busy
               (setq busy t)
               (unwind-protect
                   (unless
                       (condition-case err
                           (let* ((remote-file-name-inhibit-cache t)
                                  (status (project/setup/status path))
                                  (window (or (minibuffer-selected-window) (selected-window)))
                                  (visible (and (window-live-p origin)
                                                (eq (window-frame origin) (selected-frame))
                                                (eq tab (tab/current-property 'tab/identity))
                                                (eq request (tab/current-property 'project/open-request))
                                                (eq (window-buffer origin) view)
                                                (or (eq window origin)
                                                    (and (eq window pane)
                                                         (eq (window-buffer pane) terminal))))))
                             (pcase status
                               ("prepared"
                                (if (and (or visible (and new-tab (frame-live-p frame)))
                                         (active-minibuffer-window))
                                    t
                                  (cond
                                   (visible
                                    (select-window origin)
                                    (project/save-and-open-location container location new-tab nil t))
                                   ((and new-tab (frame-live-p frame))
                                    (with-selected-frame frame
                                      (let ((prior (vector frame (tab/identity (assq 'current-tab (tab-bar-tabs))))))
                                        (unwind-protect
                                            (project/save-and-open-location container location t nil t)
                                          (tab-bar-select-tab (tab/require-index prior))))))
                                   (t (project/save-and-open-location container location nil t t)))
                                  (term/zmx/project-setup-report
                                   name path (format "Saved project location at %s" path))
                                  nil))
                               ((or "pending" "preparing")
                                (when (and (equal status "pending") (>= (float-time) deadline))
                                  (user-error "Git repository setup did not start"))
                                (or (and (buffer-live-p terminal)
                                         (process-live-p (get-buffer-process terminal)))
                                    (term/zmx/running-project-shell entry)
                                    (user-error "Setup shell ended")))
                               ("prepare-failed" (user-error "Git repository setup failed"))
                               (_ (user-error "Unexpected repository setup status: %s" status))))
                         ((error quit)
                          (term/zmx/project-setup-report
                           name path (format "%s. Use SPC p o to resume project setup"
                                             (error-message-string err)))
                          nil))
                     (cancel-timer timer)
                     (setq project/setup/pending (assoc-delete-all key project/setup/pending)))
                 (setq busy nil))))))
    (setf (alist-get key project/setup/pending nil nil #'equal) timer)))

(defun project/setup/open-location (container machine path new-tab status claim)
  "Prepare CONTAINER at PATH on MACHINE in its persistent project shell.
STATUS and CLAIM come from the initial inspection of PATH."
  (require 'term-sessions-frontends)
  (let* ((location (list machine "managed" path))
         (key (if (equal path container) container (cons container path)))
         (entry (term/zmx/project-shell-entry container (and (consp key) location)))
         (origin (selected-window))
         (tab (tab/identity (assq 'current-tab (tab-bar-tabs))))
         (remote-file-name-inhibit-cache t)
         (active (or (equal status "preparing")
                     (and (equal status "pending")
                          (or claim (assoc key project/setup/pending)))))
         (running (when (or active (eq claim 'ordinary))
                    (term/zmx/running-project-shell entry)))
         (preparing (and active running))
         bash url)
    (unless preparing
      (setq url (read-string (format "Git URL for %s (leave blank for an empty repository): " path)
                             (project/local-origin container)))
      (setq bash
            (with-temp-buffer
              (let* ((default-directory (concat (file-remote-p path) "/"))
                     (action (cond ((null status) "create")
                                   ((and (eq claim 'ordinary) (not running)) "unclaim")
                                   (t "reuse")))
                     (mode (default-file-modes))
                     (result (process-file
                              "sh" nil '(t t) nil "-c"
                              "path=$1
setup=$path/.project-setup

case $2 in
    create)
        parent=${path%/*}
        (umask \"$4\"; mkdir -p \"${parent:-/}\") &&
            mkdir -m \"$3\" \"$path\" &&
            mkdir -m 700 \"$setup\" || exit 20
        ;;
    unclaim)
        rmdir \"$setup/prepare.claim\" || exit 21
        ;;
esac

cd \"$path\" || exit 22
PATH=\"$PATH:$path\" command -v bash || exit 23"
                              "sh" (file-local-name (directory-file-name path)) action
                              (format "%o" mode) (format "%03o" (logand #o777 (lognot mode))))))
                (pcase result
                  (0 (string-trim-right (buffer-string)))
                  (23 (user-error "Bash is required for project setup at %s" path))
                  (_ (user-error "Could not prepare %s (status %s): %s"
                                 path result (string-trim (buffer-string)))))))))
    (let ((display-buffer-overriding-action window/right-split-action))
      (term-sessions-open-with-frontend
       (plist-put (or running (copy-sequence entry)) :cwd (file-local-name path))
       nil 'ghostel t))
    (let ((terminal (current-buffer)))
      (unless (and (derived-mode-p 'ghostel-mode)
                   (process-live-p (get-buffer-process terminal)))
        (user-error "Could not open the project's Ghostel shell"))
      (setf (alist-get key term/zmx/directory-targets nil nil #'equal)
            (plist-put entry :buffer terminal))
      (when bash
        (let ((arguments (term/zmx/project-setup-command (file-local-name bash) path url nil)))
          (project/setup/write-status path "pending")
          (project/setup/send terminal arguments (file-local-name path))))
      (tab/set-current-property 'project/open-request (gensym))
      (project/setup/watch-location container location new-tab entry terminal origin tab key))))

(defun project/create ()
  "Create, attach, or resume setup for a scoped project."
  (interactive)
  (let* ((scope (project/read-scope))
         (code-root (expand-file-name (cadr (assoc scope project/roots))))
         (name (read-string "Project directory name: "))
         (container (and (project/valid-name-p name)
                         (nth 2 (project/resolve-paths (expand-file-name (concat "./" name) code-root))))))
    (unless container
      (user-error "Invalid project directory name: %s" name))
    (let* ((status (project/setup/status container))
           (attach (and (member status '(nil "checkout-pending" "checkout-failed" "complete"))
                        (equal (completing-read "Create project: "
                                                '("Clone or initialize Git repository"
                                                  "Attach existing directory")
                                                nil t nil nil "Clone or initialize Git repository")
                               "Attach existing directory"))))
      (if attach
          (project/attach container)
        (let* ((entry (term/zmx/project-shell-entry container))
               (running (term/zmx/running-project-shell entry))
               (directory (expand-file-name ".project-setup" container))
               (origin (selected-window))
               (tab (tab/identity (assq 'current-tab (tab-bar-tabs))))
               created arguments)
          (when (and (not status)
                     (file-directory-p container)
                     (ignore-error user-error (project/code/require-container container)))
            (unless (or (seq-some (lambda (root) (equal container (expand-file-name root)))
                                  (project/index/remembered-roots))
                        (yes-or-no-p (format "Reuse the bare repository at %s and register this project? "
                                             container)))
              (user-error "Project creation canceled"))
            (project/notes/scaffold container t)
            (with-file-modes #o700 (make-directory directory))
            (project/setup/write-status container "prepared")
            (setq status "prepared"))
          (unless (or status running)
            (when (project/path/entry-exists-p (directory-file-name container))
              (user-error "Code path already exists: %s" container))
            (let ((notes (project/notes/scaffold container t)))
              (when (and (file-directory-p notes)
                         (not (yes-or-no-p (format "Reuse existing notes at %s? " notes))))
                (user-error "Project creation canceled")))
            (make-directory code-root t)
            (make-directory container)
            (with-file-modes #o700 (make-directory directory))
            (setq created t)
            (setq status "pending"))
          (when (and status (or (not (file-directory-p directory)) (file-symlink-p directory)))
            (user-error "Expected an ordinary setup directory at %s" directory))
          (unless running
            (dolist (name '("prepare.claim" "checkout.claim"))
              (let ((claim (expand-file-name name directory)))
                (when (and (file-directory-p claim)
                           (not (file-symlink-p claim))
                           (not (term/zmx/running-project-shell entry)))
                  (delete-directory claim)))))
          (cond
           ((and (member status '("pending" "prepare-failed" "preparing"))
                 (not (and running (equal status "preparing"))))
            (if (and (not created)
                     (ignore-error user-error (project/code/require-container container)))
                (project/setup/write-status container "prepared")
              (let ((url (read-string "Git URL (leave blank for an empty repository): ")))
                (setq arguments (term/zmx/project-setup-command
                                 (or (executable-find "bash")
                                     (user-error "Bash is required for project setup"))
                                 container url (not running))))))
           ((or (equal status "checkout-failed")
                (and (equal status "checking-out") (not running)))
            (project/setup/write-status container "checkout-pending")))
          (let ((view (dired-noselect container))
                (display-buffer-overriding-action window/right-split-action))
            (switch-to-buffer view)
            (project/context/set container nil)
            (term-sessions-open-with-frontend
             (or running (plist-put (copy-sequence entry) :cwd container))
             (when (and arguments (not running)) (combine-and-quote-strings arguments))
             'ghostel t)
            (let ((terminal (current-buffer)))
              (setf (alist-get container term/zmx/directory-targets nil nil #'equal)
                    (plist-put entry :buffer terminal))
              (when (and arguments running)
                (project/setup/send terminal arguments))
              (if (and status (not (equal status "complete")))
                  (project/setup/watch container entry terminal origin view tab)
                (message "Reopened project shell. Use SPC q d to end the session")))))))))

(defvar-keymap project/actions-map
  "o" #'project/open-in-tabs
  "e" #'project/open-overview
  "u" #'project/forget)

(defvar-keymap project/existing/actions-map
  "a" #'project/remember)

(collect/register-actions 'my/project 'project/actions-map
                             #'project/open-in-tabs #'project/open-overview #'project/forget)
(collect/register-actions 'my/project-existing 'project/existing/actions-map
                             #'project/remember)

(defvar term-sessions-zmx-program)
(defvar term-sessions-zmx-enrich-process-info)
(declare-function term-sessions--zmx-list-sessions "term-sessions-zmx")
(declare-function term-sessions--zmx-process-cwd "term-sessions-zmx")

(defun project/path/within-p (path directory)
  "Return non-nil if PATH is DIRECTORY or below it on the same machine."
  (and path directory (equal (file-remote-p path) (file-remote-p directory))
       (let ((path (file-name-as-directory (expand-file-name path)))
             (directory (file-name-as-directory (expand-file-name directory))))
         (or (string-prefix-p directory path)
             (project/path/under-truename-p path directory)))))

(defun project/path/entry-exists-p (path)
  "Return non-nil for an existing file or dangling symlink at PATH."
  (and path
       (let ((path (directory-file-name path)))
         (or (file-exists-p path) (file-symlink-p path)))))

(defun project/path/require-real-directory (path)
  "Reject a link or non-directory at PATH."
  (unless (and (file-directory-p path)
               (not (file-symlink-p (directory-file-name path))))
    (user-error "Expected an actual directory at %s" path)))

(defun project/archive/resolve-paths (scope name)
  "Return the archived code and notes paths for SCOPE and NAME."
  (let ((entry (assoc scope project/archive/roots)))
    (unless (and entry (project/roots/local-disjoint-p entry))
      (user-error "Archive roots for %s must be local and separate from all other roots" scope))
    (mapcar (lambda (root)
              (file-name-as-directory (expand-file-name (concat "./" name) (file-truename root))))
            (cdr entry))))

(defun project/operation/check-no-active-processes (&rest directories)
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
          (when (cl-some (lambda (root) (project/path/within-p path root)) directories)
            (user-error "Close process %s in %s first" (process-name process) path))))))
  (when (require 'term-sessions-zmx nil t)
    (dolist (remote (delete-dups (mapcar #'file-remote-p (delq nil (copy-sequence directories)))))
      (let ((default-directory (if remote (concat remote "/") temporary-file-directory))
            (term-sessions-zmx-enrich-process-info nil))
        (when (executable-find term-sessions-zmx-program t)
          (dolist (session (term-sessions--zmx-list-sessions))
            (dolist (path (list (or (when-let* ((pid (plist-get session :pid)))
                                     (term-sessions--zmx-process-cwd pid))
                                   (plist-get session :cwd))
                                (plist-get session :start_dir)))
              (when path
                (let ((absolute (concat remote path)))
                  (when (cl-some (lambda (root) (project/path/within-p absolute root)) directories)
                    (user-error "Close zmx session %s in %s first"
                                (plist-get session :name) absolute)))))))))))

(defun project/operation/buffer-paths-in (directory)
  "Return visiting and directory buffer paths within DIRECTORY."
  (when directory
    (cl-loop for buffer in (buffer-list)
             for file = (buffer-local-value 'buffer-file-name buffer)
             for cwd = (buffer-local-value 'default-directory buffer)
             for inside-file = (project/path/within-p file directory)
             for inside-cwd = (project/path/within-p cwd directory)
             when (or inside-file
                      (and inside-cwd (not (string-prefix-p " " (buffer-name buffer)))))
             collect (list buffer (and inside-file file) (and inside-cwd cwd)))))

(defun project/operation/check-visited-version (buffer)
  "Refuse to move a visited file whose contents changed on disk."
  (when (and buffer (not (verify-visited-file-modtime buffer)))
    (user-error "Reconcile external changes to %s before moving it" (buffer-file-name buffer))))

(defun project/operation/check-clean-buffers (directory)
  "Refuse deletion while a buffer under DIRECTORY has unsaved edits."
  (dolist (entry (project/operation/buffer-paths-in directory))
    (when (and (buffer-modified-p (car entry))
               (or (cadr entry) (not (buffer-local-value 'buffer-file-name (car entry)))))
      (user-error "Save modified buffer %s before deleting %s"
                  (buffer-name (car entry)) directory))))

(defun project/path/rebase (path source destination)
  "Map PATH from SOURCE to DESTINATION, keeping its relative spelling."
  (when path
    (let ((source (file-name-as-directory (expand-file-name source))))
      (expand-file-name
       (concat "./" (if (string-prefix-p source (file-name-as-directory (expand-file-name path)))
                        (file-relative-name path source)
                      (file-relative-name (file-truename path) (file-truename source))))
       destination))))

(defun project/index/roots-under (code)
  "Return the exact remembered roots at or below CODE."
  (seq-filter (lambda (root) (project/path/within-p root code))
              (project/index/remembered-roots)))

(defun project/context/rebase-tabs (source destination &optional prior-contexts)
  "Move tab context from SOURCE to DESTINATION, or restore PRIOR-CONTEXTS.
If DESTINATION and a tab's prior context are absent, clear its context."
  (dolist (frame (frame-list))
    (let ((tabs (tab-bar-tabs frame)))
      (dolist (tab tabs)
        (when (and (equal (alist-get 'my/project-container (cdr tab)) source)
                   (not (alist-get 'project/location (cdr tab))))
          (let ((tree (alist-get 'worktree/current (cdr tab)))
                (prior (assq (alist-get 'tab/identity (cdr tab)) prior-contexts)))
            (setf (alist-get 'my/project-container (cdr tab)) (or destination (nth 1 prior))
                  (alist-get 'worktree/current (cdr tab))
                  (if destination
                      (project/path/rebase tree source destination)
                    (nth 2 prior))))))
      (tab-bar-tabs-set tabs frame))))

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

(defun project/operation/move-directories (operation code notes new-code new-notes worktrees)
  "Move project directories for OPERATION, repairing Git and runtime paths."
  (let* ((has-notes (file-directory-p notes))
         (code-buffers (project/operation/buffer-paths-in code))
         (notes-buffers (and has-notes (project/operation/buffer-paths-in notes)))
         (remembered
          (seq-filter
           (lambda (root)
             (cl-member root (cons code worktrees) :test #'file-equal-p))
           (project/index/roots-under code)))
         (new-worktrees (mapcar (lambda (tree) (project/path/rebase tree code new-code))
                                worktrees))
         (new-roots (and (eq operation 'rename)
                         (mapcar (lambda (root) (project/path/rebase root code new-code))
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
          (worktree/repair-after-move new-code new-worktrees)
          (when (and title (file-exists-p overview))
            (let ((temp (make-temp-file (expand-file-name ".project-title-" new-notes))))
              (unwind-protect
                  (with-temp-buffer
                    (insert-file-contents overview)
                    (org/document/set-title title)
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
                   (worktree/repair-after-move code worktrees)
                 (worktree/repair-after-move new-code new-worktrees))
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
          (dolist (root remembered) (project/index/forget-root root))
          (dolist (root new-roots)
            (project/index/remember-root root))
          (when (eq operation 'restore)
            (project/index/remember-root new-code)))
      ((error quit)
       (error "Moved code to %s and notes to %s; Git repair succeeded. Remembered-list write failed: %s. Runtime roots under affected paths: %S. Reload the saved project list before retrying stock remember/forget"
              new-code (if notes-moved new-notes "no notes to move")
              (error-message-string failure)
              (append (project/index/roots-under code) (project/index/roots-under new-code)))))
    (dolist (move (list (list code-buffers code new-code) (list notes-buffers notes new-notes)))
      (pcase-let ((`(,buffers ,from ,to) move))
        (dolist (entry buffers)
          (pcase-let ((`(,buffer ,file ,directory) entry))
            (with-current-buffer buffer
              (let ((modified (buffer-modified-p))
                    (new-file (project/path/rebase file from to)))
                (when new-file
                  (set-visited-file-name new-file t t)
                  (when (and title (file-equal-p new-file overview))
                    (let ((inhibit-read-only t)) (org/document/set-title title))
                    (set-visited-file-modtime))
                  (set-buffer-modified-p modified))
                (when directory
                  (setq default-directory
                        (file-name-as-directory (project/path/rebase directory from to))))
                (when (derived-mode-p 'dired-mode)
                  (setq dired-directory default-directory)
                  (revert-buffer))))))))
    (project/context/rebase-tabs code (and (eq operation 'rename) new-code))))

(defun project/operation/delete-directory (directory code-p)
  "Delete DIRECTORY and update buffers, index, and tabs for CODE-P."
  (project/path/check-no-attached-checkouts directory)
  (let ((buffers (project/operation/buffer-paths-in directory))
        (remembered (and code-p (project/index/roots-under directory)))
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
      (project/context/rebase-tabs directory nil)
      (condition-case failure
          (dolist (root remembered) (project/index/forget-root root))
        ((error quit)
         (error "Code deleted at %s. Remembered-list write failed: %s. Runtime roots still present: %S. Reload the saved project list before retrying stock forget"
                directory (error-message-string failure) (project/index/roots-under directory)))))))

(iter-defun worktree/check-clean-checkouts (trees &optional recursive synchronous)
  "Check TREES, which are verified checkout roots on one machine.
Check initialized submodules when RECURSIVE is non-nil."
  (when trees
    (let ((directory (concat (file-remote-p (car trees)) "/"))
          (script (with-temp-buffer
                    (insert-file-contents (expand-file-name "worktree-check.bash" config/directory))
                    (buffer-string)))
          (paths (mapcar #'file-local-name trees)))
      (project/process/await
       directory
       (append (list "bash" "-c" script "bash" (if recursive "recursive" "checkout")) paths)
       synchronous t))))

(defun project/overview/orphan-p (notes)
  "Return non-nil when NOTES has its own conventional overview."
  (let ((overview (expand-file-name "project.org" notes)))
    (and (not (file-symlink-p (directory-file-name notes)))
         (not (file-symlink-p overview))
         (file-regular-p overview))))

(defun project/notes/legacy-p (notes)
  "Return non-nil for an index.org folder without a managed overview."
  (and (project/path/entry-exists-p (expand-file-name "index.org" notes))
       (not (project/overview/orphan-p notes))))

(defun project/path/check-no-attached-checkouts (path)
  "Refuse to change PATH if it overlaps a saved checkout."
  (when (file-exists-p project/attachment-file)
    (let ((database (project/location/database)))
      (unwind-protect
          (dolist (row (sqlite-select database "SELECT DISTINCT path FROM locations WHERE kind = 'checkout'"))
            (let ((checkout (car row)))
              (when (or (project/path/within-p checkout path)
                        (project/path/within-p path checkout))
                (user-error "Detach the saved checkout %s before changing %s" checkout path))))
        (sqlite-close database)))))

(iter-defun project/operation/preflight (operation item &optional synchronous)
  "Preflight ITEM for OPERATION and return its verified Git worktrees.
With SYNCHRONOUS, complete the checkout checks before returning."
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
          (worktree/check tree git-directory))
        (when delete-code
          (iter-yield-from (worktree/check-clean-checkouts worktrees t synchronous)))))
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

(defun project/operation/confirm-and-apply (operation items)
  "Review ITEMS together, then apply OPERATION in preview order."
  (project/process/drive
   (iter-make
    (let ((label (pcase operation
                   ('delete-code "Delete code and retain notes/tasks")
                   ('delete-notes "Delete notes, including project.org, tasks, and note files")
                   ('reset "Delete both code AND notes, including project.org and tasks")
                   ('rename "Rename projects")
                   ('archive "Archive projects")
                   ('restore "Restore projects")))
          paths)
      (unless items (user-error "Select project targets first"))
      (dolist (item items)
        (pcase-let ((`(,code ,notes ,new-code ,new-notes) (seq-take item 4)))
          (dolist (path (pcase operation
                          ('delete-code (list code))
                          ('delete-notes (list notes))
                          (_ (list code notes new-code new-notes))))
            (when path
              (dolist (previous paths)
                (when (or (project/path/within-p path previous)
                          (project/path/within-p previous path))
                  (user-error "Overlapping project paths: %s and %s" path previous)))
              (push path paths)))))
      (let ((reservation (project/operation/reserve paths)))
        (unwind-protect
            (let ((code-count 0) (notes-count 0) reviewed blockers)
              (message "Checking %d project(s): %s" (length items) label)
              (dolist (item items)
                (pcase-let ((`(,code ,notes ,new-code ,new-notes ,_ ,name) item))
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
                       (let ((review (generate-new-buffer "*Project operation review*")))
                         (unwind-protect
                             (save-window-excursion
                               (with-current-buffer review
                                 (setq default-directory temporary-file-directory)
                                 (insert label "\n\n" (string-join (nreverse reviewed) "\n"))
                                 (when (memq operation '(delete-code delete-notes reset))
                                   (insert (format "\nDirectories to delete: %d code, %d notes\n" code-count notes-count)))
                                 (insert "\nClose externally started processes using these directories before proceeding.\n")
                                 (goto-char (point-min))
                                 (special-mode)
                                 (display-buffer review))
                               (y-or-n-p (format "%s (%d selected)? " label (length items))))
                           (kill-buffer review)))))
                (let ((pending items) completed)
                  (while pending
                    (let* ((item (pop pending))
                           (name (nth 5 item))
                           (code-deleted nil))
                      (condition-case failure
                          (pcase-let* ((`(,code ,notes ,new-code ,new-notes) (seq-take item 4))
                                       (trees (iter-yield-from (project/operation/preflight operation item t))))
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
                  (message "%s completed for %s" label (string-join (nreverse completed) ", ")))))
          (project/operation/release reservation)))))))

(defun project/operation/plan (operation targets)
  "Resolve active TARGETS and destinations for OPERATION."
  (unless targets
    (setq targets (project/context/resolve))
    (when (and (project/current-location) (memq operation '(rename archive delete-code reset)))
      (user-error "Select the conventional local code container for %s" operation)))
  (mapcar
   (lambda (container)
     (pcase-let* ((`(,scope ,name ,code ,notes)
                   (or (project/resolve-paths container)
                       (user-error "Outside scoped project roots: %s" container)))
                  (label (concat scope "/" name))
                  (destinations
                   (pcase operation
                     ('rename
                      (let* ((name (read-string (format "New name for %s: " label) name))
                             (roots (cdr (assoc scope project/roots))))
                        (unless (project/valid-name-p name)
                          (user-error "Expected one project directory name: %s" name))
                        (mapcar (lambda (root)
                                  (file-name-as-directory (expand-file-name (concat "./" name) (file-truename root))))
                                roots)))
                     ('archive (project/archive/resolve-paths scope name)))))
       (list code notes (car destinations) (cadr destinations) nil label)))
   (delete-dups (collect/resolve-targets targets))))

(defun project/rename (&optional targets)
  "Rename the current project or selected TARGETS within their scopes."
  (interactive)
  (project/operation/confirm-and-apply 'rename (project/operation/plan 'rename targets)))

(defun project/delete-code (&optional targets)
  "Delete local code for the current project or selected TARGETS."
  (interactive)
  (project/operation/confirm-and-apply 'delete-code (project/operation/plan 'delete-code targets)))

(defun project/delete-notes (&optional targets)
  "Delete notes and tasks for the current project or selected TARGETS."
  (interactive)
  (project/operation/confirm-and-apply 'delete-notes (project/operation/plan 'delete-notes targets)))

(defun project/archive (&optional targets)
  "Archive the current project or selected TARGETS within their scopes."
  (interactive)
  (project/operation/confirm-and-apply 'archive (project/operation/plan 'archive targets)))

(defun project/archive/target-paths (target)
  "Return (SCOPE NAME CODE NOTES) for an exact archived code TARGET."
  (let* ((path (directory-file-name (expand-file-name target)))
         (name (file-name-nondirectory path))
         (scope
          (cl-loop for (scope root) in project/archive/roots
                   when (equal (file-name-as-directory (file-truename root))
                               (file-name-directory path))
                   return scope)))
    (when (and scope (project/valid-name-p name))
      (append (list scope name) (project/archive/resolve-paths scope name)))))

(defun project/archive/candidates ()
  "Return typed labels and paths for archived managed projects."
  (cl-loop for (scope . roots) in project/archive/roots
           for root = (file-name-as-directory (file-truename (car roots)))
           when (and (file-directory-p root)
                     (project/roots/local-disjoint-p (assoc scope project/archive/roots)))
           append (cl-loop for path in (directory-files root t directory-files-no-dot-files-regexp)
                           when (and (not (file-symlink-p path))
                                     (file-directory-p (expand-file-name ".bare" path)))
                           collect (cons (concat scope "/" (file-name-nondirectory path))
                                         (file-name-as-directory path)))))

(defun project/archive/open (targets)
  "Open the exact archived code directories in TARGETS."
  (interactive
   (list (list (picker/read-source 'my/project-archived "Open archived project: "
                                   #'project/archive/candidates))))
  (let ((paths
         (cl-loop for target in (collect/resolve-targets targets)
                  for code = (nth 2 (project/archive/target-paths target))
                  unless (and code (file-directory-p (expand-file-name ".bare" code))
                              (not (file-symlink-p (directory-file-name code))))
                  do (user-error "Archived project is unavailable: %s" target)
                  collect code)))
    (dolist (path paths)
      (dired path))))

(defun project/restore (targets)
  "Restore archived TARGETS to the corresponding active scope."
  (interactive
   (list (list (picker/read-source 'my/project-archived "Restore project: "
                                   #'project/archive/candidates))))
  (project/operation/confirm-and-apply
   'restore
   (cl-loop
    for target in (delete-dups (collect/resolve-targets targets))
    for (scope name code notes) = (or (project/archive/target-paths target)
                                      (user-error "Outside scoped archive roots: %s" target))
    for entry = (assoc scope project/roots)
    unless (and entry (project/roots/local-disjoint-p entry))
    do (user-error "Restore requires disjoint local project roots for %s" scope)
    collect
    (pcase-let ((`(,active-code ,active-notes)
                 (mapcar (lambda (root)
                           (file-name-as-directory
                            (expand-file-name (concat "./" name) (file-truename root))))
                         (cdr entry))))
      (list code notes active-code active-notes nil (concat scope "/" name))))))

(defun picker/project/archive/list ()
  "Pick an archived managed project to open or collect with C-q."
  (interactive)
  (project/archive/open
   (list (picker/read-source 'my/project-archived "Archived project: "
                             #'project/archive/candidates))))

(defun project/copy-identifier (&optional targets field)
  "Copy a project identifier or FIELD for TARGETS or the current project."
  (interactive)
  (let* ((field (collect/read-copy-field field "Project field: "
                                         '("Scope/name" "Name" "Code root" "Notes root" "Index root")))
         (known (project/index/remembered-roots))
         (managed (unless targets (project/context/resolve t t)))
         (stock (unless (or targets managed (file-remote-p default-directory))
                  (when-let* ((project (project-current nil)))
                    (project-root project))))
         (roots (or (collect/resolve-targets targets)
                    (list (or managed stock (project/context/resolve nil t))))))
    (collect/copy-strings
     (cl-loop
      for root in roots
      for remote = (file-remote-p root 'localname)
      for index = (or (car (member root known))
                      (unless (or targets remote)
                        (car (member (abbreviate-file-name root) known))))
      for path = (if remote root (expand-file-name root))
      for basename = (file-name-nondirectory (directory-file-name (or remote path)))
      for active = (unless remote
                     (or (project/resolve-paths path)
                         (when-let* ((container (car (project/resolve-location path))))
                           (project/resolve-paths container))))
      for archived = (unless (or remote active) (project/archive/target-paths path))
      for (scope name code notes) = (or active archived)
      for value =
      (progn
        (unless (or index stock
                    (and active (or (project/find-container code) (project/overview/orphan-p notes)))
                    (and archived (file-directory-p (expand-file-name ".bare" code))
                         (not (file-symlink-p (directory-file-name code)))))
          (user-error "Project is unavailable: %s" root))
        (pcase field
          ((or 'nil "Scope/name") (if scope (concat scope "/" name) basename))
          ("Name" (or name basename))
          ("Code root"
           (let ((location (and managed (equal managed code) (project/current-location managed))))
             (or (project/location/checkout location managed)
                 (nth 2 location)
                 (if code (and (file-directory-p code) code) path))))
          ("Notes root" (and notes (file-directory-p notes) notes))
          ("Index root" index)))
      unless value do (user-error "Project field %s is unavailable for %s" field root)
      collect value))))

(defun project/delete-code-and-notes (&optional targets)
  "Delete code and notes for selected managed projects or orphan notes."
  (interactive)
  (unless targets
    (let* ((scope (completing-read "Reset in scope: " project/roots nil t))
           (entry (assoc scope project/roots))
           (roots (cdr entry))
           choices)
      (unless (project/roots/local-disjoint-p entry)
        (user-error "Reset requires disjoint local project roots for %s" scope))
      (dolist (root roots)
        (when (file-directory-p root)
          (dolist (path (directory-files root t directory-files-no-dot-files-regexp t))
            (when (if (equal root (car roots))
                      (and (project/find-container path)
                           (not (project/notes/legacy-p
                                 (expand-file-name (concat "./" (file-name-nondirectory path)) (cadr roots)))))
                    (let ((code (expand-file-name (concat "./" (file-name-nondirectory path))
                                                 (car roots))))
                      (and (project/overview/orphan-p path)
                           (not (project/path/entry-exists-p code))
                           (not (project/locations code)))))
              (cl-pushnew (file-name-nondirectory path) choices :test #'equal)))))
      (setq targets
            (mapcar (lambda (name) (expand-file-name (concat "./" name) (car roots)))
                    (completing-read-multiple "Projects to delete (comma-separated): "
                                              (sort choices #'string<) nil t)))))
  (unless targets (user-error "Select project targets first"))
  (project/operation/confirm-and-apply 'reset (project/operation/plan 'reset targets)))

(defun project/delete-marked-code-and-notes (targets)
  "Review code and notes deletion for explicitly marked Embark TARGETS."
  (interactive
   (progn
     (unless (eq (car (embark-selected-candidates)) 'my/project)
       (user-error "Mark active projects with m in Embark Collect first"))
     (list (collect/marked-targets))))
  (unless (collect/explicitly-marked-p targets)
    (user-error "Mark projects with m in Embark Collect, then use A x"))
  (project/delete-code-and-notes targets))

(defun project/delete-legacy-directories ()
  "Review exact legacy notes and explicitly chosen local code directories."
  (interactive)
  (let* ((scope (completing-read "Legacy notes scope: " project/roots nil t))
         (entry (assoc scope project/roots))
         (root (nth 2 entry))
         choices items)
    (unless (project/roots/local-disjoint-p entry)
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
                                     (apply #'append (mapcar #'cdr project/roots))
                                     (apply #'append (mapcar #'cdr project/archive/roots))))
            (when (project/path/within-p protected path)
              (user-error "Selected directory %s contains protected root %s" path protected))))
        (push (list code notes nil nil t (concat scope "/" name)) items)))
    (project/operation/confirm-and-apply 'reset (nreverse items))))

(keymap-set project/actions-map "r" #'project/rename)
(keymap-set project/actions-map "d" #'project/delete-code)
(keymap-set project/actions-map "D" #'project/delete-notes)
(keymap-set project/actions-map "h" #'project/archive)
(keymap-set project/actions-map "x" #'project/delete-marked-code-and-notes)
(keymap-set project/actions-map "w" #'project/copy-identifier)
(keymap-set project/open-actions-map "w" #'project/copy-identifier)
(keymap-set project/existing/actions-map "w" #'project/copy-identifier)

(defvar-keymap project/archive/actions-map
  "o" #'project/archive/open
  "R" #'project/restore
  "w" #'project/copy-identifier)
(collect/register-actions 'my/project 'project/actions-map
                             #'project/rename #'project/delete-code
                             #'project/delete-notes #'project/archive #'project/delete-marked-code-and-notes
                             #'project/copy-identifier)
(collect/register-actions 'my/project-existing 'project/existing/actions-map
                          #'project/copy-identifier)
(collect/register-actions 'my/project-open 'project/open-actions-map
                          #'project/copy-identifier)
(collect/register-actions 'my/project-archived 'project/archive/actions-map
                          #'project/archive/open #'project/restore #'project/copy-identifier)

(defun project/index/candidates ()
  "Return the exact text and identity of each stock index root."
  (mapcar (lambda (root) (cons root root)) (project/index/remembered-roots)))

(defun project/index/open (targets)
  "Switch projects using the exact remembered entries in TARGETS."
  (interactive
   (list (list (picker/read-source
                'my/project-index "Select remembered project: " #'project/index/candidates))))
  (let ((roots (collect/resolve-targets targets))
        (known (project/index/remembered-roots)))
    (dolist (root roots)
      (unless (and (member root known) (file-directory-p root))
        (user-error "Remembered project is unavailable: %s" root)))
    (dolist (root roots)
      (project-switch-project root))))

(defun picker/project/remembered/list ()
  "Switch to a remembered project, or collect exact entries with C-q."
  (interactive)
  (project/index/open
   (list (picker/read-source
          'my/project-index "Select remembered project: " #'project/index/candidates))))

(defvar-keymap project/index/actions-map
  "o" #'project/index/open
  "f" #'project/forget
  "u" #'project/forget
  "w" #'project/copy-identifier)

(collect/register-actions 'my/project-index 'project/index/actions-map
                          #'project/index/open #'project/forget #'project/copy-identifier)

;; SECTION: Worktrees

(defun picker/worktree/list ()
  "Select a registered checkout of the selected project."
  (interactive)
  (let* ((container (project/context/resolve nil t))
         (location (project/location-for-context container))
         (directory (or (nth 2 location) container)))
    (when (equal (nth 1 location) "checkout")
      (user-error "Select an attached checkout through Project Open"))
    (worktree/open
     (list (picker/read-source
            'my/worktree "Worktree: "
            (lambda ()
              (worktree/candidates container (worktree/project/registered-paths directory)
                                   location)))))))

(defun worktree/resolve-targets (targets &optional current)
  "Return exact (CONTAINER TREE LOCATION) rows from TARGETS or a project picker.
With CURRENT, prefer the checkout at point or the current tab checkout."
  (or (collect/resolve-targets targets)
      (let* ((container (project/context/resolve nil t))
             (location (project/location-for-context container))
             (directory (or (nth 2 location) container)))
        (when (equal (nth 1 location) "checkout")
          (user-error "This operation requires a managed container"))
        (let* ((worktrees (worktree/project/registered-paths directory))
               (tree (or (and current
                              (worktree/find-enclosing directory (or buffer-file-name default-directory)))
                         (and current
                              (equal container (tab/current-property 'my/project-container))
                              (member (worktree/current) worktrees)
                              (worktree/current))
                         (picker/worktree/read worktrees container location))))
          (list (list container tree location))))))

(defun worktree/require-registered (directory tree &optional destination)
  "Check TREE still belongs to managed DIRECTORY and DESTINATION is unused."
  (let* ((code (project/location/require-managed directory))
         (repository (expand-file-name ".bare" code))
         (worktrees (worktree/git/registered-paths code "--git-dir=.bare")))
    (unless (and (member tree worktrees) (project/path/under-truename-p tree code)
                 (not (file-equal-p tree code))
                 (not (project/path/under-truename-p tree repository)))
      (user-error "Worktree is no longer registered in %s: %s" code tree))
    (when destination
      (unless (and (equal (file-remote-p destination) (file-remote-p code))
                   (not (project/path/entry-exists-p destination))
                   (project/path/under-truename-p destination code)
                   (not (project/path/under-truename-p destination repository))
                   (not (seq-some (lambda (registered)
                                    (project/path/under-truename-p destination registered))
                                  worktrees)))
        (user-error "Worktree destination must be unused and outside all checkouts in %s: %s"
                    code destination)))
    (worktree/check tree repository)))

(defun worktree/open (&optional targets)
  "Visit selected worktrees and preserve the current code position."
  (interactive)
  (let ((rows (worktree/resolve-targets targets)))
    (pcase-dolist (`(,container ,tree ,location) rows)
      (worktree/require-registered (or (nth 2 location) container) tree))
    (pcase-dolist (`(,container ,tree ,location) rows)
      (when (cdr rows)
        (worktree/check tree (expand-file-name ".bare" (or (nth 2 location) container))))
      (worktree/show container tree t location))))

(defun worktree/fetch-branches (container location directory git-options remotes continuation)
  "Fetch REMOTES in the project shell and call CONTINUATION on success."
  (require 'term-sessions-frontends)
  (let* ((origin (selected-window))
         (origin-buffer (window-buffer origin))
         (tab (tab/identity (assq 'current-tab (tab-bar-tabs))))
         (open-request (tab/current-property 'project/open-request))
         (selected-location (tab/current-property 'project/location))
         (selected-worktree (tab/current-property 'worktree/current))
         (entry (term/zmx/project-shell-entry container location
                                               (and (equal (cadr location) "checkout") directory)))
         (default-directory directory)
         (name (plist-get entry :name))
         (running (term-sessions--active-p name))
         (scratch (make-nearby-temp-file "project-fetch-" t))
         (script (expand-file-name "fetch" scratch))
         (status-file (expand-file-name "status" scratch))
         (system-shell (file-name-concat "/" "bin" "sh"))
         terminal process monitor token)
    (cl-labels
        ((cancel (&rest _)
           (run-at-time 0 nil
                        (lambda ()
                          (when (process-live-p monitor)
                            (delete-process monitor)))))
         (cleanup ()
           (unwind-protect
               (progn
                 (when (buffer-live-p terminal)
                   (with-current-buffer terminal
                     (remove-hook 'ghostel-exit-functions #'cancel t)
                     (remove-hook 'kill-buffer-hook #'cancel t)))
                 (delete-directory scratch t))
             (when token
               (project/operation/release token)))))
    (unwind-protect
        (progn
          (setq token (project/operation/reserve (list directory)))
          (message "Fetching Git branches in %s" directory)
          (with-temp-file script
            (insert "trap ':' INT\n"
                    "printf 'running\\n' > \"${0%/*}/starting\""
                    " && mv -f \"${0%/*}/starting\" \"${0%/*}/status\" || exit\n"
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
                            (list system-shell "-c"
                                  (concat (when (file-remote-p directory)
                                            (concat (term-sessions--login-shell-setup-command) "; "))
                                          (format "%s \"$1\"; exec \"${SHELL:-%s}\" -l"
                                                  system-shell system-shell))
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
                                        (concat system-shell " " (shell-quote-argument (file-local-name script) t))))
          (with-current-buffer terminal
            (add-hook 'ghostel-exit-functions #'cancel nil t)
            (add-hook 'kill-buffer-hook #'cancel nil t))
          (setq monitor
                (project/process/start
                 directory
                 (list system-shell "-c"
                       (concat "limit=60; started=; "
                               "while :; do "
                               "if [ -f \"$1\" ]; then "
                               "IFS= read -r status < \"$1\" || exit 1; "
                               "case \"$status\" in "
                               "running) started=yes;; "
                               "''|*[!0-9]*) exit 1;; "
                               "*) printf '%s\\n' \"$status\"; exit 0;; "
                               "esac; fi; "
                               "if [ -z \"$started\" ]; then "
                               "[ \"$limit\" -gt 0 ] || exit 124; "
                               "limit=$((limit - 1)); fi; "
                               "sleep 1; done")
                       "wait-for-fetch" (file-local-name status-file))
                 (lambda (status output)
                   (cleanup)
                   (cond
                    ((not (process-live-p process))
                     (message "Project shell detached during branch fetch"))
                    ((eq status 124)
                     (message "Git fetch did not start. See the project shell"))
                    ((not (eq status 0))
                     (message "Could not observe branch fetch in %s: %s" directory
                              (string-trim output)))
                    ((not (equal (string-trim output) "0"))
                     (message "Git fetch exited with status %s. See the project shell"
                              (string-trim output)))
                    (t
                     (project/process/when-minibuffer-free
                      (lambda ()
                        (if (and (window-live-p origin)
                                 (eq origin-buffer (window-buffer origin))
                                 (eq (window-frame origin) (selected-frame))
                                 (eq tab (tab/current-property 'tab/identity))
                                 (eq open-request (tab/current-property 'project/open-request))
                                 (equal selected-location (tab/current-property 'project/location))
                                 (equal selected-worktree (tab/current-property 'worktree/current)))
                            (progn
                              (select-window origin)
                              (funcall continuation))
                          (message "Fetched branches in %s" directory)))))))
                 t))
          (unless (process-live-p process)
            (cancel)))
      (unless monitor
        (cleanup))))))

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
          ;; TRAMP may still cache the path as missing after Git creates it.
          (let ((remote-file-name-inhibit-cache t))
            (worktree/show container (if bare (worktree/check target bare) target)
                           (not checkout) location)))
         (add-worktree
          (target arguments &optional synchronous)
          (let* ((origin (selected-window))
                 (source (window-buffer origin))
                 (tab (tab/identity (assq 'current-tab (tab-bar-tabs))))
                 (open-request (tab/current-property 'project/open-request))
                 (selected-location (tab/current-property 'project/location))
                 (selected-worktree (tab/current-property 'worktree/current))
                 (token (project/operation/reserve (list directory target)))
                 process)
            (unwind-protect
                (progn
                  (when (project/path/entry-exists-p target)
                    (user-error "Worktree path is unavailable: %s" target))
                  (message "Creating worktree at %s" target)
                  (if synchronous
                      (progn
                        (apply #'project/git/run directory arguments)
                        (open-worktree target))
                      (setq process
                            (project/process/start
                             directory (cons "git" arguments)
                             (lambda (status output)
                               (project/operation/release token)
                               (cond
                                ((not (eq status 0))
                                 (let ((log (generate-new-buffer "*Git worktree add*")))
                                   (with-current-buffer log
                                     (setq default-directory directory)
                                     (insert output)
                                     (special-mode))
                                   (display-buffer log))
                                 (message "Git worktree add failed in %s (%s)"
                                          directory status))
                                ((and (window-live-p origin)
                                      (eq (window-frame origin) (selected-frame))
                                      (eq source (window-buffer origin))
                                      (eq tab (tab/current-property 'tab/identity))
                                      (eq open-request (tab/current-property 'project/open-request))
                                      (equal selected-location (tab/current-property 'project/location))
                                      (equal selected-worktree (tab/current-property 'worktree/current))
                                      (not (active-minibuffer-window)))
                                 (with-selected-window origin (open-worktree target)))
                                (t (message "Created worktree at %s" target))))))))
              (unless process
                (project/operation/release token)))))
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
             (t
              (let ((empty (string-empty-p
                            (string-trim (apply #'project/git/run directory
                                                (append git-options '("for-each-ref" "--count=1")))))))
                (cond
                 ((and empty (not (or checkout (worktree/project/registered-paths directory))))
                  (add-worktree target (append args (list "--orphan" "-b" branch "--" destination))
                                t))
                 ((and empty (not refresh))
                  (user-error "Make an initial commit in an existing worktree first"))
                 (t
                  (worktree/read-start-commit
                   directory git-options refresh
                   (lambda (commit)
                     (add-worktree target (append args (list "-b" branch "--" destination commit)))))))))))))
      (if initial
          (let ((new "Create a new branch"))
            (worktree/read-ref
             directory '("--git-dir=.bare" "for-each-ref" "--format=%(refname)%09%(symref)"
                         "refs/heads" "refs/remotes")
             (lambda (output)
               (let ((branches
                      (cl-loop for row in (split-string output "\n" t)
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
             "Initial branch: " t new refresh
             (lambda (choice branches) (create (cdr (assoc choice branches))))))
        (create nil)))))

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
          (push (list container tree destination directory) plans))))
    (setq plans (nreverse plans))
    (project/process/drive
     (iter-make
      (let* ((paths (cl-loop for (_ tree destination _) in plans
                             collect tree
                             when destination collect destination))
             (reservation (project/operation/reserve paths)))
        (unwind-protect
            (progn
              (message "Checking %d worktree(s) for %s" (length plans) (downcase operation))
              (pcase-dolist (`(,_ ,tree ,destination ,directory) plans)
                (worktree/require-registered directory tree destination)
                (project/path/check-no-attached-checkouts tree)
                (project/operation/check-no-active-processes tree)
                (project/operation/check-clean-buffers tree)
                (iter-yield-from (worktree/check-clean-checkouts (list tree))))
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
                                   (when (project/path/within-p
                                          (buffer-local-value 'buffer-file-name
                                                              (or (buffer-base-buffer) (current-buffer)))
                                          tree)
                                     (user-error "Wait for worktree removal before saving files in %s" tree)))))
                            (unwind-protect
                                (progn
                                  (unless move
                                    (advice-add 'basic-save-buffer :before prevent-save))
                                  (worktree/require-registered directory tree destination)
                                  (iter-yield-from (worktree/check-clean-checkouts (list tree)))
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
                                                      (list "git" "--git-dir=.bare" "worktree" git-argument
                                                            "--" (file-local-name (directory-file-name tree)))
                                                      (when new-tree
                                                        (list (file-local-name (directory-file-name new-tree)))))))
                                      (project/process/await directory arguments move))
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
                                      ;; Killing a base buffer also kills its indirect buffers.
                                      (when (buffer-live-p buffer)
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
                                                         tree (buffer-name buffer))))))))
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
                  (message "%s: %d worktree(s)" operation (length completed)))))
          (project/operation/release reservation)))))))

(defun worktree/move (&optional targets)
  "Move existing selected worktrees, retaining their branches."
  (interactive)
  (worktree/confirm-and-apply targets t))

(defun worktree/delete (&optional targets)
  "Remove existing selected worktrees, retaining their branches and notes."
  (interactive)
  (worktree/confirm-and-apply targets nil))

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

(defvar-keymap worktree/actions-map
  "o" #'worktree/open
  "r" #'worktree/move
  "d" #'worktree/delete
  "w" #'worktree/copy-identifier)

(collect/register-actions 'my/worktree 'worktree/actions-map
                          #'worktree/open #'worktree/move #'worktree/delete
                          #'worktree/copy-identifier)

;; SECTION: Managed notes

(require 'org-id)

(defun project/context/update-after-org-visit (container origin)
  "Select CONTAINER after an Org visit, preserving its worktree."
  (unless (equal container (tab/current-property 'my/project-container))
    (let ((location (with-current-buffer origin
                      (project/resolve-location (or buffer-file-name default-directory)))))
      (project/context/set container
                              (and (equal container (car location)) (cadr location))))))

(defun org/selection/confirm (prompt descriptions)
  "Display the full selection DESCRIPTIONS, then ask for confirmation."
  (save-window-excursion
    (with-output-to-temp-buffer "*Project Org review*"
      (princ (string-join descriptions "\n"))
      (terpri))
    (yes-or-no-p prompt)))

(defun project/overview/resolve-file (container &optional create)
  "Return CONTAINER's overview, offering to scaffold it when CREATE is set."
  (let* ((notes (project/notes/require-directory container))
         (file (expand-file-name "project.org" notes)))
    (unless (and (project/path/under-truename-p file notes)
                 (not (file-symlink-p file))
                 (or (not (file-exists-p file)) (file-regular-p file)))
      (user-error "Invalid project overview path: %s" file))
    (when (and create (not (file-exists-p file)))
      (unless (yes-or-no-p (format "Create project notes and overview at %s? " notes))
        (user-error "Project notes creation canceled"))
      (project/notes/scaffold container))
    file))

(defun note/resolve-directory (container archived)
  (let* ((notes (project/notes/require-directory container))
         (directory (expand-file-name (if archived "archived-notes/" "notes/") notes)))
    (unless (and (project/path/under-truename-p directory notes)
                 (not (file-symlink-p (directory-file-name directory)))
                 (or (not (file-exists-p directory)) (file-directory-p directory)))
      (user-error "Invalid project note directory: %s" directory))
    directory))

(defun note/require-location (file archived)
  "Return FILE's validated (CONTAINER DIRECTORY) in the requested notes store.
Use `either' for ARCHIVED to allow a note in either store."
  (let* ((container (car (project/resolve-location file)))
         (directory
          (when container
            (if (eq archived 'either)
                (let ((archive (note/resolve-directory container t)))
                  (if (project/path/under-truename-p file archive)
                      archive
                    (note/resolve-directory container nil)))
              (note/resolve-directory container archived)))))
    (unless (and directory (project/path/under-truename-p file directory)
                 (string-suffix-p ".org" file)
                 (file-regular-p file) (not (file-symlink-p file)))
      (user-error "Unavailable project note: %s" file))
    (list container directory)))

(defun note/candidates (container archived)
  "Return the Org note paths for CONTAINER, labeled relative to their store."
  (let* ((directory (note/resolve-directory container archived))
         (files (when (file-directory-p directory)
                  (directory-files-recursively directory "\\.org\\'"))))
    (cl-loop for file in files
             when (and (project/path/under-truename-p file directory)
                       (not (file-symlink-p file)) (file-regular-p file))
             collect (cons (file-relative-name file directory) file))))

(defun picker/note/read (archived)
  (let ((container (project/context/resolve nil t)))
    (pcase-let ((`(,scope ,name . ,_) (project/resolve-paths container)))
      (picker/read-source
       (if archived 'my/project-archived-note 'my/project-note)
       (format "%s for %s/%s: " (if archived "Archived note" "Note") scope name)
       (lambda () (note/candidates container archived))))))

(defun picker/note/list ()
  "Select an active note of the selected managed project."
  (interactive)
  (note/open (list (picker/note/read nil))))

(defun note/require-unused-path (file directory)
  "Validate a new path FILE under DIRECTORY, including symlink boundaries."
  (unless (and (project/path/under-truename-p file directory)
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

(defun note/read-path (directory &optional current)
  (let ((name (string-trim (read-string "Note path: " current))))
    (when (or (string-empty-p name) (file-name-absolute-p name)
              (string-suffix-p "/" name) (string-match-p "[\n\r]" name))
      (user-error "Enter a relative note filename"))
    (let ((file (expand-file-name
                 (if (string-suffix-p ".org" name) name (concat name ".org"))
                 directory)))
      (note/require-unused-path file directory))))

(defun note/open (targets &optional archived)
  "Visit selected notes in the current tab."
  (interactive (list (list (picker/note/read nil))))
  (let ((origin (current-buffer)))
    (dolist (file (collect/resolve-targets targets))
      (let ((container (car (note/require-location file archived))))
        (find-file file)
        (project/context/update-after-org-visit container origin)))))

(defun note/archive/open (targets)
  (interactive (list (list (picker/note/read t))))
  (note/open targets t))

(defun picker/note/archive/list ()
  (interactive)
  (note/open (list (picker/note/read t)) t))

(defun note/create ()
  "Create a project note and visit it in the current tab."
  (interactive)
  (let* ((origin (current-buffer))
         (container (project/context/resolve nil t))
         (directory (note/resolve-directory container nil))
         (file (note/read-path directory))
         (title (string-trim (read-string "Note title: " (file-name-base file)))))
    (when (or (string-empty-p title) (string-match-p "[\n\r]" title))
      (user-error "Enter a nonempty single-line note title"))
    (project/overview/resolve-file container t)
    (note/require-unused-path file (note/resolve-directory container nil))
    (make-directory (file-name-directory file) t)
    (write-region (format "#+title: %s\n\n" title) nil file nil 'silent nil 'excl)
    (find-file file)
    (project/context/update-after-org-visit container origin)))

(defun note/confirm-and-apply-operation (operation targets)
  "Plan and apply a note OPERATION only to TARGETS."
  (let* ((files (delete-dups (collect/resolve-targets targets)))
         (archived (eq operation 'restore))
         plans destinations)
    (dolist (file files)
      (pcase-let* ((`(,container ,source) (note/require-location file archived))
                   (buffer (find-buffer-visiting file))
                   (directory (pcase operation
                                ('rename source)
                                ('archive (note/resolve-directory container t))
                                ('restore (note/resolve-directory container nil))))
                   (destination
                    (pcase operation
                      ('rename (note/read-path directory (file-relative-name file source)))
                      ((or 'restore 'archive)
                       (note/require-unused-path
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
          (project/operation/check-visited-version buffer)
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
    (when (org/selection/confirm
           (format "%s %d note(s)? " (capitalize (symbol-name operation)) (length plans))
           (mapcar (lambda (plan)
                     (if (cadr plan) (concat (car plan) " -> " (cadr plan)) (car plan)))
                   plans))
      (let (completed)
        (while plans
          (pcase-let ((`(,file ,destination ,title) (pop plans)))
            (condition-case err
                (pcase-let* ((buffer (find-buffer-visiting file))
                             (`(,container ,source) (note/require-location file archived)))
                  (when (and title buffer)
                    (with-current-buffer buffer (barf-if-buffer-read-only)))
                  (if (eq operation 'delete)
                      (progn
                        (when (and buffer (buffer-modified-p buffer))
                          (user-error "Note now has unsaved edits: %s" file))
                        (delete-file file)
                        (when buffer (kill-buffer buffer)))
                    (project/operation/check-visited-version buffer)
                    (note/require-unused-path
                     destination (if (eq operation 'rename) source
                                   (note/resolve-directory container (eq operation 'archive))))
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
                            (org/document/set-title title)
                            (save-buffer))
                        (with-temp-buffer
                          (insert-file-contents destination)
                          (let ((coding-system-for-write last-coding-system-used))
                            (org/document/set-title title)
                            (write-region (point-min) (point-max) destination nil 'silent)))
                        (when buffer
                          (with-current-buffer buffer
                            (org/document/set-title title)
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

(defun note/rename (targets)
  (interactive (list (list (picker/note/read nil))))
  (note/confirm-and-apply-operation 'rename targets))

(defun note/delete (targets)
  (interactive (list (list (picker/note/read nil))))
  (note/confirm-and-apply-operation 'delete targets))

(defun note/archive (targets)
  (interactive (list (list (picker/note/read nil))))
  (note/confirm-and-apply-operation 'archive targets))

(defun note/restore (targets)
  (interactive (list (list (picker/note/read t))))
  (note/confirm-and-apply-operation 'restore targets))

(defun note/copy-identifier (&optional targets field)
  "Copy the path or a document FIELD of TARGETS or the current managed note."
  (interactive)
  (let ((field (collect/read-copy-field field "Note field: "
                                        '("Path" "Relative path" "Title" "Org ID"))))
    (collect/copy-strings
     (cl-loop
      for file in (or (collect/resolve-targets targets)
                      (list (or (and buffer-file-name
                                     (or (ignore-error user-error
                                           (note/require-location buffer-file-name nil))
                                         (ignore-error user-error
                                           (note/require-location buffer-file-name t)))
                                     buffer-file-name)
                                (picker/note/read nil))))
      for (_ directory) = (note/require-location file 'either)
      for value =
        (pcase field
          ((or 'nil "Path") file)
          ("Relative path" (file-relative-name file directory))
          ((or "Title" "Org ID")
           (let ((visiting (find-buffer-visiting file)))
             (with-temp-buffer
               (if visiting
                   (insert (with-current-buffer visiting
                             (save-restriction
                               (widen)
                               (buffer-substring-no-properties (point-min) (point-max)))))
                 (insert-file-contents file))
               (let ((major-mode 'org-mode)
                     (case-fold-search t))
                 (goto-char (point-min))
                 (pcase field
                   ("Title"
                    (catch 'title
                      (while (re-search-forward "^[ \t]*#\\+title:[ \t]*" nil t)
                        (when-let* ((element (org-element-at-point))
                                    ((org-element-type-p element 'keyword))
                                    (title (org-element-property :value element))
                                    ((not (string-empty-p title))))
                          (throw 'title title)))))
                   ("Org ID"
                    (when (org-before-first-heading-p)
                      (org-entry-get (point) "ID")))))))))
      unless (and value (not (string-empty-p value)))
      do (user-error "Note field %s is unavailable for %s" field file)
      collect value))))

(defun note/search-projects (containers)
  "Search active Org notes belonging to CONTAINERS."
  (require 'consult)
  (let ((origin (current-buffer))
        (paths
         (cl-loop for container in containers
                  for notes = (note/resolve-directory container nil)
                  when (file-directory-p notes)
                  append (cl-loop for file in (directory-files-recursively notes "\\.org\\'")
                                  when (and (file-regular-p file)
                                            (not (file-symlink-p file))
                                            (project/path/under-truename-p file notes))
                                  collect file))))
    (unless paths (user-error "No project notes to search"))
    ;; Consult makes file arguments relative to the search directory.
    ;; Keep that directory in the minibuffer even while previewing other files.
    (when-let* ((match (let ((base (file-name-directory (car paths))))
                        (let ((default-directory base))
                          (minibuffer-with-setup-hook (lambda () (setq-local default-directory base))
                            (completion/call-with-native #'consult-ripgrep paths)))))
                (file (buffer-file-name))
                (container (car (note/require-location file nil))))
      (project/context/update-after-org-visit container origin))))

(defun note/search ()
  (interactive)
  (note/search-projects (list (project/context/resolve nil t))))

(defun note/search-scope ()
  (interactive)
  (let ((scope (project/read-scope t)))
    (note/search-projects
     (cl-remove-if-not (lambda (container)
                         (or (equal scope "both")
                             (equal scope (car (project/resolve-paths container)))))
                       (delete-dups (append (project/index/managed-roots)
                                            (project/projects-with-locations)))))))

(defvar note/actions-map
  (define-keymap "o" #'note/open "r" #'note/rename
                 "d" #'note/delete "h" #'note/archive
                 "w" #'note/copy-identifier))
(defvar note/archive/actions-map
  (define-keymap "o" #'note/archive/open "R" #'note/restore
                 "w" #'note/copy-identifier))

(collect/register-actions 'my/project-note 'note/actions-map
                          #'note/open #'note/rename
                          #'note/delete #'note/archive #'note/copy-identifier)
(collect/register-actions 'my/project-archived-note 'note/archive/actions-map
                          #'note/archive/open #'note/restore #'note/copy-identifier)

;; SECTION: Tasks
;; Org agenda uses org-agenda (t a). The Org capture template T captures a
;; managed task. Markdown-local t b and t B send code through Text delivery.

(defun task/section-position (archived &optional create)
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

(defun task/at-heading-p (archived &optional section)
  "Whether point is at a TODO heading in the requested project task section."
  (and (org-at-heading-p) (org-get-todo-state)
       (eq (not (null (org-in-archived-heading-p))) (not (null archived)))
       (save-excursion
         (and (org-up-heading-safe)
              (progn
                (while (org-up-heading-safe))
                (equal (point) (or section (task/section-position archived))))))))

(defun task/marker-at-point (archived)
  "Return a marker for a matching task at point, anchored inside its stars."
  (save-excursion
    (when (and (ignore-errors (org-back-to-heading t))
               (task/at-heading-p archived))
      (copy-marker (1+ (point))))))

(defun task/require-project (marker archived)
  "Recheck the selected task MARKER and return its project container."
  (unless (and (markerp marker) (marker-buffer marker))
    (user-error "Task selection is no longer live"))
  (org-with-point-at marker
    (let* ((file buffer-file-name)
           (container (and file (car (project/resolve-location file)))))
      (unless (and container (file-equal-p file (project/overview/resolve-file container))
                   (file-regular-p file) (derived-mode-p 'org-mode)
                   (= (point) (1+ (line-beginning-position)))
                   (progn (beginning-of-line) (task/at-heading-p archived)))
        (user-error "Task is no longer available at the selected heading"))
      container)))

(defun task/format-label (marker paths)
  (pcase-let ((`(,scope ,name . ,_) paths))
    (org-with-point-at marker
      (beginning-of-line)
      (format "%s/%s %s:%d [%s] %s"
              scope name buffer-file-name (line-number-at-pos) (org-get-todo-state)
              (string-join (org-get-outline-path t) " / ")))))

(defun task/candidates (container archived)
  "Return task rows for CONTAINER with their source character ticks."
  (let ((file (project/overview/resolve-file container))
        (paths (project/resolve-paths container))
        candidates)
    (when (file-regular-p file)
      (with-current-buffer (find-file-noselect file)
        (org-with-wide-buffer
         (when-let* ((section (task/section-position archived)))
           (goto-char section)
           (let ((end (save-excursion (org-end-of-subtree t t)))
                 (tick (buffer-chars-modified-tick)))
             (while (progn (outline-next-heading) (< (point) end))
               (when (task/at-heading-p archived section)
                 (let ((marker (copy-marker (1+ (point)))))
                   (push (cons (task/format-label marker paths) (cons marker tick))
                         candidates)))))))))
    (nreverse candidates)))

(defun task/snapshot-marker (target)
  "Return TARGET's marker, requiring a refresh after source edits or reload."
  (if (markerp target)
      target
    (let* ((marker (car target))
           (buffer (marker-buffer marker)))
      (unless (and buffer
                   (with-current-buffer buffer
                     (and (= (buffer-chars-modified-tick) (cdr target))
                          (verify-visited-file-modtime buffer))))
        (user-error "Task source changed or closed. Refresh the list with g r"))
      marker)))

(defun picker/task/read (archived)
  (let ((container (project/context/resolve nil t)))
    (picker/read-source (if archived 'my/project-archived-task 'my/project-task)
                        (if archived "Archived task: " "Task: ")
                        (lambda () (task/candidates container archived)))))

(defun picker/task/list ()
  "Select an active task of the selected managed project."
  (interactive)
  (task/open (list (picker/task/read nil))))

(defun task/open (targets &optional archived)
  "Visit selected task headings, leaving the last task displayed."
  (interactive (list (list (picker/task/read nil))))
  (let* ((origin (current-buffer))
         (markers (mapcar #'task/snapshot-marker (collect/resolve-targets targets))))
    (dolist (marker markers)
      (let ((container (task/require-project marker archived)))
        (switch-to-buffer (marker-buffer marker))
        (widen)
        (goto-char marker)
        (beginning-of-line)
        (org-fold-show-context 'org-goto)
        (project/context/update-after-org-visit container origin)))))

(defun task/archive/open (targets)
  (interactive (list (list (picker/task/read t))))
  (task/open targets t))

(defun picker/task/archive/list ()
  (interactive)
  (task/open (list (picker/task/read t)) t))

(defun task/capture-target ()
  "Place Org capture at the managed project's Tasks heading."
  (let ((file (project/overview/resolve-file (project/context/resolve nil t) t)))
    (set-buffer (find-file-noselect file))
    (org-capture-put-target-region-and-position)
    (widen)
    (goto-char (task/section-position nil t))))

(defun task/create ()
  "Capture an ordinary TODO into the current managed project."
  (interactive)
  (let ((org-capture-templates
         '(("T" "Project task" entry (function task/capture-target)
            "* TODO %?" :empty-lines 1))))
    (org-capture nil "T")))

(defun task/confirm-and-apply-operation (operation targets)
  "Apply heading OPERATION to current Org markers from TARGETS."
  (let* ((snapshots (collect/resolve-targets targets))
         (markers (delete-dups (mapcar #'task/snapshot-marker snapshots)))
         (archived (eq operation 'restore))
         (subtree (memq operation '(delete archive restore)))
         plans state)
    (dolist (marker markers)
      (let* ((container (task/require-project marker archived))
             (label (task/format-label marker (project/resolve-paths container)))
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
    (when (org/selection/confirm
           (format "%s %d task(s)? "
                   (if state (format "Set state to %s for" state)
                     (capitalize (symbol-name operation)))
                   (length plans))
           (mapcar (lambda (plan)
                     (if (eq operation 'rename)
                         (concat (nth 1 plan) " -> " (nth 2 plan))
                       (nth 1 plan)))
                   plans))
      (mapc #'task/snapshot-marker snapshots)
      (let (completed)
        (while plans
          (pcase-let ((`(,marker ,label ,value) (pop plans)))
            (condition-case err
                (progn
                  (task/require-project marker archived)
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
                                (destination (task/section-position archive t))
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

(defun task/rename (targets)
  (interactive (list (list (picker/task/read nil))))
  (task/confirm-and-apply-operation 'rename targets))

(defun task/delete (targets)
  (interactive (list (list (picker/task/read nil))))
  (task/confirm-and-apply-operation 'delete targets))

(defun task/set-state (targets)
  "Run Org TODO selection at point or choose a project task."
  (interactive
   (list
    (list
     (or (when (and (derived-mode-p 'org-mode) buffer-file-name
                    (when-let* ((container (car (project/resolve-location buffer-file-name))))
                      (file-equal-p buffer-file-name (project/overview/resolve-file container))))
           (org-with-wide-buffer (task/marker-at-point nil)))
         (picker/task/read nil)))))
  (if (or (cdr (ensure-list targets)) (collect/explicitly-marked-p targets))
      (task/confirm-and-apply-operation 'state targets)
    (task/open targets)
    (let ((org-todo-key-trigger t)
          (org-use-fast-todo-selection (or org-use-fast-todo-selection t))
          (current-prefix-arg nil)
          (mark-active nil))
      (call-interactively #'org-todo))))

(defun task/archive (targets)
  (interactive (list (list (picker/task/read nil))))
  (task/confirm-and-apply-operation 'archive targets))

(defun task/restore (targets)
  (interactive (list (list (picker/task/read t))))
  (task/confirm-and-apply-operation 'restore targets))

(defun task/copy-identifier (&optional targets field)
  "Copy the title or an existing FIELD of TARGETS or the task at point."
  (interactive)
  (let ((field (collect/read-copy-field field "Task field: "
                                        '("Title" "Locator" "Org ID" "Org ID link"))))
    (collect/copy-strings
     (cl-loop
      for target in (or (collect/resolve-targets targets)
                        (list (or (and (derived-mode-p 'org-mode)
                                       (org-with-wide-buffer
                                        (or (task/marker-at-point nil) (task/marker-at-point t))))
                                  (picker/task/read nil))))
      for marker = (task/snapshot-marker target)
      for value =
      (org-with-point-at marker
        (beginning-of-line)
        (let ((archived (org-in-archived-heading-p)))
          (task/require-project marker archived)
          (pcase field
            ((or 'nil "Title") (org-get-heading t t t t))
            ("Locator" (format "%s:%d %s" buffer-file-name (line-number-at-pos)
                               (string-join (org-get-outline-path t) " / ")))
            ((or "Org ID" "Org ID link")
             (when-let* ((id (org-entry-get (point) "ID"))
                         ((not (string-empty-p id))))
               (if (equal field "Org ID link") (concat "id:" id) id))))))
      unless value do (user-error "Task field %s is unavailable" field)
      collect value))))

(defvar org/life/file)

(defun task/agenda/with-project-files (function &rest args)
  "Supply indexed overviews while FUNCTION builds or refreshes an agenda."
  (let ((org-agenda-files
         (delete-dups
          (append (org-agenda-files t)
                  (when (and (boundp 'org/life/file)
                             (file-readable-p org/life/file))
                    (list org/life/file))
                  (cl-loop for container in (delete-dups (append (project/index/managed-roots)
                                                                (project/projects-with-locations)))
                           for file = (condition-case nil
                                          (project/overview/resolve-file container)
                                        (user-error nil))
                           when (and file (file-regular-p file) (file-readable-p file))
                           collect file)))))
    (apply function args)))

(use-package org-agenda
  :defer t
  :config
  (advice-add 'org-agenda :around #'task/agenda/with-project-files)
  (advice-add 'org-agenda-redo :around #'task/agenda/with-project-files))

(defvar task/actions-map
  (define-keymap "o" #'task/open "r" #'task/rename
                 "d" #'task/delete "s" #'task/set-state
                 "h" #'task/archive "w" #'task/copy-identifier))
(defvar task/archive/actions-map
  (define-keymap "o" #'task/archive/open "R" #'task/restore
                 "w" #'task/copy-identifier))

(collect/register-actions 'my/project-task 'task/actions-map
                          #'task/open #'task/rename
                          #'task/delete #'task/set-state
                          #'task/archive #'task/copy-identifier)
(collect/register-actions 'my/project-archived-task 'task/archive/actions-map
                          #'task/archive/open #'task/restore #'task/copy-identifier)

;; SECTION: Completion
;; Native completion keys navigate candidates with minibuffer-next-completion
;; and minibuffer-previous-completion, or next-completion and
;; previous-completion in *Completions*. M-g M-c calls switch-to-completions.
;; S-RET calls minibuffer-complete-and-exit. Insert C-SPC calls
;; completion-help-at-point. M-/ and C-M-/ call dabbrev-expand and
;; dabbrev-completion. Leader s p toggles completion-preview-mode.

(defvar consult-async-split-style)

(use-package xref
  :config
  (setq xref-search-program (if (executable-find "rg") 'ripgrep 'grep)))

(defvar ivy-do-completion-in-region)
(defvar ivy--directory)
(defvar ivy-height)
(defvar ivy-height-alist)
(defvar ivy-last)
(defvar ivy-minibuffer-map)
(defvar ivy-mode)
(defvar ivy-regex)

(declare-function consult-imenu "consult")
(declare-function consult-isearch-history "consult")
(declare-function consult-recent-file "consult")
(declare-function consult-xref "consult-xref")
(declare-function consult-yank-from-kill-ring "consult")
(declare-function counsel-M-x "counsel")
(declare-function counsel-imenu "counsel")
(declare-function counsel-recentf "counsel")
(declare-function counsel-yank-pop "counsel")
(declare-function embark-collect "embark")
(declare-function ivy-completing-read "ivy")
(declare-function ivy-configure "ivy" (caller &rest arguments))
(declare-function ivy-mode "ivy")
(declare-function ivy-occur "ivy")
(declare-function swiper-isearch "swiper")

(defconst completion/stack-default 'native-consult
  "Completion stack applied when no saved preference is valid.")

(defconst completion/stack-values '(native-consult ivy-counsel)
  "Supported completion stack values.")

(defvar completion/stack nil
  "Completion stack whose frontend and Xref state is currently applied.")

(defvar completion/stack-saved nil
  "Completion stack preference restored and persisted by Savehist.")

(defvar completion/native/reader
  completing-read-function
  "Native value of `completing-read-function'.")

(defvar completion/native/completion-in-region-function
  completion-in-region-function
  "Native value of `completion-in-region-function'.")

(defvar completion/native/xref-show-xrefs-function
  xref-show-xrefs-function
  "Native value of `xref-show-xrefs-function'.")

(defvar completion/native/xref-show-definitions-function
  xref-show-definitions-function
  "Native value of `xref-show-definitions-function'.")

(defvar completion/which-key-configured nil
  "Whether dynamic Which Key descriptions have been registered.")

(defconst completion/ivy/occur-display-buffer-rule
  '("\\`\\*ivy-occur\\(?: .+\\)?\\*\\(?:<[0-9]+>\\)?\\'"
    (display-buffer-same-window display-buffer-reuse-window))
  "Display Ivy Occur results in the window that launched the reader.")

(defun completion/ivy/configure ()
  "Apply the profile-owned Ivy settings."
  (keymap-set ivy-minibuffer-map "C-q" #'completion/collect)
  (setq ivy-height 14)
  (add-to-list 'display-buffer-alist completion/ivy/occur-display-buffer-rule))

(defun completion/counsel/configure ()
  "Apply the profile-owned Counsel settings."
  (ivy-configure 'counsel-M-x :initial-input ""))

(defun completion/set-stack (stack)
  "Apply completion STACK without changing in-buffer completion.

STACK must be `native-consult' or `ivy-counsel'.  A transition is rejected
while a minibuffer, completion-in-region session, or Transient is active."
  (interactive
   (list
    (intern
     (completing-read "Completion stack: "
                      (mapcar #'symbol-name completion/stack-values)
                      nil t))))
  (unless (memq stack completion/stack-values)
    (user-error "Unsupported completion stack: %S" stack))
  (unless (eq stack completion/stack)
    (when (or (active-minibuffer-window)
              (seq-some
               (lambda (buffer)
                 (buffer-local-value 'completion-in-region-mode buffer))
               (buffer-list))
              (transient-active-prefix))
      (user-error "Finish the active completion or Transient before switching stacks"))
    (let ((previous-stack completion/stack)
          (previous-saved completion/stack-saved)
          (previous-ivy-mode (bound-and-true-p ivy-mode))
          (previous-reader completing-read-function)
          (previous-completion-in-region-function completion-in-region-function)
          (previous-xref-show-xrefs-function xref-show-xrefs-function)
          (previous-xref-show-definitions-function
           xref-show-definitions-function))
      (condition-case condition
          (progn
            (if (eq stack 'ivy-counsel)
                (progn
                  (require 'ivy)
                  (setq ivy-do-completion-in-region nil)
                  (ivy-mode 1)
                  (unless (and (eq completing-read-function
                                   #'ivy-completing-read)
                               (eq completion-in-region-function
                                   completion/native/completion-in-region-function))
                    (error "Ivy did not preserve the completion frontend contract"))
                  (setq xref-show-xrefs-function
                        completion/native/xref-show-xrefs-function
                        xref-show-definitions-function
                        completion/native/xref-show-definitions-function))
              (when (bound-and-true-p ivy-mode)
                (ivy-mode -1))
              (unless (and (eq completing-read-function
                               completion/native/reader)
                           (eq completion-in-region-function
                               completion/native/completion-in-region-function))
                (error "Native completion frontend was not restored"))
              (setq xref-show-xrefs-function #'consult-xref
                    xref-show-definitions-function #'consult-xref))
            (setq completion/stack stack
                  completion/stack-saved stack))
        ((error quit)
         (condition-case nil
             (if previous-ivy-mode
                 (progn
                   (require 'ivy)
                   (setq ivy-do-completion-in-region nil)
                   (ivy-mode 1))
               (when (fboundp 'ivy-mode)
                 (ivy-mode -1)))
           (error
            (setq ivy-mode previous-ivy-mode)))
         (setq completing-read-function previous-reader
               completion-in-region-function
               previous-completion-in-region-function
               xref-show-xrefs-function previous-xref-show-xrefs-function
               xref-show-definitions-function
               previous-xref-show-definitions-function
               completion/stack previous-stack
               completion/stack-saved previous-saved)
         (signal (car condition) (cdr condition)))))))

(defun completion/call-with-native (function &rest arguments)
  "Call FUNCTION with ARGUMENTS while the native minibuffer owns completion."
  (let ((ivy-mode nil)
        (completing-read-function #'completing-read-default))
    (apply function arguments)))

(defun completion/dispatch-command (native-command ivy-command)
  "Interactively call NATIVE-COMMAND or IVY-COMMAND for the applied stack."
  (call-interactively
   (if (eq completion/stack 'ivy-counsel)
       ivy-command
     native-command)))

(defun completion/toggle-stack ()
  "Toggle between the native Consult and Ivy Counsel completion stacks."
  (interactive)
  (completion/set-stack
   (if (eq completion/stack 'native-consult)
       'ivy-counsel
     'native-consult)))

(defun completion/use-native ()
  "Select the native Consult completion stack."
  (interactive)
  (completion/set-stack 'native-consult))

(defun completion/use-ivy ()
  "Select the Ivy Counsel completion stack."
  (interactive)
  (completion/set-stack 'ivy-counsel))

(defun completion/describe-stack-binding (binding)
  "Add the applied completion stack to Which Key BINDING."
  (cons (car binding)
        (format "toggle completion stack (%s)"
                (or completion/stack completion/stack-default))))

(transient-define-prefix completion/stack-menu ()
  "Select the active completion stack."
  ["Completion stack"
   ("n" "Native and Consult" completion/use-native)
   ("i" "Ivy and Counsel" completion/use-ivy)
   ("t" "Toggle" completion/toggle-stack)])

(use-package consult
  :preface
  (config/package/install-pinned
   'consult '(:url "https://github.com/minad/consult.git")
   "1b217ca2fb8bcfc4bb56feef829d1bb2b61c85b1")
  :commands (consult-buffer
             consult-fd
             consult-imenu
             consult-isearch-history
             consult-line
             consult-line-multi
             consult-project-buffer
             consult-recent-file
             consult-ripgrep
             consult-xref
             consult-yank-from-kill-ring)
  :init
  (setq consult-async-split-style nil
        consult-buffer-sources '(picker/buffer/consult/live-source)))

(use-package ivy
  :preface
  (config/package/install-pinned
   'ivy '(:url "https://github.com/abo-abo/swiper.git")
   "0d02f5063d36ff4fa6138f0973c83c6d3874fba0")
  :commands ivy-occur
  :init (setq ivy-case-fold-search-default t)
  :config (completion/ivy/configure))

(use-package swiper
  :preface
  (config/package/install-pinned
   'swiper '(:url "https://github.com/abo-abo/swiper.git")
   "0d02f5063d36ff4fa6138f0973c83c6d3874fba0")
  :commands (swiper-all swiper-isearch)
  :config
  (keymap-set swiper-map "C-q" #'ivy-occur)
  (dolist (map (list swiper-isearch-map swiper-all-map))
    (keymap-set map "C-q" #'search/swiper/collect)
    (keymap-set map "C-c C-o" #'ivy-occur)))

(use-package counsel
  :preface
  (config/package/install-pinned
   'counsel '(:url "https://github.com/abo-abo/swiper.git")
   "0d02f5063d36ff4fa6138f0973c83c6d3874fba0")
  :commands (counsel-M-x
             counsel-imenu
             counsel-recentf
             counsel-switch-buffer
             counsel-yank-pop)
  :config (completion/counsel/configure))

(use-package embark
  :preface
  (config/package/install-pinned
   'embark '(:url "https://github.com/oantolin/embark.git")
   "87e53827cf6659dcc4ac4e54be9af34aeca44f6e")
  :demand t
  :bind ("C-c ." . embark-act)
  :config
  (add-hook 'embark-collect-mode-hook #'collect/enable-owned-mode)
  (add-hook 'embark-candidate-collectors #'search/swiper/candidates -95)
  (add-hook 'embark-candidate-collectors #'completion/list-candidates -90)
  (add-to-list 'embark-around-action-hooks
               '(embark-act-all collect/guard-act-all))
  (defvar-keymap project/stock/actions-map
    "f" #'project-forget-project)
  (add-to-list 'embark-keymap-alist
               '(project project/stock/actions-map)))

(use-package embark-consult
  :preface
  (config/package/install-pinned
   'embark-consult '(:url "https://github.com/oantolin/embark.git")
   "87e53827cf6659dcc4ac4e54be9af34aeca44f6e")
  :after (consult embark))

(setq completion-styles '(basic partial-completion flex)
      completion-category-overrides '((eglot-capf (styles flex))
                                      (project-file (styles flex))
                                      (buffer (styles flex))
                                      (command (styles flex))
                                      (file (styles basic partial-completion)))
      completion-eager-display t
      completion-eager-update t
      completion-show-help nil
      completions-format 'one-column
      completions-detailed t
      completions-max-height 14
      minibuffer-visible-completions nil
      completion-ignore-case t
      read-buffer-completion-ignore-case t
      read-file-name-completion-ignore-case t
      case-fold-search t)

(setq-default minibuffer-completion-auto-choose nil)

(add-hook 'completion-list-mode-hook
          (lambda ()
            (setq-local window-min-height completions-max-height)))

(defun completion/list-candidates ()
  "Return candidates displayed in the current native completion list."
  (when (derived-mode-p 'completion-list-mode)
    (let ((position (point-min))
          (end (point-max))
          type candidates)
      (save-excursion
        (while (< position end)
          (unless (get-text-property position 'mouse-face)
            (setq position
                  (next-single-property-change
                   position 'mouse-face nil end)))
          (when (< position end)
            (goto-char position)
            (let ((target (embark-target-completion-list-candidate)))
              (unless type
                (setq type (car target)))
              (push (cdr target) candidates))
            (setq position
                  (next-single-property-change
                   position 'mouse-face nil end)))))
      (cons type (nreverse candidates)))))

(defvar completion/collect-source nil
  "Function that collects typed candidates from the active owned picker.")

(defun completion/current-candidates ()
  "Return the active completion reader's raw candidate strings."
  (cdr (run-hook-with-args-until-success 'embark-candidate-collectors)))

(defun completion/show-snapshot (category open build rows)
  "Collect nonempty typed ROWS in CATEGORY with OPEN and a refresh BUILD."
  (unless rows
    (user-error "No candidates to collect"))
  (let ((minibuffer-completion-table (completion-table-with-metadata nil `((category . ,category))))
        (minibuffer-completion-predicate nil)
        (completion-extra-properties nil))
    (collect/show category open build rows)))

(defun completion/collect ()
  "Collect candidates from the active native completion UI."
  (interactive)
  (if (minibufferp)
      (cond
       (completion/collect-source (funcall completion/collect-source))
       (collect/picker-context
        (pcase-let* ((`(,category ,candidates ,build) collect/picker-context)
                     (map (symbol-value (alist-get category collect/action-maps)))
                     (rows (delq nil (mapcar (lambda (match)
                                              (assoc-string (or (car-safe match) match)
                                                            candidates))
                                            (completion/current-candidates)))))
          (completion/show-snapshot
           category (or (keymap-lookup map "o") (keymap-lookup map "RET")) build rows)))
       (t (embark-collect)))
    (let (completion-window)
      (if (derived-mode-p 'completion-list-mode)
          (setq completion-window (selected-window))
        (let ((source-buffer (current-buffer))
              (window (get-buffer-window "*Completions*")))
          (when (and window
                     (eq (buffer-local-value
                          'completion-reference-buffer
                          (window-buffer window))
                         source-buffer))
            (setq completion-window window))))
      (unless completion-window
        (user-error "No visible *Completions* buffer for the current buffer"))
      (with-selected-window completion-window
        (embark-collect)))))

(defun completion/next-or-accept ()
  "Accept the sole candidate, or move to the next candidate."
  (interactive)
  (let ((single-candidate
         (with-minibuffer-completions-window
           (= (length (cdr (completion/list-candidates))) 1))))
    (minibuffer-next-completion)
    (when single-candidate
      (minibuffer-choose-completion))))

(keymap-set completion-in-region-mode-map "TAB"
            #'completion/next-or-accept)
(keymap-set completion-in-region-mode-map "S-TAB"
            #'minibuffer-previous-completion)
(keymap-set completion-in-region-mode-map "<backtab>"
            #'minibuffer-previous-completion)
(keymap-set completion-in-region-mode-map "C-n"
            #'minibuffer-next-completion)
(keymap-set completion-in-region-mode-map "C-p"
            #'minibuffer-previous-completion)
(keymap-set completion-in-region-mode-map "M-g M-c"
            #'switch-to-completions)
(keymap-set completion-in-region-mode-map "C-q" #'completion/collect)
(evil-define-key 'insert 'completion-in-region-mode
  (kbd "C-q") #'completion/collect)

(keymap-set completion-list-mode-map "C-n" #'next-completion)
(keymap-set completion-list-mode-map "C-p" #'previous-completion)
(keymap-set completion-list-mode-map "C-q" #'completion/collect)
(evil-define-key 'normal completion-list-mode-map
  (kbd "C-q") #'completion/collect)

(keymap-set minibuffer-local-completion-map "C-n"
            #'minibuffer-next-completion)
(keymap-set minibuffer-local-completion-map "C-p"
            #'minibuffer-previous-completion)
(keymap-set minibuffer-local-completion-map "C-q" #'completion/collect)
(keymap-set minibuffer-local-filename-completion-map "C-n"
            #'minibuffer-next-completion)
(keymap-set minibuffer-local-filename-completion-map "C-p"
            #'minibuffer-previous-completion)
(keymap-set minibuffer-local-map "S-<return>" #'minibuffer-complete-and-exit)

(defun completion/file-at-point ()
  "Return file completion data for a path-like name at point."
  (when-let* ((bounds (bounds-of-thing-at-point 'filename))
              (file-name (buffer-substring-no-properties
                          (car bounds) (cdr bounds)))
              ((or (string-prefix-p "/" file-name)
                   (string-prefix-p "./" file-name)
                   (string-prefix-p "../" file-name)
                   (string-prefix-p "~/" file-name))))
    (list (car bounds) (cdr bounds) #'completion-file-name-table
          :exclusive 'no)))

(add-hook 'completion-at-point-functions #'completion/file-at-point t)

(use-package completion-preview
  :config (global-completion-preview-mode -1))

(define-key evil-insert-state-map (kbd "C-SPC") #'completion-help-at-point)
(define-key evil-insert-state-map (kbd "M-/") #'dabbrev-expand)
(define-key evil-insert-state-map (kbd "C-M-/") #'dabbrev-completion)

;; SECTION: Commands

(defun command/open (targets)
  "Run the selected command in the buffer that opened the command picker."
  (interactive (user-error "Select a command first"))
  (let* ((rows (collect/resolve-targets targets))
         (row (car rows)))
    (when (cdr rows)
      (user-error "Select one command"))
    (unless (commandp (aref row 0))
      (user-error "The selected command is unavailable"))
    (switch-to-buffer (buffer/require-live (aref row 1)))
    (execute-extended-command (aref row 2) (symbol-name (aref row 0)))))

(defun command/copy-identifier (targets)
  "Copy the exact selected Lisp command names."
  (interactive (list (collect/marked-targets)))
  (collect/copy-strings
   (mapcar (lambda (target)
             (let ((command (aref target 0)))
               (unless (commandp command)
                 (user-error "The selected command is unavailable"))
               (symbol-name command)))
           (collect/resolve-targets targets))))

(defvar-keymap command/actions-map
  "o" #'command/open
  "w" #'command/copy-identifier)

(collect/register-actions 'command/exact 'command/actions-map
                          #'command/open #'command/copy-identifier)

(defun picker/command/collect (source prefix)
  "Collect command symbols selected in SOURCE with the original PREFIX."
  (let* ((input (minibuffer-contents-no-properties))
         (predicate minibuffer-completion-predicate)
         (table minibuffer-completion-table)
         (convert
          (lambda (candidates)
            (delq nil
                  (mapcar (lambda (label)
                            (let ((name (or (car-safe label) label)))
                              (when-let* ((symbol (intern-soft name))
                                          ((commandp symbol)))
                                (cons (symbol-name symbol) (vector symbol source prefix)))))
                          candidates))))
         (build
          (lambda ()
            (when (buffer-live-p source)
              (with-current-buffer source
                (funcall convert (all-completions input table predicate)))))))
    (completion/show-snapshot 'command/exact #'command/open build
                              (funcall convert (completion/current-candidates)))))

(defun picker/command/list ()
  "Select and run a command with the applied completion stack."
  (interactive)
  (let* ((source (current-buffer))
         (prefix current-prefix-arg)
         (completion/collect-source
          (lambda ()
            (if (or (bound-and-true-p read-extended-command-mode)
                    (and (memq 'ivy--queue-exhibit post-command-hook)
                         (eq (ivy-state-caller ivy-last) 'counsel-M-x)))
                (picker/command/collect source prefix)
              (let (completion/collect-source)
                (completion/collect))))))
    (completion/dispatch-command #'execute-extended-command #'counsel-M-x)))

(keymap-global-set "M-x" #'picker/command/list)

;; SECTION: Kill ring

(defun picker/kill-ring/read ()
  "Select an exact kill-ring entry in the current editing context."
  (let* ((position (point-marker))
         (build (lambda ()
                  (cl-loop for cell on kill-ring
                           for index from 1
                           for text = (car cell)
                           collect
                           (cons (format "%d  %s" index
                                         (truncate-string-to-width
                                          (replace-regexp-in-string "\n" "↵" text t t)
                                          120 nil nil t))
                                 (vector cell text position))))))
    (picker/read-source 'kill-ring/entry "Kill ring: " build)))

(defun kill-ring/require-entry (entry)
  "Return ENTRY's original list cell if it is still live and unedited."
  (let ((cell (aref entry 0)))
    (unless (and (eq (car cell) (aref entry 1))
                 (cl-loop for tail on kill-ring thereis (eq cell tail)))
      (user-error "Kill-ring entry changed. Refresh the list with g r"))
    cell))

(defun kill-ring/yank-entry (targets)
  "Yank the selected entry into its original editing buffer."
  (interactive (list (list (picker/kill-ring/read))))
  (let ((entries (collect/resolve-targets targets)))
    (when (cdr entries)
      (user-error "Yank requires one entry"))
    (let* ((entry (car entries))
           (cell (kill-ring/require-entry entry))
           (position (aref entry 2)))
      (unless (marker-buffer position)
        (user-error "The original editing buffer is gone"))
      (pop-to-buffer (marker-buffer position))
      (goto-char position)
      (barf-if-buffer-read-only)
      (setq kill-ring-yank-pointer cell)
      (let ((interprogram-paste-function nil))
        (yank (and (consp current-prefix-arg) current-prefix-arg))))))

(defun kill-ring/edit-entry (targets)
  "Edit one original kill-ring entry in place."
  (interactive (list (list (picker/kill-ring/read))))
  (let ((entries (collect/resolve-targets targets)))
    (when (cdr entries)
      (user-error "Edit requires one entry"))
    (let* ((entry (car entries))
           (cell (kill-ring/require-entry entry))
           (text (read-string "Edit kill: " (car cell))))
      (setcar (kill-ring/require-entry entry) text))))

(defun kill-ring/delete-entries (targets)
  "Delete TARGETS by list cell and keep the yank pointer on a surviving tail."
  (interactive
   (list (or (collect/marked-targets 'kill-ring/entry)
             (list (picker/kill-ring/read)))))
  (let ((cells (mapcar #'kill-ring/require-entry (collect/resolve-targets targets))))
    (while (memq kill-ring cells)
      (setq kill-ring (cdr kill-ring)))
    (cl-loop for tail on kill-ring
             do (while (memq (cdr tail) cells)
                  (setcdr tail (cddr tail))))
    (unless (cl-loop for tail on kill-ring thereis (eq tail kill-ring-yank-pointer))
      (setq kill-ring-yank-pointer kill-ring))))

(defun kill-ring/copy-entries (targets)
  "Copy the full text of the selected exact entries."
  (interactive
   (list (or (collect/marked-targets 'kill-ring/entry)
             (list (picker/kill-ring/read)))))
  (collect/copy-strings (mapcar (lambda (entry) (car (kill-ring/require-entry entry)))
                              (collect/resolve-targets targets))))

(defun picker/kill-ring/list ()
  "Select and yank an exact kill-ring entry using the active completion stack."
  (interactive)
  (kill-ring/yank-entry (list (picker/kill-ring/read))))

(defvar-keymap kill-ring/actions-map
  "o" #'kill-ring/yank-entry
  "e" #'kill-ring/edit-entry
  "d" #'kill-ring/delete-entries
  "w" #'kill-ring/copy-entries)

(collect/register-actions 'kill-ring/entry 'kill-ring/actions-map
                          #'kill-ring/yank-entry #'kill-ring/edit-entry
                          #'kill-ring/delete-entries #'kill-ring/copy-entries)

;; SECTION: Files
;; C-q collects in file pickers. Dired TAB calls dired-subtree-toggle.

(defun file/capture-context (&optional project-root)
  "Capture the invoking buffer's directory and a read-only project-base resolver."
  (let* ((directory default-directory)
         (file buffer-file-name)
         (override project-current-directory-override)
         (container (tab/current-property 'my/project-container))
         (checkout (worktree/current))
         (remote (or (tramp-tramp-file-p directory)
                     (tramp-tramp-file-p (or file directory))))
         (remote-root
          (when remote
            (or project-root
                (and checkout
                     (string-prefix-p checkout (file-name-as-directory (or file directory)))
                     checkout)
                (and override (tramp-tramp-file-p override) override)
                (when-let* ((project (project--get-cached directory 'project-vc nil))
                            ((not (eq project 'none))))
                  (project-root project))))))
    (cons directory
          (lambda ()
            (if remote
                remote-root
              (or project-root
                  (let* ((location (project/resolve-location (or file directory)))
                         (managed (or (car location) container)))
                    (if managed
                        (or (cadr location)
                            (when (file-directory-p (expand-file-name ".bare" managed))
                              (let* ((repository (expand-file-name ".bare" managed))
                                     (usable
                                      (seq-filter
                                       (lambda (tree)
                                         (ignore-error user-error
                                           (worktree/check tree repository)))
                                       (worktree/project/registered-paths managed))))
                                (if (member checkout usable)
                                    checkout
                                  (and usable (picker/worktree/read usable))))))
                      (if (and override (tramp-tramp-file-p override))
                          override
                        (when-let* ((project (project-current nil (or override directory))))
                          (project-root project)))))))))))

(defun file/relative-path (path base)
  "Return the relative name of exact PATH below compatible BASE."
  (unless base
    (user-error "No base directory is available"))
  (let* ((remote-path (tramp-tramp-file-p path))
         (remote-base (tramp-tramp-file-p base))
         (result
          (cond
           ((and remote-path remote-base)
            (let ((file (tramp-dissect-file-name path))
                  (directory (tramp-dissect-file-name base)))
              (unless (and (string-prefix-p "/" (tramp-file-name-localname file))
                           (string-prefix-p "/" (tramp-file-name-localname directory)))
                (user-error "Relative copy requires absolute TRAMP paths"))
              (let ((parts
                     (mapcar (lambda (name)
                               (prog1
                                   (split-string
                                    (expand-file-name
                                     (file-name-quote (tramp-file-name-localname name)) "/")
                                    "/" t)
                                 (setf (tramp-file-name-localname name) nil)))
                             (list file directory))))
                (unless (equal file directory)
                  (user-error "File and base use different remote locations"))
                (let ((file-parts (cdr (car parts)))
                      (base-parts (cdr (cadr parts))))
                  (while (and file-parts base-parts
                              (string-equal (car file-parts) (car base-parts)))
                    (pop file-parts)
                    (pop base-parts))
                  (string-join (append (mapcar (lambda (_) "..") base-parts)
                                       file-parts)
                               "/")))))
           ((or remote-path remote-base)
            (user-error "File and base must both be local or share a remote location"))
           (t
            (let ((read-file-name-completion-ignore-case nil))
              (file-relative-name path base))))))
    (when (string-prefix-p "~" result)
      (setq result (concat "./" result)))
    (when (file-name-absolute-p result)
      (user-error "Cannot make %s relative to %s" path base))
    (if (string-empty-p result) "." result)))

(defun file/require-existing (target)
  "Return the exact existing filename carried by TARGET."
  (let ((path (if (vectorp target) (aref target 0) target)))
    (unless (and (stringp path) (or (file-exists-p path) (file-symlink-p path)))
      (user-error "File no longer exists: %s" path))
    path))

(defun file/resolve-copy-path (path)
  "Validate local PATH or use the captured TRAMP path without connecting."
  (if (tramp-tramp-file-p path) path (file/require-existing path)))

(defun file/read-existing (prompt)
  "Read one exact existing file for an action described by PROMPT."
  (read-file-name prompt nil buffer-file-name t))

(defun file/open (targets)
  "Open the exact existing files in TARGETS."
  (interactive (list (file/read-existing "Open file: ")))
  (dolist (path (mapcar #'file/require-existing (collect/resolve-targets targets)))
    (find-file path)))

(defun file/create (path)
  "Visit a new file at PATH for editing and saving."
  (interactive (list (read-file-name "Create file: ")))
  (when (or (file-exists-p path) (file-symlink-p path))
    (user-error "File already exists: %s" path))
  (find-file path))

(defvar dired-create-files-failures)
(defvar dired-overwrite-confirmed)
(defvar dired-recursive-deletes)

(defun file/operate (targets operation &optional destination)
  "Run native OPERATION for TARGETS, reading any DESTINATION before changes."
  (require 'dired-aux)
  (let* ((paths (mapcar #'file/require-existing (collect/resolve-targets targets)))
         (common (when (eq destination 'directory)
                   (read-directory-name "Destination directory: " nil nil t)))
         (destinations
          (pcase destination
            ('directory
             (mapcar (lambda (path)
                       (expand-file-name (concat "./" (file-name-nondirectory
                                                       (directory-file-name path)))
                                         common))
                     paths))
            ('rename
             (mapcar (lambda (path)
                       (let ((directory (file-name-directory path)))
                         (read-file-name (format "Rename %s to: " path)
                                         directory nil nil (file-name-nondirectory path))))
                     paths))))
         (completed 0)
         (dired-recursive-deletes dired-recursive-deletes)
         dired-overwrite-confirmed
         dired-create-files-failures)
    (when destinations
      (let ((seen (make-hash-table :test #'equal)))
        (dolist (name destinations)
          (when (or (file-exists-p name) (file-symlink-p name))
            (user-error "Destination already exists: %s" name))
          (let* ((canonical (directory-file-name (file-truename name)))
                 (parent (locate-dominating-file (file-name-directory canonical) #'file-directory-p))
                 (key (if (and parent (file-name-case-insensitive-p parent))
                          (downcase canonical)
                        canonical)))
            (when (gethash key seen)
              (user-error "Several files would have the same destination"))
            (puthash key t seen)))))
    (condition-case condition
        (cl-loop for path in paths
                 for name = (pop destinations)
                 do (if name
                        (funcall operation path name nil)
                      (dired-delete-file path dired-recursive-deletes delete-by-moving-to-trash))
                 unless dired-create-files-failures do (cl-incf completed)
                 do (if name
                        (dired-add-file name)
                      (dired-remove-file path)
                      (dired-clean-up-after-deletion path))
                 when dired-create-files-failures
                 do (user-error "Timestamp preservation failed after copying %s to %s" path name))
      (error
       (if (> completed 0)
           (user-error "Completed %d of %d file operations before %s"
                       completed (length paths) (error-message-string condition))
         (signal (car condition) (cdr condition))))
      (quit
       (when (> completed 0)
         (message "Completed %d of %d file operations" completed (length paths)))
       (signal (car condition) (cdr condition))))))

(defun file/rename (targets)
  "Rename existing TARGETS, asking for a new name for each."
  (interactive
   (list (or (collect/marked-targets 'file/exact)
             (file/read-existing "Rename file: "))))
  (file/operate targets #'dired-rename-file 'rename))

(defun file/delete (targets)
  "Delete the exact existing TARGETS using Dired's deletion behavior."
  (interactive
   (list (or (collect/marked-targets 'file/exact)
             (file/read-existing "Delete file: "))))
  (when (yes-or-no-p (format "Delete %d selected file(s)? " (length (ensure-list targets))))
    (file/operate targets nil)))

(defun file/copy (targets)
  "Copy the exact existing TARGETS to one directory."
  (interactive
   (list (or (collect/marked-targets 'file/exact)
             (file/read-existing "Copy file: "))))
  (file/operate targets #'dired-copy-file 'directory))

(defun file/move (targets)
  "Move the exact existing TARGETS to one directory."
  (interactive
   (list (or (collect/marked-targets 'file/exact)
             (file/read-existing "Move file: "))))
  (file/operate targets #'dired-rename-file 'directory))

(defun file/copy-identifier (&optional targets field)
  "Copy FIELD of the exact files in TARGETS or of the current file."
  (interactive (list (when (memq (bound-and-true-p embark--type) '(file/exact file/recent))
                       (collect/marked-targets))))
  (let* ((dired-file (and (not targets) (derived-mode-p 'dired-mode)
                         (dired-get-filename nil t)))
         (visiting-file (unless (or targets dired-file) buffer-file-name))
         (files (collect/resolve-targets
                 (or targets dired-file visiting-file (file/read-existing "Copy file path: "))))
         (paths
          (if visiting-file
              (list visiting-file)
            (mapcar (lambda (target)
                      (file/resolve-copy-path (if (vectorp target) (aref target 0) target)))
                    files)))
         (field (collect/read-copy-field field "File field: "
                                         '("path" "basename" "directory" "project") 'path))
         (context (if (vectorp (car files))
                      (aref (car files) 1)
                    (file/capture-context)))
         (base (pcase field
                 ('directory (car context))
                 ('project (funcall (cdr context))))))
    (collect/copy-strings
     (mapcar (lambda (path)
               (pcase field
                 ('path path)
                 ('basename (file-name-nondirectory (directory-file-name path)))
                 ((or 'directory 'project) (file/relative-path path base))))
             paths))))

(defun file/copy-directory-relative (targets)
  "Copy TARGETS relative to their captured source directory."
  (interactive (list (collect/marked-targets)))
  (file/copy-identifier targets 'directory))

(defun file/copy-project-relative (targets)
  "Copy TARGETS relative to their captured source project."
  (interactive (list (collect/marked-targets)))
  (file/copy-identifier targets 'project))

(defvar-keymap file/actions-map
  "o" #'file/open
  "r" #'file/rename
  "d" #'file/delete
  "c" #'file/copy
  "m" #'file/move
  "w" #'file/copy-identifier
  "W" #'file/copy-directory-relative
  "P" #'file/copy-project-relative)

(collect/register-actions 'file/exact 'file/actions-map
                          #'file/open #'file/rename #'file/delete #'file/copy #'file/move
                          #'file/copy-identifier #'file/copy-directory-relative
                          #'file/copy-project-relative)

(defun picker/file/recent/list ()
  "Select a recent file with the applied completion stack."
  (interactive)
  (let* ((context (file/capture-context))
         (completion/collect-source (lambda () (picker/file/recent/collect context))))
    (completion/dispatch-command #'consult-recent-file #'counsel-recentf)))

(defun picker/file/rows (paths context)
  "Build exact typed file rows for PATHS and captured CONTEXT."
  (mapcar (lambda (path) (cons path (vector path context)))
          (delete-dups (copy-sequence paths))))

(defun picker/file/dired/collect ()
  "Collect marked Dired files, or all visible file rows when none are marked."
  (interactive)
  (let* ((source (current-buffer))
         (context (file/capture-context))
         (build
          (lambda ()
            (unless (buffer-live-p source)
              (user-error "The original Dired buffer is gone"))
            (with-current-buffer source
              (picker/file/rows
               (or (dired-get-marked-files nil 'marked)
                   (save-excursion
                     (goto-char (point-min))
                     (cl-loop until (eobp)
                              for file = (and (not (invisible-p (line-beginning-position)))
                                              (dired-get-filename nil t))
                              when (and file (not (member (file-name-nondirectory file)
                                                          '("." ".."))))
                              collect file
                              do (forward-line 1))))
               context)))))
    (collect/show 'file/exact #'file/open build)))

(use-package dired
  :config
  (keymap-set dired-mode-map "C-q" #'picker/file/dired/collect)
  (keymap-set dired-mode-map "C-c w" #'file/copy-identifier)
  (evil-define-key* '(normal visual) dired-mode-map
    (kbd "C-q") #'picker/file/dired/collect
    (kbd "C-c w") #'file/copy-identifier))

(require 'files)

(declare-function consult-fd "consult" (&optional dir initial))
(declare-function consult-find "consult" (&optional dir initial))
(declare-function evil-set-jump "evil-jumps" (&optional pos))
(declare-function ivy-exit-with-action "ivy" (action &optional exit-code))
(declare-function ivy-read "ivy" (prompt collection &rest arguments))
(declare-function ivy-update-candidates "ivy" (candidates))

(defvar consult-async-split-style)
(defvar consult-fd-args)
(defvar consult-find-args)
(defvar completion/stack)

(defconst picker/file/fd/base-args
  '("fd" "--full-path" "--color=never" "--type" "f" "--exclude" ".git")
  "Base fd arguments shared by Consult and the fzf adapter.")

(defconst picker/file/remote/find-args
  '("find" "." "-type" "d" "-name" ".git" "-prune" "-name" ""
    "-o" "-type" "f")
  "Portable remote find arguments used when fd is unavailable.")

(defconst picker/file/fzf/default-args
  '("--root=project" "--hidden" "--no-ignore" "--case=insensitive")
  "Default saved arguments for recursive file discovery.")

(cl-defstruct (picker/file/fzf/session
               (:constructor picker/file/fzf/session/create)
               (:copier picker/file/fzf/session/copy)
               (:predicate picker/file/fzf/session/instance-p)
               (:conc-name picker/file/fzf/session/))
  root
  generation
  fd-process
  fzf-process
  fd-buffer
  fzf-buffer
  tail
  candidates
  minibuffer
  origin-buffer
  origin-window
  origin-window-start
  origin-point
  active
  export-buffer)

(defvar picker/file/result nil
  "Dynamically bound result recorded when a file prompt exits early.")

(defvar picker/file/fzf/active-session nil
  "Active repository-owned Ivy fzf session, or nil.")

(defvar-local picker/file/kind nil
  "Discovery kind of the current file picker minibuffer.")

(defvar-local picker/file/root nil
  "Unabbreviated root of the current file picker minibuffer.")

(defvar-keymap picker/file/minibuffer-map
  :doc "Keymap added locally to native file picker minibuffers."
  "C-c C-r" #'picker/file/toggle-discovery-mode)

(defvar-keymap picker/file/fzf/map
  :doc "Keymap composed with Ivy for the repository-owned fzf reader."
  "C-c C-r" #'picker/file/toggle-discovery-mode
  "C-c p" #'picker/file/fzf/session/scope-to-project
  "C-q" #'completion/collect
  "C-c C-o" #'picker/file/fzf/session/export-to-dired)

(defvar picker/file/collect-context nil
  "Origin context of the current file picker.")

(defun picker/file/expand-candidate (candidate directory)
  "Resolve raw CANDIDATE below DIRECTORY without expanding a leading tilde."
  (expand-file-name (if (string-prefix-p "~" candidate)
                        (concat "./" candidate)
                      candidate)
                    directory))

(defun picker/file/hierarchical/collect (root)
  "Collect the exact visible file candidates below ROOT."
  (let ((input (minibuffer-contents-no-properties))
        (context picker/file/collect-context))
    (if (bound-and-true-p ivy-mode)
        (let* ((directory (or ivy--directory root))
               (state ivy-last)
               (filter ivy-regex)
               (ignore-case (ivy--case-fold-p input))
               (expand (lambda (name) (picker/file/expand-candidate name directory)))
               (build (lambda ()
                        (let ((ivy-last state)
                              (case-fold-search ignore-case))
                          (picker/file/rows
                           (mapcar expand (ivy--re-filter filter (ivy--sorted-files directory)))
                           context)))))
          (completion/show-snapshot
           'file/exact #'file/open build
           (picker/file/rows (mapcar expand (completion/current-candidates)) context)))
      (let* ((table minibuffer-completion-table)
             (predicate minibuffer-completion-predicate)
             (position (- (point) (minibuffer-prompt-end)))
             (ignore-case completion-ignore-case)
             (build
              (lambda ()
                (let* ((default-directory root)
                       (completion-ignore-case ignore-case)
                       (candidates (completion-all-completions input table predicate position))
                       (tail (last candidates))
                       (prefix (substitute-in-file-name (substring input 0 (or (cdr tail) 0)))))
                  (when tail (setcdr tail nil))
                  (picker/file/rows
                   (mapcar (lambda (candidate)
                             ;; The file table quotes dollars in completions for minibuffer insertion.
                             (let ((name (replace-regexp-in-string "\\$\\$" "$" candidate t t)))
                               (if (string-empty-p prefix)
                                   (picker/file/expand-candidate name root)
                                 (expand-file-name (concat prefix name) root))))
                           candidates)
                   context)))))
        (completion/show-snapshot 'file/exact #'file/open build (funcall build))))))

(defun picker/file/consult/collect (root builder)
  "Collect the exact Consult find candidates below ROOT and retain BUILDER."
  (let* ((context picker/file/collect-context)
         (input (minibuffer-contents-no-properties))
         (argv (car (funcall builder input)))
         (paths (mapcar (lambda (candidate) (picker/file/expand-candidate candidate root))
                        (completion/current-candidates)))
         (build (lambda ()
                  (when argv
                    (let ((default-directory root))
                      (with-temp-buffer
                        (unless (eq 0 (apply #'process-file (car argv) nil t nil (cdr argv)))
                          (user-error "File discovery failed below %s" root))
                        (picker/file/rows
                         (mapcar (lambda (candidate) (picker/file/expand-candidate candidate root))
                                 (split-string (buffer-string) "\n" t))
                         context)))))))
    (completion/show-snapshot 'file/exact #'file/open build (picker/file/rows paths context))))

(defun picker/file/fzf/collect (session args)
  "Collect exact SESSION candidates and rerun the same query with ARGS."
  (let* ((root (picker/file/fzf/session/root session))
         (input (minibuffer-contents-no-properties))
         (context picker/file/collect-context)
         (rows (picker/file/rows
                (mapcar (lambda (candidate) (picker/file/expand-candidate candidate root))
                        (picker/file/fzf/session/candidates session))
                context))
         (build
          (lambda ()
            (let* ((session (picker/file/fzf/session/create :root root :generation 0 :active t))
                   (picker/file/fzf/active-session session))
              (unwind-protect
                  (progn
                    (picker/file/fzf/session/restart-for-query session args input)
                    (let ((process (picker/file/fzf/session/fzf-process session)))
                      (while (process-live-p process)
                        (accept-process-output nil 0.05))
                      (accept-process-output process)
                      (unless (memq (process-exit-status process) '(0 1))
                        (user-error "Fzf file discovery failed below %s" root)))
                    (picker/file/rows
                     (mapcar (lambda (candidate) (picker/file/expand-candidate candidate root))
                             (picker/file/fzf/session/candidates session))
                     context))
                (picker/file/fzf/session/close session))))))
    (completion/show-snapshot 'file/exact #'file/open build rows)))

(defvar-keymap picker/file/recent/actions-map
  "o" #'file/open
  "w" #'file/copy-identifier
  "W" #'file/copy-directory-relative
  "P" #'file/copy-project-relative)

(collect/register-actions 'file/recent 'picker/file/recent/actions-map
                          #'file/open #'file/copy-identifier
                          #'file/copy-directory-relative #'file/copy-project-relative)

(defun picker/file/recent/collect (context)
  "Collect exact recent file paths with the original file CONTEXT."
  (let* ((directory (car context))
         (ivy (eq completion/stack 'ivy-counsel))
         (build
          (lambda ()
            (picker/file/rows
             (mapcar (lambda (file) (expand-file-name file directory))
                     (if ivy (counsel-recentf-candidates) recentf-list))
             context)))
         (rows
          (picker/file/rows
           (mapcar (lambda (file) (expand-file-name file directory))
                   (completion/current-candidates))
           context)))
    (completion/show-snapshot 'file/recent #'file/open build rows)))

(defun picker/file/record-jump-after-visit (source-marker visited-buffer)
  "Record SOURCE-MARKER after VISITED-BUFFER successfully changes buffers."
  (when (and (buffer-live-p visited-buffer)
             (not (eq (marker-buffer source-marker) visited-buffer)))
    (evil-set-jump source-marker)))

(defun picker/file/configure-minibuffer (kind root)
  "Configure the current minibuffer for KIND below ROOT."
  (setq-local picker/file/kind kind
              picker/file/root root)
  (use-local-map
   (make-composed-keymap picker/file/minibuffer-map (current-local-map))))

(defun picker/file/toggle-discovery-mode ()
  "Exit the active file prompt and request its other discovery mode."
  (interactive)
  (unless (and (minibufferp) picker/file/kind picker/file/root)
    (user-error "No file picker is active"))
  (let ((input (minibuffer-contents-no-properties)))
    (when (and (memq picker/file/kind '(hierarchical project))
               (string-match "\\`/\\([^/:]+\\):" input)
               (assoc-string (match-string 1 input) tramp-methods)
               (or (not (file-remote-p input))
                   (string-empty-p
                    (or (tramp-file-name-host
                         (tramp-dissect-file-name input t))
                        ""))))
      (user-error "Complete the remote host before recursive search"))
    (setq picker/file/result
          (list (if (memq picker/file/kind '(hierarchical project))
                    'toggle-recursive
                  'toggle-hierarchical)
                input))
    (abort-recursive-edit)))

(defun picker/file/read-prompt-result (kind root function)
  "Run one KIND prompt below ROOT by calling FUNCTION."
  (let ((picker/file/result nil)
        result)
    (condition-case nil
        (setq result
              (list 'selected
                    (minibuffer-with-setup-hook
                        (lambda ()
                          (picker/file/configure-minibuffer kind root))
                      (funcall function))))
      (quit
       (setq result (or picker/file/result '(cancel)))))
    result))

(defun picker/file/consult/decode-literal-query (query)
  "Return QUERY as literal filename text, or nil when it has Consult syntax."
  (let ((index 0)
        (literal "")
        (invalid (string-match-p " +--\\( +\\|\\'\\)" query)))
    (while (and (not invalid) (< index (length query)))
      (let ((character (aref query index)))
        (if (= character ?\\)
            (if (= (1+ index) (length query))
                (setq invalid t)
              (setq literal
                    (concat literal (char-to-string (aref query (1+ index))))
                    index (1+ index)))
          (when (memq character '(?\[ ?\] ?^ ?$ ?| ?? ?* ?+ ?\( ?\)))
            (setq invalid t))
          (setq literal (concat literal (char-to-string character)))))
      (setq index (1+ index)))
    (unless invalid
      (if (string-match-p "\\\\" query)
          (when (string-equal query (regexp-quote literal)) literal)
        query))))

(defun picker/file/hierarchical/read (root initial)
  "Read one file hierarchically below ROOT with literal INITIAL text."
  (let ((read-root (if (and initial (file-name-absolute-p initial))
                       (file-name-directory initial)
                     root))
        (read-initial (if (and initial (file-name-absolute-p initial))
                          (file-name-nondirectory initial)
                        initial)))
    (let ((completion/collect-source (lambda () (picker/file/hierarchical/collect read-root))))
      (picker/file/read-prompt-result
       'hierarchical root
       (lambda ()
         (read-file-name "Find file: " read-root nil nil read-initial))))))

(defun picker/file/project/read (project root initial)
  "Read one PROJECT file below ROOT with relative display and INITIAL text."
  (let* ((context picker/file/collect-context)
         (build (lambda ()
                  (mapcar (lambda (path)
                            (let ((absolute (expand-file-name path root)))
                              (cons (file-relative-name absolute root)
                                    (vector absolute context))))
                          (project-files project)))))
    (picker/file/read-prompt-result
     'project root
     (lambda ()
       (let* ((candidates (funcall build))
              (collect/picker-context (list 'file/exact candidates build))
              (display (completing-read
                        (format "Find file in %s: " root)
                        candidates nil t initial 'file-name-history))
              (selected (or (assoc-string display candidates)
                            (assoc-string display candidates completion-ignore-case))))
         (unless selected
           (user-error "Project has no files"))
         (aref (cdr selected) 0))))))

(defun picker/file/fd/build-argv (args)
  "Translate stack-neutral Transient ARGS into one fd argv list."
  (let ((result (copy-sequence picker/file/fd/base-args)))
    (dolist (argument '("--hidden" "--no-ignore" "--follow"))
      (when (member argument args)
        (setq result (append result (list argument)))))
    (pcase (transient-arg-value "--case=" args)
      ("sensitive"
       (setq result (append result '("--case-sensitive"))))
      ("smart")
      (_
       (setq result (append result '("--ignore-case")))))
    result))

(defun picker/file/fzf/build-argv (query args)
  "Translate QUERY and stack-neutral ARGS into one fzf argv list."
  (let ((result
         (list "fzf" "--read0" "--print0" "--no-multi-line"
               (pcase (transient-arg-value "--case=" args)
                 ("sensitive" "+i")
                 ("smart" "--smart-case")
                 (_ "--ignore-case"))
               (concat "--filter=" (or query "")))))
    result))

(defun picker/file/consult/read-recursive (root initial args remote)
  "Run one Consult recursive prompt below ROOT using INITIAL and saved ARGS.

When REMOTE is non-nil, prefer remote fd and use portable find otherwise."
  (let* ((default-directory root)
         (consult-async-split-style nil)
         (consult-fd-args (picker/file/fd/build-argv args))
         (portable-find (and remote (not (executable-find "fd" t)))))
    (when (and portable-find
               (not (string-equal
                     (or (transient-arg-value "--case=" args) "insensitive")
                     "insensitive")))
      (user-error
       "Portable remote find supports only case-insensitive matching"))
    (require 'consult)
    (pcase-let* ((consult-find-args
                  (if (member "--follow" args)
                      (append '("find" "-L") (cdr picker/file/remote/find-args))
                    picker/file/remote/find-args))
                 (`(,prompt ,paths ,directory)
                  (consult--directory-prompt (if portable-find "Find" "Fd") root))
                 (default-directory directory)
                 (builder (if portable-find
                              (consult--find-make-builder paths)
                            (consult--fd-make-builder paths)))
                 (completion/collect-source
                  (lambda () (picker/file/consult/collect directory builder))))
      (picker/file/read-prompt-result
       'recursive root
       (lambda ()
         (picker/file/expand-candidate (consult--find prompt builder initial) directory))))))

(defun picker/file/fzf/session/current-generation-p (session generation)
  "Return non-nil when SESSION still owns GENERATION."
  (and (picker/file/fzf/session/active session)
       (eq session picker/file/fzf/active-session)
       (= generation (picker/file/fzf/session/generation session))))

(defun picker/file/fzf/session/stop-processes (session)
  "Stop and clear both processes and temporary buffers owned by SESSION."
  (dolist (process (list (picker/file/fzf/session/fd-process session)
                         (picker/file/fzf/session/fzf-process session)))
    (when (process-live-p process)
      (delete-process process)))
  (dolist (buffer (list (picker/file/fzf/session/fd-buffer session)
                        (picker/file/fzf/session/fzf-buffer session)))
    (when (buffer-live-p buffer)
      (kill-buffer buffer)))
  (setf (picker/file/fzf/session/fd-process session) nil
        (picker/file/fzf/session/fzf-process session) nil
        (picker/file/fzf/session/fd-buffer session) nil
        (picker/file/fzf/session/fzf-buffer session) nil))

(defun picker/file/fzf/session/close (session)
  "Invalidate and release every resource owned by SESSION."
  (setf (picker/file/fzf/session/active session) nil
        (picker/file/fzf/session/generation session)
        (1+ (picker/file/fzf/session/generation session)))
  (picker/file/fzf/session/stop-processes session)
  (when (eq session picker/file/fzf/active-session)
    (setq picker/file/fzf/active-session nil)))

(defun picker/file/fzf/session/forward-fd-output (session generation process output)
  "Forward fd OUTPUT to SESSION fzf for GENERATION and PROCESS."
  (when (and (picker/file/fzf/session/current-generation-p session generation)
             (eq process
                 (picker/file/fzf/session/fd-process session))
             (process-live-p
              (picker/file/fzf/session/fzf-process session)))
    (condition-case nil
        (process-send-string
         (picker/file/fzf/session/fzf-process session) output)
      (error nil))))

(defun picker/file/fzf/session/handle-fd-exit (session generation process)
  "Close fzf input when fd PROCESS finishes for SESSION GENERATION."
  (when (and (picker/file/fzf/session/current-generation-p session generation)
             (eq process
                 (picker/file/fzf/session/fd-process session))
             (memq (process-status process) '(exit signal)))
    (let ((fzf-process
           (picker/file/fzf/session/fzf-process session)))
      (if (and (= (process-exit-status process) 0)
               (process-live-p fzf-process))
          (condition-case nil
              (process-send-eof fzf-process)
            (error nil))
        (when (process-live-p fzf-process)
          (delete-process fzf-process))
        (message "fd file discovery failed with status %s"
                 (process-exit-status process))))))

(defun picker/file/fzf/session/collect-output (session generation process output)
  "Parse NUL-delimited fzf OUTPUT for SESSION GENERATION and PROCESS."
  (when (and (picker/file/fzf/session/current-generation-p session generation)
             (eq process
                 (picker/file/fzf/session/fzf-process session)))
    (let ((data (concat (picker/file/fzf/session/tail session) output))
          (start 0)
          records)
      (while (string-match "\0" data start)
        (let ((record (substring data start (match-beginning 0))))
          (unless (string-empty-p record)
            (push record records)))
        (setq start (match-end 0)))
      (setf (picker/file/fzf/session/tail session)
            (substring data start)
            (picker/file/fzf/session/candidates session)
            (nconc (picker/file/fzf/session/candidates session)
                   (nreverse records)))
      (let ((minibuffer
             (picker/file/fzf/session/minibuffer session))
            (window (active-minibuffer-window)))
        (when (and (buffer-live-p minibuffer)
                   (window-live-p window)
                   (eq minibuffer (window-buffer window)))
          (with-current-buffer minibuffer
            (ivy-update-candidates
             (copy-sequence
              (picker/file/fzf/session/candidates session)))))))))

(defun picker/file/fzf/session/handle-process-exit (session generation process)
  "Report an active fzf PROCESS failure for SESSION GENERATION."
  (let ((state (process-status process)))
    (when (and (picker/file/fzf/session/current-generation-p session generation)
               (eq process
                   (picker/file/fzf/session/fzf-process session))
               (memq state '(exit signal)))
      (let ((status (process-exit-status process)))
        (unless (or (= status 0)
                    (and (eq state 'exit) (= status 1)))
          (message "fzf file discovery failed with status %s" status))))))

(defun picker/file/fzf/session/restart-for-query (session args query)
  "Replace SESSION processes with one generation for ARGS and QUERY."
  (setf (picker/file/fzf/session/generation session)
        (1+ (picker/file/fzf/session/generation session)))
  (picker/file/fzf/session/stop-processes session)
  (let* ((generation (picker/file/fzf/session/generation session))
         (fd-buffer (generate-new-buffer " *file-picker-fd*"))
         (fzf-buffer (generate-new-buffer " *file-picker-fzf*"))
         (default-directory (picker/file/fzf/session/root session))
         (remote (file-remote-p default-directory)))
    (setf (picker/file/fzf/session/tail session) ""
          (picker/file/fzf/session/candidates session) nil
          (picker/file/fzf/session/minibuffer session)
          (and (minibufferp) (current-buffer))
          (picker/file/fzf/session/fd-buffer session) fd-buffer
          (picker/file/fzf/session/fzf-buffer session) fzf-buffer)
    (condition-case condition
        (progn
          (setf
           (picker/file/fzf/session/fzf-process session)
           (make-process
            :name (format "file-picker-fzf-%d" generation)
            :buffer fzf-buffer
            :stderr fzf-buffer
            :command
            (if remote
                (let ((discovery
                       (if (executable-find "fd" t)
                           (append (picker/file/fd/build-argv args)
                                   '("--print0"))
                         (append
                          (if (member "--follow" args)
                              (append '("find" "-L")
                                      (cdr picker/file/remote/find-args))
                            picker/file/remote/find-args)
                          '("-print0")))))
                  (list
                   "bash" "-c"
                   (concat
                    (mapconcat #'shell-quote-argument discovery " ")
                    " | "
                    (mapconcat #'shell-quote-argument
                               (picker/file/fzf/build-argv query args) " ")
                    "; statuses=(\"${PIPESTATUS[@]}\"); "
                    "if (( statuses[0] != 0 )); then exit 2; "
                    "else exit \"${statuses[1]}\"; fi")))
              (picker/file/fzf/build-argv query args))
            :file-handler (and remote t)
            :coding (or file-name-coding-system
                        default-file-name-coding-system
                        'utf-8-unix)
            :connection-type 'pipe
            :noquery t
            :filter
            (lambda (process output)
              (picker/file/fzf/session/collect-output
               session generation process output))
            :sentinel
            (lambda (process _event)
              (picker/file/fzf/session/handle-process-exit session generation process))))
          (unless remote
            (setf
             (picker/file/fzf/session/fd-process session)
             (make-process
              :name (format "file-picker-fd-%d" generation)
              :buffer fd-buffer
              :stderr fd-buffer
              :command (append (picker/file/fd/build-argv args)
                               '("--print0"))
              :coding (or file-name-coding-system
                          default-file-name-coding-system
                          'utf-8-unix)
              :connection-type 'pipe
              :noquery t
              :filter
              (lambda (process output)
                (picker/file/fzf/session/forward-fd-output session generation process output))
              :sentinel
              (lambda (process _event)
                (picker/file/fzf/session/handle-fd-exit session generation process)))))
          0)
      ((error quit)
       (picker/file/fzf/session/stop-processes session)
       (signal (car condition) (cdr condition))))))

(defun picker/file/fzf/session/update-query (session args query &rest ignored)
  "Start a new SESSION generation for saved ARGS and editable QUERY."
  (ignore ignored)
  (picker/file/fzf/session/restart-for-query session args query))

(defun picker/file/fzf/session/preview-current-file ()
  "Preview the current fzf candidate in the launching window."
  (let* ((session picker/file/fzf/active-session)
         (candidate (and (boundp 'ivy-last)
                         ivy-last
                         (ivy-state-current ivy-last))))
    (when (and session
               (picker/file/fzf/session/active session)
               (stringp candidate)
               (not (string-empty-p candidate)))
      (let ((file (picker/file/expand-candidate
                   candidate
                   (picker/file/fzf/session/root session))))
        (when (file-regular-p file)
          (with-ivy-window
            (find-file file)))))))

(defun picker/file/fzf/session/restore-origin (session)
  "Restore SESSION's launching window after a cancelled preview."
  (let ((window (picker/file/fzf/session/origin-window session))
        (buffer (picker/file/fzf/session/origin-buffer session)))
    (when (and (window-live-p window) (buffer-live-p buffer))
      (with-selected-window window
        (switch-to-buffer buffer)
        (goto-char (picker/file/fzf/session/origin-point session))
        (set-window-start
         window
         (picker/file/fzf/session/origin-window-start session)
         t)))))

(defun picker/file/fzf/session/scope-to-project ()
  "Restrict the active fzf session to the current project root."
  (interactive)
  (let ((session picker/file/fzf/active-session))
    (unless (and session (picker/file/fzf/session/active session))
      (user-error "No safe fzf file session is active"))
    (let* ((enable-recursive-minibuffers t)
           (root (with-current-buffer (picker/file/fzf/session/origin-buffer session)
                   (if (project/context/resolve t)
                       (worktree/require-current)
                     (file-name-as-directory (project-root (project-current t)))))))
      (setf (picker/file/fzf/session/root session) root)
      (setq-local picker/file/root root)
      (picker/file/fzf/session/restart-for-query session (transient-args 'picker/file/menu)
                                            (minibuffer-contents-no-properties)))))

(defun picker/file/fzf/session/export-to-dired ()
  "Exit Ivy and open a Dired snapshot of the active safe fzf candidates."
  (interactive)
  (let ((session picker/file/fzf/active-session))
    (unless (and session
                 (picker/file/fzf/session/active session))
      (user-error "No safe fzf file session is active"))
    (let* ((root (picker/file/fzf/session/root session))
           (files
            (mapcar (lambda (candidate)
                      (picker/file/expand-candidate candidate root))
                    (copy-sequence
                     (picker/file/fzf/session/candidates session)))))
      (unless files
        (user-error "The fzf file session has no candidates to persist"))
      (ivy-exit-with-action
       (lambda (_candidate)
         (let ((result (dired (cons root files))))
           (setf (picker/file/fzf/session/export-buffer session) result)
           result))))))

(defun picker/file/fzf/read (root initial args)
  "Run one safe Ivy fzf prompt below ROOT with INITIAL and saved ARGS."
  (let ((default-directory root))
    (unless (or (file-remote-p root) (executable-find "fd" t))
      (user-error "Required program \"fd\" not found in your path"))
    (unless (executable-find "fzf" t)
      (user-error "Required program \"fzf\" not found in your path")))
  (require 'ivy)
  (let* ((session
          (picker/file/fzf/session/create
           :root root :generation 0 :tail "" :active t
           :origin-buffer (current-buffer)
           :origin-window (selected-window)
           :origin-window-start (window-start)
           :origin-point (point)))
         (picker/file/fzf/active-session session)
         (completion/collect-source (lambda () (picker/file/fzf/collect session args)))
         (picker/file/result nil)
         selected
         result)
    (unwind-protect
        (progn
          (condition-case nil
              (setq selected
                    (minibuffer-with-setup-hook
                        (lambda ()
                          (setq-local picker/file/kind 'recursive
                                      picker/file/root root)
                          (setf
                           (picker/file/fzf/session/minibuffer session)
                           (current-buffer)))
                      (ivy-read
                       "Fzf files: "
                       (lambda (query &rest ignored)
                         (apply #'picker/file/fzf/session/update-query
                                session args query ignored))
                       :dynamic-collection t
                       :require-match t
                       :initial-input initial
                       :keymap picker/file/fzf/map
                       :sort nil
                       :update-fn #'picker/file/fzf/session/preview-current-file
                       :caller 'my/file-picker-ivy-fzf)))
            (quit
             (setq result (or picker/file/result '(cancel)))))
          (unless result
            (setq result
                  (if (buffer-live-p
                       (picker/file/fzf/session/export-buffer session))
                      '(cancel)
                    (if (stringp selected)
                        (list
                         'selected
                         (picker/file/expand-candidate
                          selected
                          (picker/file/fzf/session/root session)))
                      '(cancel)))))
          result)
      (unless (and (listp result) (eq (car result) 'selected))
        (picker/file/fzf/session/restore-origin session))
      (picker/file/fzf/session/close session))))

(defun picker/file/read-recursive (root initial &optional literal-initial)
  "Run one recursive prompt below ROOT with INITIAL.

When LITERAL-INITIAL is non-nil, translate INITIAL for Consult but pass it
unchanged to the safe Ivy fzf reader."
  (let* ((args (transient-args 'picker/file/menu))
         (remote (file-remote-p root))
         (consult-initial (if (and literal-initial initial)
                              (regexp-quote initial)
                            initial))
         result)
    (if (eq completion/stack 'ivy-counsel)
        (setq result (picker/file/fzf/read root initial args))
      (setq result
            (picker/file/consult/read-recursive
             root consult-initial args remote)))
    result))

(defun picker/file/open-selection (kind root initial &optional project project-base)
  "Run one frontend-neutral file transaction of KIND below ROOT.

INITIAL seeds the first prompt.  PROJECT supplies the public project object
when KIND is `project'.  PROJECT-BASE supplies a captured root for copying."
  (let ((source-marker (point-marker))
        (current-kind kind)
        (current-root root)
        (current-initial initial)
        (literal-initial (memq kind '(hierarchical project)))
        (picker/file/collect-context (file/capture-context (or project-base (and project root))))
        result)
    (unwind-protect
        (progn
          (while current-kind
            (let ((prompt-result
                   (pcase current-kind
                     ('hierarchical
                      (picker/file/hierarchical/read
                       current-root current-initial))
                     ('project
                      (picker/file/project/read
                       project current-root current-initial))
                     ('recursive
                      (picker/file/read-recursive
                       current-root current-initial literal-initial)))))
              (pcase prompt-result
                (`(selected ,selection)
                 (setq result (if (bufferp selection)
                                  selection
                                (find-file selection))
                       current-kind nil)
                 (with-current-buffer result
                   (project/context/resolve t)))
                (`(toggle-recursive ,query)
                 (let* ((directory (file-name-directory query))
                        (next-root
                         (if directory
                             (if (file-name-absolute-p directory)
                                 directory
                               (expand-file-name directory current-root))
                           current-root)))
                   (setq current-kind 'recursive
                         current-root next-root
                         current-initial (file-name-nondirectory query)
                         literal-initial t)))
                (`(toggle-hierarchical ,query)
                 (setq current-initial
                       (if (eq completion/stack 'native-consult)
                           (picker/file/consult/decode-literal-query query)
                         query)
                       current-kind 'hierarchical
                       literal-initial t))
                (`(cancel)
                 (setq current-kind nil)))))
          (picker/file/record-jump-after-visit source-marker result)
          result)
      (set-marker source-marker nil))))

(defun picker/file/hierarchical/list (&optional root initial)
  "Open a file hierarchically below ROOT with optional INITIAL leaf text."
  (interactive)
  (picker/file/open-selection 'hierarchical (or root default-directory) initial))

(defun picker/file/open-recursively-with-options (root &optional initial)
  "Recursively select and open a file below ROOT with optional INITIAL query."
  (picker/file/open-selection 'recursive root initial))

(defun picker/file/list ()
  "Run recursive discovery below the saved project or directory root."
  (interactive)
  (let ((args (transient-args 'picker/file/menu)))
    (if (equal (transient-arg-value "--root=" args) "directory")
        (picker/file/open-recursively-with-options default-directory)
      (picker/file/root/list))))

(defun picker/file/root/list ()
  "Recursively search the managed worktree, stock project or current directory."
  (interactive)
  (let ((root (if (project/context/resolve t)
                  (worktree/require-current)
                (when-let* ((project (project-current)))
                  (project-root project)))))
    (picker/file/open-selection 'recursive (or root default-directory) nil nil root)))

(transient-define-prefix picker/file/menu ()
  "Configure recursive file discovery for either completion stack."
  :value picker/file/fzf/default-args
  :remember-value '(export save)
  [["Scope"
    ("r" "Root" "--root="
     :choices '("project" "directory")
     :always-read t)]
   ["Files"
    ("h" "Include hidden files" "--hidden")
    ("i" "Include ignored files" "--no-ignore")
    ("f" "Follow symlinks" "--follow")]
   ["Matching"
    ("c" "Case" "--case="
     :choices '("insensitive" "smart" "sensitive")
     :always-read t)]
   ["Actions"
    ("RET" "Find file" picker/file/list)]])

(defun picker/file/project/list ()
  "Select and open a project file through the active minibuffer frontend."
  (interactive)
  (let* ((project (if (project/context/resolve t)
                      (project-current nil (worktree/require-current))
                    (project-current t)))
         (root (project-root project)))
    (picker/file/open-selection 'project root nil project)))

(defun picker/file/directory/list ()
  "Recursively search all files below the current file's directory."
  (interactive)
  (unless buffer-file-name
    (user-error "Current buffer is not visiting a file"))
  (picker/file/open-recursively-with-options (file-name-directory buffer-file-name)))

(defun picker/file/remote/list ()
  "Choose an SSH destination, then browse its home directory.
Offer configured TRAMP candidates and accept an alias, hostname, or user@host."
  (interactive)
  (let ((destination (completing-read "Remote machine: " (project/ssh-destinations))))
    (unless (string-match-p
             "\\`\\(?:[[:alnum:]_.-]+@\\)?[[:alnum:]_][[:alnum:]_.-]*\\'"
             destination)
      (user-error "Enter an SSH alias, hostname, or user@host"))
    (picker/file/hierarchical/list (concat "/sshx:" destination ":~/"))))

;; SECTION: Buffers
;; Global s-s invokes save-buffer.

(defun buffer/use-project-root ()
  "Set the current buffer's default directory to its project root."
  (interactive)
  (setq default-directory (project-root (project-current t))))

(defun buffer/use-file-directory ()
  "Set the current buffer's default directory to its file directory."
  (interactive)
  (unless buffer-file-name
    (user-error "Current buffer is not visiting a file"))
  (setq default-directory (file-name-directory buffer-file-name)))

(defun buffer/copy-region-to-scratch (beg end)
  (interactive "r")
  (let ((input (buffer-substring beg end))
        (new-buffer (get-buffer-create "*my-buffer*")))
    (pop-to-buffer new-buffer)
    (fundamental-mode)  ;; replace with desired mod
    (insert input)))

(defun buffer/copy-file-name-relative-to-directory ()
  "Copy the visiting filename relative to this buffer's directory."
  (interactive)
  (unless buffer-file-name
    (user-error "Current buffer is not associated with a file"))
  (collect/copy-strings (list (file/relative-path buffer-file-name default-directory))))

(defun buffer/copy-file-name-relative-to-project ()
  "Copy the visiting filename relative to the active project checkout."
  (interactive)
  (unless buffer-file-name
    (user-error "Current buffer is not associated with a file"))
  (collect/copy-strings
   (list (file/relative-path buffer-file-name (funcall (cdr (file/capture-context)))))))

(defun buffer/require-live (buffer)
  "Return the original BUFFER, or report a stale row."
  (when (stringp buffer)
    (user-error "Open the file before acting on its buffer"))
  (unless (buffer-live-p buffer)
    (user-error "The original buffer is gone"))
  buffer)

(defun buffer/open (targets)
  "Switch to the original live buffers or visit the project files in TARGETS."
  (interactive (list (current-buffer)))
  (dolist (target (collect/resolve-targets targets))
    (if (bufferp target)
        (switch-to-buffer (buffer/require-live target))
      (file/open target))))

(defun buffer/create (name)
  "Create an empty buffer named NAME."
  (interactive (list (read-string "New buffer name: ")))
  (when (or (string-empty-p name) (get-buffer name))
    (user-error "Choose an unused buffer name"))
  (switch-to-buffer (get-buffer-create name)))

(defun buffer/rename (targets)
  "Ask for a new name for each of the original live TARGETS."
  (interactive
   (list (or (collect/marked-targets 'buffer/exact)
             (current-buffer))))
  (let* ((buffers (mapcar #'buffer/require-live (collect/resolve-targets targets)))
         (names (mapcar (lambda (buffer)
                          (read-string (format "Rename %s to: " (buffer-name buffer))))
                        buffers)))
    (unless (= (length names) (length (delete-dups (copy-sequence names))))
      (user-error "Several buffers would have the same name"))
    (cl-mapc (lambda (buffer name)
               (when (or (string-empty-p name)
                         (and (get-buffer name) (not (eq buffer (get-buffer name)))))
                 (user-error "Buffer name is unavailable: %s" name)))
             buffers names)
    (cl-mapc (lambda (buffer name)
               (with-current-buffer (buffer/require-live buffer)
                 (rename-buffer name)))
             buffers names)))

(defun buffer/save (targets)
  "Save the original live TARGETS using native save prompts."
  (interactive
   (list (or (collect/marked-targets 'buffer/exact)
             (current-buffer))))
  (dolist (buffer (mapcar #'buffer/require-live (collect/resolve-targets targets)))
    (with-current-buffer (buffer/require-live buffer)
      (save-buffer))))

(defun buffer/delete (targets)
  "Kill the original live TARGETS using native buffer and process queries."
  (interactive
   (list (or (collect/marked-targets 'buffer/exact)
             (current-buffer))))
  (dolist (buffer (mapcar #'buffer/require-live (collect/resolve-targets targets)))
    (unless (kill-buffer (buffer/require-live buffer))
      (user-error "Stopped at %s" (buffer-name buffer)))))

(defun buffer/copy-identifier (&optional targets field)
  "Copy FIELD of live buffers or exact file paths in TARGETS."
  (interactive (list (collect/marked-targets 'buffer/exact)))
  (let ((field (collect/read-copy-field field "Buffer field: " '("name" "file") 'name)))
    (collect/copy-strings
     (mapcar (lambda (target)
               (if (stringp target)
                   (file/resolve-copy-path target)
                 (let ((buffer (buffer/require-live target)))
                   (pcase field
                     ('name (buffer-name buffer))
                     ('file (buffer-file-name buffer))))))
             (collect/resolve-targets (or targets (current-buffer)))))))

(defvar-keymap buffer/actions-map
  "o" #'buffer/open
  "r" #'buffer/rename
  "s" #'buffer/save
  "d" #'buffer/delete
  "w" #'buffer/copy-identifier)

(collect/register-actions 'buffer/exact 'buffer/actions-map
                          #'buffer/open #'buffer/rename #'buffer/save
                          #'buffer/delete #'buffer/copy-identifier)

(defun picker/buffer/rows (buffers)
  "Build typed rows from the original live objects in BUFFERS."
  (mapcar (lambda (buffer) (cons (buffer-name buffer) buffer)) buffers))

(defun picker/buffer/collect-reader (build)
  "Collect live buffer objects and exact virtual file paths from a buffer reader."
  (let* ((candidates (completion/current-candidates))
         (rows
          (delq nil
                (mapcar
                 (lambda (candidate)
                   (let* ((multi (get-text-property 0 'multi-category candidate))
                          (identity (or (cdr multi)
                                        (get-buffer candidate)
                                        (cdr (assoc candidate
                                                    (bound-and-true-p ivy--virtual-buffers))))))
                     (when identity
                       (cons (if multi (consult--tofu-strip candidate) candidate) identity))))
                 candidates))))
    (completion/show-snapshot 'buffer/exact #'buffer/open build rows)))


(defconst picker/buffer/default-args
  '("--case=insensitive" "--scope=all")
  "Default saved arguments for buffer selection.")

(defvar picker/buffer/consult/live-source
  `(:name "Buffer"
    :narrow ?b
    :category buffer
    :history buffer-name-history
    :default t
    :items
    ,(lambda ()
       (mapcar (lambda (buffer)
                 (cons (buffer-name buffer) buffer))
               (buffer-list)))
    :action ,#'switch-to-buffer)
  "Consult source containing only currently live buffers.")

(defun picker/buffer/project/candidates (project)
  "Return public project buffers and files as a completion alist."
  (let* ((root (file-name-as-directory (project-root project)))
         (buffers (project-buffers project))
         result)
    (dolist (buffer buffers)
      (push (cons (format "%s (buffer)" (buffer-name buffer)) buffer) result))
    (dolist (file (project-files project))
      (let ((absolute (if (file-name-absolute-p file)
                          file
                        (expand-file-name file root))))
        (unless (seq-some (lambda (buffer)
                            (let ((buffer-file (buffer-file-name buffer)))
                              (and buffer-file
                                   (string-equal buffer-file absolute))))
                          buffers)
          (push (cons (file-relative-name absolute root) absolute) result))))
    (nreverse result)))

(transient-define-prefix picker/buffer/menu ()
  "Configure buffer selection for either completion stack."
  :value picker/buffer/default-args
  :remember-value '(export save)
  [["Matching"
    ("c" "Case" "--case="
     :choices '("insensitive" "sensitive")
     :always-read t)
    ("s" "Scope" "--scope="
     :choices '("all" "project")
     :always-read t)]
   ["Actions"
    ("RET" "Select buffer" picker/buffer/list)]])

(defun picker/buffer/project/list ()
  "Select a live project buffer or project file with the applied stack."
  (interactive)
  (if (eq completion/stack 'ivy-counsel)
      (let* ((project (project-current t))
             (build (lambda () (picker/buffer/project/candidates project))))
        (buffer/open (picker/read-source 'buffer/exact "Project buffer: " build)))
    (require 'consult)
    (consult--with-project-f
     (lambda ()
       (let* ((root (consult--project-root))
              (build
               (lambda ()
                 (let ((consult-project-function (lambda (_) root)))
                   (cl-loop for symbol in consult-project-buffer-sources
                            for source = (if (symbolp symbol) (symbol-value symbol) symbol)
                            for enabled = (plist-get source :enabled)
                            when (or (not enabled) (funcall enabled))
                            append
                            (mapcar (lambda (item) (if (consp item) item (cons item item)))
                                    (consult--multi-items source))))))
              (completion/collect-source (lambda () (picker/buffer/collect-reader build))))
         (consult-buffer consult-project-buffer-sources))))))

(defun picker/buffer/list ()
  "Select a buffer with the applied completion stack and saved scope."
  (interactive)
  (let* ((args (transient-args 'picker/buffer/menu))
         (completion-ignore-case (search/case-fold-p args))
         (ivy-case-fold-search-default (search/ivy/case-fold-setting args)))
    (if (string-equal (search/option-value "--scope=" args "all") "project")
        (picker/buffer/project/list)
      (picker/buffer/open/list))))

(defun picker/buffer/context/list ()
  "Select an open buffer in the current project or current directory."
  (interactive)
  (let* ((container (project/context/resolve t))
         (location (and container (project/current-location container)))
         (code (or (project/location/checkout location container) (nth 2 location) container))
         (project (unless container (project-current)))
         (directory (expand-file-name default-directory))
         (build
          (lambda ()
            (picker/buffer/rows
             (cond
              (container
               (let ((notes (ignore-error user-error (project/notes/require-directory container))))
                 (seq-filter
                  (lambda (buffer)
                    (let ((path (or (buffer-file-name buffer)
                                    (buffer-local-value 'default-directory buffer))))
                      (and path
                           (or (string-prefix-p code (file-name-as-directory path))
                               (and (not (file-remote-p path))
                                    (or (and (not (file-remote-p code))
                                             (file-in-directory-p path code))
                                        (and notes (or (equal path notes)
                                                       (file-in-directory-p path notes)))))))))
                  (buffer-list))))
              (project (project-buffers project))
              (t (seq-filter
                  (lambda (buffer)
                    (equal directory
                           (expand-file-name
                            (buffer-local-value 'default-directory buffer))))
                  (buffer-list))))))))
    (buffer/open
     (picker/read-source 'buffer/exact
                        (if (or container project) "Project buffer: " "Directory buffer: ")
                        build))))

(defun picker/buffer/open/list ()
  "Select an open buffer using the active completion stack."
  (interactive)
  (let* ((build (lambda () (picker/buffer/rows (buffer-list))))
         (completion/collect-source (lambda () (picker/buffer/collect-reader build))))
    (if (eq completion/stack 'ivy-counsel)
        (search/call-with-abort-restoration #'counsel-switch-buffer)
      (consult-buffer))))

(keymap-global-set "C-x b" #'picker/buffer/list)

;; SECTION: Search
;; C-q collects in line, Imenu, Isearch history, and rg readers.
;; C-c C-o exports with ivy-occur in Ivy line readers or opens a grep snapshot
;; in the Ivy rg reader.

(use-package isearch
  :config (setq search-upper-case nil))

(defun search/incremental ()
  "Search incrementally in the current buffer with the applied stack."
  (interactive)
  (completion/dispatch-command #'isearch-forward #'swiper-isearch))

(defun picker/imenu/list ()
  "Select an Imenu entry with the applied completion stack."
  (interactive)
  (let* ((source (current-buffer))
         (ivy (eq completion/stack 'ivy-counsel))
         (completion/collect-source (lambda () (search/imenu/collect source ivy))))
    (completion/dispatch-command #'consult-imenu #'counsel-imenu)))

(defun picker/isearch-history/list ()
  "Select an Isearch history entry with native Consult presentation."
  (interactive)
  (let* ((source (current-buffer))
         (forward (if isearch-mode isearch-forward t))
         (completion/collect-source (lambda () (search/history/collect source forward))))
    (if (eq completion/stack 'ivy-counsel)
        (completion/call-with-native
         #'call-interactively #'consult-isearch-history)
      (call-interactively #'consult-isearch-history))))

(defun search/history/open (targets)
  "Search in the original buffer for the selected history entry."
  (interactive (user-error "Select an Isearch history entry first"))
  (let* ((rows (collect/resolve-targets targets))
         (row (car rows))
         (query (aref row 0))
         (kind (aref row 1)))
    (when (cdr rows)
      (user-error "Select one Isearch history entry"))
    (switch-to-buffer (buffer/require-live (aref row 2)))
    (let (search-default-mode)
      (isearch-mode (aref row 3) (eq kind ?r) nil nil
                    (get-text-property 0 'isearch-regexp-function query)))
    (isearch-update-from-string-properties query)
    (isearch-process-search-string query (mapconcat #'isearch-text-char-description query ""))))

(defun search/history/copy-entry (targets &optional field)
  "Copy the original query or a requested FIELD from Isearch TARGETS."
  (interactive (list (collect/marked-targets)))
  (let ((field (collect/read-copy-field field "History field: " '("query" "kind") 'query)))
    (collect/copy-strings
     (mapcar (lambda (target)
               (pcase field
                 ('query (substring-no-properties (aref target 0)))
                 ('kind (alist-get (aref target 1) consult--isearch-history-narrow))))
             (collect/resolve-targets targets)))))

(defvar-keymap search/history/actions-map
  "o" #'search/history/open
  "w" #'search/history/copy-entry)

(collect/register-actions 'search/history 'search/history/actions-map
                          #'search/history/open #'search/history/copy-entry)

(defun search/history/rows (candidates source forward)
  "Convert native Consult history CANDIDATES into exact query rows from SOURCE."
  (mapcar (lambda (candidate)
            (let ((kind (consult--tofu-get candidate))
                  (query (substring candidate 0 -1)))
              (cons (format "%s  [%s]" query (alist-get kind consult--isearch-history-narrow))
                    (vector query kind source forward))))
          candidates))

(defun search/history/collect (source forward)
  "Collect typed Consult query rows from the original SOURCE buffer."
  (let* ((build (lambda ()
                  (search/history/rows (consult--isearch-history-candidates) source forward)))
         (rows (search/history/rows (completion/current-candidates) source forward)))
    (completion/show-snapshot 'search/history #'search/history/open build rows)))

(require 'compile)
(require 'grep)
(require 'json)

(declare-function consult-buffer "consult")
(declare-function consult-line "consult" (&optional initial start))
(declare-function consult-line-multi "consult" (query &optional initial))
(declare-function consult-project-buffer "consult")
(declare-function consult-ripgrep "consult" (&optional dir initial))
(declare-function counsel-switch-buffer "counsel" ())
(declare-function ivy-exit-with-action "ivy" (action &optional exit-code))
(declare-function ivy-read "ivy" (prompt collection &rest arguments))
(declare-function ivy-update-candidates "ivy" (candidates))
(declare-function swiper-all "swiper" (&optional initial-input))
(declare-function swiper-isearch "swiper" (&optional initial-input))

(defvar consult-line-start-from-top)
(defvar consult-ripgrep-args)
(defvar consult-async-split-style)
(defvar ivy-case-fold-search-default)
(defvar ivy-exit nil)
(defvar completion/stack)

(defconst picker/line/default-args
  '("--case=insensitive" "--origin=point")
  "Default saved arguments for current-buffer line search.")

(defconst picker/line/multi-buffer/default-args
  '("--case=insensitive" "--scope=all")
  "Default saved arguments for multi-buffer line search.")

(defconst search/rg/default-args
  '("--root=project" "--hidden" "--no-ignore" "--case=insensitive"
    "--matching=regexp" "--context=0")
  "Default saved arguments for ripgrep search.")

(defconst search/rg/base-arguments
  '("rg" "--json" "--line-buffered" "--color=never" "--no-heading"
    "--with-filename" "--line-number" "--max-columns=1000")
  "Arguments common to every repository-owned ripgrep process.")

(cl-defstruct (search/rg/candidate
               (:constructor search/rg/candidate/create)
               (:copier search/rg/candidate/copy)
               (:predicate search/rg/candidate/instance-p)
               (:conc-name search/rg/candidate/))
  file
  line
  column
  text
  matched)

(cl-defstruct (search/rg/session
               (:constructor search/rg/session/create)
               (:copier search/rg/session/copy)
               (:predicate search/rg/session/instance-p)
               (:conc-name search/rg/session/))
  root
  args
  generation
  process
  buffer
  tail
  candidates
  minibuffer
  origin-buffer
  origin-marker
  origin-window
  origin-window-start
  preview-candidate
  active
  stopping
  visited
  export-buffer)

(defvar search/rg/active-session nil
  "Active repository-owned Ivy ripgrep session, or nil.")

(defvar-keymap search/rg/map
  :doc "Keymap added to the repository-owned Ivy ripgrep reader."
  "C-q" #'completion/collect
  "C-c C-o" #'search/rg/session/export-to-grep)

(defun search/source-location (position)
  "Return the file or buffer and physical line/column of live POSITION."
  (unless (and (markerp position) (marker-buffer position))
    (user-error "The original search source is gone"))
  (with-current-buffer (marker-buffer position)
    (save-excursion
      (save-restriction
        (widen)
        (goto-char position)
        (format "%s:%d:%d" (or buffer-file-name (buffer-name))
                (line-number-at-pos nil t) (1+ (current-column)))))))

(defun search/open-result (targets)
  "Open the exact source location carried by each TARGETS row."
  (interactive (user-error "Select a search result first"))
  (dolist (result (collect/resolve-targets targets))
    (let ((position (aref result 0)))
      (cond
       ((search/rg/candidate/instance-p position)
        (find-file (file/require-existing (search/rg/candidate/file position)))
        (widen)
        (goto-char (point-min))
        (let* ((remaining (forward-line (1- (search/rg/candidate/line position))))
               (target (+ (point) (1- (search/rg/candidate/column position)))))
          (unless (and (zerop remaining) (<= target (line-end-position)))
            (user-error "The recorded match position is gone. Refresh the list with g r"))
          (goto-char target)))
       ((and (markerp position) (marker-buffer position))
        (switch-to-buffer (marker-buffer position))
        (unless (<= (point-min) position (point-max))
          (widen))
        (goto-char position))
       (t (user-error "The original search source is gone"))))))

(defun search/copy-identifier (&optional targets field)
  "Copy FIELD of selected search results, or the location at point."
  (interactive (list (collect/marked-targets 'search/source)))
  (let ((field (collect/read-copy-field field "Search field: " '("location" "text") 'location)))
    (collect/copy-strings
     (mapcar
      (lambda (result)
        (let* ((position (aref result 0))
               (location
                (if (search/rg/candidate/instance-p position)
                    (let ((path (file/resolve-copy-path (search/rg/candidate/file position))))
                      (format "%s:%d:%d" path (search/rg/candidate/line position)
                              (search/rg/candidate/column position)))
                  (search/source-location position))))
          (pcase field
            ('location location)
            ('text (aref result 1)))))
      (collect/resolve-targets (or targets (list (vector (point-marker) nil))))))))

(defvar-keymap search/result-actions-map
  "o" #'search/open-result
  "w" #'search/copy-identifier)

(collect/register-actions 'search/source 'search/result-actions-map
                          #'search/open-result #'search/copy-identifier)

(defun search/marker-row (position text)
  "Return a typed search row for live POSITION and TEXT."
  (cons (format "%s  %s" (search/source-location position) text)
        (vector position text)))

(defun search/swiper/rows (candidates source)
  "Convert Swiper CANDIDATES to typed rows.
SOURCE is the single buffer for integer positions, or nil for swiper-all."
  (delq nil
        (mapcar
         (lambda (candidate)
           (if source
               (when (and (buffer-live-p source) (integerp candidate))
                 (with-current-buffer source
                   (save-excursion
                     (goto-char candidate)
                     (search/marker-row
                      (copy-marker candidate)
                      (or (ignore-errors (swiper--isearch-candidate-string candidate))
                          (buffer-substring-no-properties
                           (line-beginning-position) (line-end-position)))))))
             (when (and (stringp candidate) (not (string-empty-p candidate)))
               (when-let* ((name (get-text-property 0 'buffer candidate))
                           (buffer (get-buffer name))
                           (position (get-text-property 0 'point candidate)))
                 (search/marker-row (set-marker (make-marker) position buffer)
                                    (substring-no-properties candidate))))))
         candidates)))

(defun search/swiper/candidates ()
  "Return typed source rows ahead of Embark's generic Ivy collector."
  (when (and (minibufferp)
             (memq 'ivy--queue-exhibit post-command-hook)
             (memq (ivy-state-caller ivy-last) '(swiper-isearch swiper-all)))
    (let* ((source (when (eq (ivy-state-caller ivy-last) 'swiper-isearch)
                     (ivy-state-buffer ivy-last)))
           (rows (search/swiper/rows ivy--old-cands source)))
      (cons 'search/source
            (mapcar (lambda (row)
                      (propertize (car row) 'my/project-identity (cdr row)))
                    rows)))))

(defun search/swiper/collect ()
  "Collect exact Swiper positions while preserving Ivy Occur."
  (interactive)
  (let* ((state (copy-ivy-state ivy-last))
         (source (when (eq (ivy-state-caller state) 'swiper-isearch)
                   (ivy-state-buffer state)))
         (input ivy-text)
         (regex ivy-regex)
         (fold (ivy--case-fold-p input))
         (opoint (and source swiper--opoint))
         (rows
          (mapcar (lambda (candidate)
                    (cons (substring-no-properties candidate)
                          (get-text-property 0 'my/project-identity candidate)))
                  (cdr (search/swiper/candidates))))
         (build
          (lambda ()
            (let ((ivy-last state)
                  (ivy-text input)
                  (ivy-regex regex)
                  (ivy-case-fold-search fold)
                  (ivy--old-re nil)
                  (ivy--old-cands nil)
                  (ivy--index 0))
              (search/swiper/rows
               (if source
                   (when (buffer-live-p source)
                     (with-current-buffer source
                       (let ((swiper--opoint opoint))
                         (swiper--isearch-function input))))
                 (swiper-all-function input))
               source)))))
    (completion/show-snapshot 'search/source #'search/open-result build rows)))

(defun search/consult/line-rows (candidates)
  "Convert Consult CANDIDATES to typed source rows."
  (delq nil
        (mapcar
         (lambda (candidate)
           (let ((position (car (consult--get-location candidate))))
             (when (and (markerp position) (marker-buffer position))
               (search/marker-row (copy-marker position)
                                  (substring-no-properties (consult--tofu-strip candidate))))))
         candidates)))

(defun search/consult/collect-lines (source buffers top)
  "Collect Consult lines from SOURCE or captured multi-buffer scope BUFFERS."
  (let* ((input (minibuffer-contents-no-properties))
         (fold completion-ignore-case)
         (build
          (lambda ()
            (let ((completion-ignore-case fold)
                  (case-fold-search fold))
              (search/consult/line-rows
               (if source
                   (when (buffer-live-p source)
                     (with-current-buffer source
                       (let ((candidates (ignore-error user-error
                                           (consult--line-candidates top (line-number-at-pos)))))
                         (consult--completion-filter input candidates 'consult-location nil))))
                 (let (matches)
                   (consult--line-multi-candidates
                    (seq-filter #'buffer-live-p buffers) input
                    (lambda (results) (setq matches results)))
                   matches)))))))
    (completion/show-snapshot 'search/source #'search/open-result build
                              (search/consult/line-rows (completion/current-candidates)))))

(defun search/imenu/collect (source ivy)
  "Collect actual Imenu source positions in SOURCE from native or IVY candidates."
  (let* ((input (minibuffer-contents-no-properties))
         (convert
          (lambda (items labels)
            (delq nil
                  (mapcar
                   (lambda (label)
                     (let* ((item (cdr (assoc label items)))
                            (position (if (consp item) (car item) item))
                            (marker
                             (cond
                              ((and (markerp position) (marker-buffer position))
                               (copy-marker position))
                              ((integerp position) (set-marker (make-marker) position source))
                              ((overlayp position)
                               (set-marker (make-marker) (overlay-start position)
                                           (overlay-buffer position))))))
                       (when marker (search/marker-row marker label))))
                   labels))))
         (items
          (lambda ()
            (when (buffer-live-p source)
              (with-current-buffer source
                (if ivy
                    (mapcar (lambda (entry) (cons (car entry) (cddr entry)))
                            (counsel--imenu-candidates))
                  (let ((items (consult-imenu--items)))
                    (consult-imenu--deduplicate items)
                    items))))))
         (build (lambda ()
                  (let ((items (funcall items)))
                    (funcall convert items (all-completions input (mapcar #'car items)))))))
    (completion/show-snapshot
     'search/source #'search/open-result build
     (funcall convert (funcall items) (completion/current-candidates)))))

(defun search/option-value (name args &optional default)
  "Return saved transient value for NAME in ARGS, or DEFAULT."
  (or (transient-arg-value name args) default))

(defun search/case-fold-p (args)
  "Return whether ARGS requests case-insensitive Emacs-side matching."
  (not (string-equal (search/option-value "--case=" args "insensitive")
                     "sensitive")))

(defun search/ivy/case-fold-setting (args)
  "Return Ivy's case-fold setting translated from ARGS."
  (pcase (search/option-value "--case=" args "insensitive")
    ("sensitive" nil)
    ("smart" 'auto)
    (_ t)))

(defun search/rg/resolve-configured-root (args)
  "Return the project or current-directory root selected by ARGS."
  (let ((project (project-current)))
    (file-name-as-directory
     (if (and (string-equal (search/option-value "--root=" args "project")
                            "project")
              project)
         (project-root project)
       default-directory))))

(defun search/call-with-abort-restoration (function)
  "Run FUNCTION and restore the origin when its preview is cancelled."
  (let ((origin-buffer (current-buffer))
        (origin-marker (point-marker))
        (origin-window (selected-window))
        (origin-window-start (window-start))
        accepted
        result)
    (unwind-protect
        (progn
          (setq result (funcall function)
                accepted t)
          result)
      (unless accepted
        (when (and (buffer-live-p origin-buffer)
                   (marker-buffer origin-marker)
                   (window-live-p origin-window))
          (with-selected-window origin-window
            (switch-to-buffer origin-buffer)
            (goto-char origin-marker)
            (set-window-start origin-window origin-window-start t))))
      (set-marker origin-marker nil))))

(defun picker/line/list ()
  "Search current-buffer lines with the applied completion stack."
  (interactive)
  (let ((args (transient-args 'picker/line/menu)))
    (search/call-with-abort-restoration
     (lambda ()
       (let* ((case-fold-search (search/case-fold-p args))
              (completion-ignore-case (search/case-fold-p args))
              (ivy-case-fold-search-default (search/ivy/case-fold-setting args))
              (consult-line-start-from-top
               (string-equal (search/option-value "--origin=" args "point")
                             "top"))
              (start (and consult-line-start-from-top (point-min))))
         (if (eq completion/stack 'ivy-counsel)
             (progn
               (when start
                 (goto-char start))
               (swiper-isearch))
           (let* ((source (current-buffer))
                  (completion/collect-source
                   (lambda () (search/consult/collect-lines source nil start))))
             (consult-line nil start))))))))

(defun picker/line/consult/read (buffers args)
  "Search BUFFERS through Consult using stack-neutral ARGS."
  (let ((case-fold-search (search/case-fold-p args))
        (completion-ignore-case (search/case-fold-p args))
        (completion/collect-source (lambda () (search/consult/collect-lines nil buffers nil))))
    (consult-line-multi `(:sort alpha-current :filter nil :buffer-list ,buffers))))

(defun picker/line/multi-buffer/list ()
  "Search multiple buffers with the applied completion stack."
  (interactive)
  (let ((args (transient-args 'picker/line/multi-buffer/menu)))
    (search/call-with-abort-restoration
     (lambda ()
       (if (string-equal (search/option-value "--scope=" args "all")
                         "project")
           (let ((buffers (project-buffers (project-current t))))
             (if (eq completion/stack 'ivy-counsel)
                 (completion/call-with-native
                  #'picker/line/consult/read buffers args)
               (picker/line/consult/read buffers args)))
         (let ((case-fold-search (search/case-fold-p args))
               (completion-ignore-case (search/case-fold-p args))
               (ivy-case-fold-search-default (search/ivy/case-fold-setting args)))
           (if (eq completion/stack 'ivy-counsel)
               (swiper-all)
             (require 'consult)
             (let* ((buffers (consult--buffer-query :sort 'alpha-current))
                    (completion/collect-source
                     (lambda () (search/consult/collect-lines nil buffers nil))))
               (consult-line-multi t)))))))))

(defun search/rg/build-json-argv (args query)
  "Translate recognized ARGS and QUERY into one argv-only rg command."
  (let ((result (copy-sequence search/rg/base-arguments))
        (case (search/option-value "--case=" args "insensitive"))
        (matching (search/option-value "--matching=" args "regexp"))
        (glob (search/option-value "--glob=" args))
        (type (search/option-value "--type=" args))
        (context (search/option-value "--context=" args "0")))
    (dolist (argument '(("--hidden" . "--hidden")
                        ("--no-ignore" . "--no-ignore")
                        ("--follow" . "--follow")))
      (when (member (car argument) args)
        (setq result (append result (list (cdr argument))))))
    (setq result
          (append result
                  (pcase case
                    ("sensitive" '("--case-sensitive"))
                    ("smart" '("--smart-case"))
                    (_ '("--ignore-case")))
                  (if (string-equal matching "fixed")
                      '("--fixed-strings")
                    nil)
                  (if (string-empty-p (or glob "")) nil (list "--glob" glob))
                  (if (string-empty-p (or type "")) nil (list "--type" type))
                  (list "--context" context)
                  (if (string-match-p "\n" query) '("--multiline") nil)
                  (list "-e" query)))
    result))

(defun search/rg/build-consult-args (args &optional query)
  "Translate ARGS and optional QUERY into `consult-ripgrep-args'."
  (let ((result
         '("rg" "--null" "--line-buffered" "--color=never"
           "--max-columns=1000" "--path-separator" "/" "--no-heading"
           "--with-filename" "--line-number" "--search-zip"))
        (case (search/option-value "--case=" args "insensitive"))
        (matching (search/option-value "--matching=" args "regexp"))
        (glob (search/option-value "--glob=" args))
        (type (search/option-value "--type=" args))
        (context (search/option-value "--context=" args "0")))
    (dolist (argument '(("--hidden" . "--hidden")
                        ("--no-ignore" . "--no-ignore")
                        ("--follow" . "--follow")))
      (when (member (car argument) args)
        (setq result (append result (list (cdr argument))))))
    (setq result
          (append result
                  (pcase case
                    ("sensitive" '("--case-sensitive"))
                    ("smart" '("--smart-case"))
                    (_ '("--ignore-case")))
                  (if (string-equal matching "fixed")
                      '("--fixed-strings")
                    nil)
                  ;; Consult splits string elements, so dynamic values must
                  ;; evaluate to one-item lists at its public argument boundary.
                  (if (string-empty-p (or glob ""))
                      nil
                    (list "--glob" `(list ,glob)))
                  (if (string-empty-p (or type ""))
                      nil
                    (list "--type" `(list ,type)))
                  (list "--context" `(list ,context))
                  (if (and query (string-match-p "\n" query))
                      '("--multiline")
                    nil)))
    result))

(defun search/rg/rows (candidates)
  "Make typed source rows for parsed ripgrep CANDIDATES."
  (mapcar (lambda (candidate)
            (let ((text (search/rg/candidate/text candidate)))
              (cons (format "%s:%d:%d  %s"
                            (search/rg/candidate/file candidate)
                            (search/rg/candidate/line candidate)
                            (search/rg/candidate/column candidate)
                            text)
                    (vector candidate text))))
          candidates))

(defun search/rg/consult/collect (root)
  "Collect original Consult grep results at their exact paths below ROOT."
  (let* ((input (minibuffer-contents-no-properties))
         (command (funcall (consult--ripgrep-make-builder nil) input))
         (argv (car command))
         (highlight (cdr command))
         (placement consult-point-placement)
         (rows
          (search/rg/rows
           (delq
            nil
            (mapcar
             (lambda (candidate)
               (when-let* ((file (get-text-property 0 'consult--prefix-group candidate))
                           (file-end (length file))
                           (line-end (next-single-property-change (1+ file-end) 'face candidate)))
                 (search/rg/candidate/create
                  :file (picker/file/expand-candidate file root)
                  :line (string-to-number (substring candidate (1+ file-end) line-end))
                  :column (1+ (or (car (consult--point-placement
                                        candidate (1+ line-end) 'consult-grep-context))
                                  0))
                  :text (substring-no-properties candidate (1+ line-end)))))
             (completion/current-candidates)))))
         (build
          (lambda ()
            (when argv
              (let ((default-directory root)
                    (consult-point-placement placement))
                (with-temp-buffer
                  (unless (memq (apply #'process-file (car argv) nil t nil (cdr argv)) '(0 1))
                    (user-error "Ripgrep failed below %s" root))
                  (search/rg/rows
                   (delq
                    nil
                    (mapcar
                     (lambda (record)
                       (when (string-match consult--grep-match-regexp record)
                         (let* ((file (match-string 1 record))
                                (line (string-to-number (match-string 2 record)))
                                (text (substring record (match-end 0)))
                                (marked (if highlight (funcall highlight (copy-sequence text)) text)))
                           (search/rg/candidate/create
                            :file (picker/file/expand-candidate file root)
                            :line line
                            :column (1+ (car (consult--point-placement marked 0)))
                            :text text))))
                     (split-string (buffer-string) "\n" t))))))))))
    (completion/show-snapshot 'search/source #'search/open-result build rows)))

(defun search/rg/session/collect (session)
  "Collect exact rg SESSION results and rerun the same query on refresh."
  (let* ((root (search/rg/session/root session))
         (args (search/rg/session/args session))
         (input (minibuffer-contents-no-properties))
         (rows (search/rg/rows (search/rg/session/candidates session)))
         (build
          (lambda ()
            (let* ((session (search/rg/session/create :root root :args args
                                                      :generation 0 :active t))
                   (search/rg/active-session session))
              (unwind-protect
                  (progn
                    (search/rg/session/update-query session input)
                    (when-let* ((process (search/rg/session/process session)))
                      (while (process-live-p process)
                        (accept-process-output process))
                      (accept-process-output process)
                      (unless (memq (process-exit-status process) '(0 1))
                        (user-error "Ripgrep failed below %s" root)))
                    (search/rg/rows (search/rg/session/candidates session)))
                (search/rg/session/close session))))))
    (completion/show-snapshot 'search/source #'search/open-result build rows)))

(defun search/rg/read-with-consult (root initial args)
  "Run Consult ripgrep below ROOT with INITIAL and translated ARGS."
  (let ((default-directory root)
        (consult-async-split-style nil)
        (completion/collect-source (lambda () (search/rg/consult/collect root)))
        (consult-ripgrep-args
         (search/rg/build-consult-args args initial)))
    (let ((match (consult-ripgrep root initial)))
      (when (and match buffer-file-name)
        (project/context/resolve t))
      match)))

(defun search/rg/session/current-generation-p (session generation)
  "Return non-nil when SESSION still owns GENERATION."
  (and (search/rg/session/active session)
       (not (search/rg/session/stopping session))
       (eq session search/rg/active-session)
       (= generation (search/rg/session/generation session))))

(defun search/rg/session/stop-process (session)
  "Stop and release the process and temporary buffer owned by SESSION."
  (setf (search/rg/session/stopping session) t)
  (let ((process (search/rg/session/process session))
        (buffer (search/rg/session/buffer session)))
    (when (process-live-p process)
      (delete-process process))
    (when (buffer-live-p buffer)
      (kill-buffer buffer)))
  (setf (search/rg/session/process session) nil
        (search/rg/session/buffer session) nil))

(defun search/rg/session/close (session)
  "Invalidate SESSION and release its process resources."
  (setf (search/rg/session/active session) nil
        (search/rg/session/generation session)
        (1+ (search/rg/session/generation session)))
  (search/rg/session/stop-process session)
  (when (eq session search/rg/active-session)
    (setq search/rg/active-session nil)))

(defun search/rg/session/restore-origin (session)
  "Restore SESSION's point and window start after a cancelled preview."
  (let ((buffer (search/rg/session/origin-buffer session))
        (marker (search/rg/session/origin-marker session))
        (window (search/rg/session/origin-window session))
        (start (search/rg/session/origin-window-start session)))
    (when (and (buffer-live-p buffer)
               (marker-buffer marker)
               (window-live-p window))
      (with-selected-window window
        (switch-to-buffer buffer)
        (goto-char marker)
        (set-window-start window start t)))))

(defun search/rg/candidate/format-for-ivy (candidate root)
  "Return an Ivy display string for typed CANDIDATE below ROOT."
  (let* ((file (search/rg/candidate/file candidate))
         (display-file (if (file-name-absolute-p file)
                           (file-relative-name file root)
                         file))
         (text (replace-regexp-in-string
                "[\n\r]+" "\\\\n" (search/rg/candidate/text candidate))))
    (propertize
     (format "%s:%d:%d:%s" display-file
             (search/rg/candidate/line candidate)
             (search/rg/candidate/column candidate)
             text)
     'search/rg/candidate candidate)))

(defun search/rg/session/preview-match (session candidate)
  "Preview typed CANDIDATE in SESSION's source window."
  (when (window-live-p (search/rg/session/origin-window session))
    (with-selected-window (search/rg/session/origin-window session)
      (find-file (search/rg/candidate/file candidate))
      (goto-char (point-min))
      (forward-line (1- (search/rg/candidate/line candidate)))
      (move-to-column (1- (search/rg/candidate/column candidate))))
    (setf (search/rg/session/preview-candidate session) candidate)))

(defun search/rg/session/publish-candidates (session)
  "Publish SESSION's current typed candidates through public Ivy APIs."
  (let ((minibuffer (search/rg/session/minibuffer session))
        (window (active-minibuffer-window))
        (candidates
         (mapcar (lambda (candidate)
                   (search/rg/candidate/format-for-ivy
                    candidate (search/rg/session/root session)))
                 (search/rg/session/candidates session))))
    (when (and (not (buffer-live-p minibuffer))
               (window-live-p window))
      (setq minibuffer (window-buffer window))
      (setf (search/rg/session/minibuffer session) minibuffer))
    (when (and (buffer-live-p minibuffer)
               (window-live-p window)
               (eq minibuffer (window-buffer window)))
      (with-current-buffer minibuffer
        (ivy-update-candidates candidates)))))

(defun search/rg/candidate/parse-json-record (record root)
  "Parse one ripgrep JSON RECORD below ROOT into typed candidate metadata."
  (condition-case nil
      (let* ((json (json-parse-string record :object-type 'hash-table
                                       :array-type 'list))
             (type (gethash "type" json))
             (data (gethash "data" json)))
        (when (member type '("match" "context"))
          (let* ((path (gethash "text" (gethash "path" data)))
                 (lines (gethash "text" (gethash "lines" data)))
                 (line (or (gethash "line_number" data) 1))
                 (submatches (gethash "submatches" data))
                 (first-match (car submatches))
                 (byte-column (or (and first-match
                                       (gethash "start" first-match))
                                  0))
                 (column
                  (1+ (length
                       (decode-coding-string
                        (substring (encode-coding-string lines 'utf-8)
                                   0 byte-column)
                        'utf-8)))) )
            (when (and (stringp path) (stringp lines))
              (search/rg/candidate/create
               :file (if (file-name-absolute-p path)
                         path
                       (expand-file-name path root))
               :line line
               :column column
               :text (replace-regexp-in-string "[\r\n]+\\'" "" lines)
               :matched (string-equal type "match"))))))
    (error nil)))

(defun search/rg/session/collect-output (session generation process output)
  "Parse current-generation ripgrep JSON OUTPUT for SESSION and PROCESS."
  (when (and (search/rg/session/current-generation-p session generation)
             (eq process (search/rg/session/process session)))
    (let ((data (concat (search/rg/session/tail session) output))
          (start 0)
          records)
      (while (string-match "\n" data start)
        (push (substring data start (match-beginning 0)) records)
        (setq start (match-end 0)))
      (setf (search/rg/session/tail session) (substring data start))
      (dolist (record (nreverse records))
        (when-let* ((candidate
                     (search/rg/candidate/parse-json-record
                      record (search/rg/session/root session))))
          (setf (search/rg/session/candidates session)
                (nconc (search/rg/session/candidates session)
                       (list candidate)))))
      (search/rg/session/publish-candidates session))))

(defun search/rg/session/handle-process-exit (session generation process)
  "Report an active ripgrep PROCESS failure for SESSION GENERATION."
  (let ((state (process-status process)))
    (when (and (search/rg/session/current-generation-p session generation)
               (eq process (search/rg/session/process session))
               (memq state '(exit signal)))
      (let ((status (process-exit-status process)))
        (unless (or (= status 0)
                    (and (eq state 'exit) (= status 1)))
          (message "ripgrep search failed with status %s" status))))))

(defun search/rg/session/update-query (session query &rest ignored)
  "Replace SESSION's generation for editable QUERY, clearing empty results."
  (ignore ignored)
  (setf (search/rg/session/generation session)
        (1+ (search/rg/session/generation session)))
  (search/rg/session/stop-process session)
  (setf (search/rg/session/stopping session) nil
        (search/rg/session/tail session) ""
        (search/rg/session/candidates session) nil
        (search/rg/session/preview-candidate session) nil)
  (if (string-empty-p query)
      (search/rg/session/publish-candidates session)
    (let* ((generation (search/rg/session/generation session))
           (root (search/rg/session/root session))
           (buffer (generate-new-buffer " *my-search-rg*"))
           (default-directory root)
           (command
            (append (search/rg/build-json-argv
                     (search/rg/session/args session) query)
                    (list "--" root))))
      (setf (search/rg/session/buffer session) buffer)
      (condition-case condition
          (setf (search/rg/session/process session)
                (make-process
                 :name (format "my-search-rg-%d" generation)
                 :buffer buffer
                 :stderr buffer
                 :command command
                 :coding 'utf-8-unix
                 :connection-type 'pipe
                 :noquery t
                 :filter
                 (lambda (process output)
                   (search/rg/session/collect-output session generation process output))
                 :sentinel
                 (lambda (process _event)
                   (search/rg/session/handle-process-exit session generation process))))
        ((error quit)
         (search/rg/session/stop-process session)
         (signal (car condition) (cdr condition))))))

  0)

(defun search/rg/session/visit-selection (session candidate)
  "Visit SESSION's accepted typed CANDIDATE."
  (find-file (search/rg/candidate/file candidate))
  (project/context/resolve t)
  (goto-char (point-min))
  (forward-line (1- (search/rg/candidate/line candidate)))
  (move-to-column (1- (search/rg/candidate/column candidate)))
  (setf (search/rg/session/visited session) t))

(defun search/rg/session/preview-or-visit-selection (session display)
  "Preview DISPLAY until Ivy exits, then visit it after origin restoration."
  (let ((candidate (get-text-property 0 'search/rg/candidate display)))
    (unless candidate
      (user-error "No ripgrep match is selected"))
    (if (eq ivy-exit 'done)
        (search/rg/session/visit-selection session candidate)
      (search/rg/session/preview-match session candidate))))

(defun search/rg/session/show-grep-snapshot (session)
  "Create a grep-mode buffer from SESSION's typed candidate snapshot."
  (let ((buffer (get-buffer-create "*my-ripgrep*"))
        (root (search/rg/session/root session)))
    (with-current-buffer buffer
      (let ((inhibit-read-only t))
        (erase-buffer)
        (setq default-directory root)
        (insert "Repository-owned ripgrep snapshot:\n")
        (dolist (candidate (search/rg/session/candidates session))
          (insert
           (format "%s:%d:%d:%s\n"
                   (search/rg/candidate/file candidate)
                   (search/rg/candidate/line candidate)
                   (search/rg/candidate/column candidate)
                   (replace-regexp-in-string
                    "[\n\r]+" "\\\\n" (search/rg/candidate/text candidate)))))
        (grep-mode)
        (compilation-parse-errors (point-min) (point-max))))
    (pop-to-buffer buffer)
    (setf (search/rg/session/export-buffer session) buffer)
    buffer))

(defun search/rg/session/export-to-grep ()
  "Exit Ivy and export current repository-owned ripgrep candidates."
  (interactive)
  (let ((session search/rg/active-session))
    (unless (and session (search/rg/session/active session))
      (user-error "No repository-owned ripgrep search is active"))
    (unless (search/rg/session/candidates session)
      (user-error "The ripgrep search has no candidates to export"))
    (ivy-exit-with-action
     (lambda (_candidate)
       (search/rg/session/show-grep-snapshot session)))))

(defun search/rg/read-with-ivy (root initial args)
  "Run the safe local Ivy ripgrep reader below ROOT using INITIAL and ARGS."
  (unless (executable-find "rg")
    (user-error "Required program \"rg\" not found in your path"))
  (require 'ivy)
  (let* ((session
          (search/rg/session/create
           :root root
           :args args
           :generation 0
           :tail ""
           :origin-buffer (current-buffer)
           :origin-marker (point-marker)
           :origin-window (selected-window)
           :origin-window-start (window-start)
           :active t))
         (search/rg/active-session session)
         (completion/collect-source (lambda () (search/rg/session/collect session))))
    (unwind-protect
        (progn
          (minibuffer-with-setup-hook
              (lambda ()
                (setf (search/rg/session/minibuffer session)
                      (current-buffer)))
            (ivy-read
             "Ripgrep: "
             (lambda (query &rest ignored)
               (apply #'search/rg/session/update-query session query ignored))
             :dynamic-collection t
             :require-match t
             :initial-input initial
             :keymap search/rg/map
             :sort nil
             :matcher (lambda (_regexp candidates) candidates)
             :update-fn 'auto
             :action (lambda (display) (search/rg/session/preview-or-visit-selection session display))
             :unwind (lambda () (search/rg/session/restore-origin session))
             :caller 'search/rg/read-with-ivy))
          (unless (or (search/rg/session/visited session)
                      (search/rg/session/export-buffer session))
            (search/rg/session/restore-origin session)
            (when-let* ((candidate (search/rg/session/preview-candidate session)))
              (search/rg/session/visit-selection session candidate))))
      (unless (or (search/rg/session/visited session)
                  (search/rg/session/export-buffer session))
        (search/rg/session/restore-origin session))
      (set-marker (search/rg/session/origin-marker session) nil)
      (search/rg/session/close session))))

(defun search/rg/run (&optional initial)
  "Search project or current root content with the applied completion stack.

INITIAL is passed as one literal process argument to the repository-owned Ivy
reader.  The native Consult route receives the same initial prompt text."
  (interactive)
  (let* ((args (transient-args 'search/rg/menu))
         (root (cond
                ((and (eq transient-current-command 'search/rg/menu)
                      (equal (search/option-value "--root=" args "project") "directory"))
                 default-directory)
                ((project/context/resolve t) (worktree/require-current))
                (t (search/rg/resolve-configured-root args)))))
    (if (or (eq completion/stack 'native-consult)
            (file-remote-p root))
        (let ((function #'search/rg/read-with-consult))
          (if (eq completion/stack 'ivy-counsel)
              (completion/call-with-native function root initial args)
            (funcall function root initial args)))
      (search/rg/read-with-ivy root initial args))))

(defun search/rg/region-or-symbol ()
  "Search region or symbol text with the applied ripgrep implementation."
  (interactive)
  (let ((text (if (use-region-p)
                  (buffer-substring-no-properties (region-beginning) (region-end))
                (thing-at-point 'symbol t))))
    (unless text
      (user-error "No region or symbol at point"))
    (deactivate-mark)
    (search/rg/run text)))

(transient-define-prefix picker/line/menu ()
  "Configure current-buffer line search for either completion stack."
  :value picker/line/default-args
  :remember-value '(export save)
  [["Matching"
    ("c" "Case" "--case="
     :choices '("insensitive" "sensitive")
     :always-read t)
    ("o" "Origin" "--origin="
     :choices '("point" "top")
     :always-read t)]
   ["Actions"
    ("RET" "Search lines" picker/line/list)]])

(transient-define-prefix picker/line/multi-buffer/menu ()
  "Configure multi-buffer line search for either completion stack."
  :value picker/line/multi-buffer/default-args
  :remember-value '(export save)
  [["Matching"
    ("c" "Case" "--case="
     :choices '("insensitive" "sensitive")
     :always-read t)
    ("s" "Scope" "--scope="
     :choices '("all" "project")
     :always-read t)]
   ["Actions"
    ("RET" "Search lines" picker/line/multi-buffer/list)]])

(transient-define-prefix search/rg/menu ()
  "Configure ripgrep search for either completion stack."
  :value search/rg/default-args
  :remember-value '(export save)
  [["Scope"
    ("r" "Root" "--root="
     :choices '("project" "directory")
     :always-read t)]
   ["Files"
    ("h" "Include hidden files" "--hidden")
    ("i" "Include ignored files" "--no-ignore")
    ("f" "Follow symlinks" "--follow")
    ("g" "Glob" "--glob=" :always-read t)
    ("t" "File type" "--type=" :always-read t)]
   ["Matching"
    ("c" "Case" "--case="
     :choices '("insensitive" "smart" "sensitive")
     :always-read t)
    ("m" "Matching" "--matching="
     :choices '("regexp" "fixed")
     :always-read t)
    ("C" "Context lines" "--context=" :always-read t)]
   ["Actions"
    ("RET" "Search ripgrep" search/rg/run)
    ("w" "Search region or symbol" search/rg/region-or-symbol)]])

(defun search/toggle-evil-highlighting ()
  "Toggle persistent Evil search highlighting."
  (interactive)
  (setq evil-ex-search-persistent-highlight
        (not evil-ex-search-persistent-highlight))
  (if evil-ex-search-persistent-highlight
      (when evil-ex-search-pattern
        (evil-ex-search-activate-highlight evil-ex-search-pattern))
    (evil-ex-nohighlight))
  (message "Search highlighting %s"
           (if evil-ex-search-persistent-highlight "enabled" "disabled")))

;; SECTION: Marks and jumps

(defun mark/require-position (target)
  "Return the original position for a still-current Evil mark TARGET."
  (let ((character (aref target 0))
        (position (aref target 1))
        (source (aref target 2)))
    (unless (and (buffer-live-p source)
                 (marker-buffer position)
                 (with-current-buffer source
                   (equal position (evil-get-marker character t))))
      (user-error "The selected mark changed. Refresh the list with g r"))
    position))

(defun mark/open (targets)
  "Visit the exact existing marks in TARGETS."
  (interactive (list (picker/evil-location/current-target)))
  (search/open-result
   (mapcar (lambda (target) (vector (mark/require-position target)))
           (collect/resolve-targets targets))))

(defun mark/copy-identifier (&optional targets field)
  "Copy the selected Evil mark characters or their source FIELD."
  (interactive (list (picker/evil-location/current-target)))
  (let ((field (collect/read-copy-field field "Mark field: " '("name" "location") 'name)))
    (collect/copy-strings
     (mapcar (lambda (target)
               (let ((position (mark/require-position target)))
                 (pcase field
                   ('name (char-to-string (aref target 0)))
                   ('location (search/source-location position)))))
             (collect/resolve-targets targets)))))

(defvar-keymap mark/actions-map
  "o" #'mark/open
  "w" #'mark/copy-identifier)

(collect/register-actions 'evil/mark 'mark/actions-map
                          #'mark/open #'mark/copy-identifier)

(defun jumplist/open (targets)
  "Visit the native file and character positions in jump TARGETS."
  (interactive (list (picker/evil-location/current-target)))
  (dolist (jump (collect/resolve-targets targets))
    (find-file (file/require-existing (aref jump 0)))
    (unless (<= (point-min) (aref jump 1) (point-max))
      (widen))
    (goto-char (aref jump 1))))

(defun jumplist/copy-identifier (&optional targets field)
  "Copy the native jump location or an available FIELD from TARGETS."
  (interactive (list (picker/evil-location/current-target)))
  (let ((field (collect/read-copy-field field "Jump field: "
                                        '("location" "file" "position") 'location)))
    (collect/copy-strings
     (mapcar (lambda (jump)
               (let ((file (file/resolve-copy-path (aref jump 0)))
                     (position (aref jump 1)))
                 (pcase field
                   ('location (format "%s:%d" file position))
                   ('file file)
                   ('position (number-to-string position)))))
             (collect/resolve-targets targets)))))

(defvar-keymap jumplist/actions-map
  "o" #'jumplist/open
  "w" #'jumplist/copy-identifier)

(collect/register-actions 'evil/jump 'jumplist/actions-map
                          #'jumplist/open #'jumplist/copy-identifier)

(defun picker/jumplist/rows (jumps)
  "Build exact file and character rows in native JUMPS order."
  (cl-loop for (position file) in jumps
           for index from 1
           collect (cons (format "%d  %s:%d" index file position) (vector file position))))

(defvar-local picker/evil-location/source nil
  "Category, default action, rerun builder and rows of this native view.")

(defun picker/evil-location/current-target ()
  "Read the exact native view row at point or the marked Collect rows."
  (cond
   (picker/evil-location/source
    (let ((entry (tabulated-list-get-entry)))
      (unless entry
        (user-error "No row at point"))
      (if (eq (car picker/evil-location/source) 'evil/jump)
          (vector (car (aref entry 2)) (string-to-number (aref entry 1)))
        (let ((character (string-to-char (aref entry 0))))
          (or (cdr (seq-find (lambda (row) (eq (aref (cdr row) 0) character))
                             (nth 3 picker/evil-location/source)))
              (user-error "No mark at point"))))))
   ((memq (bound-and-true-p embark--type) '(evil/mark evil/jump))
    (collect/marked-targets))
   (t (user-error "Open the Evil marks or jumps view first"))))

(defun picker/evil-location/collect ()
  "Collect exact rows from the original Evil marks or jumps view."
  (interactive)
  (pcase-let ((`(,category ,open ,build ,rows) picker/evil-location/source))
    (collect/show category open build rows)))

(defvar-keymap picker/mark/view-map
  "C-q" #'picker/evil-location/collect
  "C-c w" #'mark/copy-identifier)

(defvar-keymap picker/jumplist/view-map
  "C-q" #'picker/evil-location/collect
  "C-c w" #'jumplist/copy-identifier)

(evil-define-key* '(motion normal visual) picker/mark/view-map
  (kbd "C-q") #'picker/evil-location/collect
  (kbd "C-c w") #'mark/copy-identifier)

(evil-define-key* '(motion normal visual) picker/jumplist/view-map
  (kbd "C-q") #'picker/evil-location/collect
  (kbd "C-c w") #'jumplist/copy-identifier)

(defun mark/rows (source)
  "Build exact Evil mark rows from SOURCE and the global marks."
  (when (buffer-live-p source)
    (with-current-buffer source
      (let ((marks (append
                    (seq-remove (lambda (mark) (evil-global-marker-p (car mark)))
                                evil-markers-alist)
                    (seq-filter (lambda (mark) (evil-global-marker-p (car mark)))
                                (default-value 'evil-markers-alist)))))
        (cl-loop for (character . marker) in (seq-sort-by #'car #'< marks)
                 when (and (markerp marker) (marker-buffer marker))
                 collect (cons (format "%c  %s" character (search/source-location marker))
                               (vector character (copy-marker marker (marker-insertion-type marker))
                                       source)))))))

(defun jumplist/window-rows (window)
  "Build exact Evil jump rows from WINDOW."
  (when (window-live-p window)
    (with-selected-window window
      (let (evil-jumps-history)
        (picker/jumplist/rows (evil--jumps-savehist-sync))))))

(defun picker/mark/list ()
  "Select an Evil mark from this buffer or the global marks."
  (interactive)
  (let ((source (current-buffer)))
    (mark/open (picker/read-source 'evil/mark "Mark: " (lambda () (mark/rows source))))))

(defun picker/jumplist/list ()
  "Select an Evil jump from the current window's jump history."
  (interactive)
  (let ((window (selected-window)))
    (jumplist/open
     (picker/read-source 'evil/jump "Jump: " (lambda () (jumplist/window-rows window))))))

(defun mark/view ()
  "Show Evil marks in the native marks view."
  (interactive)
  (let* ((source (current-buffer))
         (build (lambda () (mark/rows source)))
         (rows (funcall build)))
    (call-interactively #'evil-show-marks)
    (with-current-buffer "*evil-marks*"
      (setq-local picker/evil-location/source (list 'evil/mark #'mark/open build rows))
      (use-local-map (make-composed-keymap picker/mark/view-map (current-local-map))))))

(defun jumplist/view ()
  "Show Evil jumps in the native jumps view."
  (interactive)
  (let* ((window (selected-window))
         (build (lambda () (jumplist/window-rows window))))
    (call-interactively #'evil-show-jumps)
    (with-current-buffer "*evil-jumps*"
      (setq-local picker/evil-location/source
                  (list 'evil/jump #'jumplist/open build (picker/jumplist/rows evil-jumps-history)))
      (use-local-map (make-composed-keymap picker/jumplist/view-map (current-local-map))))))

;; SECTION: Git
;; In addition to git/status, the Git map binds diff-hl-show-hunk (g p),
;; diff-hl-stage-current-hunk (g s), diff-hl-revert-hunk (g r),
;; diff-hl-mode (g h), global-diff-hl-mode (g H), diff-hl-previous-hunk ([h),
;; and diff-hl-next-hunk (]h). Review owns g a.
;; Magit also exposes difftastic-magit-diff, difftastic-magit-show, and
;; difftastic-magit-diff-buffer-file when Difftastic is installed.

(defun git/status ()
  "Open Magit for this tab's checkout, preserving ordinary Magit prompting elsewhere."
  (interactive)
  (if (project/context/resolve t)
      (magit-status (worktree/require-current))
    (call-interactively #'magit-status)))

(use-package magit
  :ensure t
  :commands (magit-status magit-status-setup-buffer)
  :init
  (setq magit-tramp-pipe-stty-settings 'pty)
  (add-hook 'git-commit-setup-hook #'git-commit-setup-flyspell))

(defun git/hunk/revert-from-preview ()
  "Close the hunk preview and revert its hunk after confirmation."
  (interactive)
  (diff-hl-show-hunk-hide)
  (diff-hl-revert-hunk))

(use-package diff-hl
  :preface
  (config/package/install-pinned
   'diff-hl '(:url "https://github.com/dgutov/diff-hl.git")
   "3d9552c575fd14ac98ac97bf3c19cdef39f79305")
  :commands (diff-hl-stage-current-hunk diff-hl-revert-hunk)
  :defer 1
  :init
  (setq diff-hl-show-staged-changes nil
        diff-hl-highlight-reference-function nil
        diff-hl-ask-before-revert-hunk t)
  :config
  (require 'diff-hl-flydiff)
  (require 'diff-hl-show-hunk)
  (setq diff-hl-show-hunk-function #'diff-hl-show-hunk-inline)
  (global-diff-hl-mode 1)
  (diff-hl-flydiff-mode 1)
  (add-hook 'magit-post-refresh-hook #'diff-hl-magit-post-refresh)
  (evil-define-key 'normal diff-hl-mode-map
    (kbd "[h") #'diff-hl-previous-hunk
    (kbd "]h") #'diff-hl-next-hunk)
  (keymap-set diff-hl-show-hunk-map "r" #'git/hunk/revert-from-preview))

(use-package difftastic-bindings
  :if (executable-find "difft")
  :catch nil
  :init
  (config/package/install-pinned
   'difftastic '(:url "https://github.com/pkryger/difftastic.el.git")
   "f94076985ba46bf629abc9615c9b1fefcc3390ef")
  :config
  (setq difftastic-bindings-alist
        '((((prefixes . ((magit-diff (-1 -1) magit-diff))))
           . (("M-d" difftastic-magit-diff "Difftastic diff (dwim)")
              ("M-c" difftastic-magit-show "Difftastic show")))
          (((prefixes . ((magit-blame "b" magit-blame)))
            (keymaps . ((magit-blame-read-only-mode-map . magit-blame))))
           . (("M-RET" difftastic-magit-show "Difftastic show")))
          (((prefixes . ((magit-file-dispatch (0 1 -1) magit-files))))
           . (("M-d" difftastic-magit-diff-buffer-file "Difftastic")))))
  (difftastic-bindings-mode 1))

;; SECTION: Code
;; Eglot starts automatically when a configured server is available.
;; Connect manually with eglot (c l). The remaining Eglot operations are
;; eglot-format, eglot-rename, eglot-code-actions, eglot-inlay-hints-mode,
;; eglot-find-declaration (also Evil gD), eglot-find-implementation (also gi),
;; and eglot-find-typeDefinition. eldoc-doc-buffer uses c h and Evil K.
;; Xref actions are xref-find-definitions (also Evil gd), xref-find-references,
;; and xref-find-apropos.

(defun code/call/incoming ()
  "Show calls coming into the symbol at point."
  (interactive)
  (eglot-show-call-hierarchy 'incoming))

(defun code/call/outgoing ()
  "Show calls going out from the symbol at point."
  (interactive)
  (eglot-show-call-hierarchy 'base))

(use-package eglot
  :commands (eglot
             eglot-code-actions
             eglot-find-declaration
             eglot-find-implementation
             eglot-find-typeDefinition
             eglot-format
             eglot-inlay-hints-mode
             eglot-rename
             eglot-show-call-hierarchy)
  :hook ((c-mode c-ts-mode c++-mode c++-ts-mode
          rust-mode rust-ts-mode lua-mode lua-ts-mode
          python-mode python-ts-mode js-mode js-ts-mode
          typescript-mode typescript-ts-mode tsx-ts-mode
          zig-mode nim-mode odin-mode)
         . code/eglot-ensure)
  :init
  (defun code/eglot-ensure ()
    "Start Eglot for the visited file when its configured server is available."
    (cl-labels
        ((maybe-connect ()
           (remove-hook 'post-command-hook #'maybe-connect t)
           (when buffer-file-name
             (require 'eglot)
             (unless (eglot-managed-p)
               (condition-case-unless-debug err
                   (when-let* ((connection
                                (condition-case err
                                    (eglot--guess-contact)
                                  (error
                                   ;; Eglot signals a plain error when all
                                   ;; of its alternatives are unavailable.
                                   (let ((reason (error-message-string err)))
                                     (unless (and (eq (car err) 'error)
                                                  (string-prefix-p "None of " reason)
                                                  (string-suffix-p " are valid executables" reason))
                                       (signal (car err) (cdr err)))))))
                               (contact (nth 3 connection)))
                     (let* ((default-directory (project-root (nth 1 connection)))
                            (program (car-safe contact))
                            (remote (file-remote-p default-directory)))
                       (when (or (not (stringp program))
                                 (integerp (cadr contact))
                                 (if (and remote (file-name-directory program))
                                     ;; Eglot launches remote servers through
                                     ;; a shell in the project directory.
                                     (file-executable-p
                                      (concat remote
                                              (file-local-name (expand-file-name program))))
                                   (executable-find program t)))
                         (apply #'eglot connection))))
                 (error (eglot--warn "%s" (error-message-string err))))))))
      ;; Defer through local variables and Eglot's managed-buffer activation.
      (when buffer-file-name
        (add-hook 'post-command-hook #'maybe-connect 'append t))))
  :config
  ;; Prefer ty for Python. Eglot resolves the selected server on the project host.
  (setf (alist-get '(python-mode python-ts-mode)
                   eglot-server-programs nil nil #'equal)
        '("ty" "server"))
  (add-to-list 'eglot-server-programs '(nim-mode . ("nimlangserver")))

  ;; Keep file completion ahead of Eglot in managed buffers.
  (add-hook 'eglot-managed-mode-hook
            (lambda ()
              (add-hook 'completion-at-point-functions
                        #'completion/file-at-point -90 t)
              (completion-preview-mode (if (eglot-managed-p) 1 -1))))

  ;; These aliases exist in buffers managed by Eglot.
  (keymap-set eglot-mode-map "C-c e f" #'eglot-format)
  (keymap-set eglot-mode-map "C-c e a" #'eglot-code-actions)
  (keymap-set eglot-mode-map "C-c e r" #'eglot-rename)
  (keymap-set eglot-mode-map "C-c e h" #'eldoc-doc-buffer)
  (keymap-set eglot-mode-map "C-c e d" #'xref-find-definitions)
  (keymap-set eglot-mode-map "C-c e R" #'xref-find-references)
  (keymap-set eglot-mode-map "C-c e D" #'eglot-find-declaration)
  (keymap-set eglot-mode-map "C-c e i" #'eglot-inlay-hints-mode)
  (keymap-set eglot-mode-map "C-c e t" #'eglot-find-typeDefinition))

;; SECTION: Diagnostics
;; d p / [d flymake-goto-prev-error, d n / ]d flymake-goto-next-error,
;; d f flymake-show-buffer-diagnostics, d l flymake-show-project-diagnostics,
;; d D dape.

;; GUD remains the default debugger.  Invoke
;; `M-x dape', select `lldb-dap', and set `:program' to launch a local C,
;; C++, or Rust binary.  To attach, invoke `M-x dape' with
;; `lldb-dap :request "attach" :pid PID'.  Both forms work from a local or
;; TRAMP project, but lldb-dap must be on PATH on the machine where the
;; project lives.  Homebrew users can install it with `brew install llvm'.
(use-package dape
  :ensure t
  :commands dape
  :config
  (setq dape-configs (list (assq 'lldb-dap dape-configs))))

(use-package flymake
  :commands (flymake-goto-next-error
             flymake-goto-prev-error
             flymake-show-buffer-diagnostics
             flymake-show-project-diagnostics))

;; SECTION: Language configuration
;; Tree-sitter modes use [m and ]m for evil-backward-section-begin and
;; evil-forward-section-begin, and [M and ]M for evil-backward-section-end
;; and evil-forward-section-end.

(use-package lisp-mode
  :defer t
  :init (setq-default lisp-indent-offset 2))

(use-package cc-mode
  :defer t
  :init
  (setq c-default-style "bsd" c-basic-offset 4)
  (setq-default c-basic-offset 4))

(use-package js
  :defer t
  :init (setq-default js-indent-level 2))

(use-package css-mode
  :defer t
  :init (setq-default css-indent-offset 2))

(use-package sgml-mode
  :defer t
  :init (setq-default sgml-basic-offset 2))

(use-package python
  :defer t
  :init (setq-default python-indent-offset 4))

(use-package nim-mode
  :ensure t
  :mode "\\.nim\\'")
(use-package odin-mode
  :preface
  (config/package/install-pinned
   'odin-mode '(:url "https://github.com/mattt-b/odin-mode.git")
   "21c6ff8b49f5eaa2d3b9969feeb08de921f11e92")
  :mode ("\\.odin\\'" . odin-mode))
(use-package php-mode
  :ensure t
  :mode ("\\.php\\'" . php-mode)
  :hook (php-mode . (lambda () (setq-local php-indent-offset 2))))
(use-package zig-mode
  :ensure t
  :mode "\\.zig\\'")

(defvar project/commands nil
  "Project-local alist of task labels and shell commands.
Define at least `Compile' and `Test' in the project's .dir-locals.el.")

(put 'project/commands 'safe-local-variable
     (lambda (value)
       (and (listp value)
            (seq-every-p
             (lambda (entry)
               (and (consp entry)
                    (stringp (car entry))
                    (stringp (cdr entry))
                    (not (string-empty-p (car entry)))
                    (not (string-empty-p (cdr entry)))))
             value))))

;; Install the pinned native grammars separately with
;; `emacs --batch -Q -l ~/.config/emacs/install-tree-sitter-grammars.el'.
(defun code/treesit/setup ()
  "Enable native folding and Evil motions in parser-backed buffers."
  (let ((parser-settings
         (pcase major-mode
           ('zig-mode '(zig "function_declaration" "block"))
           ('nim-mode
            '(nim
              "\\(converter\\|func\\|iterator\\|macro\\|method\\|proc\\|template\\)_declaration"
              "\\(converter\\|func\\|iterator\\|macro\\|method\\|proc\\|template\\)_declaration"))
           ('odin-mode '(odin "procedure_declaration" "block")))))
    (when (and parser-settings
               (treesit-ready-p (car parser-settings) t))
      (let ((language (car parser-settings))
            (defun-regexp (cadr parser-settings))
            (block-regexp (caddr parser-settings)))
        (treesit-parser-create language)
        (setq-local treesit-defun-type-regexp defun-regexp
                    treesit-thing-settings
                    `((,language
                       (defun ,defun-regexp)
                       (list ,block-regexp)))
                    treesit-defun-name-function
                    (lambda (node)
                      (when (string-match-p defun-regexp
                                            (treesit-node-type node))
                        (let ((name
                               (or (treesit-node-child-by-field-name node "name")
                                   (treesit-node-child node 0 t))))
                          (when name
                            (treesit-node-text name t)))))
                    beginning-of-defun-function #'treesit-beginning-of-defun
                    end-of-defun-function #'treesit-end-of-defun
                    add-log-current-defun-function
                    #'treesit-add-log-current-defun)))
    (when (treesit-parser-list)
      (when (eq major-mode 'markdown-ts-mode)
        (setq-local treesit-thing-settings '((markdown (list "section")))))
      (when (or parser-settings (eq major-mode 'markdown-ts-mode))
        (setq-local hs-treesit-things 'list
                    hs-c-start-regexp nil
                    hs-block-start-regexp nil
                    hs-block-end-regexp
                    (unless (memq major-mode '(nim-mode markdown-ts-mode))
                      #'treesit-hs-block-end)
                    hs-forward-sexp-function #'treesit-forward-list
                    hs-find-block-beginning-function
                    #'treesit-hs-find-block-beginning
                    hs-find-next-block-function #'treesit-hs-find-next-block
                    hs-looking-at-block-start-predicate
                    #'treesit-hs-looking-at-block-start-p
                    hs-inside-comment-predicate
                    #'treesit-hs-inside-comment-p))
      (hs-minor-mode 1)
      (when (or treesit-defun-type-regexp
                (treesit-thing-defined-p 'defun nil))
        (dolist (state '(normal visual operator))
          (evil-local-set-key state (kbd "[m") #'evil-backward-section-begin)
          (evil-local-set-key state (kbd "]m") #'evil-forward-section-begin)
          (evil-local-set-key state (kbd "[M") #'evil-backward-section-end)
          (evil-local-set-key state (kbd "]M") #'evil-forward-section-end))))))

(use-package treesit
  :config
  (setopt treesit-auto-install-grammar 'never
          treesit-font-lock-level 4
          treesit-enabled-modes
          '(c-ts-mode
            c++-ts-mode
            rust-ts-mode
            lua-ts-mode
            python-ts-mode
            js-ts-mode
            typescript-ts-mode
            tsx-ts-mode))

  (dolist (hook '(c-ts-mode-hook
                  c++-ts-mode-hook
                  rust-ts-mode-hook
                  lua-ts-mode-hook
                  python-ts-mode-hook
                  js-ts-mode-hook
                  typescript-ts-mode-hook
                  tsx-ts-mode-hook
                  markdown-ts-mode-hook
                  zig-mode-hook
                  nim-mode-hook
                  odin-mode-hook))
    (add-hook hook #'code/treesit/setup)))

(use-package which-func
  :config
  (setopt which-func-modes t)
  (which-function-mode 1))

(use-package ispell
  :defer t
  :init
  (setq ispell-program-name "aspell"
        ispell-dictionary "english"))

(use-package flyspell
  :hook ((prog-mode . flyspell-prog-mode)
         (text-mode . flyspell-mode))
  :config
  (setq flyspell-prog-text-faces
      (delq 'font-lock-string-face
             flyspell-prog-text-faces))
)

;; SECTION: Markdown
;; markdown-table-wrap-pretty-toggle uses o v. Markdown-local o RET,
;; t b, and t B are indexed under Text delivery.

(use-package markdown-mode
  :ensure t
  :mode ("README\\.md\\'" . gfm-mode)
  :hook (markdown-mode . markdown/install-structural-bindings)
  :init
  (setq markdown-command "multimarkdown"
        markdown-indent-on-enter 'indent-and-new-item)
  :config
  (keymap-set markdown-mode-map "RET" #'markdown/return-classic)
  (keymap-set markdown-mode-map "TAB" #'markdown/indent-item-or-tab)
  (keymap-set markdown-mode-map "<tab>" #'markdown/indent-item-or-tab)
  (keymap-set markdown-mode-map "S-TAB" #'markdown/promote-item-or-tab)
  (keymap-set markdown-mode-map "<backtab>" #'markdown/promote-item-or-tab))

(use-package markdown-table-wrap-pretty
  :preface
  (config/package/install-pinned
   'markdown-table-wrap '(:url "https://github.com/dnouri/markdown-table-wrap.git")
   "f846b77d13f34fba57c80214c1a61e00c94048a3")
  :commands (markdown-table-wrap-pretty-mode
             markdown-table-wrap-pretty-toggle)
  :init
  (setq markdown-table-wrap-pretty-default-on-major-modes
        '(org-mode markdown-mode gfm-mode markdown-ts-mode))
  :hook
  ((org-mode . markdown-table-wrap-pretty-mode)
   (markdown-mode . markdown-table-wrap-pretty-mode)
   (markdown-ts-mode . markdown-table-wrap-pretty-mode)))

(defun markdown/return-classic ()
  "Promote a nested empty Markdown item or preserve native return behavior."
  (interactive)
  (let ((bounds (markdown-cur-list-item-bounds)))
    (if (and bounds
             (not (markdown-code-block-at-point-p))
             (= (- (nth 1 bounds) (nth 0 bounds))
                (+ (nth 3 bounds) (length (nth 5 bounds)))))
        (if (> (length (markdown-calculate-list-levels)) 1)
            (markdown-promote)
          (delete-region (line-beginning-position) (line-beginning-position 2)))
      (call-interactively #'markdown-enter-key))))

(defun markdown/indent-item-or-tab ()
  "Indent a Markdown list item or run the ordinary indentation command."
  (interactive)
  (cond
   ((eq major-mode 'markdown-ts-mode)
    (let ((node (treesit-node-at (point) 'markdown)))
      (if (and node (treesit-parent-until node "\\`list_item\\'" t))
          (markdown-ts-demote)
        (indent-for-tab-command))))
   ((and (derived-mode-p 'markdown-mode)
         (markdown-list-item-at-point-p))
    (markdown-demote))
   (t
    (indent-for-tab-command))))

(defun markdown/promote-item-or-tab ()
  "Promote a Markdown list item or run the ordinary indentation command."
  (interactive)
  (cond
   ((eq major-mode 'markdown-ts-mode)
    (let ((node (treesit-node-at (point) 'markdown)))
      (if (and node (treesit-parent-until node "\\`list_item\\'" t))
          (markdown-ts-promote)
        (indent-for-tab-command))))
   ((and (derived-mode-p 'markdown-mode)
         (markdown-list-item-at-point-p))
    (markdown-promote))
   (t
    (indent-for-tab-command))))

(defun markdown/return-treesit ()
  "Promote a nested empty item or insert a matching Markdown sibling."
  (interactive)
  (if (save-excursion
        (beginning-of-line)
        (looking-at-p "[ \t]*$"))
      (markdown-ts-newline)
    (let* ((node
            (save-excursion
              (back-to-indentation)
              (treesit-node-at (point) 'markdown)))
           (item (and node (treesit-parent-until node "\\`list_item\\'" t)))
           (nested-item
            (and item
                 (treesit-parent-until (treesit-node-parent item)
                                       "\\`list_item\\'" t)))
           (empty-item
            (save-excursion
              (beginning-of-line)
              (looking-at-p
               "[ \t]*\\(?:[-+*]\\|[0-9]+[.)]\\)[ \t]*\\(?:\\[[ xX]\\][ \t]*\\)?$")))
           (list-context
            (or item
                (and empty-item
                     (< (current-indentation) 4)
                     (= (line-end-position) (point-max)))
                (let ((error (and node
                                  (treesit-parent-until node "\\`ERROR\\'" t))))
                  (and (= (line-end-position) (point-max))
                       error
                       (member (treesit-node-type node)
                               '("list_marker_minus" "list_marker_plus"
                                 "list_marker_star" "list_marker_dot"
                                 "list_marker_parenthesis"))
                       (equal (treesit-node-type (treesit-node-parent error))
                              "document")))))
           (task-item
            (and item
                 (seq-some
                  (lambda (child)
                    (member (treesit-node-type child)
                            '("task_list_marker_checked"
                              "task_list_marker_unchecked")))
                  (treesit-node-children item))))
           (has-child
            (save-excursion
              (beginning-of-line)
              (let ((indentation (current-indentation)))
                (forward-line 1)
                (while (and (not (eobp))
                            (looking-at-p "[ \t]*$"))
                  (forward-line 1))
                (> (current-indentation) indentation)))))
      (if (and empty-item list-context (not has-child))
          (if nested-item
              (markdown-ts-promote)
            (delete-region (line-beginning-position) (line-beginning-position 2)))
        (markdown-ts-insert-list-item)
        (when (and task-item
                   (save-excursion
                     (let ((end (point)))
                       (beginning-of-line)
                       (and (looking-at
                             "[ \t>]*\\(?:[-+*]\\|[0-9]+[.)]\\)[ \t]+")
                            (= (match-end 0) end)))))
          (insert "[ ] "))))))

(use-package markdown-ts-mode
  :commands markdown-ts-mode
  :hook (markdown-ts-mode . markdown/install-structural-bindings)
  :config
  (keymap-set markdown-ts-mode-map "RET" #'markdown/return-treesit)
  (keymap-set markdown-ts-mode-map "TAB" #'markdown/indent-item-or-tab)
  (keymap-set markdown-ts-mode-map "<tab>" #'markdown/indent-item-or-tab)
  (keymap-set markdown-ts-mode-map "S-TAB" #'markdown/promote-item-or-tab)
  (keymap-set markdown-ts-mode-map "<backtab>" #'markdown/promote-item-or-tab)
  (keymap-set markdown-ts-code-block-in-context-mode-map
              "<tab>" #'indent-for-tab-command)
  (keymap-set markdown-ts-code-block-in-context-mode-map
              "<backtab>" #'indent-for-tab-command)
  (keymap-set markdown-ts-in-table-mode-map
              "TAB" #'markdown-ts-table-next-cell)
  (keymap-set markdown-ts-in-table-mode-map
              "S-TAB" #'markdown-ts-table-previous-cell))

(defun markdown/dispatch-structural-command (table-command ts-command fallback-command)
  "Run the Markdown structural command appropriate for the current mode."
  (cond
   ((eq major-mode 'markdown-ts-mode)
    (if (markdown-ts-at-table-p)
        (funcall table-command)
      (funcall ts-command)))
   ((derived-mode-p 'markdown-mode)
    (funcall fallback-command))
   (t
    (user-error "Not in a Markdown buffer"))))

(defconst markdown/nonparagraph-properties
  '(markdown-blockquote markdown-hr
    markdown-yaml-metadata-begin markdown-yaml-metadata-end
    markdown-yaml-metadata-section markdown-metadata-key
    markdown-metadata-value markdown-metadata-markup)
  "Text properties identifying non-paragraph Markdown blocks.")

(defun markdown/nonparagraph-block-p ()
  "Return non-nil in a classic Markdown code block, HTML tag, or reference definition."
  (or (markdown-code-block-at-point-p)
      (looking-at-p (concat "[ \t]*" markdown-regex-html-tag))
      (markdown-line-is-reference-definition-p)))

(defun markdown/paragraph/swap (up)
  "Swap the paragraph at point with its adjacent Markdown paragraph.
When UP is non-nil, swap with the preceding paragraph."
  (let (current-start current-end adjacent-start adjacent-end)
    (cond
     ((eq major-mode 'markdown-ts-mode)
      (let* ((node (treesit-node-at (point) 'markdown))
             (paragraph (and node
                             (treesit-parent-until node "\\`paragraph\\'" t)))
             (adjacent (and paragraph
                            (if up
                                (treesit-node-prev-sibling paragraph t)
                              (treesit-node-next-sibling paragraph t)))))
        (unless (and paragraph
                     adjacent
                     (equal (treesit-node-type adjacent) "paragraph"))
          (user-error "No adjacent Markdown paragraph"))
        (setq current-start (treesit-node-start paragraph)
              current-end (treesit-node-end paragraph)
              adjacent-start (treesit-node-start adjacent)
              adjacent-end (treesit-node-end adjacent))))
     ((derived-mode-p 'markdown-mode)
      (let (current-bounds adjacent-bounds current-heading adjacent-heading adjacent-candidate invalid)
        (save-excursion
          (when (or (markdown/nonparagraph-block-p)
                    (seq-some
                     (lambda (property)
                       (get-text-property (line-beginning-position) property))
                     markdown/nonparagraph-properties))
            (user-error "Not in an ordinary Markdown paragraph"))
          (setq current-bounds (markdown-bounds-of-thing-at-point 'paragraph))
          (unless current-bounds
            (user-error "Not in an ordinary Markdown paragraph"))
          (setq current-start (car current-bounds)
                current-end (cdr current-bounds))
          (goto-char current-start)
          (while (and (< (point) current-end)
                      (looking-at-p "[ \t]*$"))
            (forward-line 1))
          (setq current-start (point))
          (goto-char current-end)
          (when (and (bolp) (> (point) current-start))
            (forward-line -1))
          (while (and (looking-at-p "[ \t]*$")
                      (> (point) current-start))
            (forward-line -1))
          (setq current-end (line-end-position))
          (when (>= current-start current-end)
            (user-error "Not in an ordinary Markdown paragraph"))
          (goto-char current-start)
          (setq current-heading
                (when (markdown-back-to-heading-over-code-block nil t)
                  (point)))
          (goto-char (if up current-start current-end))
          (if up
              (progn
                (when (= (point) (point-min))
                  (user-error "No adjacent Markdown paragraph"))
                (forward-line -1)
                (while (and (looking-at-p "[ \t]*$")
                            (not (bobp)))
                  (forward-line -1))
                (when (looking-at-p "[ \t]*$")
                  (user-error "No adjacent Markdown paragraph")))
            (when (= (point) (point-max))
              (user-error "No adjacent Markdown paragraph"))
            (forward-line 1)
            (while (and (looking-at-p "[ \t]*$")
                        (not (eobp)))
              (forward-line 1))
            (when (looking-at-p "[ \t]*$")
              (user-error "No adjacent Markdown paragraph")))
          (setq adjacent-candidate (point)
                adjacent-bounds (markdown-bounds-of-thing-at-point 'paragraph))
          (unless adjacent-bounds
            (user-error "No adjacent Markdown paragraph"))
          (setq adjacent-start (car adjacent-bounds)
                adjacent-end (cdr adjacent-bounds))
          (goto-char adjacent-start)
          (while (and (< (point) adjacent-end)
                      (looking-at-p "[ \t]*$"))
            (forward-line 1))
          (setq adjacent-start (point))
          (goto-char adjacent-end)
          (when (and (bolp) (> (point) adjacent-start))
            (forward-line -1))
          (while (and (looking-at-p "[ \t]*$")
                      (> (point) adjacent-start))
            (forward-line -1))
          (setq adjacent-end (line-end-position))
          (when (or (>= adjacent-start adjacent-end)
                    (and (not up) (/= adjacent-start adjacent-candidate)))
            (user-error "Adjacent Markdown block is not a paragraph"))
          (dolist (bounds (list (cons current-start current-end)
                                (cons adjacent-start adjacent-end)))
            (goto-char (car bounds))
            (while (and (not invalid) (<= (point) (cdr bounds)))
              (when (or (markdown-heading-at-point)
                        (markdown-list-item-at-point-p)
                        (markdown-table-at-point-p)
                        (markdown/nonparagraph-block-p)
                        (seq-some #'markdown-text-property-at-point
                                  markdown/nonparagraph-properties)
                        (and (looking-at-p markdown-regex-declarative-metadata)
                             (markdown-metadata-line-p
                              (point) markdown-regex-declarative-metadata))
                        (and (looking-at-p markdown-regex-pandoc-metadata)
                             (markdown-metadata-line-p
                              (point) markdown-regex-pandoc-metadata)))
                (setq invalid t))
              (forward-line 1)))
          (when invalid
            (user-error "Not an ordinary Markdown paragraph"))
          (goto-char adjacent-start)
          (setq adjacent-heading
                (when (markdown-back-to-heading-over-code-block nil t)
                  (point)))
          (unless (equal current-heading adjacent-heading)
            (user-error "Adjacent Markdown paragraph is in another section")))))
     (t
      (user-error "Not in a Markdown buffer")))
    (let* ((first-start (if up adjacent-start current-start))
           (first-end (if up adjacent-end current-end))
           (second-start (if up current-start adjacent-start))
           (second-end (if up current-end adjacent-end))
           (adjacent-length (- adjacent-end adjacent-start))
           (separator-length (- second-start first-end))
           (point-offset (- (point) current-start))
           (selection-active (region-active-p))
           (mark-offset (and selection-active (- (mark) current-start))))
      (unless (and (<= (point-min) first-start)
                   (< first-start first-end)
                   (< first-end second-start)
                   (< second-start second-end)
                   (<= second-end (point-max))
                   (not (string-match-p
                         "[^ \t\n]"
                         (buffer-substring-no-properties
                          first-end second-start))))
        (user-error "Markdown paragraphs are not adjacent"))
      (when selection-active
        (unless (and (<= current-start (point))
                     (<= (point) current-end)
                     (<= current-start (mark))
                     (<= (mark) current-end))
          (user-error "Selection spans more than one Markdown paragraph")))
      (transpose-regions first-start first-end second-start second-end t)
      (goto-char (+ (if up
                          first-start
                        (+ first-start adjacent-length separator-length))
                    point-offset))
      (when selection-active
        (set-mark (+ (if up
                         first-start
                       (+ first-start adjacent-length separator-length))
                     mark-offset))
        (setq mark-active t
              deactivate-mark nil)))))

(defun markdown/move-up ()
  "Move the Markdown structure at point up."
  (interactive)
  (cond
   ((eq major-mode 'markdown-ts-mode)
    (let ((node (treesit-node-at (point) 'markdown)))
      (cond
       ((markdown-ts-at-table-p)
        (markdown-ts-table-move-row-up))
       ((and node (treesit-parent-until node "\\`list_item\\'" t))
        (markdown-ts-move-subtree-up))
       ((outline-on-heading-p)
        (markdown-ts-move-subtree-up))
       ((and node (treesit-parent-until node "\\`paragraph\\'" t))
        (markdown/paragraph/swap t))
       (t
        (user-error "Not at a movable Markdown structure")))))
   ((derived-mode-p 'markdown-mode)
    (cond
     ((markdown-table-at-point-p)
      (markdown-table-move-row-up))
     ((markdown-list-item-at-point-p)
      (markdown-move-up))
     ((markdown-heading-at-point)
      (markdown-move-up))
     (t
      (markdown/paragraph/swap t))))
   (t
    (user-error "Not in a Markdown buffer"))))

(defun markdown/move-down ()
  "Move the Markdown structure at point down."
  (interactive)
  (cond
   ((eq major-mode 'markdown-ts-mode)
    (let ((node (treesit-node-at (point) 'markdown)))
      (cond
       ((markdown-ts-at-table-p)
        (markdown-ts-table-move-row-down))
       ((and node (treesit-parent-until node "\\`list_item\\'" t))
        (markdown-ts-move-subtree-down))
       ((outline-on-heading-p)
        (markdown-ts-move-subtree-down))
       ((and node (treesit-parent-until node "\\`paragraph\\'" t))
        (markdown/paragraph/swap nil))
       (t
        (user-error "Not at a movable Markdown structure")))))
   ((derived-mode-p 'markdown-mode)
    (cond
     ((markdown-table-at-point-p)
      (markdown-table-move-row-down))
     ((markdown-list-item-at-point-p)
      (markdown-move-down))
     ((markdown-heading-at-point)
      (markdown-move-down))
     (t
      (markdown/paragraph/swap nil))))
   (t
    (user-error "Not in a Markdown buffer"))))

(defun markdown/promote ()
  "Promote the current Markdown heading or list item, or move a table column left."
  (interactive)
  (markdown/dispatch-structural-command #'markdown-ts-table-move-column-left
                                  #'markdown-ts-promote
                                  #'markdown-promote))

(defun markdown/demote ()
  "Demote the current Markdown heading or list item, or move a table column right."
  (interactive)
  (markdown/dispatch-structural-command #'markdown-ts-table-move-column-right
                                  #'markdown-ts-demote
                                  #'markdown-demote))

(defun markdown/cycle ()
  "Cycle the current Markdown heading or advance a table cell."
  (interactive)
  (cond
   ((eq major-mode 'markdown-ts-mode)
    (if (markdown-ts-at-table-p)
        (markdown-ts-table-next-cell)
      (outline-back-to-heading)
      (markdown-ts-outline-cycle)))
   ((derived-mode-p 'markdown-mode)
    (if (markdown-table-at-point-p)
        (markdown-table-forward-cell)
      (markdown-back-to-heading-over-code-block t)
      (markdown-cycle)))
   (t
    (user-error "Not in a Markdown buffer"))))

(defun markdown/cycle-buffer ()
  "Cycle Markdown buffer visibility or move to the previous table cell."
  (interactive)
  (cond
   ((eq major-mode 'markdown-ts-mode)
    (if (markdown-ts-at-table-p)
        (markdown-ts-table-previous-cell)
      (outline-cycle-buffer)))
   ((derived-mode-p 'markdown-mode)
    (if (markdown-table-at-point-p)
        (markdown-table-backward-cell)
      (markdown-shifttab)))
   (t
    (user-error "Not in a Markdown buffer"))))

(defun markdown/narrow-to-subtree ()
  "Narrow the current Markdown heading subtree."
  (interactive)
  (cond
   ((eq major-mode 'markdown-ts-mode)
    (outline-back-to-heading)
    (let ((beginning (point))
          (end (save-excursion
                 (outline-end-of-subtree)
                 (point))))
      (narrow-to-region beginning end)))
   ((derived-mode-p 'markdown-mode)
    (markdown-narrow-to-subtree))
   (t
    (user-error "Not in a Markdown buffer"))))

(defun markdown/table/align ()
  "Align the Markdown table at point."
  (interactive)
  (cond
   ((eq major-mode 'markdown-ts-mode)
    (if (markdown-ts-at-table-p)
        (markdown-ts-table-align-table)
      (user-error "Not at a Markdown table")))
   ((derived-mode-p 'markdown-mode)
    (if (markdown-table-at-point-p)
        (markdown-table-align)
      (user-error "Not at a Markdown table")))
   (t
    (user-error "Not in a Markdown buffer"))))

;; Preserve upstream table mutation directions: Tree-sitter uses M-S arrows;
;; classic Markdown uses C-c S arrows for its insert/delete row and column keys.
(defun markdown/install-structural-bindings ()
  "Install buffer-local Markdown structural bindings for Evil."
  (dolist (state '(normal visual))
    (evil-local-set-key state (kbd "M-h") #'markdown/promote)
    (evil-local-set-key state (kbd "M-j") #'markdown/move-down)
    (evil-local-set-key state (kbd "M-k") #'markdown/move-up)
    (evil-local-set-key state (kbd "M-l") #'markdown/demote)
    (evil-local-set-key state (kbd "TAB") #'markdown/cycle)
    (evil-local-set-key state (kbd "<tab>") #'markdown/cycle)
    (evil-local-set-key state (kbd "S-TAB") #'markdown/cycle-buffer)
    (evil-local-set-key state (kbd "<backtab>") #'markdown/cycle-buffer)
    (evil-local-set-key state (kbd "C-x n s") #'markdown/narrow-to-subtree)
    (evil-local-set-key state (kbd "SPC o m") #'markdown/table/align)
    (evil-local-set-key state (kbd "SPC o RET")
                        #'send/markdown-fenced-code-to-last-target)
    (evil-local-set-key state (kbd "SPC t b")
                        #'send/markdown-fenced-code-to-last-target)
    (evil-local-set-key state (kbd "SPC t B")
                        #'send/markdown-fenced-code)))

(add-to-list
 'auto-mode-alist
 `("\\.md\\'" .
   ,(lambda ()
      (if (treesit-ready-p '(markdown markdown-inline) t)
          (markdown-ts-mode)
        (if (string-equal (file-name-nondirectory buffer-file-name)
                          "README.md")
            (gfm-mode)
          (markdown-mode))))))

;; SECTION: Org
;; Built-in operations are org-agenda, org-capture, org-set-effort,
;; org-set-tags-command, org-table-recalculate-buffer-tables,
;; org-babel-execute-src-block, org-ctrl-c-ctrl-c, org-todo, org-open-at-point,
;; org-capture-finalize, and org-capture-kill.

(defun org/document/set-title (title)
  "Set the document TITLE in the current buffer."
  (interactive
   (progn
     (unless (derived-mode-p 'org-mode)
       (user-error "Visit an Org document first"))
     (list (note/validate-single-line
            (string-trim (read-string "Document title: " (org-get-title)))
            "document title"))))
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

(defun org/toggle-subtree-narrowing ()
  "Narrow to the current Org subtree, or widen the buffer."
  (interactive)
  (if (buffer-narrowed-p)
      (widen)
    (org-narrow-to-subtree)))

(defun org/return ()
  "Delete an empty Org item, create a sibling, or preserve native return."
  (interactive)
  (let ((item-start
         (and (not (save-excursion
                     (beginning-of-line)
                     (looking-at-p "[ \t]*$")))
              (org-in-item-p))))
    (if item-start
        (let ((item (org-element-lineage (org-element-context) '(item) t)))
          (if (and item
                   (not (org-element-property :contents-begin item))
                   (not (org-element-property :tag item)))
              (progn
                (goto-char item-start)
                (delete-region (line-beginning-position)
                               (line-beginning-position 2)))
            (let ((checkbox (save-excursion
                              (goto-char item-start)
                              (org-at-item-checkbox-p))))
              (org-insert-item checkbox))))
      (call-interactively #'org-return))))

(defcustom note/store/shared-directory
  (expand-file-name "~/morg/shared/")
  "Shared personal Org and Markdown store."
  :type 'directory)

(defcustom note/store/private-directory
  (expand-file-name "~/morg/private/")
  "Private Org and Markdown store."
  :type 'directory)

(defcustom org/life/file
  (expand-file-name "notes/irl/life.org" note/store/shared-directory)
  "Optional non-work Org file included in the agenda when it exists."
  :type 'file)

(defun note/store/directory (store)
  "Return STORE's note directory, accepting only shared or private."
  (pcase store
    ("shared" note/store/shared-directory)
    ("private" note/store/private-directory)
    (_ (user-error "Unknown note store: %s" store))))

(defun picker/note/store/read ()
  "Choose the store for an explicit cross-store command."
  (completing-read "Store: " '("shared" "private") nil t nil nil "shared"))

(defun note/store/resolve-for-file (file)
  "Return the general note store owning FILE."
  (when (and file (not (file-remote-p file)))
    (seq-find (lambda (store)
                (file-in-directory-p file (note/store/directory store)))
              '("shared" "private"))))

(defun note/store/resolve-current ()
  "Use the private store for a private file or private managed context."
  (let ((container (project/context/resolve t)))
    (if (or (equal (note/store/resolve-for-file buffer-file-name) "private")
            (and container (equal (car (project/resolve-paths container)) "private")))
        "private"
      "shared")))

(defun org/journal/file (&optional store time)
  "Return STORE's annual journal for TIME, defaulting to the current context."
  (expand-file-name
   (format-time-string "logs/%Y/journal.org" time)
   (note/store/directory (or store (note/store/resolve-current)))))

(defun org/journal/prepare-capture-file ()
  "Return the context's annual journal, creating its parent directory."
  (let ((file (org/journal/file)))
    (make-directory (file-name-directory file) t)
    file))

(defun org/reflections/prepare-capture-file ()
  "Return the context's annual reflections file, creating its directory."
  (let ((file (expand-file-name
               (format-time-string "logs/%Y/reflections.org")
               (note/store/directory (note/store/resolve-current)))))
    (make-directory (file-name-directory file) t)
    file))

(defun org/life/ensure-capture-file ()
  "Return the life capture file, creating its required headings when absent.

Existing files are preserved.  Unsaved visiting buffers and creation failures
stop capture before an existing destination can be overwritten."
  (unless (file-exists-p org/life/file)
    (let ((buffer (get-file-buffer org/life/file)))
      (when (and buffer (buffer-modified-p buffer))
        (user-error "Life capture file has unsaved contents"))
      (make-directory (file-name-directory org/life/file) t)
      (with-temp-buffer
        (insert "* Backlog\n** Inbox\n\n"
                "* Areas\n** Ideas\n** Writing Ideas\n"
                "** Startup Ideas\n** Research Ideas\n")
        (write-region (point-min) (point-max) org/life/file
                      nil 'silent nil 'excl))
      (when buffer
        (with-current-buffer buffer
          (revert-buffer t t)))))
  org/life/file)

(defun org/journal/open ()
  "Visit the existing journal for the current store and year."
  (interactive)
  (let ((file (org/journal/file)))
    (unless (file-regular-p file) (user-error "No journal at %s" file))
    (find-file file)))

(defun org/reflections/open ()
  "Visit the existing reflections file for the current store and year."
  (interactive)
  (let ((file (expand-file-name (format-time-string "logs/%Y/reflections.org")
                                (note/store/directory (note/store/resolve-current)))))
    (unless (file-regular-p file) (user-error "No reflections at %s" file))
    (find-file file)))

(defun org/life/open ()
  "Visit the existing life document."
  (interactive)
  (unless (file-regular-p org/life/file)
    (user-error "No life document at %s" org/life/file))
  (find-file org/life/file))

(require 'org-datetree)

(defun org/datetree/copy-subtree (&optional file cut)
  "Copy a subtree to the datetree selected by its timestamp.

The current time is used if the entry has no timestamp. If FILE
is nil, copy in the current file. If CUT is non-nil, move the subtree."
  (interactive "f")
  (let* ((datetree-date (or (org-entry-get nil "TIMESTAMP" t)
                            (org-read-date t nil "now")))
         (date (org-date-to-gregorian datetree-date)))
    (save-excursion
      (org-copy-subtree nil cut)
      (when file
        (find-file file))
      (org-datetree-find-date-create date)
      (org-narrow-to-subtree)
      (outline-show-subtree)
      (org-end-of-subtree t)
      (newline)
      (goto-char (point-max))
      (org-paste-subtree 4)
      (widen))))

(defun org/datetree/refile-subtree (&optional file)
  "Refile a subtree to the datetree selected by its timestamp.

The current time is used if the entry has no timestamp. If FILE
is nil, refile in the current file."
  (interactive "f")
  (org/datetree/copy-subtree file t))

(defun org/journal/refile-subtree ()
  "Refile the current Org subtree into the journal datetree."
  (interactive)
  (save-excursion
    (org/datetree/refile-subtree (org/journal/prepare-capture-file))))

(use-package org
  :config
  (keymap-set org-mode-map "RET" #'org/return)
  (evil-define-key '(normal visual insert) org-mode-map
    (kbd "C-c C-c") #'org-ctrl-c-ctrl-c
    (kbd "C-c C-t") #'org-todo
    (kbd "C-c C-o") #'org-open-at-point)
  (evil-define-key '(normal visual) org-mode-map
    (kbd "SPC o C") #'org/datetree/copy-subtree
    (kbd "SPC o D") #'org/datetree/refile-subtree
    (kbd "SPC o J") #'org/journal/refile-subtree
    (kbd "SPC o T") #'org/document/set-title)
  (setq org-odt-pixels-per-inch 192.0
        org-preview-latex-default-process 'dvisvgm
        org-format-latex-options
        '(:foreground default :background default :scale 2.5
          :html-foreground "Black" :html-background "Transparent"
          :html-scale 1.0
          :matchers ("begin" "$1" "$" "$$" "\\(" "\\[")))
  (setq org-todo-keywords
        '((sequence "PROJ(P!)" "TODO(t!)" "REVIEW(r!)" "POST(p!)" "DOING(d!)"
                    "BLOCKED(b!)" "|" "DONE(f!)" "CANCELED(c!@)")))
  (setq org-directory note/store/shared-directory)

  ; refiling
  (setq org-refile-targets '((nil :maxlevel . 9)))
  (setq org-outline-path-complete-in-steps nil)         ; Refile in a single go
  (setq org-refile-use-outline-path t)                  ; Show full paths for refiling

  (setq org-src-preserve-indentation t)
  (add-hook 'org-mode-hook (lambda () (electric-indent-mode -1)))

  (setq org-log-into-drawer t)
  (setq org-tags-column 0)

  (setq org-adapt-indentation nil)
  (setq org-confirm-babel-evaluate nil)
  (setq org-hierarchical-todo-statistics t)
  (org-babel-do-load-languages 'org-babel-load-languages
      '(
          (shell . t)
          (python . t)
          (emacs-lisp . t)
          (C . t)
      )
  )

  (defun org/todo/update-parent-from-children (n-done n-not-done)
    "Set parent to DONE if all children are done, TODO if none, DOING otherwise."
    (let (org-log-done)  ;; suppress change logging
        (org-todo
        (cond ((= n-not-done 0)     "DONE")
            ((= n-done 0)         "TODO")
            (t                    "DOING")))))

  (add-hook 'org-after-todo-statistics-hook #'org/todo/update-parent-from-children)

  ;; Optional: For checkbox-based lists, update parent state too
  (defun org/todo/update-parent-from-checkboxes ()
    "Update parent TODO based on checkbox progress cookie."
    (let ((state (org-get-todo-state)))
        (when state
        (save-excursion
            (org-back-to-heading t)
            (end-of-line)
            (when (re-search-backward
                "\\[\\([0-9]*%\\)\\]\\|\\[\\([0-9]*\\)/\\([0-9]*\\)\\]" (line-beginning-position) t)
            (let ((p1 (match-string 1))
                    (n (match-string 2))
                    (m (match-string 3)))
                (cond
                (p1
                (cond ((string= p1 "100%") (org-todo-if-needed "DONE"))
                        ((string= p1 "0%")   (org-todo-if-needed "TODO"))
                        (t                    (org-todo-if-needed "DOING"))))
                ((and n m)
                (cond ((string= n m)    (org-todo-if-needed "DONE"))
                        ((or (string= n "") (string= n "0")) (org-todo-if-needed "TODO"))
                        (t                (org-todo-if-needed "DOING")))))))))))

  (add-hook 'org-checkbox-statistics-hook #'org/todo/update-parent-from-checkboxes)

)

(use-package org-capture
  :config
  (add-hook 'org-capture-mode-hook #'evil-insert-state)
  (evil-define-key '(normal visual insert) org-capture-mode-map
    (kbd "C-c C-c") #'org-capture-finalize
    (kbd "C-c C-k") #'org-capture-kill)
  (setq org-capture-templates
        `(("r" "Reflections")
          ("rw" "Weekly Reflection" entry
           (file+datetree org/reflections/prepare-capture-file)
           (file ,(expand-file-name "templates/weekly.org" note/store/shared-directory))
           :empty-lines 1
           :tree-type week
           :clock-in t :clock-resume t
           ;; :after-finalize my/remove-datetree-day-heading
           )
          ("rm" "Monthly Reflection" entry
           (file+datetree org/reflections/prepare-capture-file)
           (file ,(expand-file-name "templates/monthly.org" note/store/shared-directory))
           :empty-lines 1
           :tree-type month
           :clock-in t :clock-resume t)

          ;; journal
          ("m" "Meeting" entry (file+datetree org/journal/prepare-capture-file)
           "* %T %? :meeting:work:" :empty-lines 1)
          ("l" "Log" entry (file+datetree org/journal/prepare-capture-file)
           "* %T %? :log:" :empty-lines 1)
          ("t" "Add Task" entry (file+datetree org/journal/prepare-capture-file)
           "* TODO %? \n:LOGBOOK:\n- State \"TODO\" from  %U\n:END:" :empty-lines 1)
          ("T" "Add Project Task" entry (function task/capture-target)
           "* TODO %?" :empty-lines 1)
          ("j" "Journal Entry" entry (file+datetree org/journal/prepare-capture-file)
           "* %t :journal:\n%?" :empty-lines 1)

          ;; life
          ("b" "Task: Backlog" entry (file+olp org/life/ensure-capture-file "Backlog" "Inbox")
           "* TODO %? :backlog:\n:LOGBOOK:\n- State \"TODO\" from  %U\n:END:" :empty-lines 1)
          ("n" "Note" entry (file+olp org/life/ensure-capture-file "Backlog" "Inbox")
           "* %T %? :note:" :empty-lines 1)

          ("i" "Idea" entry (file+olp org/life/ensure-capture-file "Areas" "Ideas")
           "* %? :inbox:idea:\nAdded: %U" :empty-lines 1)
          ("w" "Writing Idea" entry (file+olp org/life/ensure-capture-file "Areas" "Writing Ideas")
           "* %? :writing:idea:\nAdded: %U" :empty-lines 1)
          ("s" "Startup Idea" entry (file+olp org/life/ensure-capture-file "Areas" "Startup Ideas")
           "* %? :startup:idea:\nAdded: %U" :empty-lines 1)
          ("R" "Research Idea" entry (file+olp org/life/ensure-capture-file "Areas" "Research Ideas")
           "* %? :research:idea:\nAdded: %U" :empty-lines 1))))

(require 'org-tempo)

(use-package org-fragtog
  :ensure t
  :hook (org-mode . org-fragtog-mode))

(use-package evil-org
  :ensure t
  :after org
  :config
  (add-hook 'org-mode-hook #'evil-org-mode)
  (add-hook 'evil-org-mode-hook
            (lambda ()
              (evil-org-set-key-theme)))
  (require 'evil-org-agenda)
  (evil-org-agenda-set-keys))

(use-package ob-async
  :ensure t
  :init
  (setq ob-async-inject-variables "\\borg-babel.+")
  (add-hook 'ob-async-pre-execute-src-block-hook
            (lambda ()
              ;; Configure TRAMP in the asynchronous Emacs process.
              (setq tramp-completion-reread-directory-timeout nil
                    tramp-default-method "sshx"
                    tramp-use-connection-share nil))))

;; SECTION: Roam

(defun note/validate-single-line (text description)
  "Return TEXT trimmed when it is a nonempty single line for DESCRIPTION."
  (unless (and (stringp text)
               (not (string-empty-p (string-trim text)))
               (not (string-match-p "[\r\n]" text)))
    (user-error "%s must be one nonempty line" description))
  (string-trim text))

(defun note/validate-path-component (project-key)
  "Return PROJECT-KEY when it is a safe single path component.

Signal `user-error' before composing any project storage path otherwise."
  (let ((project-key (note/validate-single-line project-key "Project key")))
    (unless (and
               (not (file-name-absolute-p project-key))
               (not (string-prefix-p "~" project-key))
               (not (member project-key '("." "..")))
               (not (string-match-p "[\\\\/]" project-key)))
      (user-error "Project key must be one nonempty directory component"))
    project-key))

(defun note/roam/activate-store (store)
  "Activate STORE's separately scoped Org-roam directory and database.

Private indexing is limited to projects because the private store also
contains legacy imports.  An unfinished capture must be finalized first."
  (interactive (list (picker/note/store/read)))
  (require 'org-roam)
  (let ((directory (if (equal store "private")
                       (expand-file-name "projects/" (note/store/directory store))
                     (note/store/directory store)))
        (database (expand-file-name (format "org-roam-%s.db" store)
                                    user-emacs-directory))
        (exclusions (if (equal store "private")
                        (list org-attach-id-dir "\\`imported/")
                      (list org-attach-id-dir))))
    (unless (file-directory-p directory)
      (user-error "Note store directory does not exist: %s" directory))
    (unless (and (equal org-roam-directory directory)
                 (equal org-roam-db-location database)
                 (equal org-roam-file-exclude-regexp exclusions))
      (when (seq-some (lambda (buffer)
                       (buffer-local-value 'org-capture-mode buffer))
                     (buffer-list))
        (user-error "Finish the active Org capture before switching note stores"))
      (when org-roam-db-autosync-mode
        (org-roam-db-autosync-mode -1))
      (setq org-roam-directory directory
            org-roam-db-location database
            org-roam-file-exclude-regexp exclusions))
    (if org-roam-db-autosync-mode
        (org-roam-db-sync)
      (org-roam-db-autosync-mode 1))))

(defun note/roam/update-saved-note ()
  "Update a saved note only in the currently selected Org-roam store."
  (when (and (bound-and-true-p org-roam-db-autosync-mode)
             (buffer-file-name)
             (org-roam-file-p (buffer-file-name)))
    (org-roam-db-update-file)))

(defun picker/roam/read (store &optional allow-new)
  "Select an exact Org-roam node from STORE."
  (let ((build
         (lambda ()
           (note/roam/activate-store store)
           (let* ((nodes (org-roam-node-list))
                  (titles (seq-group-by #'org-roam-node-title nodes)))
             (mapcar
              (lambda (node)
                (let ((file (org-roam-node-file node))
                      (title (org-roam-node-title node)))
                  (cons (if (cddr (assoc title titles))
                            (format "%s  [%s:%d]" title
                                    (file-relative-name file org-roam-directory)
                                    (org-roam-node-point node))
                          title)
                        (vector store file (org-roam-node-id node)
                                (org-roam-node-level node)))))
              nodes)))))
    (picker/read-source 'roam/node "Node: " build allow-new)))

(defun note/roam/require-node (target)
  "Resolve TARGET by exact store, file, ID, and file/heading kind."
  (pcase-let ((`[,store ,file ,id ,level] target))
    (unless (and store (equal store (note/store/resolve-for-file file))
                 (file-regular-p file) (not (file-symlink-p file)))
      (user-error "Node file is no longer in its original store: %s" file))
    (let ((position (org-id-find-id-in-file id file t)))
      (unless (and position
                   (verify-visited-file-modtime (marker-buffer position))
                   (org-with-point-at position
                     (eq (zerop level) (org-before-first-heading-p))))
        (user-error "Org node %s changed. Refresh the list with g r" id))
      position)))

(defun note/roam/edit (&optional targets)
  "Visit the existing file or heading of each selected Org-roam node."
  (interactive)
  (dolist (position (mapcar #'note/roam/require-node
                            (collect/resolve-targets
                             (or targets (list (picker/roam/read (picker/note/store/read)))))))
    (funcall (if current-prefix-arg #'switch-to-buffer-other-window #'switch-to-buffer)
             (marker-buffer position))
    (widen)
    (goto-char position)
    (unless (org-before-first-heading-p)
      (org-fold-show-context 'org-goto))))

(defun picker/roam/shared/list ()
  "Find a shared Org-roam node, capturing new titles into the shared inbox."
  (interactive)
  (let ((selection (picker/roam/read "shared" t)))
    (if (stringp selection)
        (note/roam/capture-note selection (expand-file-name "inbox/" note/store/shared-directory))
      (note/roam/edit (list selection)))))

(defun picker/roam/list ()
  "Choose a store and find one of its Org-roam notes."
  (interactive)
  (let ((store (picker/note/store/read)))
    (if (equal store "shared")
        (picker/roam/shared/list)
      (note/roam/edit (list (picker/roam/read store))))))

(defun note/roam/insert-link ()
  "Insert a node link from the current note store."
  (interactive)
  (let ((store (note/store/resolve-current)))
    (note/roam/activate-store store)
    (if (equal store "shared")
        (org-roam-node-insert)
      (let ((node (org-roam-node-read nil nil nil t)))
        (org-insert-link nil (concat "id:" (org-roam-node-id node))
                         (org-roam-node-title node))))))

(defun note/roam/capture-note (title directory)
  "Capture TITLE as a new semantic filename in the active store's DIRECTORY.

Existing files and unsaved buffers at the destination are never reused."
  (let* ((title (note/validate-single-line title "Note title"))
         (node (org-roam-node-create :title title))
         (slug (note/validate-path-component (org-roam-node-slug node)))
         (file (expand-file-name (concat slug ".org") directory))
         (buffer (get-file-buffer file)))
    (when (or (file-exists-p file) (file-symlink-p file)
              (and buffer (buffer-modified-p buffer)))
      (user-error "Note destination already exists: %s" file))
    (make-directory directory t)
    (org-roam-capture-
     :node node
     :templates `(("n" "note" plain "%?"
                   :target (file+head ,(file-relative-name file org-roam-directory)
                                      "#+title: ${title}\n")
                   :unnarrowed t))
     :props '(:finalize find-file))))

(defun note/inbox/create ()
  "Create a shared inbox note without a timestamp in its filename."
  (interactive)
  (let ((title (read-string "Note title: ")))
    (note/roam/activate-store "shared")
    (note/roam/capture-note title (expand-file-name "inbox/" note/store/shared-directory))))

(defun note/roam/create ()
  "Capture a new note in the selected store."
  (interactive)
  (let* ((store (picker/note/store/read))
         (title (read-string "Note title: ")))
    (note/roam/activate-store store)
    (note/roam/capture-note title (expand-file-name "inbox/" org-roam-directory))))

(defun note/roam/copy-identifier (&optional targets)
  "Copy IDs or selected existing fields for Org-roam TARGETS."
  (interactive)
  (let ((field (collect/read-copy-field nil "Copy node field: "
                                        '("ID" "Title" "Path" "Heading" "Link") "ID")))
    (unless targets
      (unless (and (derived-mode-p 'org-mode) buffer-file-name)
        (user-error "Visit an Org-roam node first"))
      (org-with-wide-buffer
       (let* ((level (or (org-current-level) 0))
              (id (org-entry-get nil "ID")))
         (unless id (user-error "This node has no existing Org ID"))
         (setq targets (list (vector (note/store/resolve-for-file buffer-file-name)
                                     buffer-file-name id level))))))
    (collect/copy-strings
     (mapcar (lambda (target)
               (let* ((position (note/roam/require-node target))
                      (id (aref target 2))
                      (level (aref target 3)))
                 (org-with-point-at position
                   (pcase field
                     ("ID" id)
                     ("Link" (concat "id:" id))
                     ("Path" buffer-file-name)
                     ("Title" (if (> level 0)
                                  (org-get-heading t t t t)
                                (cadr (assoc "TITLE" (org-collect-keywords '("TITLE"))))))
                     ("Heading" (when (> level 0)
                                  (format "%s:%d:%s" buffer-file-name (line-number-at-pos)
                                          (string-join (org-get-outline-path t) " / "))))))))
             (collect/resolve-targets targets)))))

(defun note/roam/delete (&optional targets)
  "Delete the selected file nodes or heading subtrees after review."
  (interactive)
  (let* ((entries (delete-dups
                   (collect/resolve-targets
                    (or targets (list (picker/roam/read (picker/note/store/read)))))))
         (plans
          (mapcar (lambda (target)
                    (let ((position (note/roam/require-node target)))
                      (org-with-point-at position
                        (when (or (buffer-modified-p)
                                  (member (file-name-nondirectory buffer-file-name)
                                          '("index.org" "project.org"))
                                  (project/resolve-location buffer-file-name))
                          (user-error "Save or use the managed operation for %s" buffer-file-name))
                        (list target position (if (zerop (aref target 3))
                                                  (point-max)
                                                (org-end-of-subtree t t))))))
                  entries)))
    (setq plans
          (seq-remove
           (lambda (plan)
             (pcase-let ((`(,_ ,position ,_) plan))
               (seq-some (lambda (other)
                           (let ((start (nth 1 other)))
                             (and (eq (marker-buffer start) (marker-buffer position))
                                  (< start position (nth 2 other)))))
                         plans)))
           plans))
    (when (seq-some (lambda (buffer) (buffer-local-value 'org-capture-mode buffer))
                    (buffer-list))
      (user-error "Finish the active Org capture before deleting nodes"))
    (when (org/selection/confirm
           (format "Delete %d node(s)? " (length plans))
           (mapcar (lambda (plan) (format "%s  id:%s" (aref (car plan) 1)
                                          (aref (car plan) 2))) plans))
      (dolist (plan plans)
        (pcase-let* ((`[,store ,file ,_ ,level] (car plan))
                     (position (note/roam/require-node (car plan))))
          (when (buffer-modified-p (marker-buffer position))
            (user-error "Save %s before deleting nodes" file))
          (note/roam/activate-store store)
          (if (zerop level)
              (progn
                (delete-file file t)
                (kill-buffer (marker-buffer position))
                (org-roam-db-clear-file file))
            (org-with-point-at position
              (delete-region (point) (save-excursion (org-end-of-subtree t t)))
              (save-buffer)
              (org-roam-db-update-file file)))
          (org-id-update-id-locations (list file) t))))))

(defun note/refile (&optional targets)
  "Move the current Org note to a category or project while preserving IDs.

Require a saved, ordinary Org file and reject destination collisions."
  (interactive)
  (when (seq-some (lambda (buffer) (buffer-local-value 'org-capture-mode buffer))
                  (buffer-list))
    (user-error "Finish the active Org capture before moving notes"))
  (if targets
      (let ((sources
             (mapcar (lambda (target)
                       (unless (zerop (aref target 3))
                         (user-error "Refile requires a file node"))
                       (marker-buffer (note/roam/require-node target)))
                     (delete-dups (collect/resolve-targets targets)))))
        (dolist (buffer sources)
          (with-current-buffer buffer (note/refile))))
    (let* ((source (buffer-file-name))
         (source-store (note/store/resolve-for-file source)))
    (unless (and (derived-mode-p 'org-mode) source-store
                 (file-regular-p source) (not (file-symlink-p source)))
      (user-error "Visit an ordinary Org note in a note store first"))
    (when (member (file-name-nondirectory source) '("index.org" "project.org"))
      (user-error "Move descriptive notes, not managed project indexes"))
    (when (buffer-modified-p)
      (user-error "Save the note before moving it"))
    (let* ((store (picker/note/store/read))
           (kind (if (equal store "private") "project"
                   (completing-read "Destination type: " '("project" "category") nil t)))
           (directory
            (if (equal kind "project")
                (let* ((root (expand-file-name "projects/" (note/store/directory store)))
                       (projects (seq-filter
                                  (lambda (name)
                                    (and (file-directory-p (expand-file-name (concat "./" name) root))
                                         (not (and (equal store "private") (equal name "imported")))))
                                  (directory-files root nil directory-files-no-dot-files-regexp)))
                       (project (expand-file-name
                                 (concat "./" (completing-read "Project: " projects nil t)) root)))
                  (project/path/require-real-directory project)
                  (unless (project/path/under-truename-p project (note/store/directory store))
                    (user-error "Project is outside the selected note store: %s" project))
                  (if (file-exists-p (expand-file-name "project.org" project))
                      (let ((notes (expand-file-name "notes" project)))
                        (when (project/path/entry-exists-p notes)
                          (project/path/require-real-directory notes))
                        notes)
                    project))
              (let* ((root (expand-file-name "notes/" note/store/shared-directory))
                     (choices (when (file-directory-p root)
                                (seq-filter
                                 (lambda (name) (file-directory-p (expand-file-name name root)))
                                 (directory-files root nil directory-files-no-dot-files-regexp))))
                     (category (note/validate-path-component
                                (completing-read "Category: " choices nil nil))))
                (expand-file-name (file-name-as-directory category) root))))
           (destination (expand-file-name (file-name-nondirectory source) directory))
           (buffer (get-file-buffer destination)))
      (unless (project/path/under-truename-p destination (note/store/directory store))
        (user-error "Note destination is outside the selected store: %s" destination))
      (when (or (file-exists-p destination) (file-symlink-p destination)
                (and buffer (buffer-modified-p buffer)))
        (user-error "Note destination already exists: %s" destination))
      (make-directory directory t)
      (note/roam/activate-store source-store)
      (rename-file source destination nil)
      (set-visited-file-name destination t)
      (org-roam-db-sync)
      (unless (equal source-store store)
        (note/roam/activate-store store))
      (org-id-update-id-locations (list destination) t)
      (message "Moved note to %s" destination)))))

(defvar-keymap note/roam/actions-map
  "o" #'note/roam/edit
  "e" #'note/roam/edit
  "d" #'note/roam/delete
  "m" #'note/refile
  "w" #'note/roam/copy-identifier)

(collect/register-actions 'roam/node 'note/roam/actions-map
                          #'note/roam/edit #'note/roam/delete
                          #'note/refile #'note/roam/copy-identifier)

(use-package org-roam
  :ensure t
  :commands (org-roam-node-find org-roam-node-insert org-roam-db-autosync-mode)
  :init
  (add-hook 'org-mode-hook
            (lambda ()
              (add-hook 'after-save-hook #'note/roam/update-saved-note nil t)))
  (when (file-directory-p note/store/shared-directory)
    (add-hook 'after-init-hook #'org-roam-db-autosync-mode))
  :custom
  (org-roam-directory note/store/shared-directory)
  (org-roam-capture-templates
   '(("d" "shared inbox" plain "%?"
      :target (file+head "inbox/${slug}.org"
                         "#+title: ${title}\n")
      :unnarrowed t)))
  (org-roam-db-location (expand-file-name "org-roam-shared.db" user-emacs-directory))
  (org-roam-extract-new-file-path "inbox/${slug}.org")
  (org-roam-display-template
   (concat "${title:*} " (propertize "${tags:*}" 'face 'org-tag)))
  :config
  (cl-defmethod org-roam-node-slug :around ((node org-roam-node))
    (replace-regexp-in-string "_" "-" (cl-call-next-method))))

;; SECTION: Citations
;; Org Ref provides org-ref-insert-cite-link (o b),
;; org-ref-open-pdf-at-point (o p), and org-ref-open-url-at-point (o u).
;; gscholar-bibtex (o S) looks up bibliographic data.

(use-package org-ref
  :ensure t
  :commands (org-ref-insert-cite-link
             org-ref-open-pdf-at-point
             org-ref-open-url-at-point))
(use-package org-roam-bibtex
  :ensure t
  :after org-roam
  :commands org-roam-bibtex-mode
  :hook (org-roam-mode . org-roam-bibtex-mode)
  :config (require 'org-ref)
  :custom
  (orb-preformat-keywords
   '(("citekey" . "=key=")
     "title"
     "url"
     "author-or-editor-abbrev"
     "abstract"
     "author-or-editor"
     "keywords")))

(use-package gscholar-bibtex
  :ensure t
  :commands gscholar-bibtex)

(defun citation/copy-identifier (&optional targets)
  "Copy existing citekeys or fields from the bibliography."
  (interactive)
  (let ((field (collect/read-copy-field nil "Copy citation field: "
                                        '("citekey" "doi" "url") "citekey")))
    (unless targets
      (when (file-remote-p default-directory)
        (user-error "Citation copy requires a local bibliography"))
      (require 'bibtex)
      (setq targets
            (if (derived-mode-p 'bibtex-mode)
                (list (save-excursion
                        (bibtex-beginning-of-entry)
                        (vector buffer-file-name (cdr (assoc "=key=" (bibtex-parse-entry))))))
              (require 'org-ref)
              (let* ((key (when (derived-mode-p 'org-mode)
                            (save-excursion
                              (or (org-element-property
                                   :key (org-element-lineage (org-element-context)
                                                            'citation-reference t))
                                  (org-ref-get-bibtex-key-under-cursor)))))
                     (files (mapcar #'expand-file-name (org-ref-find-bibliography)))
                     (build
                      (lambda ()
                        (cl-loop for file in files
                                 unless (file-remote-p file)
                                 append
                                 (with-temp-buffer
                                   (insert-file-contents file)
                                   (bibtex-mode)
                                   (let (rows)
                                     (bibtex-map-entries
                                      (lambda (key _start _end)
                                        (push (cons (format "%s [%s]" key (abbreviate-file-name file))
                                                    (vector file key))
                                              rows)))
                                     (nreverse rows))))))
                     (rows (funcall build))
                     (matches (and key (seq-filter (lambda (row) (equal (aref (cdr row) 1) key))
                                                  rows))))
                (list (or (and (length= matches 1) (cdar matches))
                          (picker/read-target 'citation/record "Citation: " (or matches rows)
                                              build)))))))
    (collect/copy-strings
     (mapcar (lambda (target)
               (pcase-let ((`[,file ,key] target))
                 (unless (and key file (not (file-remote-p file)))
                   (user-error "No existing local citation at point"))
                 (with-temp-buffer
                   (if-let* ((source (get-file-buffer file)))
                       (insert-buffer-substring source)
                     (insert-file-contents file))
                   (bibtex-mode)
                   (unless (bibtex-search-entry key)
                     (user-error "Citation is no longer present: %s" key))
                   (if (equal field "citekey")
                       key
                     (cdr (assoc-string field (bibtex-parse-entry t) t))))))
             (collect/resolve-targets targets)))))

(defvar-keymap citation/actions-map
  "RET" #'citation/copy-identifier
  "w" #'citation/copy-identifier)

(collect/register-actions 'citation/record 'citation/actions-map #'citation/copy-identifier)

;; SECTION: Terminals
;; Ghostel redraw uses ghostel-force-redraw (s-r). Ghostel input forwards
;; S-<left> via ghostel--send-event. The leader exposes term-sessions-history
;; (q h) and term-sessions-store-org-link (q o) for the current zmx session.

(use-package ghostel
  :preface
  (config/package/install-pinned
   'ghostel '(:url "https://github.com/dakra/ghostel.git")
   "94eace59046c275d6c8f3c065489f6bbdb4f037b")
  :commands ghostel-project
  :catch nil
  :init
  (autoload 'ghostel-recompile "ghostel-compile" nil t)
  (setq ghostel-module-directory
        (expand-file-name "ghostel/" user-emacs-directory)
        ghostel-module-auto-install nil)
  (require 'ghostel-module-install)
  (let* ((module (expand-file-name
                  (concat "ghostel-module" module-file-suffix)
                  ghostel-module-directory))
         (version (ghostel--read-module-sidecar-version ghostel-module-directory)))
    (unless (and (file-exists-p module)
                 version
                 (not (version< version ghostel--minimum-module-version)))
      (unless (ghostel--download-module ghostel-module-directory)
        (error "Failed to provision Ghostel native module >= %s"
               ghostel--minimum-module-version))))
  (setopt ghostel-initial-input-mode 'char
          ghostel-readonly-fast-exit nil)
  :config
  (keymap-set ghostel-mode-map "s-r" #'ghostel-force-redraw)
  (keymap-set ghostel-char-mode-map "s-r" #'ghostel-force-redraw)
  (add-hook 'ghostel-exit-functions #'term/ghostel/close-pane-on-exit))

(defun term/ghostel/close-pane-on-exit (buffer _event)
  "Dismiss windows showing exited terminal BUFFER when another pane remains."
  (when (buffer-live-p buffer)
    (with-current-buffer buffer
      (when (or (eq (alist-get 'kind ghostel-identity) 'term)
                (bound-and-true-p term-sessions-current-terminal-p))
        (dolist (window (get-buffer-window-list buffer nil t))
          (when (and (window-live-p window)
                     (> (length (window-list (window-frame window) 'no-minibuf)) 1))
            (quit-window nil window)))))))

(defvar term/ghostel/command-mode-map (make-sparse-keymap)
  "Emacs command map used while a Ghostel terminal remains live.")

(defun term/ghostel/enter-command-input ()
  "Enter Ghostel command input with Evil normal state."
  (interactive)
  (ghostel-emacs-mode)
  (use-local-map term/ghostel/command-mode-map)
  (evil-normal-state))

(defun term/ghostel/resume-input ()
  "Return to the live terminal cursor and resume input."
  (interactive)
  (ghostel-char-mode)
  (evil-insert-state)
  (ghostel-force-redraw)
  (ghostel--anchor-window nil t))

(defvar leader/map nil
  "Leader map shared by Evil normal and visual states.")

(defvar window/editor-map nil
  "Window prefix map for Evil Normal and Visual states.")

(defvar window/terminal-map nil
  "Window prefix map for terminal input in Evil Insert state.")

;; Ghostel and the global bindings use the same maps on startup and reload.
(setq leader/map (make-sparse-keymap)
      window/editor-map (make-sparse-keymap)
      window/terminal-map (make-sparse-keymap))

(use-package evil-ghostel
  :preface
  (config/package/install-pinned
   'evil-ghostel '(:url "https://github.com/dakra/ghostel.git"
                 :lisp-dir "extensions/evil-ghostel")
   "94eace59046c275d6c8f3c065489f6bbdb4f037b")
  :after (ghostel evil)
  :init
  (setopt evil-ghostel-initial-state 'insert
          evil-ghostel-escape 'terminal)
  ;; Terminal input uses Ghostel char mode so control keys go directly to the
  ;; PTY.  C-b remains the deliberate tmux-style prefix exception, with C-b C-b
  ;; sending literal Ctrl-B.  M-x selects an Emacs command in either mode.
  ;; Command+: and Command+Escape enter Ghostel Emacs mode and Evil normal
  ;; state, where C-c, C-x, C-h, C-b, and M-SPC belong to Emacs.
  ;; Command+Escape or an insert-like key returns to char mode.
  :hook (ghostel-mode . evil-ghostel-mode)
  :config
  (defun term/ghostel/evil/enter-insert-when-cursor-ready (original)
    "Run ORIGINAL after Ghostel has published its cursor position."
    (when ghostel--cursor-pos
      (funcall original)))
  (advice-remove 'evil-ghostel--insert-state-entry
                 #'term/ghostel/evil/enter-insert-when-cursor-ready)
  (advice-add 'evil-ghostel--insert-state-entry :around
              #'term/ghostel/evil/enter-insert-when-cursor-ready)
  (set-keymap-parent term/ghostel/command-mode-map
                     (copy-keymap ghostel-readonly-mode-map))
  (keymap-set term/ghostel/command-mode-map "C-c"
              (keymap-lookup (current-global-map) "C-c"))
  (dolist (key '("i" "a" "I" "A" "o" "RET" "<return>" "s-<escape>"))
    (keymap-set term/ghostel/command-mode-map key
                #'term/ghostel/resume-input))
  (keymap-set ghostel-char-mode-map "s-<escape>"
              #'term/ghostel/enter-command-input)
  (keymap-set ghostel-char-mode-map "s-:" #'term/ghostel/enter-command-input)
  (keymap-set ghostel-char-mode-map "M-x" #'picker/command/list)
  (dolist (map (list ghostel-semi-char-mode-map ghostel-char-mode-map))
    (keymap-set map "s-j" #'term/zmx/toggle-for-directory)
    (keymap-set map "s-J" #'term/ghostel/toggle-for-project-tab)
    (keymap-set map "s-a" #'ai/codex/open))
  (evil-define-key 'insert evil-ghostel-mode-map
    (kbd "s-<escape>") #'term/ghostel/enter-command-input
    (kbd "s-:") #'term/ghostel/enter-command-input
    (kbd "M-x") #'picker/command/list
    (kbd "S-<left>") #'ghostel--send-event)
  (evil-define-key 'normal evil-ghostel-mode-map
    (kbd "i") #'term/ghostel/resume-input
    (kbd "a") #'term/ghostel/resume-input
    (kbd "I") #'term/ghostel/resume-input
    (kbd "A") #'term/ghostel/resume-input
    (kbd "o") #'term/ghostel/resume-input
    (kbd "RET") #'term/ghostel/resume-input
    (kbd "<return>") #'term/ghostel/resume-input)
  (evil-define-key* 'normal evil-ghostel-mode-map
    (kbd "C-c") (keymap-lookup (current-global-map) "C-c")
    (kbd "C-x") (keymap-lookup (current-global-map) "C-x")
    (kbd "C-h") (keymap-lookup (current-global-map) "C-h")
    (kbd "M-x") #'picker/command/list)
  (keymap-set ghostel-char-mode-map "C-b" window/terminal-map)
  (keymap-set term/ghostel/command-mode-map "C-b" window/editor-map)
  (keymap-set term/ghostel/command-mode-map "M-SPC" leader/map)
  (evil-define-key* 'insert evil-ghostel-mode-map
    (kbd "C-b") window/terminal-map
    (kbd "M-SPC") leader/map)
  (evil-define-key* 'normal evil-ghostel-mode-map
    (kbd "C-b") window/editor-map
    (kbd "M-SPC") leader/map))

(defvar ghostel-compile-buffer-name)
(use-package term-sessions
  :preface
  (config/package/install-pinned
   'term-sessions '(:url "https://github.com/ArthurHeymans/emacs-term-sessions.git")
   "0815dbea006128df1d61e9d29e5a8ada53b349c1")
  :defer t
  :init (setq term-sessions-preferred-frontend 'ghostel))

(defun picker/term/zmx/list ()
  "Select an existing zmx session from the available backend routes."
  (interactive)
  (term/zmx/open (picker/term/zmx/read "Open zmx session: " t)))

(declare-function ghostel-buffer-list "ghostel")
(declare-function ghostel-create "ghostel" (name action))
(declare-function ghostel-paste-string "ghostel" (text))
(declare-function ghostel-send-key "ghostel" (key &optional modifier))
(declare-function term-sessions-open "term-sessions-frontends" (entry &optional command))
(declare-function term-sessions-send "term-sessions-zmx" (name text))

(defun picker/term/zmx/read (prompt &optional require-existing directories)
  "Read a zmx session entry with PROMPT.

When REQUIRE-EXISTING is non-nil, reject names that are not running sessions.
DIRECTORIES limits discovery to the given backend routes."
  (let* ((build (term/zmx/collect-source (or directories (term/zmx/list-directories)) nil))
         (selection (picker/read-source 'term/zmx-session prompt build
                                        (not require-existing) 'term-sessions-name-history)))
    (if (stringp selection)
        (list :name (substring-no-properties selection) :directory default-directory)
      selection)))

(defconst window/right-split-action
  '((display-buffer-in-direction)
    (direction . right)
    (window-width . 0.5))
  "Display action for equal-width right-hand splits.")

(defconst window/below-split-action
  '((display-buffer-in-direction)
    (direction . below)
    (window-height . 0.5))
  "Display action for equal-height below splits.")

(defun term/ghostel/target-live-p (target)
  "Return non-nil when TARGET retains its live Ghostel buffer and process pair."
  (let ((buffer (plist-get target :buffer))
        (process (plist-get target :process)))
    (and (buffer-live-p buffer)
         (with-current-buffer buffer (derived-mode-p 'ghostel-mode))
         (eq process (get-buffer-process buffer))
         (process-live-p process))))

(defun term/zmx/require-entry (entry)
  "Require ENTRY to name an active session on its captured backend."
  (require 'term-sessions-zmx)
  (let ((default-directory (term-sessions--entry-directory entry))
        (name (term-sessions--entry-name entry)))
    (unless (term-sessions--active-p name)
      (user-error "zmx session %s is no longer active at %s" name default-directory))
    entry))

(defun term/zmx/targets (targets)
  "Decode typed TARGETS or accept explicit zmx entry plists."
  (collect/resolve-targets (if (keywordp (car-safe targets)) (list targets) targets)))

(defun term/zmx/list-directories ()
  "Capture the backend routes used by the native zmx table."
  (require 'term-sessions-list)
  (let ((session-directories (term-sessions-list--session-buffer-directories)))
    (mapc #'term-sessions-list--clear-remote-failure session-directories)
    (term-sessions-list--delete-duplicate-directories
     (append (list (term-sessions-list--local-directory))
             session-directories
             (term-sessions-list--open-remote-directories)))))

(defun term/zmx/label (entry &optional raw resolve-launch)
  "Return the display label for zmx ENTRY, based on its name when RAW.
With RESOLVE-LAUNCH, query a generated session whose launch metadata is missing."
  (let* ((name (term-sessions--entry-name entry))
         (directory (term-sessions--entry-directory entry))
         (shell-project
          (and (not raw)
               (let ((case-fold-search nil))
                 (when (string-match "\\`setup-[0-9a-f]\\{12\\}--\\([A-Za-z0-9_.-]+\\)\\'" name)
                   (match-string 1 name)))))
         (role
          (unless raw
            (let ((case-fold-search nil))
              (cond
               ((string-match-p "\\`codex-[0-9a-f]\\{12\\}\\'" name) "codex")
               ((string-match-p "\\`.+--[0-9a-f]\\{8\\}--z-.+-1\\'" name) "shell")
               ((string-match "\\`emacs-.+-[0-9]\\{8\\}-[0-9]\\{6\\}-[0-9]+-\\([0-9]+\\)\\'" name)
                (concat "split#" (match-string 1 name)))))))
         (session
          (or (plist-get entry :session)
              (when (and role resolve-launch)
                (let ((default-directory directory)
                      (term-sessions-zmx-enrich-process-info nil))
                  (condition-case nil
                      (seq-find (lambda (session) (equal (plist-get session :name) name))
                                (term-sessions--zmx-list-sessions))
                    ((user-error file-error) nil))))))
         (host (file-remote-p directory 'host))
         (launch (if session
                     (plist-get session :start_dir)
                   (or (term-sessions--string-or-nil (plist-get entry :cwd))
                       directory)))
         (path (and launch (or (file-remote-p launch 'localname) launch)))
         (checkout
          (when (and role path (file-name-absolute-p path)
                     (not (string-prefix-p "~" path)))
            (let* ((path (directory-file-name path))
                   (location (unless host (project/resolve-location path)))
                   (project (car location))
                   (worktree (cadr location))
                   (parts (split-string path "/" t)))
              (if (and project worktree)
                  (list (file-name-nondirectory (directory-file-name project))
                        (file-name-nondirectory (directory-file-name worktree)))
                (or (last parts 2) '("root")))))))
    (concat (cond
             (shell-project (concat shell-project ".shell"))
             (checkout
              (concat (mapconcat (lambda (part)
                                   (replace-regexp-in-string "[^A-Za-z0-9_.-]+" "-" part))
                                 checkout "/")
                      "." role))
             (t name))
            (when host (concat "@" host)))))

(defun term/zmx/rows (rows)
  "Turn labeled tabulated ROWS into typed session picker candidates."
  (mapcar (lambda (row) (cons (aref (cadr row) 0) (car row))) rows))

(defun term/zmx/filter-labeled-rows (filter rows)
  "Apply FILTER after assigning distinct display labels to session ROWS."
  ;; Remote table queries can finish in a different order from picker queries.
  (let* ((labeled-rows (mapcar (lambda (row) (list (car row) (copy-sequence (cadr row))))
                              rows))
         (ordered
          (cl-sort (copy-sequence labeled-rows) #'string<
                   :key (lambda (row)
                          (prin1-to-string (term-sessions-list--entry-key (car row))))))
         (entries (mapcar #'car ordered))
         (labels (mapcar #'term/zmx/label entries))
         (raw-labels (mapcar (lambda (entry) (term/zmx/label entry t)) entries))
         (explicit-labels (cl-loop for label in labels
                                   for raw in raw-labels
                                   when (equal label raw) collect label))
         (used (make-hash-table :test #'equal)))
    (cl-mapc (lambda (label raw row)
               (let ((candidate label)
                     (number 1))
                 (while (or (gethash candidate used)
                            (and (not (equal candidate raw)) (member candidate explicit-labels))
                            (and (> number 1) (member candidate labels)))
                   (setq candidate (format "%s#%d" label (cl-incf number))))
                 (puthash candidate t used)
                 (aset (cadr row) 0 candidate)))
             labels raw-labels ordered)
    (funcall filter labeled-rows)))

(defvar term/zmx/opening-entry nil
  "Entry whose launch metadata is available during frontend creation.")

(defun term/zmx/open-with-label (open name &rest arguments)
  "Call OPEN for NAME and keep its launch metadata available."
  (let ((term/zmx/opening-entry (and (consp name) name)))
    (apply open name arguments)))

(defun term/zmx/frontend-label (original spec)
  "Give SPEC a free buffer name based on its zmx display label."
  (if (eq (term-sessions-spec-backend spec) 'zmx)
      ;; Frontends may call get-buffer-create.  Reuse is decided by the
      ;; session name and backend before the frontend gets a buffer name.
      (let* ((entry (or term/zmx/opening-entry
                        (list :name (term-sessions-spec-name spec)
                              :directory (term-sessions-spec-cwd spec))))
             (label (term/zmx/label entry nil t))
             (label (if (memq (term-sessions-spec-frontend spec) '(eat term))
                        (string-trim label "\\*" "\\*")
                      label))
             (candidate (format "*%s*" label))
             (number 1))
        (while (get-buffer candidate)
          (setq candidate (format "*%s#%d*" label (cl-incf number))))
        candidate)
    (funcall original spec)))

(defun term/zmx/keep-ghostel-label (&rest _arguments)
  "Keep the zmx label while Ghostel continues to display terminal titles."
  (setq-local ghostel-buffer-name-function nil))

(defun term/zmx/live-session-buffer (find-buffer &rest arguments)
  "Use FIND-BUFFER with ARGUMENTS, retiring disconnected Ghostel attachments."
  (let ((buffer (apply find-buffer arguments)))
    (while (and buffer
                (with-current-buffer buffer
                  (when (and (derived-mode-p 'ghostel-mode)
                             (not (process-live-p (get-buffer-process buffer))))
                    (setq-local term-sessions-current-terminal-p nil)
                    t)))
      (setq buffer (apply find-buffer arguments)))
    buffer))

(use-package term-sessions-frontends
  :defer t
  :config
  (advice-add 'term-sessions--session-buffer :around #'term/zmx/live-session-buffer)
  (advice-add 'term-sessions-open-with-frontend :around #'term/zmx/open-with-label)
  (advice-add 'term-sessions--buffer-name-for-spec :around #'term/zmx/frontend-label)
  (advice-add 'term-sessions--install-ghostel-title-tracking :override
              #'term/zmx/keep-ghostel-label))

(defun term/zmx/collect-source (directories criteria)
  "Return a source that lists sessions on DIRECTORIES with native CRITERIA."
  (lambda ()
    (let ((term-sessions-list--narrow-criteria criteria))
      (term/zmx/rows
       (term-sessions-list--filtered-entries
        (mapcan (lambda (directory)
                  (if (file-remote-p directory)
                      (term-sessions-list--query-remote-directory directory)
                    (term-sessions-list--query-directory directory)))
                directories))))))

(defun term/zmx/collect ()
  "Collect zmx sessions from the native table or the current backend routes."
  (interactive)
  (let* ((native (derived-mode-p 'term-sessions-list-mode))
         (directories
          (term-sessions-list--delete-duplicate-directories
           (append (term/zmx/list-directories)
                   (when native
                     (mapcar (lambda (row) (term-sessions--entry-directory (car row)))
                             tabulated-list-entries)))))
         (build (term/zmx/collect-source directories
                                        (and native term-sessions-list--narrow-criteria))))
    (if native
        (collect/show 'term/zmx-session #'term/zmx/open build
                      (term/zmx/rows tabulated-list-entries))
      (collect/show 'term/zmx-session #'term/zmx/open build))))

(defun term/zmx/read-existing (prompt &optional local-only)
  "Read a zmx session entry with PROMPT.
With LOCAL-ONLY, use existing context or query only the local backend."
  (require 'term-sessions-list)
  (cond
   ((derived-mode-p 'term-sessions-list-mode)
    (term-sessions-list--entry-at-point))
   ((eq (bound-and-true-p term-sessions-current-backend) 'zmx)
    (require 'term-sessions-actions)
    (term-sessions-action--current-buffer-entry))
   (t
    (let* ((directories (if local-only
                            (list (term-sessions-list--local-directory))
                          (term/zmx/list-directories)))
           (build (term/zmx/collect-source directories nil)))
      (picker/read-source 'term/zmx-session prompt build)))))

(defun term/zmx/open (targets)
  "Open existing zmx sessions in order on their captured routes."
  (interactive (list (term/zmx/read-existing "Open zmx session: ")))
  (require 'term-sessions-frontends)
  (let (result)
    (dolist (target (term/zmx/targets targets) result)
      (let* ((entry (term/zmx/require-entry target))
             (directory (term-sessions--entry-directory entry))
             ;; The native cache scan sees its temporary default-directory in
             ;; the invoking buffer, whose frontend still has its own route.
             (term-sessions-current-terminal-p
              (and term-sessions-current-terminal-p
                   (equal (term-sessions--directory-key default-directory)
                          (term-sessions--directory-key directory)))))
        (setq result (term-sessions-open-with-frontend entry nil nil nil))))))

(defun term/zmx/project-shell-entry (container &optional location checkout)
  "Return the stable zmx address for CONTAINER at LOCATION or its active CHECKOUT."
  (let* ((path (directory-file-name container))
         (project (replace-regexp-in-string "[^A-Za-z0-9_.-]+" "-"
                                            (file-name-nondirectory path)))
         (directory (or checkout (nth 2 location)))
         (identity (if directory (concat path "\0" (directory-file-name directory)) path))
         (hash (substring (secure-hash 'sha1 identity) 0 12)))
    ;; Keep the setup session name so the same shell is available after setup.
    (list :type 'zmx
          :name (format "setup-%s--%s" hash (truncate-string-to-width project 18))
          :directory (or directory (file-name-directory path))
          :cwd (and (equal (cadr location) "checkout") (file-local-name directory)))))

(defun term/zmx/running-project-shell (entry)
  "Return an attachable ENTRY if its project shell is still running."
  (require 'term-sessions-zmx)
  (let* ((directory (plist-get entry :directory))
         (default-directory (if (or (file-remote-p directory) (file-directory-p directory))
                                directory
                              temporary-file-directory)))
    (when (term-sessions--active-p (plist-get entry :name))
      (plist-put (copy-sequence entry) :directory default-directory))))

(defun term/zmx/project-setup-command (bash container url start-shell)
  "Return host-local Bash arguments to prepare CONTAINER.
Leave a login shell when START-SHELL is non-nil."
  (require 'ghostel)
  (ghostel--load-module t)
  (require 'term-sessions-frontends)
  (let ((runner (expand-file-name "project-setup.bash" config/directory)))
    (unless (file-readable-p runner)
      (user-error "Missing Bash setup script at %s" runner))
    (let ((startup (make-temp-file (expand-file-name ".project-setup/prepare." container))))
      (with-temp-file startup
        (insert "trap ':' INT\n"
                "rm -f -- " (shell-quote-argument (file-local-name startup) t) "\n")
        (if (file-remote-p container)
            (insert-file-contents runner)
          (insert "source " (shell-quote-argument runner t) "\n"))
        (goto-char (point-max))
        (insert "\n"
                (mapconcat (lambda (arg) (shell-quote-argument arg t))
                           (list "project_setup_prepare" (file-local-name container) url)
                           " ")
                "\n")
        (when start-shell
          (insert "exec -l \"${SHELL:-/bin/sh}\"\n")))
      (list bash (file-local-name startup)))))

(defun term/zmx/project-setup-report (name container text)
  "Display TEXT in setup session NAME without sending shell input."
  (let ((default-directory (file-name-directory (directory-file-name container))))
    (condition-case nil
        (term-sessions--zmx "print" name (concat "\r\n" (string-replace "\n" "\r\n" text) "\r\n"))
      ((user-error file-error) (message "%s" text)))))

(defun term/zmx/create (name &optional directory)
  "Create a fresh zmx session named NAME in DIRECTORY."
  (interactive (list (read-string "New zmx session name: ")))
  (require 'term-sessions-frontends)
  (when (string-empty-p name)
    (user-error "zmx session name cannot be empty"))
  (let ((default-directory (or directory (project/command-directory)))
        (term-sessions-current-terminal-p nil))
    (when (term-sessions--active-p name)
      (user-error "zmx session %s already exists at %s" name default-directory))
    (term-sessions-open (list :name name :directory default-directory))))

(defun term/zmx/delete (targets)
  "Confirm and stop the selected persistent sessions."
  (interactive
   (list (or (collect/marked-targets 'term/zmx-session)
             (term/zmx/read-existing "Stop zmx session: "))))
  (let ((entries (mapcar #'term/zmx/require-entry (term/zmx/targets targets))))
    (when (yes-or-no-p (format "Stop %d zmx session(s)? " (length entries)))
      (dolist (entry entries)
        (term/zmx/require-entry entry)
        (let ((default-directory (term-sessions--entry-directory entry)))
          (term-sessions--zmx "kill" (term-sessions--entry-name entry)))))))

(defun term/zmx/history (targets)
  "Show history for the selected persistent sessions."
  (interactive (list (term/zmx/read-existing "History for zmx session: ")))
  (require 'term-sessions-zmx)
  (dolist (entry (term/zmx/targets targets))
    (let ((default-directory (term-sessions--entry-directory entry)))
      (term-sessions-history (term-sessions--entry-name entry)))))

(defun term/zmx/send (targets &optional command)
  "Send COMMAND to selected persistent sessions, confirming a broadcast."
  (interactive
   (list (or (collect/marked-targets 'term/zmx-session)
             (term/zmx/read-existing "Send to zmx session: "))))
  (let* ((entries (mapcar #'term/zmx/require-entry (term/zmx/targets targets)))
         (command (or command (read-string "Command: " nil 'term-sessions-command-history))))
    (when (or (not (cdr entries))
              (yes-or-no-p (format "Send %S to %d zmx session(s)? " command (length entries))))
      (dolist (entry entries)
        (term/zmx/require-entry entry)
        (let ((default-directory (term-sessions--entry-directory entry)))
          (term-sessions-send-command (term-sessions--entry-name entry) command))))))

(defun term/zmx/link (targets)
  "Copy Org links for the selected persistent sessions."
  (interactive
   (list (or (collect/marked-targets 'term/zmx-session)
             (term/zmx/read-existing "Link to zmx session: "))))
  (term/zmx/copy-identifier targets "org-link"))

(defun term/zmx/copy-identifier (targets &optional field)
  "Copy a session name or another existing zmx field for TARGETS."
  (interactive (list (term/zmx/read-existing "Copy zmx session: " t)))
  (let ((field (collect/read-copy-field field "Copy zmx field: "
                                        '("name" "backend" "directory" "org-link") "name")))
    (require 'term-sessions-list)
    (require 'term-sessions-org)
    (collect/copy-strings
     (mapcar (lambda (entry)
               (let ((directory (term-sessions--entry-directory entry)))
                 ;; Copy captured remote metadata without querying its backend.
                 (unless (file-remote-p directory)
                   (term/zmx/require-entry entry))
                 (pcase field
                   ("name" (term-sessions--entry-name entry))
                   ("backend" (term-sessions-list--location-label directory))
                   ("directory" directory)
                   ("org-link" (term-sessions--org-link-for-entry entry)))))
             (term/zmx/targets targets)))))

(defvar-keymap term/zmx-session-map
  "o" #'term/zmx/open
  "d" #'term/zmx/delete
  "h" #'term/zmx/history
  "s" #'term/zmx/send
  "l" #'term/zmx/link
  "w" #'term/zmx/copy-identifier)

(collect/register-actions 'term/zmx-session 'term/zmx-session-map
                          #'term/zmx/open #'term/zmx/delete #'term/zmx/history
                          #'term/zmx/send #'term/zmx/link #'term/zmx/copy-identifier)

(defun term/zmx/narrow-name (regexp)
  "Narrow the zmx table to labels or exact session names matching REGEXP."
  (interactive (list (read-regexp "Name matches: ")))
  (push (cons (format "Name: %s" regexp)
              (lambda (rows)
                (seq-filter
                 (lambda (row)
                   (or (string-match-p regexp (aref (cadr row) 0))
                       (string-match-p regexp (term-sessions--entry-name (car row)))))
                 rows)))
        term-sessions-list--narrow-criteria)
  (term-sessions-list--reprint))

(defun term/zmx/mark-regexp (regexp)
  "Mark visible zmx rows matching REGEXP, or unmark them with a prefix."
  (interactive (list (read-regexp (if current-prefix-arg
                                      "Unmark matching name/command: "
                                    "Mark matching name/command: "))))
  (dolist (row tabulated-list-entries)
    (let ((entry (car row)))
      (when (or (string-match-p regexp (aref (cadr row) 0))
                (string-match-p regexp (term-sessions--entry-name entry))
                (string-match-p regexp (or (plist-get entry :command) "")))
        (if current-prefix-arg
            (term-sessions-list--unmark-entry entry)
          (term-sessions-list--mark-entry entry)))))
  (term-sessions-list--reprint))

(use-package term-sessions-list
  :defer t
  :config
  (advice-add 'term-sessions-list--filtered-entries :around #'term/zmx/filter-labeled-rows)
  (define-key term-sessions-list-mode-map [remap term-sessions-list-mark-regexp]
              #'term/zmx/mark-regexp)
  (define-key term-sessions-list-mode-map [remap term-sessions-list-narrow-name]
              #'term/zmx/narrow-name)
  (keymap-set term-sessions-list-mode-map "RET" #'term/zmx/open)
  (keymap-set term-sessions-list-mode-map "o" #'term/zmx/open)
  (keymap-set term-sessions-list-mode-map "C-q" #'term/zmx/collect)
  (keymap-set term-sessions-list-mode-map "C-c w" #'term/zmx/copy-identifier)
  (evil-define-key* '(normal visual) term-sessions-list-mode-map
    (kbd "RET") #'term/zmx/open
    (kbd "o") #'term/zmx/open
    (kbd "C-q") #'term/zmx/collect
    (kbd "C-c w") #'term/zmx/copy-identifier))

(defun term/ghostel/standalone-p (buffer)
  "Return non-nil for a local standalone Ghostel terminal BUFFER."
  (and (buffer-live-p buffer)
       (with-current-buffer buffer
         (and (derived-mode-p 'ghostel-mode)
              (eq (alist-get 'kind ghostel-identity) 'term)
              (not (file-remote-p default-directory))
              (not (bound-and-true-p term-sessions-current-terminal-p))))))

(defun term/ghostel/require-terminal (target)
  "Return the live standalone buffer with TARGET's recorded process."
  (let ((buffer (plist-get target :buffer)))
    (unless (and (term/ghostel/standalone-p buffer)
                 (term/ghostel/target-live-p target))
      (user-error "The local Ghostel terminal is no longer available"))
    buffer))

(defun term/ghostel/rows ()
  "Return selection rows for local standalone Ghostel terminals."
  (require 'ghostel)
  (cl-loop for buffer in (ghostel-buffer-list)
           for process = (get-buffer-process buffer)
           when (and (process-live-p process) (term/ghostel/standalone-p buffer))
           collect (cons (buffer-name buffer)
                         (list :buffer buffer :process process))))

(defun term/ghostel/read (prompt)
  "Use the current standalone Ghostel or read one with PROMPT."
  (if (and (term/ghostel/standalone-p (current-buffer))
           (process-live-p (get-buffer-process (current-buffer))))
      (list :buffer (current-buffer) :process (get-buffer-process (current-buffer)))
    (picker/read-source 'term/ghostel-terminal prompt #'term/ghostel/rows)))

(defun picker/term/ghostel/list ()
  "Select a live local standalone Ghostel terminal."
  (interactive)
  (term/ghostel/open
   (picker/read-source 'term/ghostel-terminal "Open Ghostel terminal: " #'term/ghostel/rows)))

(defun term/ghostel/targets (targets)
  "Decode typed TARGETS or accept a standalone Ghostel target plist."
  (collect/resolve-targets (if (keywordp (car-safe targets)) (list targets) targets)))

(defun term/ghostel/open (targets)
  "Select the exact Ghostel terminals in TARGETS in order."
  (interactive (list (term/ghostel/read "Open Ghostel terminal: ")))
  (let (result)
    (dolist (target (term/ghostel/targets targets) result)
      (setq result (pop-to-buffer (term/ghostel/require-terminal target))))))

(defun term/ghostel/rename-buffer (targets &optional name)
  "Rename each selected terminal's display buffer."
  (interactive (list (term/ghostel/read "Rename Ghostel terminal: ")))
  (dolist (target (term/ghostel/targets targets))
    (let* ((buffer (term/ghostel/require-terminal target))
           (new-name (or name (read-string "New Ghostel buffer name: " (buffer-name buffer)))))
      (with-current-buffer (term/ghostel/require-terminal target)
        (rename-buffer new-name)))))

(defun term/ghostel/stop (targets)
  "Confirm and kill each selected standalone Ghostel terminal buffer."
  (interactive
   (list (or (collect/marked-targets 'term/ghostel-terminal)
             (term/ghostel/read "Stop Ghostel terminal: "))))
  (let* ((targets (term/ghostel/targets targets))
         (buffers (mapcar #'term/ghostel/require-terminal targets)))
    (when (yes-or-no-p (format "Stop %d local Ghostel terminal(s)? " (length buffers)))
      (let ((ghostel-query-before-killing nil))
        (dolist (target targets)
          (let ((buffer (term/ghostel/require-terminal target)))
            (unless (kill-buffer buffer)
              (user-error "Ghostel terminal %s was not stopped" (buffer-name buffer)))))))))

(defun term/ghostel/copy-identifier (targets &optional field)
  "Copy a live Ghostel buffer name, terminal title, or directory."
  (interactive (list (term/ghostel/read "Copy Ghostel terminal: ")))
  (let ((field (collect/read-copy-field field "Copy Ghostel field: "
                                        '("name" "title" "directory") "name")))
    (collect/copy-strings
     (mapcar (lambda (target)
               (with-current-buffer (term/ghostel/require-terminal target)
                 (pcase field
                   ("name" (buffer-name))
                   ("title" ghostel-title)
                   ("directory" default-directory))))
             (term/ghostel/targets targets)))))

(defvar-keymap term/ghostel-terminal-map
  "o" #'term/ghostel/open
  "r" #'term/ghostel/rename-buffer
  "d" #'term/ghostel/stop
  "w" #'term/ghostel/copy-identifier)

(collect/register-actions 'term/ghostel-terminal 'term/ghostel-terminal-map
                          #'term/ghostel/open #'term/ghostel/rename-buffer
                          #'term/ghostel/stop #'term/ghostel/copy-identifier)

(defvar term/zmx/directory-targets nil
  "Persistent zmx target descriptors cached by normalized directories.")

(defvar term/ghostel/project-id-sequences nil
  "Next Ghostel terminal ID by project-root and workspace-label pair.")

(defvar term/ghostel/project-targets nil
  "Ghostel targets cached by project-root and workspace-label pair.")

(defun term/context-directory ()
  "Return the project root or current buffer directory for a terminal."
  (if (project/context/resolve t)
      (worktree/require-current)
    (let* ((directory (or (and buffer-file-name (file-name-directory buffer-file-name))
                          default-directory))
           (project (project-current nil directory)))
      (if project (project-root project) directory))))

(defun term/ghostel/open-project ()
  "Open the native project Ghostel for the selected worktree."
  (interactive)
  (let ((default-directory (project/command-directory)))
    (call-interactively #'ghostel-project)))

(defun term/zmx/open-project ()
  "Select a zmx session, starting new shells in the selected worktree."
  (interactive)
  (let* ((default-directory (project/command-directory))
         (directories (and (or (project/current-location) (file-remote-p default-directory))
                           (list default-directory))))
    (term-sessions-open
     (picker/term/zmx/read "Open session: " nil directories)
     (when current-prefix-arg
       (read-string "Command for new session: " nil 'term-sessions-command-history)))))

(defun term/tab-label ()
  "Return the current tab name in a form safe for terminal names."
  (let* ((name (or (tab/current-property 'name) "default"))
         (label (replace-regexp-in-string "[^[:alnum:]_.-]+" "-" name))
         (label (string-trim label "-+" "-+")))
    (if (string-empty-p label) "default" label)))

(defun term/name (directory kind id &optional workspace-label)
  "Return a readable terminal name for DIRECTORY of KIND and ID."
  (let* ((project (file-name-nondirectory (directory-file-name directory)))
         (project (replace-regexp-in-string "[^[:alnum:]_.-]+" "-" project))
         (project (string-trim project "-+" "-+"))
         (project (if (string-empty-p project) "root" project))
         (hash (substring (secure-hash 'sha1 directory) 0 8))
         (label (or workspace-label (term/tab-label))))
    (format "%s--%s--%s-%s-%d" project hash kind label id)))

(defun term/ghostel/next-project-id (directory workspace-label)
  "Return the next Ghostel ID for DIRECTORY and WORKSPACE-LABEL."
  (let* ((key (cons directory workspace-label))
         (id (1+ (or (alist-get key term/ghostel/project-id-sequences nil nil #'equal)
                     0))))
    (setf (alist-get key term/ghostel/project-id-sequences nil nil #'equal) id)
    id))

(defun term/toggle-cached (cache-symbol key create target-live-p)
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
          (term/ghostel/resume-input))))
    (send/target/remember target)))

(defun term/zmx/create-for-directory (directory &optional project-entry container location)
  "Open PROJECT-ENTRY for CONTAINER at LOCATION, or open a shell in DIRECTORY."
  (let* ((running (and project-entry (term/zmx/running-project-shell project-entry)))
         (buffer (when running
                   (let ((display-buffer-overriding-action window/right-split-action))
                     (term/zmx/open running)
                     (current-buffer))))
         (descriptor project-entry))
    (unless buffer
      (when (and project-entry (not (plist-get project-entry :cwd)))
        (let* ((repository (expand-file-name ".bare" directory))
               (worktrees (seq-filter
                           (lambda (tree)
                             (ignore-error user-error (worktree/check tree repository)))
                           (worktree/project/registered-paths directory)))
               (current (worktree/current)))
          (when worktrees
            (setq current (if (member current worktrees)
                              current
                            (worktree/check (picker/worktree/read worktrees container location)
                                            repository)))
            (project/context/set container current location)
            (setq directory current))))
      (setq descriptor (list :type 'zmx
                             :name (if project-entry
                                       (plist-get project-entry :name)
                                     (term/name directory "z" 1))
                             :directory directory
                             :cwd (or (file-remote-p directory 'localname) directory)))
      (let ((default-directory directory)
            (display-buffer-overriding-action window/right-split-action))
        (term-sessions-open descriptor nil)
        (setq buffer (current-buffer))))
    (plist-put descriptor :buffer buffer)))

(defun term/zmx/toggle-for-directory ()
  "Toggle the persistent zmx terminal for the current project or directory."
  (interactive)
  (let* ((container (project/context/resolve t))
         (location (and container (project/location-for-context container)))
         (checkout (project/location/checkout location container))
         (tree (and container (not checkout)
                    (equal location (project/current-location container))
                    (worktree/current)))
         (directory (or checkout (nth 2 location) container (term/context-directory)))
         (key (if location (cons container directory) directory))
         (entry (and container (term/zmx/project-shell-entry container location checkout))))
    (when (and location (not (equal location (project/current-location container))))
      (project/context/set container nil location))
    (when entry
      (require 'term-sessions-core)
      (let ((buffer (term-sessions--session-buffer
                     (plist-get entry :name) (plist-get entry :directory) 'zmx)))
        ;; A running project shell bypasses checkout selection on attach.
        (when (and tree
                   (if buffer
                       (not (equal tree (buffer-local-value 'default-directory buffer)))
                     (term/zmx/running-project-shell entry)))
          (setq directory tree
                key (cons container tree)
                entry (plist-put (term/zmx/project-shell-entry container location tree)
                                 :cwd (file-local-name tree))
                buffer (term-sessions--session-buffer (plist-get entry :name) tree 'zmx)))
        (when buffer
          (setf (alist-get key term/zmx/directory-targets nil nil #'equal)
                (plist-put entry :buffer buffer)))))
    (term/toggle-cached
     'term/zmx/directory-targets
     key
     (lambda (_key) (term/zmx/create-for-directory directory entry container location))
     (lambda (target)
       (let ((buffer (plist-get target :buffer)))
         (and (buffer-live-p buffer) (process-live-p (get-buffer-process buffer))))))))

(defun term/ghostel/create-for-project-tab (key)
  "Create the Ghostel terminal selected by project/workspace KEY."
  (let* ((directory (car key))
         (label (cdr key))
         (id (term/ghostel/next-project-id directory label))
         (checkout (file-name-nondirectory (directory-file-name directory)))
         (checkout (replace-regexp-in-string "[^A-Za-z0-9_.-]+" "-" checkout))
         (checkout (string-trim checkout "-+" "-+"))
         (label-ascii (replace-regexp-in-string "[^A-Za-z0-9_.-]+" "-" label))
         (label-ascii (string-trim label-ascii "-+" "-+"))
         (name (format "%s-%s-%d" (if (string-empty-p checkout) "root" checkout)
                       (if (string-empty-p label-ascii) "default" label-ascii) id)))
    (term/ghostel/create-in-split name directory window/right-split-action)))

(defun term/ghostel/toggle-for-project-tab ()
  "Toggle the Ghostel terminal for the current project or directory."
  (interactive)
  (require 'ghostel)
  (term/toggle-cached
   'term/ghostel/project-targets
   (cons (term/context-directory) (term/tab-label))
   #'term/ghostel/create-for-project-tab
   #'term/ghostel/target-live-p))

(defun term/ghostel/create-in-split (&optional name directory display-action)
  "Create a nonpersistent Ghostel terminal and save it for this tab.
NAME remains explicit, DIRECTORY defaults to `default-directory', and
DISPLAY-ACTION defaults to `window/right-split-action'."
  (interactive
   (let ((directory (project/command-directory)))
     (list (read-string "Ghostel buffer name (optional): ") directory)))
  (unless directory
    (setq directory (project/command-directory)))
  (unless display-action
    (setq display-action window/right-split-action))
  (require 'ghostel)
  (let* ((default-directory directory)
         (buffer
          (ghostel-create name display-action))
         (target (list :type 'ghostel
                       :directory directory
                       :buffer buffer
                       :process (get-buffer-process buffer))))
    (unless (term/ghostel/target-live-p target)
      (user-error "Created Ghostel buffer cannot accept input"))
    (send/target/remember target)))

(defun term/zmx/open-in-split
    (&optional entry command display-action)
  "Open or create zmx session ENTRY in a split and save it for this tab.
COMMAND is passed to `term-sessions-open'.  DISPLAY-ACTION defaults to
`window/right-split-action'."
  (interactive
   (let ((default-directory (project/command-directory)))
     (list (picker/term/zmx/read "zmx session: "))))
  (when (string-empty-p (plist-get entry :name))
    (user-error "zmx session name cannot be empty"))
  (when (and (called-interactively-p 'any)
             current-prefix-arg
             (not (plist-member entry :session)))
    (let ((input (read-string "Command for new session (optional): ")))
      (unless (string-empty-p input)
        (setq command input))))
  (let ((default-directory (plist-get entry :directory))
        (display-buffer-overriding-action (or display-action window/right-split-action)))
    (term-sessions-open entry command)
    (let ((buffer (current-buffer)))
      (send/target/remember
       (plist-put (copy-sequence entry) :type 'zmx))
      (with-current-buffer buffer
        (term/ghostel/resume-input)))))

(defvar term/zmx/terminal-name-sequence 0
  "Sequence used to keep generated zmx terminal names unique.")

(defun term/zmx/create-in-split (display-action)
  "Create a fresh persistent zmx terminal using DISPLAY-ACTION."
  (let* ((directory (project/command-directory))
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
                       (cl-incf term/zmx/terminal-name-sequence)))
         (entry (list :name name
                      :directory directory
                      :cwd (or (file-remote-p directory 'localname)
                               directory))))
    (term/zmx/open-in-split entry nil display-action)))

(defun term/zmx/create-right ()
  "Create a fresh persistent zmx terminal in a right-side split."
  (interactive)
  (term/zmx/create-in-split window/right-split-action))

(defun term/zmx/create-below ()
  "Create a fresh persistent zmx terminal in a below split."
  (interactive)
  (term/zmx/create-in-split window/below-split-action))

(defun term/run-project-command ()
  "Select and run a catalogued task at the current project root."
  (interactive)
  (let* ((project (project-current t))
         (root (project-root project))
         labels)
    (unless (funcall (get 'project/commands 'safe-local-variable)
                     project/commands)
      (user-error "Project catalog must contain nonempty string pairs"))
    (setq labels (mapcar #'car project/commands))
    (unless (and (assoc "Compile" project/commands)
                 (assoc "Test" project/commands))
      (user-error "Project catalog must define Compile and Test"))
    (when (not (= (length labels) (length (delete-dups (copy-sequence labels)))))
      (user-error "Project catalog contains duplicate task labels"))
    (let* ((catalog
            (append
             (list (assoc "Compile" project/commands)
                   (assoc "Test" project/commands)
                   (or (assoc "Check" project/commands)
                       '("Check" . "./run.py check"))
                   (or (assoc "Fix" project/commands)
                       '("Fix" . "./run.py check --fix")))
             (seq-remove
              (lambda (entry)
                (member (car entry) '("Compile" "Test" "Check" "Fix")))
              project/commands)))
           (table
            (completion-table-with-metadata
             catalog '((display-sort-function . identity)
                       (cycle-sort-function . identity))))
           (label (completing-read "Project task: " table nil t
                                   nil nil "Compile"))
           (command (cdr (assoc label catalog)))
           (default-directory root)
           (compile-command command)
           (ghostel-compile-buffer-name
            (format "*ghostel-compile: %s %s*" (project-name project) label)))
      (ghostel-compile command))))

(defun term/ghostel/send-control-b ()
  "Send a literal Ctrl-B to the terminal."
  (interactive)
  (ghostel-send-key "b" "ctrl"))

;; SECTION: Text delivery
;; Markdown-local o RET and t b replay fenced code to the last target.
;; Markdown-local t B selects a target for the fenced code.

(defun send/target/remember (target)
  "Save TARGET as the current tab's last successful text target."
  (tab/set-current-property 'my/send-text-last-target target))

(defun send/target/deliver (target text replay)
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
               (when (term/ghostel/target-live-p target)
                 (with-current-buffer buffer
                   (ghostel-paste-string text))
                 (when (term/ghostel/target-live-p target)
                   (with-current-buffer buffer
                     (ghostel-send-key "return"))
                   (term/ghostel/target-live-p target)))
             (error
              (when (and replay (not (term/ghostel/target-live-p target)))
                (send/target/remember nil))
              (signal (car error-data) (cdr error-data))))
         (when replay
           (send/target/remember nil))
         (user-error "Ghostel target is no longer available"))))
    ('process
     (let ((buffer (plist-get target :buffer))
           (process (plist-get target :process)))
       (unless (and (buffer-live-p buffer)
                    (process-live-p process)
                    (eq process (get-buffer-process buffer)))
         (when replay
           (send/target/remember nil))
         (user-error "Process target is no longer available"))
       (process-send-string process text)))
    ('buffer
     (let ((buffer (plist-get target :buffer)))
       (unless (buffer-live-p buffer)
         (when replay
           (send/target/remember nil))
         (user-error "Writable buffer target is no longer available"))
       (with-current-buffer buffer
         (when buffer-read-only
           (user-error "Writable buffer target is now read-only"))
         (insert text))))
    (_
     (user-error "Unknown text target descriptor"))))

(defun send/text (text)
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
                   (picker/term/zmx/read "zmx session: " t)
                 (let ((name (read-string "New zmx session name: "))
                       (directory (project/command-directory)))
                   (list :name name
                         :directory directory
                         :cwd (or (file-remote-p directory 'localname) directory))))))
         (when (string-empty-p (plist-get entry :name))
           (user-error "zmx session name cannot be empty"))
         (when (string= selection "create new")
           (let ((display-buffer-overriding-action window/right-split-action))
             (term-sessions-open entry nil)
             (let ((buffer (current-buffer)))
               (with-current-buffer buffer
                 (term/ghostel/resume-input)))))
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
             (when (term/ghostel/target-live-p target)
               (push (cons (format "buffer: %s" (buffer-name buffer)) target)
                     candidates))))
         (setq candidates
               (append (nreverse candidates)
                       (list (cons "create new" 'create-new))))
         (let ((selection (completing-read "Ghostty: " candidates nil t)))
           (if (string= selection "create new")
               (let ((name (read-string "Ghostty buffer name (optional): "))
                     buffer)
                 (let ((default-directory (project/command-directory)))
                   (setq buffer
                         (ghostel-create name window/right-split-action)))
                 (setq target (list :type 'ghostel
                                    :buffer buffer
                                    :process (get-buffer-process buffer))))
             (setq target (alist-get selection candidates nil nil #'string=))))))
      (_
       (user-error "Unknown text target selection")))
    (send/target/deliver target text nil)
    (send/target/remember target)))

(defun send/text-to-last-target (text)
  "Replay the current tab's last successful target with TEXT, or choose one."
  (let ((target (tab/current-property 'my/send-text-last-target)))
    (if target
        (send/target/deliver target text t)
      (send/text text))))

(defun send/region-or-buffer ()
  "Choose a target for the active region or accessible buffer contents."
  (interactive)
  (send/text
   (if (use-region-p)
       (buffer-substring-no-properties (region-beginning) (region-end))
     (buffer-substring-no-properties (point-min) (point-max)))))

(defun send/region-or-buffer-to-last-target ()
  "Replay active text to this tab's last target, or choose one when absent."
  (interactive)
  (send/text-to-last-target
   (string-remove-suffix
    "\n"
    (if (use-region-p)
        (buffer-substring-no-properties (region-beginning) (region-end))
      (buffer-substring-no-properties (point-min) (point-max))))))

(defun markdown/fenced-code-body ()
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

(defun send/markdown-fenced-code-to-last-target ()
  "Send fenced Markdown code to the last terminal target.
Execution occurs in the target terminal's current shell or REPL and needs a
suitable interpreter.  No results are written back to the Markdown file."
  (interactive)
  (send/text-to-last-target (markdown/fenced-code-body)))

(defun send/markdown-fenced-code ()
  "Choose a terminal target and send fenced Markdown code to it.
Execution occurs in the target terminal's current shell or REPL and needs a
suitable interpreter.  No results are written back to the Markdown file."
  (interactive)
  (send/text (markdown/fenced-code-body)))

;; SECTION: Review
;; q calls quit-window in the review list.

(defvar review/annotations nil
  "Queued source annotations awaiting explicit target selection.")

(defvar review/annotation-next-id 0
  "Next session-local identifier for queued source annotations.")

(defun review/add-region (begin end annotation)
  "Queue the region from BEGIN to END with ANNOTATION."
  (interactive
   (if (use-region-p)
       (list (region-beginning) (region-end)
             (read-string "Annotation: "))
     (user-error "Select a region to annotate")))
  (push (list :source (or buffer-file-name (buffer-name))
              :buffer (unless buffer-file-name (current-buffer))
              :id (cl-incf review/annotation-next-id)
              :start-line (line-number-at-pos begin t)
              :end-line (line-number-at-pos (max begin (1- end)) t)
              :mode major-mode
              :annotation annotation
              :text (buffer-substring-no-properties begin end))
        review/annotations)
  (message "Queued annotation %d" (length review/annotations)))

(defun review/add-hunk (annotation)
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
                :buffer (unless buffer-file-name (current-buffer))
                :id (cl-incf review/annotation-next-id)
                :start-line (line-number-at-pos begin t)
                :end-line (line-number-at-pos (max begin (1- end)) t)
                :mode major-mode
                :annotation annotation
                :patch patch
                :text text)
          review/annotations)
    (message "Queued annotation %d" (length review/annotations))))

(defun review/send-all (request)
  "Send queued annotations with optional overall REQUEST."
  (interactive (list (read-string "Overall request (optional): ")))
  (review/send-items (reverse review/annotations) request))

(defun review/send-items (items request)
  "Send captured ITEMS as one payload and remove delivered IDs on success."
  (unless items
    (user-error "No annotations are queued"))
  (let ((prompt "# Review annotations\n")
        (ids (mapcar (lambda (item) (plist-get item :id)) items)))
    (unless (string-empty-p request)
      (setq prompt (concat prompt "\n## Overall request\n\n" request "\n")))
    (dolist (item items)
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
    (send/text prompt)
    (setq review/annotations
          (seq-remove (lambda (item) (memq (plist-get item :id) ids))
                      review/annotations))
    (when-let* ((buffer (get-buffer review/annotations-buffer-name)))
      (with-current-buffer buffer
        (review/refresh)))))

(define-derived-mode review/mode special-mode "Review Annotations"
  "Major mode for reviewing queued source annotations.")

(defconst review/annotations-buffer-name "*Review Annotations*"
  "Buffer name for the annotation review queue.")

(defun review/render ()
  "Render `review/annotations' in the current review buffer."
  (let ((inhibit-read-only t))
    (erase-buffer)
    (if review/annotations
        (dolist (item (reverse review/annotations))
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

(defun review/require-annotation (id)
  "Return the current queue item with ID."
  (or (cl-find id review/annotations :key (lambda (item) (plist-get item :id)))
      (user-error "Annotation %s is unavailable" (or id "at point"))))

(defun review/rows ()
  "Return Collect rows in annotation queue order."
  (cl-loop for item in (reverse review/annotations)
           for id = (plist-get item :id)
           collect (cons (format "[%s] %s:%d-%d %s"
                                 id (plist-get item :source)
                                 (plist-get item :start-line)
                                 (plist-get item :end-line)
                                 (car (split-string (plist-get item :annotation) "\n")))
                         id)))

(defun review/read-annotation ()
  "Return the ID at point in the review view or select a queued annotation."
  (if (derived-mode-p 'review/mode)
      (or (get-text-property (point) 'my/annotation-id)
          (user-error "Annotation at point is unavailable"))
    (picker/read-source 'review/annotation "Annotation: " #'review/rows)))

(defun review/collect ()
  "Collect the current annotation queue by annotation ID."
  (interactive)
  (collect/show 'review/annotation #'review/visit #'review/rows))

(defun review/next ()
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

(defun review/previous ()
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

(defun review/visit (targets)
  "Visit the captured source for the selected annotation."
  (interactive (list (review/read-annotation)))
  (let* ((ids (collect/resolve-targets targets))
         (item (review/require-annotation (car ids)))
         (buffer (plist-get item :buffer))
         (source (plist-get item :source)))
    (when (cdr ids)
      (user-error "Visit requires one annotation"))
    (if buffer
        (progn
          (unless (buffer-live-p buffer)
            (user-error "Source buffer %s is unavailable" source))
          (pop-to-buffer buffer))
      (find-file source))
    (widen)
    (goto-char (point-min))
    (forward-line (1- (plist-get item :start-line)))))

(defun review/edit (targets)
  "Edit the note for the selected annotation."
  (interactive (list (review/read-annotation)))
  (let* ((ids (collect/resolve-targets targets))
         (item (review/require-annotation (car ids))))
    (when (cdr ids)
      (user-error "Edit requires one annotation"))
    (let ((note (read-string "Annotation: " (plist-get item :annotation))))
      (setf (plist-get (review/require-annotation (car ids)) :annotation) note))
    (when-let* ((buffer (get-buffer review/annotations-buffer-name)))
      (with-current-buffer buffer
        (review/refresh)))))

(defun review/delete (targets)
  "Delete selected annotations from the queue."
  (interactive (list (review/read-annotation)))
  (let ((items (mapcar #'review/require-annotation
                       (collect/resolve-targets targets))))
    (setq review/annotations (seq-remove (lambda (item) (memq item items)) review/annotations))
    (when-let* ((buffer (get-buffer review/annotations-buffer-name)))
      (with-current-buffer buffer
        (review/refresh)))
    (message "Deleted %d annotation(s)" (length items))))

(defun review/delete-marked (targets)
  "Delete the explicitly marked annotations."
  (interactive (list (collect/marked-targets)))
  (review/delete targets))

(defun review/send-marked (targets)
  "Send the marked annotations in collection order."
  (interactive (list (collect/marked-targets)))
  (unless (and targets
               (or (collect/explicitly-marked-p targets)
                   (seq-every-p #'integerp (ensure-list targets))))
    (user-error "Mark annotations first with m"))
  (let ((items (mapcar #'review/require-annotation
                       (collect/resolve-targets targets))))
    (review/send-items items (read-string "Overall request (optional): "))))

(defun review/copy-identifier (targets &optional field)
  "Copy annotation IDs or captured source locations for TARGETS."
  (interactive (list (review/read-annotation)))
  (let ((field (collect/read-copy-field field "Copy annotation field: " '("id" "source") "id")))
    (collect/copy-strings
     (mapcar (lambda (id)
               (let ((item (review/require-annotation id)))
                 (pcase field
                   ("id" (number-to-string id))
                   ("source" (format "%s:%d-%d"
                                     (plist-get item :source)
                                     (plist-get item :start-line)
                                     (plist-get item :end-line))))))
             (collect/resolve-targets targets)))))

(defun review/refresh ()
  "Refresh the review queue while preserving the current annotation."
  (interactive)
  (let ((id (get-text-property (point) 'my/annotation-id)))
    (review/render)
    (when-let* ((id)
                (position (text-property-any (point-min) (point-max) 'my/annotation-id id)))
      (goto-char position))))

(defun review/send ()
  "Prompt for an overall request and explicitly send the review queue."
  (interactive)
  (call-interactively #'review/send-all))

(defun picker/review/list ()
  "Select a queued annotation and visit its source."
  (interactive)
  (review/visit (picker/read-source 'review/annotation "Annotation: " #'review/rows)))

(defun review/view ()
  "Display the queued source annotations for review."
  (interactive)
  (let ((buffer (get-buffer-create review/annotations-buffer-name)))
    (with-current-buffer buffer
      (unless (derived-mode-p 'review/mode)
        (review/mode))
      (review/render))
    (pop-to-buffer buffer)))

(keymap-set review/mode-map "n" #'review/next)
(keymap-set review/mode-map "p" #'review/previous)
(keymap-set review/mode-map "RET" #'review/visit)
(keymap-set review/mode-map "e" #'review/edit)
(keymap-set review/mode-map "d" #'review/delete)
(keymap-set review/mode-map "g" #'review/refresh)
(keymap-set review/mode-map "s" #'review/send)
(keymap-set review/mode-map "q" #'quit-window)
(keymap-set review/mode-map "C-q" #'review/collect)
(keymap-set review/mode-map "C-c w" #'review/copy-identifier)

(evil-define-key* '(normal visual) review/mode-map
  (kbd "RET") #'review/visit
  (kbd "C-q") #'review/collect
  (kbd "C-c w") #'review/copy-identifier)

(defvar-keymap review/annotation-map
  "o" #'review/visit
  "e" #'review/edit
  "d" #'review/delete-marked
  "s" #'review/send-marked
  "w" #'review/copy-identifier)

(collect/register-actions 'review/annotation 'review/annotation-map
                          #'review/visit #'review/edit #'review/delete-marked
                          #'review/send-marked #'review/copy-identifier)

;; SECTION: Codex

(defun ai/codex/open ()
  "Launch or focus Codex in the selected checkout or current project."
  (interactive)
  (let* ((directory (term/context-directory))
         (name (format "codex-%s" (substring (secure-hash 'sha1 directory) 0 12)))
         (target (list :type 'zmx :name name :directory directory)))
    (term-sessions-open-with-frontend target "codex" 'ghostel t)
    (send/target/remember target)
    (term/ghostel/resume-input)))

;; SECTION: Global and leader bindings

(global-set-key [kp-delete] #'delete-word)
(global-set-key (kbd "s-c") #'edit/copy-region-or-line)
(global-set-key (kbd "s-x") #'edit/cut-region-or-line)
(global-set-key (kbd "s-v") #'yank)

(global-set-key (kbd "s-s") #'save-buffer)
(global-set-key (kbd "C-x C-f") #'picker/file/hierarchical/list)

(global-set-key (kbd "s-j") #'term/zmx/toggle-for-directory)
(global-set-key (kbd "s-J") #'term/ghostel/toggle-for-project-tab)

(global-set-key (kbd "s-a") #'ai/codex/open)

(global-set-key (kbd "C-=") #'view/font/increase)
(global-set-key (kbd "C--") #'view/font/decrease)
(global-set-key (kbd "C-0") #'view/font/reset)

(global-set-key (kbd "C-x C") #'config/open)
(global-set-key (kbd "C-x R") #'config/reload)
(global-set-key (kbd "C-c C-c") #'eval-region)

(global-set-key (kbd "s-9") #'tab/select-ninth)
(global-set-key (kbd "s-}") #'tab-bar-switch-to-next-tab)
(global-set-key (kbd "s-{") #'tab-bar-switch-to-prev-tab)
(global-set-key (kbd "s-t") #'tab-bar-new-tab)
(global-set-key (kbd "s-w") #'tab/delete)

(evil-define-key '(normal visual insert) 'global
  (kbd "C-s") #'search/incremental)

(dolist (prefix '("a" "b" "c" "d" "f" "g" "h" "n" "o" "p" "q" "r" "s" "t" "w" "w t" "W" "T"))
  (keymap-set leader/map prefix (make-sparse-keymap)))

(dolist
    (binding
     '(("," . picker/buffer/context/list)
       ("b ," . picker/buffer/context/list)
       ("." . picker/buffer/open/list)
       ("b ." . picker/buffer/open/list)
       ("b b" . picker/buffer/list)
       ("b l" . picker/buffer/list)
       ("b p" . picker/buffer/project/list)
       ("b c" . buffer/create)
       ("b u" . buffer/rename)
       ("b s" . buffer/save)
       ("b k" . buffer/delete)
       ("b y" . buffer/copy-identifier)
       ("b Y" . buffer/copy-file-name-relative-to-directory)
       ("b P" . buffer/copy-file-name-relative-to-project)
       ("b B" . picker/buffer/menu)

       ("p o" . project/open)
       ("p c" . project/create)
       ("p l" . picker/project/list)
       ("p R" . project/restore)
       ("p N" . project/notes/initialize)
       ("p y" . project/copy-identifier)
       ("p a" . project/remember)
       ("p u" . project/forget)
       ("p O" . picker/project/remembered/list)
       ("p e" . project/open-overview)
       ("p r" . project/rename)
       ("p d" . project/delete-code)
       ("p D" . project/delete-notes)
       ("p i" . project/open-index-terminal)
       ("p h" . project/archive)
       ("p H" . picker/project/archive/list)
       ("p L" . picker/project/archive/list)
       ("p x" . project/delete-code-and-notes)
       ("p X" . project/delete-legacy-directories)

       ("p w" . worktree/open)
       ("W o" . worktree/open)
       ("p b" . worktree/create)
       ("W c" . worktree/create)
       ("W l" . picker/worktree/list)
       ("W r" . worktree/move)
       ("W d" . worktree/delete)
       ("W y" . worktree/copy-identifier)

       ("n o" . note/open)
       ("n c" . note/create)
       ("n l" . picker/note/list)
       ("n R" . note/restore)
       ("n y" . note/copy-identifier)
       ("n r" . note/rename)
       ("n d" . note/delete)
       ("n s" . note/search)
       ("n S" . note/search-scope)
       ("n h" . note/archive)
       ("n H" . picker/note/archive/list)
       ("n L" . picker/note/archive/list)
       ("o I" . note/inbox/create)
       ("n I" . note/inbox/create)
       ("o R" . note/refile)
       ("n m" . note/refile)

       ("i" . note/roam/insert-link)
       ("n i" . note/roam/insert-link)
       ("o i" . note/roam/insert-link)
       ("n Y" . note/roam/copy-identifier)
       ("n n" . note/roam/create)
       ("n E" . note/roam/edit)
       ("n D" . note/roam/delete)
       ("n A" . note/roam/activate-store)
       ("o F" . picker/roam/list)
       ("n f" . picker/roam/list)
       ("n v" . picker/roam/list)
       ("n F" . picker/roam/shared/list)

       ("t o" . task/open)
       ("t e" . task/open)
       ("t c" . task/create)
       ("t l" . picker/task/list)
       ("t R" . task/restore)
       ("t y" . task/copy-identifier)
       ("t r" . task/rename)
       ("t d" . task/delete)
       ("t s" . task/set-state)
       ("t a" . org-agenda)
       ("o a" . org-agenda)
       ("t h" . task/archive)
       ("t H" . picker/task/archive/list)
       ("t L" . picker/task/archive/list)

       ("x" . org-capture)
       ("o c" . org-capture)
       ("n z" . org/toggle-subtree-narrowing)
       ("o z" . org/toggle-subtree-narrowing)
       ("e" . org-set-effort)
       ("o e" . org-set-effort)
       ("o t" . org-set-tags-command)
       ("o r" . org-table-recalculate-buffer-tables)
       ("o v" . markdown-table-wrap-pretty-toggle)
       ("o j" . org/journal/open)
       ("o w" . org/reflections/open)
       ("o l" . org/life/open)
       ("o RET" . org-babel-execute-src-block)

       ("o b" . org-ref-insert-cite-link)
       ("o p" . org-ref-open-pdf-at-point)
       ("o u" . org-ref-open-url-at-point)
       ("o S" . gscholar-bibtex)
       ("o y" . citation/copy-identifier)

       ("Z" . view/writing/enter)
       ("w Z" . view/writing/enter)
       ("z" . view/writing/enter-without-zoom)
       ("w V" . view/writing/enter-without-zoom)
       ("v" . view/writing/exit)
       ("w c" . view/writing/exit)
       ("w O" . view/writing/center-buffer)
       ("w +" . view/font/increase)
       ("w -" . view/font/decrease)
       ("w 0" . view/font/reset)

       ("f f" . picker/file/project/list)
       ("f F" . picker/file/root/list)
       ("f p" . picker/file/list)
       ("f l" . picker/file/list)
       ("f c" . file/create)
       ("f u" . file/rename)
       ("f k" . file/delete)
       ("f P" . picker/file/menu)
       ("f D" . picker/file/directory/list)
       ("f h" . picker/file/hierarchical/list)
       ("f y" . file/copy-identifier)
       ("f r" . buffer/use-project-root)
       ("f d" . buffer/use-file-directory)
       ("f R" . picker/file/remote/list)
       ("f o" . picker/file/recent/list)

       ("w h" . evil-window-left)
       ("w j" . evil-window-down)
       ("w k" . evil-window-up)
       ("w l" . evil-window-right)
       ("w v" . evil-window-vsplit)
       ("w %" . evil-window-vsplit)
       ("w s" . evil-window-split)
       ("w \"" . evil-window-split)
       ("w H" . evil-window-decrease-width)
       ("w J" . evil-window-increase-height)
       ("w K" . evil-window-decrease-height)
       ("w L" . evil-window-increase-width)
       ("w q" . window/delete)
       ("w b" . picker/window/list)
       ("w y" . window/copy-identifier)
       ("w x" . window-swap-states)
       ("w {" . window/swap-previous)
       ("w }" . window/swap-next)
       ("w =" . balance-windows)
       ("w |" . maximize-window)
       ("w z" . delete-other-windows)
       ("w f" . window/toggle-zoom)
       ("w u" . winner-undo)
       ("w r" . winner-redo)

       ("w t c" . tab-bar-new-tab)
       ("T c" . tab-bar-new-tab)
       ("w t q" . tab/delete)
       ("T d" . tab/delete)
       ("T l" . picker/tab/list)
       ("T o" . tab/open)
       ("T r" . tab/rename)
       ("T y" . tab/copy-identifier)
       ("T 9" . tab/select-ninth)
       ("w t [" . tab-bar-switch-to-prev-tab)
       ("w t ]" . tab-bar-switch-to-next-tab)

       ("RET" . search/toggle-evil-highlighting)
       ("s RET" . search/toggle-evil-highlighting)
       ("/" . picker/line/list)
       ("s l" . picker/line/list)
       ("s L" . picker/line/menu)
       ("s b" . picker/line/multi-buffer/list)
       ("s B" . picker/line/multi-buffer/menu)
       ("s g" . search/rg/run)
       ("s G" . search/rg/menu)
       ("s w" . search/rg/region-or-symbol)
       ("s W" . search/rg/menu)
       ("?" . picker/isearch-history/list)
       ("s h" . picker/isearch-history/list)
       ("s y" . search/copy-identifier)

       ("s c" . picker/command/list)
       ("s k" . picker/kill-ring/list)
       ("s s" . picker/imenu/list)
       ("m" . picker/mark/list)
       ("s m" . picker/mark/list)
       ("j" . picker/jumplist/list)
       ("s j" . picker/jumplist/list)

       ("s p" . completion-preview-mode)
       ("s v" . completion/toggle-stack)
       ("s V" . completion/stack-menu)
       ("s C" . completion/set-stack)

       ("s S" . xref-find-apropos)
       ("s d" . xref-find-definitions)
       ("s D" . eglot-find-declaration)
       ("s r" . xref-find-references)
       ("s i" . eglot-find-implementation)
       ("s t" . eglot-find-typeDefinition)
       ("s I" . code/call/incoming)
       ("c I" . code/call/incoming)
       ("s O" . code/call/outgoing)
       ("c O" . code/call/outgoing)
       ("c f" . eglot-format)
       ("c l" . eglot)
       ("c r" . eglot-rename)
       ("c a" . eglot-code-actions)
       ("c h" . eldoc-doc-buffer)
       ("c i" . eglot-inlay-hints-mode)

       ("d p" . flymake-goto-prev-error)
       ("d n" . flymake-goto-next-error)
       ("d f" . flymake-show-buffer-diagnostics)
       ("d l" . flymake-show-project-diagnostics)
       ("d D" . dape)

       ("g g" . git/status)
       ("g p" . diff-hl-show-hunk)
       ("g s" . diff-hl-stage-current-hunk)
       ("g r" . diff-hl-revert-hunk)
       ("g a" . review/add-hunk)
       ("r h" . review/add-hunk)
       ("g h" . diff-hl-mode)
       ("g H" . global-diff-hl-mode)

       ("a a" . ai/codex/open)

       ("q p" . term/ghostel/open-project)
       ("q t" . term/zmx/open-project)
       ("q l" . picker/term/zmx/list)
       ("q L" . term/zmx/collect)
       ("q G" . picker/term/ghostel/list)
       ("q n" . term/zmx/create)
       ("q d" . term/zmx/delete)
       ("q D" . term/ghostel/stop)
       ("q u" . term/ghostel/rename-buffer)
       ("q y" . term/zmx/copy-identifier)
       ("q Y" . term/ghostel/copy-identifier)
       ("q h" . term-sessions-history)
       ("q o" . term-sessions-store-org-link)
       ("q c" . term/run-project-command)
       ("q r" . send/region-or-buffer-to-last-target)
       ("q R" . send/region-or-buffer)
       ("q g" . term/ghostel/create-in-split)
       ("q z" . term/zmx/open-in-split)
       ("q j" . term/zmx/toggle-for-directory)
       ("q J" . term/ghostel/toggle-for-project-tab)

       ("r s" . review/send-all)
       ("r v" . review/view)
       ("r l" . picker/review/list)
       ("r L" . review/collect)
       ("r y" . review/copy-identifier)

       ("h o" . customize)
       ("h h" . info)
       ("h m" . man)
       ("h f" . describe-function)
       ("h v" . describe-variable)
       ("h c" . describe-command)
       ("h k" . describe-key)
       ("h R" . config/reload)
       ("h E" . config/open)
       ("l" . display-line-numbers-mode)
       ("h l" . display-line-numbers-mode)
       ("s H" . describe-face)))
  (keymap-set leader/map (car binding) (cdr binding)))

(dolist (map (list window/editor-map window/terminal-map))
  (set-keymap-parent map (keymap-lookup leader/map "w"))
  (keymap-set map "v" #'term/zmx/create-right)
  (keymap-set map "%" #'term/zmx/create-right)
  (keymap-set map "s" #'term/zmx/create-below)
  (keymap-set map "\"" #'term/zmx/create-below)
  (keymap-set map "z" #'window/toggle-zoom))
(keymap-set window/editor-map "C-b" #'evil-scroll-page-up)
(keymap-set window/terminal-map "C-b" #'term/ghostel/send-control-b)

(defvar leader/normal-map nil
  "Leader map for Evil normal state.")
(defvar leader/visual-map nil
  "Leader map for Evil visual state.")
(defvar review/visual-map nil
  "Review leader map for Evil visual state.")

(setq leader/normal-map (make-sparse-keymap)
      leader/visual-map (make-sparse-keymap)
      review/visual-map (make-sparse-keymap))

(set-keymap-parent leader/normal-map leader/map)
(set-keymap-parent leader/visual-map leader/map)
(set-keymap-parent review/visual-map (keymap-lookup leader/map "r"))
(keymap-set review/visual-map "a" #'review/add-region)
(keymap-set leader/visual-map "r" review/visual-map)
(defvar buffer/visual-map (make-sparse-keymap))
(set-keymap-parent buffer/visual-map (keymap-lookup leader/map "b"))
(keymap-set buffer/visual-map "R" #'buffer/copy-region-to-scratch)
(keymap-set leader/visual-map "b" buffer/visual-map)
(evil-define-key 'normal 'global (kbd "SPC") leader/normal-map)
(evil-define-key 'visual 'global (kbd "SPC") leader/visual-map)
(evil-define-key '(normal visual) 'global
  (kbd "C-b") window/editor-map)

(defvar magit-mode-map)
(evil-define-key 'normal magit-mode-map (kbd "SPC") leader/normal-map)
(evil-define-key 'visual magit-mode-map (kbd "SPC") leader/visual-map)

(defvar dired-mode-map)
(evil-define-key 'normal dired-mode-map (kbd "SPC") leader/normal-map)
(evil-define-key 'visual dired-mode-map (kbd "SPC") leader/visual-map)

(evil-define-key '(normal visual) 'global
  (kbd "C-p") #'picker/file/list
  (kbd "M-p") #'picker/file/menu)
(evil-define-key 'visual 'global
  (kbd "C-c C-c") #'send/region-or-buffer-to-last-target)
(evil-define-key 'visual 'global
  (kbd "C-c C-r") #'send/region-or-buffer)

(use-package which-key
  :init (which-key-mode 1)
  :diminish which-key-mode
  :config
  (setq which-key-idle-delay 1)
  (which-key-add-keymap-based-replacements
    leader/visual-map "r" (cons "review" review/visual-map))
  (which-key-add-keymap-based-replacements
    window/terminal-map
    "C-b" "send Ctrl-B"
    "v" "new zmx right"
    "%" "new zmx right"
    "s" "new zmx below"
    "\"" "new zmx below")
  (unless completion/which-key-configured
    (which-key-add-key-based-replacements
      "SPC s v" #'completion/describe-stack-binding
      "SPC s V" '("completion stack menu" . completion/stack-menu))
    (setq completion/which-key-configured t))
  (which-key-add-keymap-based-replacements
    leader/map
    "," "project/directory buffers"
    "." "all buffers"
    "b" "buffers"
    "b B" "buffer options menu"

    "p" "projects"
    "W" "worktrees"

    "n" "notes"
    "o I" "create shared inbox note"
    "o R" "move Org note"
    "o F" "find note (choose store)"

    "t" "tasks"

    "o" "org"
    "o v" "toggle Markdown table view"

    "Z" "zen mode"
    "z" "zen mode no zoom"
    "v" "code mode"

    "f" "files"
    "f p" "find file recursively"
    "f P" "configure recursive files"
    "f R" "connect to remote machine"

    "w" "windows"
    "w v" "split right"
    "w %" "split right"
    "w s" "split below"
    "w \"" "split below"
    "w H" "decrease width"
    "w J" "increase height"
    "w K" "decrease height"
    "w L" "increase width"

    "w t" "tabs"
    "T" "tabs"

    "s" "search"
    "s L" "line search options menu"
    "s B" "multi-buffer line search options menu"
    "s G" "ripgrep options menu"
    "s W" "ripgrep options menu"

    "c" "code"
    "d" "diagnostics"

    "g" "git"
    "g p" "preview hunk"
    "g s" "stage hunk"
    "g r" "revert hunk (confirm)"
    "g a" "annotate hunk"
    "g h" "toggle gutter markers"
    "g H" "toggle gutter markers globally"

    "a" "Codex"
    "a a" "open coding agent"

    "q" "terminals"
    "q r" "replay region/buffer, or choose target"
    "q R" "choose target for region/buffer"
    "q g" "create Ghostel split target"
    "q z" "open/create zmx split target"

    "r" "review"
    "r v" "view annotations"

    "h" "help"))

;; SECTION: Startup finalization

(use-package savehist
  :config
  (add-to-list 'savehist-additional-variables 'search-ring)
  (add-to-list 'savehist-additional-variables 'regexp-search-ring)
  (add-to-list 'savehist-additional-variables 'completion/stack-saved)
  (savehist-mode 1)
  (when (boundp 'my/completion-stack-saved)
    (unless completion/stack-saved
      (setq completion/stack-saved (symbol-value 'my/completion-stack-saved)))
    (makunbound 'my/completion-stack-saved)))

(completion/set-stack
 (if (memq completion/stack-saved completion/stack-values)
     completion/stack-saved
   completion/stack-default))

(use-package recentf
  :config (recentf-mode 1))
