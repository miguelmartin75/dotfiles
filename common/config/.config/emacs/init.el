;;; Bootstrap and environment  -*- lexical-binding: t; -*-
;; Fresh machines require Emacs 31.1+ with modules and native Tree-sitter, Git,
;; a C/C++ compiler and linker, ripgrep (`rg'), fd, zmx, aspell, multimarkdown,
;; LaTeX, dvisvgm, and the selected language servers: clangd, rust-analyzer,
;; lua-language-server, ty, typescript-language-server, zls, nimlangserver, and
;; ols.  Difftastic (`difft') is optional and enables structural Magit diffs.
;; Graphical Emacs also requires JetBrains Mono and Symbols Nerd Font Mono.  The
;; macOS provisioner installs Symbols Nerd Font Mono; other systems must install
;; the same font family through their system font installation path.
;; The first startup installs missing packages and Ghostel's native module.
;; After linking this profile into ~/.config, install Tree-sitter grammars with:
;; emacs --batch -Q -l ~/.config/emacs/install-tree-sitter-grammars.el

(require 'package)
(require 'package-vc)

(setq my/config-directory
      (file-name-directory (or load-file-name user-init-file))
      config-path (expand-file-name "init.el" my/config-directory))

(setq package-archives '(("melpa" . "https://melpa.org/packages/")
                         ("elpa" . "https://elpa.gnu.org/packages/")))
;; Package installs can save selections immediately or from after-init-hook.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror 'nomessage)
(unless package--initialized
  (package-initialize))
(require 'use-package)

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
   "03c8ccc6aab24021787aada2be12d64cb1f436e8")
  :defer t)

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
 '(tramp-completion-reread-directory-timeout nil)
 '(tramp-default-method "sshx")
 '(tramp-use-connection-share nil)
 '(warning-suppress-log-types
   '((org-element org-element-cache) (org-element org-element-parser)
     (comp))))
(setq gc-cons-threshold (* 1000 1024 1024)
      read-process-output-max (* 1024 1024)
)

(save-place-mode 1)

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

(defun config/reload ()
  "Reload the active Emacs configuration."
  (interactive)
  (load (or user-init-file config-path) nil nil t))

(defun config/open ()
  "Visit the active Emacs configuration."
  (interactive)
  (find-file (or user-init-file config-path)))

(add-hook 'emacs-lisp-mode-hook #'outline-minor-mode)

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

;;; Editing and remote access

;; backup files
(let ((backup-dir "~/tmp/emacs/backups")
      (auto-saves-dir "~/tmp/emacs/auto-saves/"))
  (dolist (dir (list backup-dir auto-saves-dir))
    (when (not (file-directory-p dir))
      (make-directory dir t)))
  (setq backup-directory-alist `(("." . ,backup-dir)) auto-save-file-name-transforms `((".*" ,auto-saves-dir t))
        auto-save-list-file-prefix (concat auto-saves-dir ".saves-")
        tramp-backup-directory-alist `((".*" . ,backup-dir))
        tramp-auto-save-directory auto-saves-dir))

(setq backup-by-copying t    ; Don't delink hardlinks
      delete-old-versions t  ; Clean up the backups
      version-control t      ; Use version numbers on backups,
      kept-new-versions 5    ; keep some new versions
      kept-old-versions 3)   ; and some old ones, too

(add-hook 'before-save-hook 'delete-trailing-whitespace)
(setq require-final-newline t)

(setq auto-revert-remote-files nil)
(global-auto-revert-mode 1)

(electric-indent-mode 1)
(require 'server)
(setq server-kill-new-buffers t
      server-use-tcp nil
      server-name "main")

(require 'tramp)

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
  (list (regexp-quote "/sshx:aws-login1:")
        "remote-shell" "/bin/bash"))

(connection-local-set-profile-variables
 'remote-direct-async-process
 '((tramp-direct-async-process . t)))

(connection-local-set-profiles
 '(:application tramp :protocol "scp")
 'remote-direct-async-process)

(setq magit-tramp-pipe-stty-settings 'pty)

(setq ob-async-inject-variables "\\borg-babel.+")
(add-hook 'ob-async-pre-execute-src-block-hook
        (lambda ()
           ;; tramp config for async emacs process
           (setq tramp-completion-reread-directory-timeout nil)
           (setq tramp-default-method "sshx")
           (setq tramp-use-connection-share nil))
)

;; Speed up TRAMP
(setq tramp-auto-save-directory "~/tmp/tramp-autosave")
(setq tramp-chunksize nil)

;; iterate over all bindings
(setq ispell-program-name "aspell")
(setq ispell-dictionary "english")

;; line numbers
(column-number-mode 1)
(global-display-line-numbers-mode 0)
(setq display-line-numbers-type 'relative)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)

(defun buffer/copy-file-name ()
  "Copy the full path of the current buffer's file to the kill ring."
  (interactive)
  (let ((file-path (buffer-file-name)))
    (if file-path
        (progn
          (kill-new file-path)
          (message "Copied file path: %s" file-path))
      (message "Current buffer is not associated with a file."))))

;; editing basics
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

(defun buffer/copy-region-to-scratch (beg end)
  (interactive "r")
  (let ((input (buffer-substring beg end))
        (new-buffer (get-buffer-create "*my-buffer*")))
    (pop-to-buffer new-buffer)
    (fundamental-mode)  ;; replace with desired mod
    (insert input)))

(setq c-default-style "bsd" c-basic-offset 4)

(setq-default indent-tabs-mode nil)  ; Use spaces instead of tabs
(setq-default tab-width 2)           ; Set tab width to 2
(setq-default standard-indent 2)     ; Set standard indent to 2

(setq-default lisp-indent-offset 2)  ; lisp
(setq-default c-basic-offset 4)      ; C/C++/Java
(setq-default js-indent-level 2)     ; JavaScript
(setq-default css-indent-offset 2)   ; CSS
(setq-default sgml-basic-offset 2)   ; HTML
(setq-default python-indent-offset 4) ; Python

;;; View, windows and tabs

;; mode line
(setopt mode-line-compact 'long
        project-mode-line t)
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
(use-package which-key
  :init (which-key-mode 1)
  :diminish which-key-mode
  :config
  (setq which-key-idle-delay 1)
)

(use-package tab-bar
  :config
  (setopt tab-bar-select-tab-modifiers '(super)
          tab-bar-tab-hints t))

(defvar my/default-font-size 13.5)

(set-face-attribute 'default nil
  :font (font-spec :family "JetBrains Mono"
                   :size my/default-font-size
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

(defvar-local my/write-mode-line-scale-cookie nil
  "Mode-line face remapping cookie set by `view/writing/enter'.")

(defun view/writing/update-mode-line-scale (enabled)
  "Replace the writing-mode mode-line remapping when ENABLED is non-nil."
  (when enabled
    (when my/write-mode-line-scale-cookie
      (face-remap-remove-relative my/write-mode-line-scale-cookie))
    (setq my/write-mode-line-scale-cookie
          (face-remap-add-relative
           'mode-line
           :height (expt text-scale-mode-step text-scale-mode-amount)))))

(defun view/font/increase () (interactive)
   (text-scale-adjust 0.5)
   (view/writing/update-mode-line-scale my/write-mode-line-scale-cookie)
)

(defun view/font/decrease () (interactive)
   (text-scale-adjust -0.5)
   (view/writing/update-mode-line-scale my/write-mode-line-scale-cookie)
)

(defun view/font/reset () (interactive)
   (text-scale-adjust 0)
   (view/writing/update-mode-line-scale my/write-mode-line-scale-cookie)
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
   (when my/write-mode-line-scale-cookie
     (face-remap-remove-relative my/write-mode-line-scale-cookie))
   (setq my/write-mode-line-scale-cookie nil)
   (display-line-numbers-mode 0)
)

(defun view/writing/exit() (interactive)
   (olivetti-mode 0)
   (text-scale-set 0.0)
   (when my/write-mode-line-scale-cookie
     (face-remap-remove-relative my/write-mode-line-scale-cookie))
   (setq my/write-mode-line-scale-cookie nil)
   (display-line-numbers-mode 1)
)
(defun view/writing/center-buffer() (interactive) (olivetti-mode 1))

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

(defun tab/select-ninth ()
  "Select the ninth tab."
  (interactive)
  (tab-select 9))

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

;;; Evil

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
   (setq evil-search-module 'evil-search)
   (evil-select-search-module 'evil-search-module 'evil-search)
   (evil-set-undo-system 'undo-redo)

   ;; minor mode
   (add-hook 'org-capture-mode-hook 'evil-insert-state)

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

;;; Projects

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
  (let ((others (cl-loop for other in (append my/project-roots my/project-archive-roots)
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
       for entry in my/project-roots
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

(defun project/code/require-container (container)
  "Return the managed bare repository's conventional CONTAINER or signal."
  (let* ((code (nth 2 (project/resolve-paths container)))
         (bare (and code (expand-file-name ".bare" code))))
    (unless (and bare (file-directory-p bare)
                 (not (file-symlink-p bare))
                 (equal "true" (string-trim
                                (project/git/run code (concat "--git-dir=" bare)
                                                "rev-parse" "--is-bare-repository"))))
      (user-error "No managed bare repository in %s" container))
    code))

(defun project/find-container (directory)
  "Recognize a managed code container only when DIRECTORY is its root."
  (when-let* ((code (condition-case nil
                       (project/code/require-container directory)
                     ((file-error user-error) nil))))
    (cons 'my/project code)))

(cl-defmethod project-root ((project (head my/project)))
  (cdr project))

(add-hook 'project-find-functions #'project/find-container)

(defun project/index/remembered-roots ()
  "Return the complete stock remembered roots without pruning missing entries."
  (let ((project-prune-zombie-projects nil))
    (project-known-project-roots)))

(defun project/index/managed-roots ()
  "Return exact stored roots for valid managed containers."
  (let (seen)
    (cl-loop for root in (project/index/remembered-roots)
             for code = (cdr (project/find-container root))
             when (and code (not (member code seen)))
             collect root and do (push code seen))))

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
  (unless (and (file-accessible-directory-p tree)
               (file-equal-p tree (string-remove-suffix "\n"
                                   (project/git/run tree "rev-parse" "--show-toplevel")))
               (file-equal-p repository (string-remove-suffix "\n"
                                         (project/git/run tree "rev-parse" "--path-format=absolute"
                                                         "--git-common-dir"))))
    (user-error "Registered checkout %s is inaccessible or does not belong to %s" tree repository))
  tree)

(defun worktree/git/registered-paths (directory &rest options)
  "Read all registered non-bare worktrees in DIRECTORY with Git OPTIONS."
  (let ((output (apply #'project/git/run directory
                       (append options '("worktree" "list" "--porcelain" "-z")))))
    (cl-loop for entry in (split-string output "\0\0" t)
             for fields = (split-string entry "\0" t)
             for path = (string-remove-prefix "worktree " (car fields))
             unless (member "bare" (cdr fields))
             collect (file-name-as-directory (file-truename path)))))

(defun worktree/project/registered-paths (container)
  "Return all registered non-bare worktree paths of CONTAINER."
  (worktree/git/registered-paths (project/code/require-container container) "--git-dir=.bare"))

(defun worktree/find-enclosing (container path)
  "Find the deepest live registered checkout of CONTAINER containing PATH."
  (let ((repository (expand-file-name ".bare" container)))
    (seq-find (lambda (tree)
                (and (project/path/under-truename-p path tree)
                     (ignore-error user-error (worktree/check tree repository))))
              (seq-sort-by #'length #'> (worktree/project/registered-paths container)))))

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

(defun project/context/set (container worktree)
  "Set the current tab's CONTAINER and optional WORKTREE."
  (tab/set-current-property 'my/project-container container)
  (tab/set-current-property 'worktree/current worktree))

(defun worktree/current ()
  "Return the selected worktree of the current tab."
  (tab/current-property 'worktree/current))

(defun project/resolve-location (path)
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

(defun picker/read-target (category prompt candidates)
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

(defun collect/resolve-targets (targets)
  "Resolve Embark candidate identities or use directly supplied TARGETS."
  (mapcar (lambda (target)
            (if (and (stringp target) (not (string-empty-p target)))
                (or (get-text-property 0 'my/project-identity target) target)
              target))
          (ensure-list targets)))

(defun collect/register-actions (category map &rest commands)
  "Register typed Embark CATEGORY with keymap symbol MAP and aggregate COMMANDS."
  (with-eval-after-load 'embark
    (set-keymap-parent (symbol-value map) embark-general-map)
    (setf (alist-get category embark-keymap-alist) (list map))
    (dolist (command commands)
      (add-to-list 'embark-multitarget-actions command))))

(defun collect/act-on-marked (&optional argument)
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

(defun collect/explicitly-marked-p (targets)
  "Return non-nil if all TARGETS came through the managed marked dispatcher."
  (and targets
       (seq-every-p (lambda (target)
                      (and (stringp target)
                           (get-text-property 0 'my/project-explicit-selection target)))
                    (ensure-list targets))))

(defun collect/owned-category-p (category)
  "Return non-nil if CATEGORY belongs to the managed workflow."
  (memq category '(my/project my/project-existing my/project-archived
                   my/project-note my/project-archived-note
                   my/project-task my/project-archived-task)))

(cl-defun collect/guard-act-all (&rest args &key type run &allow-other-keys)
  "Require marks when the Embark action menu dispatches A for a managed TYPE."
  (if (collect/owned-category-p type)
      (collect/act-on-marked)
    (apply run args)))

(defvar-keymap collect/owned-mode-map
  "A" #'collect/act-on-marked)

(define-minor-mode collect/owned-mode
  "Require explicit marks for managed targets in Embark Collect."
  :keymap collect/owned-mode-map)

(defun collect/enable-owned-mode ()
  "Enable the guarded A key for managed Embark collections."
  (when (collect/owned-category-p (car (embark-embark-collect-candidates)))
    (collect/owned-mode 1)))

(with-eval-after-load 'embark
  (add-hook 'embark-collect-mode-hook #'collect/enable-owned-mode)
  (add-to-list 'embark-around-action-hooks
               '(embark-act-all collect/guard-act-all)))

(defun project/format-labels (roots)
  "Make scope/name labels for validated project ROOTS."
  (mapcar (lambda (root)
            (let ((paths (project/resolve-paths root)))
              (cons (concat (car paths) "/" (cadr paths)) root)))
          roots))

(defun project/read-scope (&optional both)
  "Read a configured scope. Allow the choice of both when BOTH is non-nil."
  (let ((scopes (mapcar #'car my/project-roots)))
    (completing-read "Scope: " (if both (append scopes '("both")) scopes) nil t)))

(defun project/context/resolve (&optional no-prompt no-update)
  "Return the active project's code container.
Resolve the current buffer's managed path first. If no project is active,
ask for an indexed project unless NO-PROMPT is non-nil.
With NO-UPDATE, defer tab changes until the caller completes its operation."
  (let* ((selected (tab/current-property 'my/project-container))
         (worktree (worktree/current))
         (location (unless (equal (bound-and-true-p term-sessions-current-name) "projects-index")
                     (project/resolve-location (or buffer-file-name default-directory))))
         (container (car location)))
    (cond
     ((and container (not no-update))
      (project/context/set container
                              (or (cadr location)
                                  (and (equal selected container) worktree))))
     (container)
     (selected (setq container selected))
     ((not no-prompt)
      (setq container
            (project/code/require-container
             (picker/read-target 'my/project "Project: "
                                (project/format-labels (project/index/managed-roots)))))
      (unless no-update
        (project/context/set container nil))))
    container))

(defun picker/worktree/read (worktrees)
  "Select one registered directory from WORKTREES."
  (picker/read-target 'worktree/current "Worktree: "
                     (mapcar (lambda (tree) (cons (abbreviate-file-name tree) tree))
                             worktrees)))

(defun worktree/require-current ()
  "Return or select a usable worktree for the active managed project."
  (let* ((container (project/context/resolve))
         (worktrees (worktree/project/registered-paths container))
         (repository (expand-file-name ".bare" container))
         (current (worktree/current)))
    (unless (and (member current worktrees)
                 (ignore-error user-error (worktree/check current repository)))
      (let ((usable (seq-filter (lambda (tree)
                                  (ignore-error user-error (worktree/check tree repository)))
                                worktrees)))
        (unless usable
          (user-error "A usable worktree is required for %s" container))
        (setq current (worktree/check (picker/worktree/read usable) repository))))
    (project/context/set container current)
    current))

(defun project/command-directory ()
  "Return the required managed worktree, or cwd in an unmanaged context."
  (if (project/context/resolve t)
      (worktree/require-current)
    default-directory))

(defun worktree/show (container target &optional preserve)
  "Show TARGET in the current pane and commit CONTAINER context.
With PRESERVE, visit the source file's counterpart and numeric position."
  (worktree/check target (expand-file-name ".bare" container))
  (let* ((file (and preserve buffer-file-name))
         (root (and file (worktree/find-enclosing container file)))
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
    (project/context/set container target)))

(defun project/open (&optional root new-tab)
  "Select an indexed project ROOT and open it in this pane or a NEW-TAB."
  (interactive)
  (let* ((container (project/code/require-container
                     (or root (picker/read-target 'my/project "Open project: "
                                                 (project/format-labels (project/index/managed-roots))))))
         (repository (expand-file-name ".bare" container))
         (worktrees (seq-filter (lambda (tree)
                                  (ignore-error user-error (worktree/check tree repository)))
                                (worktree/project/registered-paths container)))
         (target (and worktrees (picker/worktree/read worktrees)))
         (buffer
          (if target
              (dired-noselect (worktree/check target repository))
            (let* ((notes (project/notes/require-directory container))
                   (overview (expand-file-name "project.org" notes)))
              (if (and (file-regular-p overview) (project/path/under-truename-p overview notes))
                  (find-file-noselect overview)
                (dired-noselect container))))))
    (when new-tab
      (let ((tab-bar-new-tab-choice "*scratch*"))
        (tab-bar-new-tab)))
    (switch-to-buffer buffer)
    (project/context/set container target)))

(defun project/open-in-tabs (targets)
  "Open each selected project in a separate tab."
  (interactive (list (picker/read-target 'my/project "Open project: "
                                       (project/format-labels (project/index/managed-roots)))))
  (let ((roots (mapcar #'project/code/require-container (collect/resolve-targets targets))))
    (when (or (and (length< roots 2)
                   (not (collect/explicitly-marked-p targets)))
              (yes-or-no-p (concat "Open each of these projects in a separate tab?\n"
                                    (mapconcat #'identity roots "\n") "\n")))
      (dolist (root roots)
        (project/open root t)))))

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
    (when (or (and (length< overviews 2)
                   (not (collect/explicitly-marked-p targets)))
              (yes-or-no-p (concat "Open these project overviews?\n"
                                    (mapconcat #'cdr overviews "\n") "\n")))
      (dolist (entry overviews)
        (let ((container (car entry)))
          (switch-to-buffer (find-file-noselect (cdr entry)))
          (project/context/set container
                                  (and (equal container (tab/current-property 'my/project-container))
                                       (worktree/current))))))))

(defun project/notes/scaffold (container &optional check-only)
  "Validate CONTAINER's notes paths, creating missing ones unless CHECK-ONLY."
  (let* ((notes (project/notes/require-directory container))
         (directory (expand-file-name "notes" notes))
         (overview (expand-file-name "project.org" notes))
         (name (nth 1 (project/resolve-paths container))))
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

(defun project/remember (&optional targets)
  "Remember explicitly selected existing project containers."
  (interactive)
  (let* ((known (mapcar (lambda (root) (nth 2 (project/resolve-paths root))) (project/index/managed-roots)))
         (targets
          (or (collect/resolve-targets targets)
              (let* ((scope (project/read-scope))
                     (root (expand-file-name (cadr (assoc scope my/project-roots))))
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
                           collect (cons root notes)))
         scaffold completed)
    (when (seq-intersection code known #'equal)
      (user-error "A selected container is already remembered"))
    (when missing
      (setq scaffold (equal (completing-read "Missing notes scaffolding: "
                                           '("Remember only" "Create missing notes") nil t)
                            "Create missing notes")))
    (when scaffold
      (dolist (entry missing) (project/notes/scaffold (car entry) t)))
    (when (yes-or-no-p
           (concat "Remember these projects?\n" (mapconcat #'identity code "\n")
                   (when scaffold
                     (concat "\nCreate missing notes at:\n" (mapconcat #'cdr missing "\n")))
                   "\n"))
      (while code
        (let ((root (pop code)))
          (condition-case err
              (progn
                (project/code/require-container root)
                (when (and scaffold (assoc root missing))
                  (project/notes/scaffold root))
                (project/index/remember-root root)
                (unless (seq-some (lambda (entry) (equal root (nth 2 (project/resolve-paths entry))))
                                  (project/index/managed-roots))
                  (user-error "Stock project.el did not remember %s" root))
                (push root completed))
            ((error quit)
             (user-error "Remember failed for %s: %s. Completed: %S. Unattempted: %S. The runtime list may have changed"
                         root (error-message-string err) (nreverse completed) code)))))
      (message "Remembered %d projects" (length completed)))))

(defun project/forget (&optional targets)
  "Forget selected exact stock project entries and retain their files."
  (interactive)
  (let* ((known (project/index/managed-roots))
         (targets (or (collect/resolve-targets targets)
                      (list (picker/read-target 'my/project "Forget project: "
                                               (project/format-labels known)))))
         (containers (mapcar (lambda (root) (nth 2 (project/resolve-paths root))) targets))
         (remaining (cl-loop for root in (project/index/remembered-roots)
                             for paths = (project/resolve-paths root)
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
                (project/code/require-container root)
                (unless (member root (project/index/remembered-roots))
                  (user-error "Root is no longer remembered: %s" root))
                (project/index/forget-root root)
                (push root completed))
            ((error quit)
             (user-error "Forget failed for %s: %s. Completed: %S. Unattempted: %S. The runtime list may have changed"
                         root (error-message-string err) (nreverse completed) remaining)))))
      (message "Forgot %d project entries" (length completed)))))

(defun worktree/read-start-commit (container)
  "Read a commit, branch, or tag for a new worktree in CONTAINER."
  (let* ((refs (split-string
                (project/git/run container "--git-dir=.bare" "for-each-ref"
                                "--format=%(refname:short)" "refs/heads" "refs/remotes" "refs/tags")
                "\n" t))
         (start (completing-read "Starting point: " refs nil nil nil nil "HEAD")))
    (string-trim
     (project/git/run container "--git-dir=.bare" "rev-parse" "--verify"
                     "--end-of-options" (concat start "^{commit}")))))

(defun project/create ()
  "Create a scoped project with a bare repository and separate notes."
  (interactive)
  (let* ((scope (project/read-scope))
         (code-root (expand-file-name (cadr (assoc scope my/project-roots))))
         (name (read-string "Project directory name: "))
         (container (and (project/valid-name-p name)
                         (nth 2 (project/resolve-paths (expand-file-name (concat "./" name) code-root))))))
    (unless container
      (user-error "Invalid project directory name: %s" name))
    (let* ((notes (project/notes/require-directory container))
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
                      (project/git/run container "init" "--bare" "--" bare)
                    (project/git/run container "clone" "--bare" "--" url bare))
                  (let* ((branches (split-string
                                    (project/git/run container "--git-dir=.bare" "for-each-ref"
                                                    "--format=%(refname:short)" "refs/heads")
                                    "\n" t))
                         (branch (cond
                                  (branches (completing-read "Initial branch: " branches nil t))
                                  ((y-or-n-p "Create an initial orphan worktree? ")
                                   (read-string "Initial branch: " "main")))))
                    (when branch
                      (let ((name (subst-char-in-string ?/ ?- branch)))
                        (unless (project/valid-name-p name)
                          (user-error "Invalid worktree directory name: %s" name))
                        (setq target (expand-file-name (concat "./" name) container)))
                      (if branches
                          (project/git/run container "--git-dir=.bare" "worktree" "add"
                                          "--" target branch)
                        (project/git/run container "--git-dir=.bare" "worktree" "add"
                                        "--orphan" "-b" branch "--" target))))
                  (unless reused
                    (make-directory (file-name-directory (directory-file-name notes)) t)
                    (make-directory notes)
                    (setq created-notes t))
                  (project/notes/scaffold container))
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
            (project/index/remember-root container)
            (unless (seq-some (lambda (root) (equal container (nth 2 (project/resolve-paths root))))
                              (project/index/managed-roots))
              (user-error "Stock project.el did not remember the new container")))
        ((error quit)
         (user-error "Created code at %s and notes at %s. Could not register project: %s. The runtime list may have changed"
                     container notes (error-message-string err))))
      (if target
          (worktree/show container (file-name-as-directory target))
        (project/open container)))))

(defvar-keymap my/project-action-map
  "o" #'project/open-in-tabs
  "e" #'project/open-overview
  "u" #'project/forget)

(defvar-keymap my/project-existing-action-map
  "a" #'project/remember)

(collect/register-actions 'my/project 'my/project-action-map
                             #'project/open-in-tabs #'project/open-overview #'project/forget)
(collect/register-actions 'my/project-existing 'my/project-existing-action-map
                             #'project/remember)

(defvar term-sessions-zmx-program)
(defvar term-sessions-zmx-enrich-process-info)
(declare-function term-sessions--zmx-list-sessions "term-sessions-zmx")

(defun project/path/within-p (path directory)
  "Return non-nil if local PATH is DIRECTORY or below it."
  (and path directory (not (file-remote-p path))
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
  (let ((entry (assoc scope my/project-archive-roots)))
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
  (when (and (require 'term-sessions-zmx nil t)
             (executable-find term-sessions-zmx-program))
    (let ((default-directory temporary-file-directory)
          (term-sessions-zmx-enrich-process-info t))
      (dolist (session (term-sessions--zmx-list-sessions))
        (dolist (path (list (plist-get session :cwd) (plist-get session :start_dir)))
          (when (cl-some (lambda (root) (project/path/within-p path root)) directories)
            (user-error "Close zmx session %s in %s first"
                        (plist-get session :name) path)))))))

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

(defun project/context/rebase-tabs (source destination)
  "Move tab context from SOURCE to DESTINATION, or clear it if absent."
  (dolist (frame (frame-list))
    (let ((tabs (tab-bar-tabs frame)))
      (dolist (tab tabs)
        (when (equal (alist-get 'my/project-container (cdr tab)) source)
          (let ((tree (alist-get 'worktree/current (cdr tab))))
            (setf (alist-get 'my/project-container (cdr tab)) destination
                  (alist-get 'worktree/current (cdr tab))
                  (and destination (project/path/rebase tree source destination))))))
      (tab-bar-tabs-set tabs frame))))

(defun org/document/set-title (title)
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

(defun worktree/check-clean-checkout (tree)
  "Verify tracked and untracked content before deleting TREE."
  (let* ((status '("-c" "core.fsmonitor=false" "status" "--porcelain=v1" "-z"
                   "--untracked-files=all" "--ignored" "--ignore-submodules=none"))
         (entries (split-string (project/git/run tree "ls-files" "-v" "-z") "\0" t))
         flagged)
    (unless (string-empty-p (apply #'project/git/run tree status))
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
                    "\n" (project/git/run tree "rev-parse" "--path-format=absolute" "--git-path" "index")))
            (copy (make-temp-file "project-check-index-"))
            (process-environment (copy-sequence process-environment)))
        (unwind-protect
            (progn
              (copy-file index copy t)
              (setenv "GIT_INDEX_FILE" copy)
              (dolist (flag '("--no-assume-unchanged" "--no-skip-worktree"))
                (apply #'project/git/run tree "update-index" flag "--" flagged))
              (unless (string-empty-p (apply #'project/git/run tree status))
                (user-error "Commit changes hidden by Git index flags in %s first" tree)))
          (delete-file copy))))))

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
        (dolist (root (apply #'append (mapcar #'cdr my/project-roots)))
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

(defun project/operation/plan (operation targets)
  "Resolve active TARGETS and destinations for OPERATION."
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
                             (roots (cdr (assoc scope my/project-roots))))
                        (unless (project/valid-name-p name)
                          (user-error "Expected one project directory name: %s" name))
                        (mapcar (lambda (root)
                                  (file-name-as-directory (expand-file-name (concat "./" name) (file-truename root))))
                                roots)))
                     ('archive (project/archive/resolve-paths scope name)))))
       (list code notes (car destinations) (cadr destinations) nil label)))
   (delete-dups (collect/resolve-targets (or targets (project/context/resolve))))))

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

(defun project/restore (targets)
  "Restore archived TARGETS to the corresponding active scope."
  (project/operation/confirm-and-apply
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
                     (project/roots/local-disjoint-p (assoc scope my/project-roots)))
          (user-error "Restore requires disjoint local project roots for %s" scope))
        (pcase-let* ((`(,code ,notes) (project/archive/resolve-paths scope name))
                     (`(,active-code ,active-notes)
                      (mapcar (lambda (root) (file-name-as-directory (expand-file-name (concat "./" name) (file-truename root))))
                              (cdr (assoc scope my/project-roots)))))
          (list code notes active-code active-notes nil (concat scope "/" name)))))
    (delete-dups (collect/resolve-targets targets)))))

(defvar my/project-archived-action-map (make-sparse-keymap)
  "Embark actions for archived projects.")

(defun picker/project/archive/list ()
  "Browse archived projects and restore entries through Embark R."
  (interactive)
  (let (choices)
    (dolist (entry my/project-archive-roots)
      (let* ((scope (car entry))
             (root (file-name-directory
                    (directory-file-name (car (project/archive/resolve-paths scope "preview"))))))
        (when (file-directory-p root)
          (dolist (path (directory-files root t directory-files-no-dot-files-regexp t))
            (when (file-directory-p (expand-file-name ".bare" path))
              (push (cons (concat scope "/" (file-name-nondirectory path))
                          (file-name-as-directory path))
                    choices))))))
    (when-let* ((path (picker/read-target 'my/project-archived "Archived project (Embark R to restore): "
                                        (nreverse choices))))
      (dired path))))

(defun project/delete-code-and-notes (&optional targets)
  "Delete code and notes for selected managed projects or orphan notes."
  (interactive)
  (unless targets
    (let* ((scope (completing-read "Reset in scope: " my/project-roots nil t))
           (entry (assoc scope my/project-roots))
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
                    (and (project/overview/orphan-p path)
                         (not (project/path/entry-exists-p
                               (expand-file-name (concat "./" (file-name-nondirectory path)) (car roots))))))
              (cl-pushnew (file-name-nondirectory path) choices :test #'equal)))))
      (setq targets
            (mapcar (lambda (name) (expand-file-name (concat "./" name) (car roots)))
                    (completing-read-multiple "Projects to delete (comma-separated): "
                                              (sort choices #'string<) nil t)))))
  (unless targets (user-error "Select project targets first"))
  (project/operation/confirm-and-apply 'reset (project/operation/plan 'reset targets)))

(defun project/delete-marked-code-and-notes (&optional targets)
  "Review code and notes deletion for explicitly marked Embark TARGETS."
  (interactive)
  (unless (collect/explicitly-marked-p targets)
    (user-error "Mark projects with m in Embark Collect, then use A x"))
  (project/delete-code-and-notes targets))

(defun project/delete-legacy-directories ()
  "Review exact legacy notes and explicitly chosen local code directories."
  (interactive)
  (let* ((scope (completing-read "Legacy notes scope: " my/project-roots nil t))
         (entry (assoc scope my/project-roots))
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
                                     (apply #'append (mapcar #'cdr my/project-roots))
                                     (apply #'append (mapcar #'cdr my/project-archive-roots))))
            (when (project/path/within-p protected path)
              (user-error "Selected directory %s contains protected root %s" path protected))))
        (push (list code notes nil nil t (concat scope "/" name)) items)))
    (project/operation/confirm-and-apply 'reset (nreverse items))))

(keymap-set my/project-action-map "r" #'project/rename)
(keymap-set my/project-action-map "d" #'project/delete-code)
(keymap-set my/project-action-map "D" #'project/delete-notes)
(keymap-set my/project-action-map "h" #'project/archive)
(keymap-set my/project-action-map "x" #'project/delete-marked-code-and-notes)
(keymap-set my/project-archived-action-map "R" #'project/restore)
(collect/register-actions 'my/project 'my/project-action-map
                             #'project/rename #'project/delete-code
                             #'project/delete-notes #'project/archive #'project/delete-marked-code-and-notes)
(collect/register-actions 'my/project-archived 'my/project-archived-action-map
                             #'project/restore)

;;; Worktrees

(defun worktree/open ()
  "Select a registered worktree and preserve the current code position."
  (interactive)
  (let* ((container (project/context/resolve nil t))
         (target (picker/worktree/read (worktree/project/registered-paths container))))
    (worktree/show container target t)))

(defun worktree/create ()
  "Create a new branch and worktree, then visit the corresponding code position."
  (interactive)
  (let* ((container (project/code/require-container (project/context/resolve nil t)))
         (branch (read-string "New branch: "))
         (name (subst-char-in-string ?/ ?- branch))
         (target (file-name-as-directory (expand-file-name (concat "./" name) container))))
    (unless (and (project/valid-name-p name)
                 (not (or (file-exists-p (directory-file-name target))
                          (file-symlink-p (directory-file-name target)))))
      (user-error "Worktree path is unavailable: %s" target))
    (if (string-empty-p (string-trim (project/git/run container "--git-dir=.bare"
                                                     "for-each-ref" "--count=1")))
        (progn
          (when (worktree/project/registered-paths container)
            (user-error "Make an initial commit in an existing worktree first"))
          (unless (y-or-n-p "Create an initial orphan worktree? ")
            (user-error "Worktree creation canceled"))
          (project/git/run container "--git-dir=.bare" "worktree" "add"
                          "--orphan" "-b" branch "--" (directory-file-name target)))
      (project/git/run container "--git-dir=.bare" "worktree" "add"
                      "-b" branch "--" (directory-file-name target)
                      (worktree/read-start-commit container)))
    (worktree/show container target t)))

;;; Managed notes and tasks

(require 'org)
(require 'org-capture)
(require 'org-refile)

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

(defun note/require-project (file archived)
  "Validate note FILE against its active or archived notes directory."
  (let* ((container (car (project/resolve-location file)))
         (directory (and container (note/resolve-directory container archived))))
    (unless (and directory (project/path/under-truename-p file directory)
                 (string-suffix-p ".org" file)
                 (file-regular-p file) (not (file-symlink-p file)))
      (user-error "Unavailable project note: %s" file))
    container))

(defun picker/note/read (archived)
  (let* ((container (project/context/resolve nil t))
         (directory (note/resolve-directory container archived))
         (files (when (file-directory-p directory)
                  (directory-files-recursively directory "\\.org\\'")))
         (candidates
          (cl-loop for file in files
                   when (and (project/path/under-truename-p file directory)
                             (not (file-symlink-p file)) (file-regular-p file))
                   collect (cons (file-relative-name file directory) file))))
    (pcase-let ((`(,scope ,name . ,_) (project/resolve-paths container)))
      (picker/read-target
       (if archived 'my/project-archived-note 'my/project-note)
       (format "%s for %s/%s: " (if archived "Archived note" "Note") scope name)
       candidates))))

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
  (let ((origin (current-buffer))
        (files (collect/resolve-targets targets)))
    (when (or (not (or (cdr files) (collect/explicitly-marked-p targets)))
              (org/selection/confirm (format "Visit %d selected notes? " (length files)) files))
      (dolist (file files)
        (let ((container (note/require-project file archived)))
          (find-file file)
          (project/context/update-after-org-visit container origin))))))

(defun note/archive/open (targets)
  (interactive "s")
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
      (let* ((container (note/require-project file archived))
             (source (note/resolve-directory container archived))
             (buffer (find-buffer-visiting file))
             (directory (unless (eq operation 'delete)
                          (note/resolve-directory container (eq operation 'archive))))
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
                (let ((buffer (find-buffer-visiting file))
                      (container (note/require-project file archived)))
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
                     destination (note/resolve-directory container (eq operation 'archive)))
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
                (container (note/require-project file nil)))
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
                       (project/index/managed-roots)))))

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

(defun task/at-heading-p (archived)
  "Whether point is at a TODO heading in the requested project task section."
  (and (org-at-heading-p) (org-get-todo-state)
       (eq (not (null (org-in-archived-heading-p))) (not (null archived)))
       (save-excursion
         (and (org-up-heading-safe)
              (progn
                (while (org-up-heading-safe))
                (equal (point) (task/section-position archived)))))))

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

(defun task/format-label (marker container)
  (pcase-let ((`(,scope ,name . ,_) (project/resolve-paths container)))
    (org-with-point-at marker
      (beginning-of-line)
      (format "%s/%s %s:%d [%s] %s"
              scope name buffer-file-name (line-number-at-pos) (org-get-todo-state)
              (string-join (org-get-outline-path t) " / ")))))

(defun picker/task/read (archived)
  (let* ((container (project/context/resolve nil t))
         (file (project/overview/resolve-file container))
         candidates)
    (unless (file-regular-p file)
      (user-error "Project overview is missing: %s" file))
    (with-current-buffer (find-file-noselect file)
      (org-with-wide-buffer
       (when-let* ((section (task/section-position archived)))
         (goto-char section)
         (let ((end (save-excursion (org-end-of-subtree t t))))
           (while (progn (outline-next-heading) (< (point) end))
             (when-let* ((marker (task/marker-at-point archived)))
               (push (cons (task/format-label marker container) marker) candidates)))))))
    (picker/read-target (if archived 'my/project-archived-task 'my/project-task)
                       (if archived "Archived task: " "Task: ")
                       (nreverse candidates))))

(defun task/open (targets &optional archived)
  "Visit selected task headings, leaving the last task displayed."
  (interactive (list (list (picker/task/read nil))))
  (let ((origin (current-buffer))
        (markers (collect/resolve-targets targets)))
    (when (or (not (or (cdr markers) (collect/explicitly-marked-p targets)))
              (org/selection/confirm
               (format "Visit %d selected tasks? " (length markers))
               (mapcar (lambda (marker)
                         (task/format-label marker (task/require-project marker archived)))
                       markers)))
      (dolist (marker markers)
        (let ((container (task/require-project marker archived)))
          (switch-to-buffer (marker-buffer marker))
          (widen)
          (goto-char marker)
          (beginning-of-line)
          (org-fold-show-context 'org-goto)
          (project/context/update-after-org-visit container origin))))))

(defun task/archive/open (targets)
  (interactive "s")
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
  (let* ((markers (delete-dups (collect/resolve-targets targets)))
         (archived (eq operation 'restore))
         (subtree (memq operation '(delete archive restore)))
         plans state)
    (dolist (marker markers)
      (let* ((container (task/require-project marker archived))
             (label (task/format-label marker container))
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
  (let ((markers (collect/resolve-targets targets)))
    (if (or (cdr markers) (collect/explicitly-marked-p targets))
        (task/confirm-and-apply-operation 'state markers)
      (task/open markers)
      (let ((org-todo-key-trigger t)
            (org-use-fast-todo-selection (or org-use-fast-todo-selection t))
            (current-prefix-arg nil)
            (mark-active nil))
        (call-interactively #'org-todo)))))

(defun task/archive (targets)
  (interactive (list (list (picker/task/read nil))))
  (task/confirm-and-apply-operation 'archive targets))

(defun task/restore (targets)
  (interactive (list (list (picker/task/read t))))
  (task/confirm-and-apply-operation 'restore targets))

(defvar my/workflow-life-file)

(defun task/agenda/with-project-files (function &rest args)
  "Supply indexed overviews while FUNCTION builds or refreshes an agenda."
  (let ((org-agenda-files
         (delete-dups
          (append (org-agenda-files t)
                  (when (and (boundp 'my/workflow-life-file)
                             (file-readable-p my/workflow-life-file))
                    (list my/workflow-life-file))
                  (cl-loop for container in (project/index/managed-roots)
                           for file = (condition-case nil
                                          (project/overview/resolve-file container)
                                        (user-error nil))
                           when (and file (file-regular-p file) (file-readable-p file))
                           collect file)))))
    (apply function args)))

(with-eval-after-load 'org-agenda
  (advice-add 'org-agenda :around #'task/agenda/with-project-files)
  (advice-add 'org-agenda-redo :around #'task/agenda/with-project-files))

(defvar my/project-note-actions
  (define-keymap "o" #'note/open "r" #'note/rename
                 "d" #'note/delete "h" #'note/archive))
(defvar my/project-archived-note-actions
  (define-keymap "o" #'note/archive/open "R" #'note/restore))
(defvar my/project-task-actions
  (define-keymap "o" #'task/open "r" #'task/rename
                 "d" #'task/delete "s" #'task/set-state
                 "h" #'task/archive))
(defvar my/project-archived-task-actions
  (define-keymap "o" #'task/archive/open "R" #'task/restore))

(with-eval-after-load 'embark
  (collect/register-actions 'my/project-note 'my/project-note-actions
                               #'note/open #'note/rename
                               #'note/delete #'note/archive)
  (collect/register-actions 'my/project-archived-note 'my/project-archived-note-actions
                               #'note/archive/open #'note/restore)
  (collect/register-actions 'my/project-task 'my/project-task-actions
                               #'task/open #'task/rename
                               #'task/delete #'task/set-state
                               #'task/archive)
  (collect/register-actions 'my/project-archived-task 'my/project-archived-task-actions
                               #'task/archive/open #'task/restore))
;;; Completion

(defvar consult-async-split-style)
(setq consult-async-split-style nil)

(require 'transient)
(require 'xref)

(defvar ivy-do-completion-in-region)
(defvar ivy-height)
(defvar ivy-height-alist)
(defvar ivy-minibuffer-map)
(defvar ivy-mode)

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

(defconst my/completion-stack-default 'native-consult
  "Completion stack applied when no saved preference is valid.")

(defconst my/completion-stack-values '(native-consult ivy-counsel)
  "Supported completion stack values.")

(defvar my/completion-stack nil
  "Completion stack whose frontend and Xref state is currently applied.")

(defvar my/completion-stack-saved nil
  "Completion stack preference restored and persisted by Savehist.")

(defvar my/completion-stack-native-reader
  completing-read-function
  "Native value of `completing-read-function'.")

(defvar my/completion-stack-native-completion-in-region-function
  completion-in-region-function
  "Native value of `completion-in-region-function'.")

(defvar my/completion-stack-native-xref-show-xrefs-function
  xref-show-xrefs-function
  "Native value of `xref-show-xrefs-function'.")

(defvar my/completion-stack-native-xref-show-definitions-function
  xref-show-definitions-function
  "Native value of `xref-show-definitions-function'.")

(defvar my/completion-stack-which-key-configured nil
  "Whether dynamic Which Key descriptions have been registered.")

(defvar my/ivy-minibuffer-map-configured nil
  "Whether profile-owned Ivy minibuffer bindings have been installed.")

(defconst my/ivy-occur-display-buffer-rule
  '("\\`\\*ivy-occur\\(?: .+\\)?\\*\\(?:<[0-9]+>\\)?\\'"
    (display-buffer-same-window display-buffer-reuse-window))
  "Display Ivy Occur results in the window that launched the reader.")

(defun completion/ivy/configure-minibuffer-map ()
  "Install the profile-owned Ivy minibuffer bindings once."
  (unless my/ivy-minibuffer-map-configured
    (keymap-set ivy-minibuffer-map "C-q" #'embark-collect)
    (setq my/ivy-minibuffer-map-configured t)))

(defun completion/ivy/configure ()
  "Apply the profile-owned Ivy settings."
  (completion/ivy/configure-minibuffer-map)
  (setq ivy-height 14)
  (add-to-list 'display-buffer-alist my/ivy-occur-display-buffer-rule))

(with-eval-after-load 'ivy
  (completion/ivy/configure))

(defun completion/counsel/configure ()
  "Apply the profile-owned Counsel settings."
  (ivy-configure 'counsel-M-x :initial-input ""))

(with-eval-after-load 'counsel
  (completion/counsel/configure))

(with-eval-after-load 'swiper
  (keymap-set swiper-map "C-q" #'ivy-occur)
  (keymap-set swiper-all-map "C-q" #'ivy-occur))

(defun completion/set-stack (stack)
  "Apply completion STACK without changing in-buffer completion.

STACK must be `native-consult' or `ivy-counsel'.  A transition is rejected
while a minibuffer, completion-in-region session, or Transient is active."
  (interactive
   (list
    (intern
     (completing-read "Completion stack: "
                      (mapcar #'symbol-name my/completion-stack-values)
                      nil t))))
  (unless (memq stack my/completion-stack-values)
    (user-error "Unsupported completion stack: %S" stack))
  (unless (eq stack my/completion-stack)
    (when (or (active-minibuffer-window)
              (seq-some
               (lambda (buffer)
                 (buffer-local-value 'completion-in-region-mode buffer))
               (buffer-list))
              (transient-active-prefix))
      (user-error "Finish the active completion or Transient before switching stacks"))
    (let ((previous-stack my/completion-stack)
          (previous-saved my/completion-stack-saved)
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
                  (unless (eq completion-in-region-function
                              my/completion-stack-native-completion-in-region-function)
                    (error "Ivy activation would replace native completion-in-region"))
                  (ivy-mode 1)
                  (unless (and (eq completing-read-function
                                   #'ivy-completing-read)
                               (eq completion-in-region-function
                                   my/completion-stack-native-completion-in-region-function))
                    (error "Ivy did not preserve the completion frontend contract"))
                  (setq xref-show-xrefs-function
                        my/completion-stack-native-xref-show-xrefs-function
                        xref-show-definitions-function
                        my/completion-stack-native-xref-show-definitions-function))
              (when (bound-and-true-p ivy-mode)
                (ivy-mode -1))
              (unless (and (eq completing-read-function
                               my/completion-stack-native-reader)
                           (eq completion-in-region-function
                               my/completion-stack-native-completion-in-region-function))
                (error "Native completion frontend was not restored"))
              (setq xref-show-xrefs-function #'consult-xref
                    xref-show-definitions-function #'consult-xref))
            (setq my/completion-stack stack
                  my/completion-stack-saved stack))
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
               my/completion-stack previous-stack
               my/completion-stack-saved previous-saved)
         (signal (car condition) (cdr condition)))))))

(defun completion/call-with-native (function &rest arguments)
  "Call FUNCTION with ARGUMENTS while the native minibuffer owns completion."
  (let ((ivy-mode nil)
        (completing-read-function #'completing-read-default))
    (apply function arguments)))

(defun completion/dispatch-command (native-command ivy-command)
  "Interactively call NATIVE-COMMAND or IVY-COMMAND for the applied stack."
  (call-interactively
   (if (eq my/completion-stack 'ivy-counsel)
       ivy-command
     native-command)))

(defun picker/command/list ()
  "Select and run a command with the applied completion stack."
  (interactive)
  (completion/dispatch-command
   #'execute-extended-command #'counsel-M-x))

(defun search/incremental ()
  "Search incrementally in the current buffer with the applied stack."
  (interactive)
  (completion/dispatch-command #'isearch-forward #'swiper-isearch))

(defun picker/kill-ring/list ()
  "Select a kill-ring entry with the applied completion stack."
  (interactive)
  (completion/dispatch-command
   #'consult-yank-from-kill-ring #'counsel-yank-pop))

(defun picker/imenu/list ()
  "Select an Imenu entry with the applied completion stack."
  (interactive)
  (completion/dispatch-command #'consult-imenu #'counsel-imenu))

(defun picker/file/recent/list ()
  "Select a recent file with the applied completion stack."
  (interactive)
  (completion/dispatch-command #'consult-recent-file #'counsel-recentf))

(defun picker/isearch-history/list ()
  "Select an Isearch history entry with native Consult presentation."
  (interactive)
  (if (eq my/completion-stack 'ivy-counsel)
      (completion/call-with-native
       #'call-interactively #'consult-isearch-history)
    (call-interactively #'consult-isearch-history)))

(defun completion/toggle-stack ()
  "Toggle between the native Consult and Ivy Counsel completion stacks."
  (interactive)
  (completion/set-stack
   (if (eq my/completion-stack 'native-consult)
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
                (or my/completion-stack my/completion-stack-default))))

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
  (setq consult-buffer-sources '(my/consult-live-buffer-source)))

(use-package ivy
  :preface
  (config/package/install-pinned
   'ivy '(:url "https://github.com/abo-abo/swiper.git")
   "0d02f5063d36ff4fa6138f0973c83c6d3874fba0")
  :commands ivy-occur)

(use-package swiper
  :preface
  (config/package/install-pinned
   'swiper '(:url "https://github.com/abo-abo/swiper.git")
   "0d02f5063d36ff4fa6138f0973c83c6d3874fba0")
  :commands (swiper-all swiper-isearch))

(use-package counsel
  :preface
  (config/package/install-pinned
   'counsel '(:url "https://github.com/abo-abo/swiper.git")
   "0d02f5063d36ff4fa6138f0973c83c6d3874fba0")
  :commands (counsel-M-x
             counsel-imenu
             counsel-recentf
             counsel-switch-buffer
             counsel-yank-pop))

(use-package embark
  :preface
  (config/package/install-pinned
   'embark '(:url "https://github.com/oantolin/embark.git")
   "87e53827cf6659dcc4ac4e54be9af34aeca44f6e")
  :demand t
  :bind ("C-c ." . embark-act)
  :config
  (defvar-keymap my/embark-project-map
    "f" #'project-forget-project)
  (add-to-list 'embark-keymap-alist
               '(project my/embark-project-map))
  (keymap-set embark-collect-mode-map "m" #'embark-select))

(defun picker/project/remembered/list ()
  "Switch to a remembered project."
  (interactive)
  (project-switch-project
   (completing-read
    "Select remembered project: "
    (completion-table-with-metadata
     (project-known-project-roots)
     '((category . project)))
    nil t)))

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
      case-fold-search t
      search-upper-case nil
      evil-ex-search-case 'insensitive
      ivy-case-fold-search-default t)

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

(add-hook 'embark-candidate-collectors
          #'completion/list-candidates -90)

(defun completion/collect ()
  "Collect candidates from the active native completion UI."
  (interactive)
  (if (minibufferp)
      (embark-collect)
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
;; Buffer-local CAPFs run before global ones, so put file completion ahead of
;; Eglot in managed buffers.  It returns nil for ordinary code identifiers.
(add-hook 'eglot-managed-mode-hook
          (lambda ()
            (add-hook 'completion-at-point-functions
                      #'completion/file-at-point -90 t)
            (completion-preview-mode (if (eglot-managed-p) 1 -1))))

(global-completion-preview-mode -1)
(define-key evil-insert-state-map (kbd "C-SPC") #'completion-help-at-point)
(define-key evil-insert-state-map (kbd "M-/") #'dabbrev-expand)
(define-key evil-insert-state-map (kbd "C-M-/") #'dabbrev-completion)

(keymap-global-set "C-x b" #'picker/buffer/list)
(keymap-global-set "M-x" #'picker/command/list)

;;; Pickers

(require 'dired)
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
(defvar my/completion-stack)

(defconst my/file-picker-fd-base-args
  '("fd" "--full-path" "--color=never" "--type" "f" "--exclude" ".git")
  "Base fd arguments shared by Consult and the fzf adapter.")

(defconst my/file-picker-remote-find-args
  '("find" "." "-type" "d" "-name" ".git" "-prune" "-name" ""
    "-o" "-type" "f")
  "Portable remote find arguments used when fd is unavailable.")

(defconst my/file-picker-fzf-default-args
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

(defvar my/file-picker-result nil
  "Dynamically bound result recorded when a file prompt exits early.")

(defvar my/file-picker-active-ivy-fzf-session nil
  "Active repository-owned Ivy fzf session, or nil.")

(defvar-local my/file-picker-kind nil
  "Discovery kind of the current file picker minibuffer.")

(defvar-local my/file-picker-root nil
  "Unabbreviated root of the current file picker minibuffer.")

(defvar-keymap my/file-picker-minibuffer-map
  :doc "Keymap added locally to native file picker minibuffers."
  "C-c C-r" #'picker/file/toggle-discovery-mode)

(defvar-keymap my/file-picker-ivy-fzf-map
  :doc "Keymap composed with Ivy for the repository-owned fzf reader."
  "C-c C-r" #'picker/file/toggle-discovery-mode
  "C-c p" #'picker/file/fzf/session/scope-to-project
  "C-q" #'picker/file/fzf/session/export-to-dired
  "C-c C-o" #'picker/file/fzf/session/export-to-dired)

(defun picker/file/record-jump-after-visit (source-marker visited-buffer)
  "Record SOURCE-MARKER after VISITED-BUFFER successfully changes buffers."
  (when (and (buffer-live-p visited-buffer)
             (not (eq (marker-buffer source-marker) visited-buffer)))
    (evil-set-jump source-marker)))

(defun picker/file/configure-minibuffer (kind root)
  "Configure the current minibuffer for KIND below ROOT."
  (setq-local my/file-picker-kind kind
              my/file-picker-root root)
  (use-local-map
   (make-composed-keymap my/file-picker-minibuffer-map (current-local-map))))

(defun picker/file/toggle-discovery-mode ()
  "Exit the active file prompt and request its other discovery mode."
  (interactive)
  (unless (and (minibufferp) my/file-picker-kind my/file-picker-root)
    (user-error "No file picker is active"))
  (let ((input (minibuffer-contents-no-properties)))
    (when (and (memq my/file-picker-kind '(hierarchical project))
               (string-match "\\`/\\([^/:]+\\):" input)
               (assoc-string (match-string 1 input) tramp-methods)
               (or (not (file-remote-p input))
                   (string-empty-p
                    (or (tramp-file-name-host
                         (tramp-dissect-file-name input t))
                        ""))))
      (user-error "Complete the remote host before recursive search"))
    (setq my/file-picker-result
          (list (if (memq my/file-picker-kind '(hierarchical project))
                    'toggle-recursive
                  'toggle-hierarchical)
                input))
    (abort-recursive-edit)))

(defun picker/file/read-prompt-result (kind root function)
  "Run one KIND prompt below ROOT by calling FUNCTION."
  (let ((my/file-picker-result nil)
        result)
    (condition-case nil
        (setq result
              (list 'selected
                    (minibuffer-with-setup-hook
                        (lambda ()
                          (picker/file/configure-minibuffer kind root))
                      (funcall function))))
      (quit
       (setq result (or my/file-picker-result '(cancel)))))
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
    (picker/file/read-prompt-result
     'hierarchical root
     (lambda ()
       (read-file-name "Find file: " read-root nil nil read-initial)))))

(defun picker/file/project/read (project root initial)
  "Read one PROJECT file below ROOT with relative display and INITIAL text."
  (let (candidates)
    (dolist (file (project-files project))
      (let ((absolute (if (file-name-absolute-p file)
                          file
                        (expand-file-name file root))))
        (push (cons (file-relative-name absolute root) absolute) candidates)))
    (setq candidates (nreverse candidates))
    (unless candidates
      (user-error "Project has no files"))
    (picker/file/read-prompt-result
     'project root
     (lambda ()
       (let* ((display
               (completing-read
                (format "Find file in %s: " root)
                candidates nil t initial 'file-name-history))
              (selected
               (or (assoc-string display candidates)
                   (assoc-string display candidates completion-ignore-case))))
         (cdr selected))))))

(defun picker/file/fd/build-argv (args)
  "Translate stack-neutral Transient ARGS into one fd argv list."
  (let ((result (copy-sequence my/file-picker-fd-base-args)))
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
    (picker/file/read-prompt-result
     'recursive root
     (lambda ()
       (if portable-find
           (let ((consult-find-args
                  (if (member "--follow" args)
                      (append '("find" "-L")
                              (cdr my/file-picker-remote-find-args))
                    my/file-picker-remote-find-args)))
             (consult-find root initial))
         (consult-fd root initial))))))

(defun picker/file/fzf/session/current-generation-p (session generation)
  "Return non-nil when SESSION still owns GENERATION."
  (and (picker/file/fzf/session/active session)
       (eq session my/file-picker-active-ivy-fzf-session)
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
  (when (eq session my/file-picker-active-ivy-fzf-session)
    (setq my/file-picker-active-ivy-fzf-session nil)))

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
                                      (cdr my/file-picker-remote-find-args))
                            my/file-picker-remote-find-args)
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
  (let* ((session my/file-picker-active-ivy-fzf-session)
         (candidate (and (boundp 'ivy-last)
                         ivy-last
                         (ivy-state-current ivy-last))))
    (when (and session
               (picker/file/fzf/session/active session)
               (stringp candidate)
               (not (string-empty-p candidate)))
      (let ((file (expand-file-name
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
  (let ((session my/file-picker-active-ivy-fzf-session))
    (unless (and session (picker/file/fzf/session/active session))
      (user-error "No safe fzf file session is active"))
    (let* ((enable-recursive-minibuffers t)
           (root (with-current-buffer (picker/file/fzf/session/origin-buffer session)
                   (if (project/context/resolve t)
                       (worktree/require-current)
                     (file-name-as-directory (project-root (project-current t)))))))
      (setf (picker/file/fzf/session/root session) root)
      (setq-local my/file-picker-root root)
      (picker/file/fzf/session/restart-for-query session (transient-args 'picker/file/menu)
                                            (minibuffer-contents-no-properties)))))

(defun picker/file/fzf/session/export-to-dired ()
  "Exit Ivy and open a Dired snapshot of the active safe fzf candidates."
  (interactive)
  (let ((session my/file-picker-active-ivy-fzf-session))
    (unless (and session
                 (picker/file/fzf/session/active session))
      (user-error "No safe fzf file session is active"))
    (let* ((root (picker/file/fzf/session/root session))
           (files
            (mapcar (lambda (candidate)
                      (expand-file-name candidate root))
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
         (my/file-picker-active-ivy-fzf-session session)
         (my/file-picker-result nil)
         selected
         result)
    (unwind-protect
        (progn
          (condition-case nil
              (setq selected
                    (minibuffer-with-setup-hook
                        (lambda ()
                          (setq-local my/file-picker-kind 'recursive
                                      my/file-picker-root root)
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
                       :keymap my/file-picker-ivy-fzf-map
                       :sort nil
                       :update-fn #'picker/file/fzf/session/preview-current-file
                       :caller 'my/file-picker-ivy-fzf)))
            (quit
             (setq result (or my/file-picker-result '(cancel)))))
          (unless result
            (setq result
                  (if (buffer-live-p
                       (picker/file/fzf/session/export-buffer session))
                      '(cancel)
                    (if (stringp selected)
                        (list
                         'selected
                         (expand-file-name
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
    (if (eq my/completion-stack 'ivy-counsel)
        (setq result (picker/file/fzf/read root initial args))
      (setq result
            (picker/file/consult/read-recursive
             root consult-initial args remote)))
    result))

(defun picker/file/open-selection (kind root initial &optional project)
  "Run one frontend-neutral file transaction of KIND below ROOT.

INITIAL seeds the first prompt.  PROJECT supplies the public project object
when KIND is `project'."
  (let ((source-marker (point-marker))
        (current-kind kind)
        (current-root root)
        (current-initial initial)
        (literal-initial (memq kind '(hierarchical project)))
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
                       (if (eq my/completion-stack 'native-consult)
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
  (picker/file/open-recursively-with-options
   (if (project/context/resolve t)
       (worktree/require-current)
     (if-let* ((project (project-current)))
         (project-root project)
       default-directory))))

(transient-define-prefix picker/file/menu ()
  "Configure recursive file discovery for either completion stack."
  :value my/file-picker-fzf-default-args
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
  (let (candidates)
    (dolist (source (tramp-get-completion-function "sshx"))
      (dolist (destination (funcall (car source) (cadr source)))
        (when (cadr destination)
          (push (if (car destination)
                    (concat (car destination) "@" (cadr destination))
                  (cadr destination))
                candidates))))
    (let ((destination
           (completing-read "Remote machine: "
                            (delete-dups (nreverse candidates)) nil nil)))
      (unless (string-match-p
               "\\`\\(?:[[:alnum:]_.-]+@\\)?[[:alnum:]_][[:alnum:]_.-]*\\'"
               destination)
        (user-error "Enter an SSH alias, hostname, or user@host"))
      (picker/file/hierarchical/list (concat "/sshx:" destination ":~/")))))

;;; Buffers and search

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
(defvar my/completion-stack)

(defconst my/search-line-default-args
  '("--case=insensitive" "--origin=point")
  "Default saved arguments for current-buffer line search.")

(defconst my/search-lines-default-args
  '("--case=insensitive" "--scope=all")
  "Default saved arguments for multi-buffer line search.")

(defconst my/search-buffer-default-args
  '("--case=insensitive" "--scope=all")
  "Default saved arguments for buffer selection.")

(defconst my/search-ripgrep-default-args
  '("--root=project" "--hidden" "--no-ignore" "--case=insensitive"
    "--matching=regexp" "--context=0")
  "Default saved arguments for ripgrep search.")

(defconst my/search-rg-base-arguments
  '("rg" "--json" "--line-buffered" "--color=never" "--no-heading"
    "--with-filename" "--line-number" "--max-columns=1000")
  "Arguments common to every repository-owned ripgrep process.")

(defvar my/consult-live-buffer-source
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

(defvar my/search-active-rg-session nil
  "Active repository-owned Ivy ripgrep session, or nil.")

(defvar-keymap my/search-rg-map
  :doc "Keymap added to the repository-owned Ivy ripgrep reader."
  "C-q" #'search/rg/session/export-to-grep
  "C-c C-o" #'search/rg/session/export-to-grep)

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

(defun picker/buffer/project/candidates ()
  "Return public project buffers and files as a completion alist."
  (let* ((project (project-current t))
         (root (file-name-as-directory (project-root project)))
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
         (if (eq my/completion-stack 'ivy-counsel)
             (progn
               (when start
                 (goto-char start))
               (swiper-isearch))
           (consult-line nil start)))))))

(defun picker/line/consult/read (buffers args)
  "Search BUFFERS through Consult using stack-neutral ARGS."
  (let ((case-fold-search (search/case-fold-p args))
        (completion-ignore-case (search/case-fold-p args)))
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
             (if (eq my/completion-stack 'ivy-counsel)
                 (completion/call-with-native
                  #'picker/line/consult/read buffers args)
               (picker/line/consult/read buffers args)))
         (let ((case-fold-search (search/case-fold-p args))
               (completion-ignore-case (search/case-fold-p args))
               (ivy-case-fold-search-default (search/ivy/case-fold-setting args)))
           (if (eq my/completion-stack 'ivy-counsel)
               (swiper-all)
             (consult-line-multi t))))))))

(defun picker/buffer/project/list ()
  "Select a live project buffer or project file through completion."
  (let* ((candidates (picker/buffer/project/candidates))
         (display (completing-read "Project buffer: " candidates nil t))
         (selected (cdr (assoc-string display candidates completion-ignore-case))))
    (if (bufferp selected)
        (switch-to-buffer selected)
      (find-file selected))))

(defun picker/buffer/list ()
  "Select a buffer with the applied completion stack and saved scope."
  (interactive)
  (let* ((args (transient-args 'picker/buffer/menu))
         (completion-ignore-case (search/case-fold-p args))
         (ivy-case-fold-search-default (search/ivy/case-fold-setting args)))
    (if (string-equal (search/option-value "--scope=" args "all") "project")
        (if (eq my/completion-stack 'ivy-counsel)
            (picker/buffer/project/list)
          (consult-project-buffer))
      (picker/buffer/open/list))))

(defun picker/buffer/context/list ()
  "Select an open buffer in the current project or current directory."
  (interactive)
  (let* ((container (project/context/resolve t))
         (project (unless container (project-current)))
         (directory (expand-file-name default-directory))
         (buffers
          (cond
           (container
            (let ((notes (ignore-error user-error (project/notes/require-directory container))))
              (seq-filter
               (lambda (buffer)
                 (let ((path (or (buffer-file-name buffer)
                                 (buffer-local-value 'default-directory buffer))))
                   (and path (not (file-remote-p path))
                        (or (file-in-directory-p path container)
                            (and notes (file-in-directory-p path notes))
                            (member path (list container notes))))))
               (buffer-list))))
           (project (project-buffers project))
           (t (seq-filter
               (lambda (buffer)
                 (equal directory
                        (expand-file-name
                         (buffer-local-value 'default-directory buffer))))
               (buffer-list)))))
         (selected
          (completing-read
           (if (or container project) "Project buffer: " "Directory buffer: ")
           (mapcar #'buffer-name buffers)
           nil t)))
    (switch-to-buffer selected)))

(defun picker/buffer/open/list ()
  "Select an open buffer using the active completion stack."
  (interactive)
  (if (eq my/completion-stack 'ivy-counsel)
      (search/call-with-abort-restoration #'counsel-switch-buffer)
    (consult-buffer)))

(defun search/rg/build-json-argv (args query)
  "Translate recognized ARGS and QUERY into one argv-only rg command."
  (let ((result (copy-sequence my/search-rg-base-arguments))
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

(defun search/rg/read-with-consult (root initial args)
  "Run Consult ripgrep below ROOT with INITIAL and translated ARGS."
  (let ((default-directory root)
        (consult-async-split-style nil)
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
       (eq session my/search-active-rg-session)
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
  (when (eq session my/search-active-rg-session)
    (setq my/search-active-rg-session nil)))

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
  (when (and candidate (window-live-p (search/rg/session/origin-window session)))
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

(defun search/rg/session/visit-selection (session display)
  "Visit typed metadata on accepted Ivy DISPLAY."
  (let ((candidate (get-text-property 0 'search/rg/candidate display)))
    (unless candidate
      (user-error "No ripgrep match is selected"))
    (find-file (search/rg/candidate/file candidate))
    (project/context/resolve t)
    (goto-char (point-min))
    (forward-line (1- (search/rg/candidate/line candidate)))
    (move-to-column (1- (search/rg/candidate/column candidate)))
    (setf (search/rg/session/visited session) t)))

(defun search/rg/session/preview-or-visit-selection (session display)
  "Preview DISPLAY until Ivy exits, then visit it after origin restoration."
  (let ((candidate (get-text-property 0 'search/rg/candidate display)))
    (unless candidate
      (user-error "No ripgrep match is selected"))
    (if (eq ivy-exit 'done)
        (search/rg/session/visit-selection session display)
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
  (let ((session my/search-active-rg-session))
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
         (my/search-active-rg-session session))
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
             :keymap my/search-rg-map
             :sort nil
             :matcher (lambda (_regexp candidates) candidates)
             :update-fn 'auto
             :action (lambda (display) (search/rg/session/preview-or-visit-selection session display))
             :unwind (lambda () (search/rg/session/restore-origin session))
             :caller 'search/rg/read-with-ivy))
          (unless (or (search/rg/session/visited session)
                      (search/rg/session/export-buffer session))
            (search/rg/session/restore-origin session)
            (when (search/rg/session/preview-candidate session)
              (search/rg/session/visit-selection
               session
               (search/rg/candidate/format-for-ivy
                (search/rg/session/preview-candidate session) root)))))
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
    (if (or (eq my/completion-stack 'native-consult)
            (file-remote-p root))
        (let ((function #'search/rg/read-with-consult))
          (if (eq my/completion-stack 'ivy-counsel)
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
  :value my/search-line-default-args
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
  :value my/search-lines-default-args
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

(transient-define-prefix picker/buffer/menu ()
  "Configure buffer selection for either completion stack."
  :value my/search-buffer-default-args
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

(transient-define-prefix search/rg/menu ()
  "Configure ripgrep search for either completion stack."
  :value my/search-ripgrep-default-args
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

(defun picker/mark/list ()
  "Show Evil marks in the native marks view."
  (interactive)
  (call-interactively #'evil-show-marks))

(defun picker/jumplist/list ()
  "Show Evil jumps in the native jumps view."
  (interactive)
  (call-interactively #'evil-show-jumps))

;;; Code, Git and diagnostics

(use-package magit
  :ensure t
  :commands (magit-status magit-status-setup-buffer)
  :init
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

(when (executable-find "difft")
  (use-package difftastic-bindings
    :preface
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
    (difftastic-bindings-mode 1)))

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
         . eglot-ensure)
  :config
  ;; Install clangd, rust-analyzer, lua-language-server, ty,
  ;; typescript-language-server, zls, nimlangserver, and ols outside Emacs.
  ;; A TRAMP project requires its server executable on the remote host PATH.
  ;; Emacs 31 already knows the contract servers for C, C++, Rust, Lua,
  ;; JavaScript, TypeScript, Zig, and Odin.  Prefer ty for Python because
  ;; Eglot manages one server per buffer.  Ruff can replace ty explicitly,
  ;; but it is not started as a concurrent second server.
  (setf (alist-get '(python-mode python-ts-mode)
                   eglot-server-programs nil nil #'equal)
        '("ty" "server"))
  (add-to-list 'eglot-server-programs '(nim-mode . ("nimlangserver")))

  ;; These aliases exist only in an active Eglot buffer.  The owned leader
  ;; hierarchy is rebuilt separately in Phase 6.
  (keymap-set eglot-mode-map "C-c e f" #'eglot-format)
  (keymap-set eglot-mode-map "C-c e a" #'eglot-code-actions)
  (keymap-set eglot-mode-map "C-c e r" #'eglot-rename)
  (keymap-set eglot-mode-map "C-c e h" #'eldoc-doc-buffer)
  (keymap-set eglot-mode-map "C-c e d" #'xref-find-definitions)
  (keymap-set eglot-mode-map "C-c e R" #'xref-find-references)
  (keymap-set eglot-mode-map "C-c e D" #'eglot-find-declaration)
  (keymap-set eglot-mode-map "C-c e i" #'eglot-inlay-hints-mode)
  (keymap-set eglot-mode-map "C-c e t" #'eglot-find-typeDefinition))

(setq xref-search-program (if (executable-find "rg") 'ripgrep 'grep))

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

;; languages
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

(defun git/status ()
  "Open Magit for this tab's checkout, preserving ordinary Magit prompting elsewhere."
  (interactive)
  (if (project/context/resolve t)
      (magit-status (worktree/require-current))
    (call-interactively #'magit-status)))

(defvar my/project-commands nil
  "Project-local alist of task labels and shell commands.
Define at least `Compile' and `Test' in the project's .dir-locals.el.")

(put 'my/project-commands 'safe-local-variable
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
(require 'treesit)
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
(setopt which-func-modes t)
(which-function-mode 1)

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
  (add-hook hook #'code/treesit/setup))

(use-package flyspell
  :hook ((prog-mode . flyspell-prog-mode)
         (text-mode . flyspell-mode))
  :config
  (setq flyspell-prog-text-faces
      (delq 'font-lock-string-face
             flyspell-prog-text-faces))
)

(defun code/call/incoming ()
  "Show calls coming into the symbol at point."
  (interactive)
  (eglot-show-call-hierarchy 'incoming))

(defun code/call/outgoing ()
  "Show calls going out from the symbol at point."
  (interactive)
  (eglot-show-call-hierarchy 'base))

;;; Markdown

(use-package markdown-mode
  :ensure t
  :mode ("README\\.md\\'" . gfm-mode)
  :init
  (setq markdown-command "multimarkdown"
        markdown-indent-on-enter 'indent-and-new-item))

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

(with-eval-after-load 'markdown-mode
  (keymap-set markdown-mode-map "RET" #'markdown/return-classic)
  (keymap-set markdown-mode-map "TAB" #'markdown/indent-item-or-tab)
  (keymap-set markdown-mode-map "<tab>" #'markdown/indent-item-or-tab)
  (keymap-set markdown-mode-map "S-TAB" #'markdown/promote-item-or-tab)
  (keymap-set markdown-mode-map "<backtab>" #'markdown/promote-item-or-tab))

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

(with-eval-after-load 'markdown-ts-mode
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

(defconst my/markdown-nonparagraph-properties
  '(markdown-blockquote markdown-hr
    markdown-yaml-metadata-begin markdown-yaml-metadata-end
    markdown-yaml-metadata-section markdown-metadata-key
    markdown-metadata-value markdown-metadata-markup)
  "Text properties identifying non-paragraph Markdown blocks.")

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
      (let (current-bounds adjacent-bounds current-heading adjacent-heading invalid)
        (save-excursion
          (when (or (markdown-code-block-at-point-p)
                    (looking-at-p (concat "[ \t]*" markdown-regex-html-tag))
                    (markdown-line-is-reference-definition-p)
                    (seq-some
                     (lambda (property)
                       (get-text-property (line-beginning-position) property))
                     my/markdown-nonparagraph-properties))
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
          (when (or (markdown-heading-at-point)
                    (markdown-list-item-at-point-p)
                    (markdown-table-at-point-p)
                    (markdown-code-block-at-point-p)
                    (looking-at-p (concat "[ \t]*" markdown-regex-html-tag))
                    (markdown-line-is-reference-definition-p)
                    (seq-some
                     (lambda (property)
                       (get-text-property (line-beginning-position) property))
                     my/markdown-nonparagraph-properties))
            (user-error "Not in an ordinary Markdown paragraph"))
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
          (setq adjacent-start (point)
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
                    (and (not up) (not (= adjacent-start (if up
                                                (save-excursion
                                                  (goto-char current-start)
                                                  (forward-line -1)
                                                  (while (and (looking-at-p "[ \t]*$")
                                                              (not (bobp)))
                                                    (forward-line -1))
                                                  (point))
                                              (save-excursion
                                                (goto-char current-end)
                                                (forward-line 1)
                                                (while (and (looking-at-p "[ \t]*$")
                                                            (not (eobp)))
                                                  (forward-line 1))
                                                (point)))))))
            (user-error "Adjacent Markdown block is not a paragraph"))
          (goto-char adjacent-start)
          (when (or (markdown-heading-at-point)
                    (markdown-list-item-at-point-p)
                    (markdown-table-at-point-p)
                    (markdown-code-block-at-point-p)
                    (looking-at-p (concat "[ \t]*" markdown-regex-html-tag))
                    (markdown-line-is-reference-definition-p)
                    (seq-some
                     (lambda (property)
                       (get-text-property (line-beginning-position) property))
                     my/markdown-nonparagraph-properties))
            (user-error "Adjacent Markdown block is not a paragraph"))
          (dolist (bounds (list (cons current-start current-end)
                                (cons adjacent-start adjacent-end)))
            (goto-char (car bounds))
            (while (and (not invalid) (<= (point) (cdr bounds)))
              (when (or (markdown-heading-at-point)
                        (markdown-list-item-at-point-p)
                        (markdown-table-at-point-p)
                        (markdown-code-block-at-point-p)
                        (looking-at-p (concat "[ \t]*" markdown-regex-html-tag))
                        (markdown-line-is-reference-definition-p)
                        (seq-some #'markdown-text-property-at-point
                                  my/markdown-nonparagraph-properties)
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

(add-hook 'markdown-ts-mode-hook #'markdown/install-structural-bindings)
(add-hook 'markdown-mode-hook #'markdown/install-structural-bindings)
(add-to-list
 'auto-mode-alist
 `("\\.md\\'" .
   ,(lambda ()
      (if (treesit-ready-p '(markdown markdown-inline) t)
          (progn
            (require 'markdown-ts-mode)
            (markdown-ts-mode))
        (if (string-equal (file-name-nondirectory buffer-file-name)
                          "README.md")
            (gfm-mode)
          (markdown-mode))))))

;;; Org and general notes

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

(defcustom my/work-shared-directory
  (expand-file-name "~/morg/shared/")
  "Shared personal Org and Markdown store."
  :type 'directory)

(defcustom my/work-private-directory
  (expand-file-name "~/morg/private/")
  "Private Org and Markdown store."
  :type 'directory)

(defcustom my/workflow-life-file
  (expand-file-name "notes/irl/life.org" my/work-shared-directory)
  "Optional non-work Org file included in the agenda when it exists."
  :type 'file)

(defun note/store/directory (store)
  "Return STORE's note directory, accepting only shared or private."
  (pcase store
    ("shared" my/work-shared-directory)
    ("private" my/work-private-directory)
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
  (unless (file-exists-p my/workflow-life-file)
    (let ((buffer (get-file-buffer my/workflow-life-file)))
      (when (and buffer (buffer-modified-p buffer))
        (user-error "Life capture file has unsaved contents"))
      (make-directory (file-name-directory my/workflow-life-file) t)
      (with-temp-buffer
        (insert "* Backlog\n** Inbox\n\n"
                "* Areas\n** Ideas\n** Writing Ideas\n"
                "** Startup Ideas\n** Research Ideas\n")
        (write-region (point-min) (point-max) my/workflow-life-file
                      nil 'silent nil 'excl))
      (when buffer
        (with-current-buffer buffer
          (revert-buffer t t)))))
  my/workflow-life-file)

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

(with-eval-after-load 'org-roam
  (cl-defmethod org-roam-node-slug :around ((node org-roam-node))
    (replace-regexp-in-string "_" "-" (cl-call-next-method))))

(defun note/roam/activate-store (store)
  "Activate STORE's separately scoped Org-roam directory and database.

Private indexing is limited to projects because the private store also
contains legacy imports.  An unfinished capture must be finalized first."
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

(add-hook 'org-mode-hook
          (lambda ()
            (add-hook 'after-save-hook #'note/roam/update-saved-note nil t)))

(defun picker/roam/shared/list ()
  "Find a shared Org-roam node, capturing new titles into the shared inbox."
  (interactive)
  (note/roam/activate-store "shared")
  (let ((node (org-roam-node-read)))
    (if (org-roam-node-file node)
        (org-roam-node-visit node current-prefix-arg)
      (note/roam/capture-note (org-roam-node-title node)
                                (expand-file-name "inbox/" my/work-shared-directory)))))

(defun picker/roam/list ()
  "Choose a store and find one of its Org-roam notes."
  (interactive)
  (let ((store (picker/note/store/read)))
    (if (equal store "shared")
        (picker/roam/shared/list)
      (note/roam/activate-store store)
      (org-roam-node-visit (org-roam-node-read nil nil nil t) current-prefix-arg))))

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
    (note/roam/capture-note title (expand-file-name "inbox/" my/work-shared-directory))))

(defun note/refile ()
  "Move the current Org note to a category or project while preserving IDs.

Require a saved, ordinary Org file and reject destination collisions."
  (interactive)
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
              (let* ((root (expand-file-name "notes/" my/work-shared-directory))
                     (choices (when (file-directory-p root)
                                (seq-filter
                                 (lambda (name) (file-directory-p (expand-file-name name root)))
                                 (directory-files root nil directory-files-no-dot-files-regexp))))
                     (category (note/validate-path-component
                                (completing-read "Category: " choices nil nil))))
                (expand-file-name (file-name-as-directory category) root))))
           (destination (expand-file-name (file-name-nondirectory source) directory))
           (buffer (get-file-buffer destination)))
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
      (message "Moved note to %s" destination))))

(defun org/toggle-subtree-narrowing ()
  "Narrow to the current Org subtree, or widen the buffer."
  (interactive)
  (if (buffer-narrowed-p)
      (widen)
    (org-narrow-to-subtree)))

(use-package org
    :config
  (keymap-set org-mode-map "RET" #'org/return)
  (setq org-todo-keywords
	'((sequence "PROJ(P!)" "TODO(t!)" "REVIEW(r!)" "POST(p!)" "DOING(d!)" "BLOCKED(b!)" "|" "DONE(f!)" "CANCELED(c!@)"))
  )
  (setq org-directory my/work-shared-directory)
  (setq org-capture-templates
	`(
    ("r" "Reflections")
    ("rw" "Weekly Reflection" entry
    (file+datetree org/reflections/prepare-capture-file)
    (file ,(expand-file-name "templates/weekly.org" my/work-shared-directory))
    :empty-lines 1
    :tree-type week
    :clock-in t :clock-resume t
    ; :after-finalize my/remove-datetree-day-heading
    )
    ("rm" "Monthly Reflection" entry
    (file+datetree org/reflections/prepare-capture-file)
    (file ,(expand-file-name "templates/monthly.org" my/work-shared-directory))
    :empty-lines 1
    :tree-type month
    :clock-in t :clock-resume t
    )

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
	   "* %? :research:idea:\nAdded: %U" :empty-lines 1)
    )
  )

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

(require 'org-tempo)

(use-package org-fragtog
  :ensure t
  :hook (org-mode . org-fragtog-mode)
  :init
  (setq org-odt-pixels-per-inch 192.0
        org-preview-latex-default-process 'dvisvgm
        org-format-latex-options
        '(:foreground default :background default :scale 2.5
          :html-foreground "Black" :html-background "Transparent"
          :html-scale 1.0
          :matchers ("begin" "$1" "$" "$$" "\\(" "\\["))))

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

(use-package org-roam
  :ensure t
  :commands (org-roam-node-find org-roam-node-insert org-roam-db-autosync-mode)
  :init
  (when (file-directory-p my/work-shared-directory)
    (add-hook 'after-init-hook #'org-roam-db-autosync-mode))
  :custom
  (org-roam-directory my/work-shared-directory)
  (org-roam-capture-templates
   '(("d" "shared inbox" plain "%?"
      :target (file+head "inbox/${slug}.org"
                         "#+title: ${title}\n")
      :unnarrowed t)))
  (org-roam-db-location (expand-file-name "org-roam-shared.db" user-emacs-directory))
  (org-roam-extract-new-file-path "inbox/${slug}.org")
  (org-roam-display-template
   (concat "${title:*} " (propertize "${tags:*}" 'face 'org-tag))))

;; research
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

(use-package ob-async
  :ensure t)

;;;; Org datetrees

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
(when (and (not noninteractive)
           (not (daemonp))
           (not (server-running-p server-name)))
  (server-start))

(defun org/journal/refile-subtree ()
  "Refile the current Org subtree into the journal datetree."
  (interactive)
  (save-excursion
    (org/datetree/refile-subtree (org/journal/prepare-capture-file))))

;;; Terms, sending and review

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

(defvar my/ghostel-command-mode-map (make-sparse-keymap)
  "Emacs command map used while a Ghostel terminal remains live.")

(defun term/ghostel/enter-command-input ()
  "Enter Ghostel command input with Evil normal state."
  (interactive)
  (ghostel-emacs-mode)
  (use-local-map my/ghostel-command-mode-map)
  (evil-normal-state))

(defun term/ghostel/resume-input ()
  "Return to the live terminal cursor and resume input."
  (interactive)
  (ghostel-char-mode)
  (evil-insert-state)
  (ghostel-force-redraw)
  (ghostel--anchor-window nil t))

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
  (set-keymap-parent my/ghostel-command-mode-map
                     (copy-keymap ghostel-readonly-mode-map))
  (keymap-set my/ghostel-command-mode-map "C-c"
              (keymap-lookup (current-global-map) "C-c"))
  (dolist (key '("i" "a" "I" "A" "o" "RET" "<return>" "s-<escape>"))
    (keymap-set my/ghostel-command-mode-map key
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
    (kbd "M-x") #'picker/command/list))

(defvar ghostel-compile-buffer-name)
(use-package term-sessions
  :preface
  (config/package/install-pinned
   'term-sessions '(:url "https://github.com/ArthurHeymans/emacs-term-sessions.git")
   "0815dbea006128df1d61e9d29e5a8ada53b349c1")
  :defer t
  :init (setq term-sessions-preferred-frontend 'ghostel))

(defun picker/term/zmx/list ()
  "Show the native zmx session list."
  (interactive)
  (term-sessions-list))

;;;; Text delivery and annotations

(declare-function ghostel-buffer-list "ghostel")
(declare-function ghostel-create "ghostel" (name action))
(declare-function ghostel-paste-string "ghostel" (text))
(declare-function ghostel-send-key "ghostel" (key &optional modifier))
(declare-function term-sessions-open "term-sessions-frontends" (entry &optional command))
(declare-function term-sessions-send "term-sessions-zmx" (name text))
(declare-function term-sessions--read-session-entry "term-sessions-frontends"
                  (&optional prompt require-existing))

(defun picker/term/zmx/read (prompt &optional require-existing)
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

(defun send/target/remember (target)
  "Save TARGET as the current tab's last successful text target."
  (tab/set-current-property 'my/send-text-last-target target))

(defun term/ghostel/target-live-p (target)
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
  (let ((default-directory (project/command-directory)))
    (call-interactively #'term-sessions-open)))

(defcustom my/project-index-directory "~/projects/"
  "Initial directory of the shared projects-index shell."
  :type 'directory
  :group 'project)

(defun project/open-index-terminal ()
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
         (id (1+ (or (alist-get key my/project-ghostel-id-sequences nil nil #'equal)
                     0))))
    (setf (alist-get key my/project-ghostel-id-sequences nil nil #'equal) id)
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

(defun term/zmx/create-for-directory (directory)
  "Create the persistent zmx terminal for DIRECTORY."
  (let* ((name (term/name directory "z" 1))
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

(defun term/zmx/toggle-for-directory ()
  "Toggle the persistent zmx terminal for the current project or directory."
  (interactive)
  (term/toggle-cached
   'my/cwd-terminal-targets
   (term/context-directory)
   #'term/zmx/create-for-directory
   (lambda (target) (buffer-live-p (plist-get target :buffer)))))

(defun term/ghostel/create-for-project-tab (key)
  "Create the Ghostel terminal selected by project/workspace KEY."
  (let* ((directory (car key))
         (label (cdr key))
         (id (term/ghostel/next-project-id directory label))
         (name (term/name directory "g" id label)))
    (term/ghostel/create-in-split name directory my/right-split-action)))

(defun term/ghostel/toggle-for-project-tab ()
  "Toggle the Ghostel terminal for the current project or directory."
  (interactive)
  (require 'ghostel)
  (term/toggle-cached
   'my/project-ghostel-targets
   (cons (term/context-directory) (term/tab-label))
   #'term/ghostel/create-for-project-tab
   #'term/ghostel/target-live-p))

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
           (let ((display-buffer-overriding-action my/right-split-action))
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
                         (ghostel-create name my/right-split-action)))
                 (setq target (list :type 'ghostel
                                    :buffer buffer
                                    :process (get-buffer-process buffer)))
                 (unless (term/ghostel/target-live-p target)
                   (user-error "Created Ghostty buffer cannot accept input")))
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

(defun term/ghostel/create-in-split (&optional name directory display-action)
  "Create a nonpersistent Ghostel terminal and save it for this tab.
NAME remains explicit, DIRECTORY defaults to `default-directory', and
DISPLAY-ACTION defaults to `my/right-split-action'."
  (interactive
   (let ((directory (project/command-directory)))
     (list (read-string "Ghostel buffer name (optional): ") directory)))
  (unless directory
    (setq directory (project/command-directory)))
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
    (unless (term/ghostel/target-live-p target)
      (user-error "Created Ghostel buffer cannot accept input"))
    (send/target/remember target)))

(defun term/zmx/open-in-split
    (&optional entry command display-action)
  "Open or create zmx session ENTRY in a split and save it for this tab.
COMMAND is passed to `term-sessions-open'.  DISPLAY-ACTION defaults to
`my/right-split-action'."
  (interactive
   (let* ((directory (project/command-directory))
          (default-directory directory)
          (entry (progn
                   (require 'term-sessions-list)
                   (picker/term/zmx/read "zmx session: " nil)))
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
      (send/target/remember
       (plist-put (copy-sequence entry) :type 'zmx))
      (with-current-buffer buffer
        (term/ghostel/resume-input)))))

(defvar my/zmx-terminal-name-sequence 0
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
                       (cl-incf my/zmx-terminal-name-sequence)))
         (entry (list :name name
                      :directory directory
                      :cwd (or (file-remote-p directory 'localname)
                               directory))))
    (term/zmx/open-in-split entry nil display-action)))

(defun term/zmx/create-right ()
  "Create a fresh persistent zmx terminal in a right-side split."
  (interactive)
  (term/zmx/create-in-split my/right-split-action))

(defun term/zmx/create-below ()
  "Create a fresh persistent zmx terminal in a below split."
  (interactive)
  (term/zmx/create-in-split my/below-split-action))

(defvar my/annotations nil
  "Queued source annotations awaiting explicit target selection.")

(defvar my/annotation-next-id 0
  "Next session-local identifier for queued source annotations.")

(defun review/add-region (begin end annotation)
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
                :id (cl-incf my/annotation-next-id)
                :start-line (line-number-at-pos begin t)
                :end-line (line-number-at-pos (max begin (1- end)) t)
                :mode major-mode
                :annotation annotation
                :patch patch
                :text text)
          my/annotations)
    (message "Queued annotation %d" (length my/annotations))))

(defun review/send-all (request)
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
    (send/text prompt)
    (setq my/annotations nil)))

(define-derived-mode review/mode special-mode "Review Annotations"
  "Major mode for reviewing queued source annotations.")

(defconst my/annotations-buffer-name "*Review Annotations*"
  "Buffer name for the annotation review queue.")

(defun review/render ()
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

(defun review/annotation-at-point ()
  "Return the queued annotation rendered at point."
  (let ((id (get-text-property (point) 'my/annotation-id)))
    (or (cl-find id my/annotations :key (lambda (item) (plist-get item :id)))
        (user-error "No annotation at point"))))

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

(defun review/visit ()
  "Visit the source location for the annotation at point."
  (interactive)
  (let* ((item (review/annotation-at-point))
         (source (plist-get item :source))
         (buffer (get-buffer source)))
    (if buffer
        (pop-to-buffer buffer)
      (find-file source))
    (goto-char (point-min))
    (forward-line (1- (plist-get item :start-line)))))

(defun review/edit ()
  "Edit the note for the annotation at point."
  (interactive)
  (let ((item (review/annotation-at-point)))
    (setf (plist-get item :annotation)
          (read-string "Annotation: " (plist-get item :annotation)))
    (review/refresh)))

(defun review/delete ()
  "Delete the annotation at point from the queue."
  (interactive)
  (let ((item (review/annotation-at-point)))
    (setq my/annotations (delq item my/annotations))
    (review/render)
    (message "Deleted annotation")))

(defun review/refresh ()
  "Refresh the review queue while preserving the current annotation."
  (interactive)
  (let ((id (plist-get (review/annotation-at-point) :id)))
    (review/render)
    (while (and (< (point) (point-max))
                (not (equal (get-text-property (point) 'my/annotation-id) id)))
      (goto-char (next-single-property-change
                  (point) 'my/annotation-id nil (point-max))))))

(defun review/send ()
  "Prompt for an overall request and explicitly send the review queue."
  (interactive)
  (call-interactively #'review/send-all)
  (review/render))

(defun picker/review/list ()
  "Display the queued source annotations for review."
  (interactive)
  (let ((buffer (get-buffer-create my/annotations-buffer-name)))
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
(setopt tab-bar-new-tab-choice #'project/open-index-terminal)
(defun term/run-project-command ()
  "Select and run a catalogued task at the current project root."
  (interactive)
  (let* ((project (project-current t))
         (root (project-root project))
         labels)
    (unless (funcall (get 'my/project-commands 'safe-local-variable)
                     my/project-commands)
      (user-error "Project catalog must contain nonempty string pairs"))
    (setq labels (mapcar #'car my/project-commands))
    (unless (and (assoc "Compile" my/project-commands)
                 (assoc "Test" my/project-commands))
      (user-error "Project catalog must define Compile and Test"))
    (when (not (= (length labels) (length (delete-dups (copy-sequence labels)))))
      (user-error "Project catalog contains duplicate task labels"))
    (let* ((catalog
            (append
             (list (assoc "Compile" my/project-commands)
                   (assoc "Test" my/project-commands)
                   (or (assoc "Check" my/project-commands)
                       '("Check" . "./run.py check"))
                   (or (assoc "Fix" my/project-commands)
                       '("Fix" . "./run.py check --fix")))
             (seq-remove
              (lambda (entry)
                (member (car entry) '("Compile" "Test" "Check" "Fix")))
              my/project-commands)))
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

;;; Codex

(defun ai/codex/open ()
  "Launch or focus Codex in the selected checkout or current project."
  (interactive)
  (let* ((directory (term/context-directory))
         (name (format "codex-%s" (substring (secure-hash 'sha1 directory) 0 12)))
         (target (list :type 'zmx :name name :directory directory)))
    (term-sessions-open-with-frontend target "codex" 'ghostel t)
    (send/target/remember target)
    (term/ghostel/resume-input)))

;;; Global and leader bindings

(global-set-key [kp-delete] #'delete-word)
(global-set-key (kbd "s-c") #'edit/copy-region-or-line)
(global-set-key (kbd "s-x") #'edit/cut-region-or-line)
(global-set-key (kbd "s-v") #'yank)
(global-set-key (kbd "s-s") #'save-buffer)
(global-set-key (kbd "s-j") #'term/zmx/toggle-for-directory)
(global-set-key (kbd "s-J") #'term/ghostel/toggle-for-project-tab)
(global-set-key (kbd "s-a") #'ai/codex/open)
(global-set-key (kbd "C-x C-f") #'picker/file/hierarchical/list)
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
(global-set-key (kbd "s-w") #'tab-bar-close-tab)

(evil-define-key '(normal visual insert) 'global
  (kbd "C-s") #'search/incremental)

(defvar my/leader-map nil
  "Leader map shared by Evil normal and visual states.")

(setq my/leader-map (make-sparse-keymap))

(dolist (prefix '("a" "b" "c" "d" "f" "g" "h" "n" "o" "p" "q" "r" "s" "t" "w" "w t" "W" "T"))
  (keymap-set my/leader-map prefix (make-sparse-keymap)))

(dolist
    (binding
     '(("," . picker/buffer/context/list)
       ("b ," . picker/buffer/context/list)
       ("." . picker/buffer/open/list)
       ("b ." . picker/buffer/open/list)
       ("RET" . search/toggle-evil-highlighting)
       ("s RET" . search/toggle-evil-highlighting)
       ("/" . picker/line/list)
       ("?" . picker/isearch-history/list)
       ("m" . picker/mark/list)
       ("j" . picker/jumplist/list)
       ("l" . display-line-numbers-mode)
       ("p o" . project/open)
       ("p c" . project/create)
       ("p a" . project/remember)
       ("p u" . project/forget)
       ("p e" . project/open-overview)
       ("p r" . project/rename)
       ("p d" . project/delete-code)
       ("p D" . project/delete-notes)
       ("p w" . worktree/open)
       ("W o" . worktree/open)
       ("p b" . worktree/create)
       ("W c" . worktree/create)
       ("p i" . project/open-index-terminal)
       ("p h" . project/archive)
       ("p H" . picker/project/archive/list)
       ("p L" . picker/project/archive/list)
       ("p x" . project/delete-code-and-notes)
       ("n o" . note/open)
       ("n c" . note/create)
       ("n r" . note/rename)
       ("n d" . note/delete)
       ("n s" . note/search)
       ("n S" . note/search-scope)
       ("n h" . note/archive)
       ("n H" . picker/note/archive/list)
       ("n L" . picker/note/archive/list)
       ("t o" . task/open)
       ("t c" . task/create)
       ("t r" . task/rename)
       ("t e" . task/open)
       ("t d" . task/delete)
       ("t s" . task/set-state)
       ("t a" . org-agenda)
       ("t h" . task/archive)
       ("t H" . picker/task/archive/list)
       ("t L" . picker/task/archive/list)
       ("x" . org-capture)
       ("n z" . org/toggle-subtree-narrowing)
       ("o z" . org/toggle-subtree-narrowing)
       ("e" . org-set-effort)
       ("o e" . org-set-effort)
       ("i" . note/roam/insert-link)
       ("n i" . note/roam/insert-link)
       ("Z" . view/writing/enter)
       ("w Z" . view/writing/enter)
       ("z" . view/writing/enter-without-zoom)
       ("w V" . view/writing/enter-without-zoom)
       ("v" . view/writing/exit)
       ("w c" . view/writing/exit)
       ("f f" . picker/file/project/list)
       ("f F" . picker/file/root/list)
       ("f p" . picker/file/list)
       ("f l" . picker/file/list)
       ("f P" . picker/file/menu)
       ("f D" . picker/file/directory/list)
       ("f h" . picker/file/hierarchical/list)
       ("f y" . buffer/copy-file-name)
       ("b y" . buffer/copy-file-name)
       ("f r" . buffer/use-project-root)
       ("f d" . buffer/use-file-directory)
       ("f R" . picker/file/remote/list)
       ("f o" . picker/file/recent/list)
       ("b b" . picker/buffer/list)
       ("b l" . picker/buffer/list)
       ("b B" . picker/buffer/menu)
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
       ("w q" . delete-window)
       ("w x" . window-swap-states)
       ("w =" . balance-windows)
       ("w |" . maximize-window)
       ("w z" . delete-other-windows)
       ("w u" . winner-undo)
       ("w r" . winner-redo)
       ("w t c" . tab-bar-new-tab)
       ("T c" . tab-bar-new-tab)
       ("w t q" . tab-bar-close-tab)
       ("w t [" . tab-bar-switch-to-prev-tab)
       ("w t ]" . tab-bar-switch-to-next-tab)
       ("s l" . picker/line/list)
       ("s L" . picker/line/menu)
       ("s b" . picker/line/multi-buffer/list)
       ("s B" . picker/line/multi-buffer/menu)
       ("s g" . search/rg/run)
       ("s G" . search/rg/menu)
       ("s w" . search/rg/region-or-symbol)
       ("s W" . search/rg/menu)
       ("s h" . picker/isearch-history/list)
       ("s c" . picker/command/list)
       ("s k" . picker/kill-ring/list)
       ("s s" . picker/imenu/list)
       ("s p" . completion-preview-mode)
       ("s v" . completion/toggle-stack)
       ("s V" . completion/stack-menu)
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
       ("s H" . describe-face)
       ("s m" . picker/mark/list)
       ("s j" . picker/jumplist/list)
       ("c f" . eglot-format)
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
       ("q h" . term-sessions-history)
       ("q o" . term-sessions-store-org-link)
       ("q c" . term/run-project-command)
       ("q r" . send/region-or-buffer-to-last-target)
       ("q R" . send/region-or-buffer)
       ("q g" . term/ghostel/create-in-split)
       ("q z" . term/zmx/open-in-split)
       ("r s" . review/send-all)
       ("r v" . picker/review/list)
       ("r l" . picker/review/list)
       ("o a" . org-agenda)
       ("o c" . org-capture)
       ("o i" . note/roam/insert-link)
       ("o I" . note/inbox/create)
       ("n I" . note/inbox/create)
       ("o F" . picker/roam/list)
       ("n f" . picker/roam/list)
       ("n v" . picker/roam/list)
       ("o t" . org-set-tags-command)
       ("o r" . org-table-recalculate-buffer-tables)
       ("o R" . note/refile)
       ("n m" . note/refile)
       ("o v" . markdown-table-wrap-pretty-toggle)
       ("o RET" . org-babel-execute-src-block)
       ("h o" . customize)
       ("h h" . info)
       ("h m" . man)
       ("h f" . describe-function)
       ("h v" . describe-variable)
       ("h c" . describe-command)
       ("h k" . describe-key)
       ("h R" . config/reload)
       ("h E" . config/open)
       ("w +" . view/font/increase)
       ("w -" . view/font/decrease)
       ("w 0" . view/font/reset)
       ("w O" . view/writing/center-buffer)
       ("w f" . window/toggle-zoom)
       ("w {" . window/swap-previous)
       ("w }" . window/swap-next)
       ("s C" . completion/set-stack)
       ("p O" . picker/project/remembered/list)
       ("p X" . project/delete-legacy-directories)
       ("n F" . picker/roam/shared/list)
       ("q j" . term/zmx/toggle-for-directory)
       ("q J" . term/ghostel/toggle-for-project-tab)
       ("T 9" . tab/select-ninth)
       ("h l" . display-line-numbers-mode)))
  (keymap-set my/leader-map (car binding) (cdr binding)))

(defvar my/editor-window-map nil
  "Window prefix map for Evil Normal and Visual states.")

(setq my/editor-window-map (make-sparse-keymap))
(set-keymap-parent my/editor-window-map
                   (keymap-lookup my/leader-map "w"))
(keymap-set my/editor-window-map "C-b" #'evil-scroll-page-up)
(keymap-set my/editor-window-map "v" #'term/zmx/create-right)
(keymap-set my/editor-window-map "%" #'term/zmx/create-right)
(keymap-set my/editor-window-map "s" #'term/zmx/create-below)
(keymap-set my/editor-window-map "\"" #'term/zmx/create-below)
(keymap-set my/editor-window-map "z" #'window/toggle-zoom)

(defvar my/terminal-window-map nil
  "Window prefix map for terminal input in Evil Insert state.")

(setq my/terminal-window-map (make-sparse-keymap))
(set-keymap-parent my/terminal-window-map
                   (keymap-lookup my/leader-map "w"))
(keymap-set my/terminal-window-map "C-b" #'term/ghostel/send-control-b)
(keymap-set my/terminal-window-map "v" #'term/zmx/create-right)
(keymap-set my/terminal-window-map "%" #'term/zmx/create-right)
(keymap-set my/terminal-window-map "s" #'term/zmx/create-below)
(keymap-set my/terminal-window-map "\"" #'term/zmx/create-below)
(keymap-set my/terminal-window-map "z" #'window/toggle-zoom)

(with-eval-after-load 'evil-ghostel
  (keymap-set ghostel-char-mode-map "C-b" my/terminal-window-map)
  (keymap-set my/ghostel-command-mode-map "C-b" my/editor-window-map)
  (keymap-set my/ghostel-command-mode-map "M-SPC" my/leader-map)
  (evil-define-key* 'insert evil-ghostel-mode-map
    (kbd "C-b") my/terminal-window-map
    (kbd "M-SPC") my/leader-map)
  (evil-define-key* 'normal evil-ghostel-mode-map
    (kbd "C-b") my/editor-window-map
    (kbd "M-SPC") my/leader-map))

(defvar my/normal-leader-map nil
  "Leader map for Evil normal state.")
(defvar my/visual-leader-map nil
  "Leader map for Evil visual state.")
(defvar my/visual-review-map nil
  "Review leader map for Evil visual state.")

(setq my/normal-leader-map (make-sparse-keymap)
      my/visual-leader-map (make-sparse-keymap)
      my/visual-review-map (make-sparse-keymap))

(set-keymap-parent my/normal-leader-map my/leader-map)
(set-keymap-parent my/visual-leader-map my/leader-map)
(set-keymap-parent my/visual-review-map (keymap-lookup my/leader-map "r"))
(keymap-set my/visual-review-map "a" #'review/add-region)
(keymap-set my/visual-leader-map "r" my/visual-review-map)
(defvar my/visual-buffer-map (make-sparse-keymap))
(set-keymap-parent my/visual-buffer-map (keymap-lookup my/leader-map "b"))
(keymap-set my/visual-buffer-map "R" #'buffer/copy-region-to-scratch)
(keymap-set my/visual-leader-map "b" my/visual-buffer-map)
(evil-define-key 'normal 'global (kbd "SPC") my/normal-leader-map)
(evil-define-key 'visual 'global (kbd "SPC") my/visual-leader-map)
(evil-define-key '(normal visual) 'global
  (kbd "C-b") my/editor-window-map)

(defvar magit-mode-map)
(evil-define-key 'normal magit-mode-map (kbd "SPC") my/normal-leader-map)
(evil-define-key 'visual magit-mode-map (kbd "SPC") my/visual-leader-map)

(defvar dired-mode-map)
(evil-define-key 'normal dired-mode-map (kbd "SPC") my/normal-leader-map)
(evil-define-key 'visual dired-mode-map (kbd "SPC") my/visual-leader-map)

(evil-define-key '(normal visual) 'global
  (kbd "C-p") #'picker/file/list
  (kbd "M-p") #'picker/file/menu)
(evil-define-key 'visual 'global
  (kbd "C-c C-c") #'send/region-or-buffer-to-last-target)
(evil-define-key 'visual 'global
  (kbd "C-c C-r") #'send/region-or-buffer)

(evil-define-key '(normal visual insert) org-mode-map
  (kbd "C-c C-c") #'org-ctrl-c-ctrl-c
  (kbd "C-c C-t") #'org-todo
  (kbd "C-c C-o") #'org-open-at-point)
(evil-define-key '(normal visual) org-mode-map
  (kbd "SPC o C") #'org/datetree/copy-subtree
  (kbd "SPC o D") #'org/datetree/refile-subtree
  (kbd "SPC o J") #'org/journal/refile-subtree)
(with-eval-after-load 'org-capture
  (evil-define-key '(normal visual insert) org-capture-mode-map
    (kbd "C-c C-c") #'org-capture-finalize
    (kbd "C-c C-k") #'org-capture-kill))

(with-eval-after-load 'which-key
  (which-key-add-keymap-based-replacements
    my/visual-leader-map "r" (cons "review" my/visual-review-map))
  (which-key-add-keymap-based-replacements
    my/terminal-window-map
    "C-b" "send Ctrl-B"
    "v" "new zmx right"
    "%" "new zmx right"
    "s" "new zmx below"
    "\"" "new zmx below")
  (unless my/completion-stack-which-key-configured
    (which-key-add-key-based-replacements
      "SPC s v" #'completion/describe-stack-binding
      "SPC s V" '("completion stack menu" . completion/stack-menu))
    (setq my/completion-stack-which-key-configured t))
  (which-key-add-keymap-based-replacements
    my/leader-map
    "a" "Codex"
    "," "project/directory buffers"
    "." "all buffers"
    "b" "buffers"
    "c" "code"
    "d" "diagnostics"
    "f" "files"
    "f p" "find file recursively"
    "f P" "configure recursive files"
    "f R" "connect to remote machine"
    "b B" "buffer options menu"
    "g" "git"
    "g p" "preview hunk"
    "g s" "stage hunk"
    "g r" "revert hunk (confirm)"
    "g a" "annotate hunk"
    "g h" "toggle gutter markers"
    "g H" "toggle gutter markers globally"
    "h" "help"
    "q" "terminals"
    "q r" "replay region/buffer, or choose target"
    "q R" "choose target for region/buffer"
    "q g" "create Ghostel split target"
    "q z" "open/create zmx split target"
    "o" "org"
    "o I" "create shared inbox note"
    "o F" "find note (choose store)"
    "o R" "move Org note"
    "o v" "toggle Markdown table view"
    "r" "review"
    "r v" "view annotations"
    "s" "search"
    "s L" "line search options menu"
    "s B" "multi-buffer line search options menu"
    "s G" "ripgrep options menu"
    "s W" "ripgrep options menu"
    "p" "projects"
    "n" "notes"
    "t" "tasks"
    "Z" "zen mode"
    "z" "zen mode no zoom"
    "v" "code mode"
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
    "W" "worktrees"
    "T" "tabs"
    "a a" "open coding agent"))

;;; Startup finalization

(require 'savehist)
(add-to-list 'savehist-additional-variables 'search-ring)
(add-to-list 'savehist-additional-variables 'regexp-search-ring)
(add-to-list 'savehist-additional-variables 'my/completion-stack-saved)
(savehist-mode 1)
(completion/set-stack
 (if (memq my/completion-stack-saved my/completion-stack-values)
     my/completion-stack-saved
   my/completion-stack-default))
(recentf-mode 1)
