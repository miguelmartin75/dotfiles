;; Bootstrap and environment  -*- lexical-binding: t; -*-
;; Fresh machines require Emacs 31.1+ with modules and native Tree-sitter, Git,
;; a C/C++ compiler and linker, ripgrep (`rg'), fd, zmx, aspell, multimarkdown,
;; LaTeX, dvisvgm, and the selected language servers: clangd, rust-analyzer,
;; lua-language-server, ty, typescript-language-server, zls, nimlangserver, and
;; ols.  Difftastic (`difft') is optional and enables structural Magit diffs.
;; Graphical Emacs also requires JetBrains Mono and Symbols Nerd Font Mono.  The
;; macOS provisioner installs Symbols Nerd Font Mono; other systems must install
;; the same font family through their system font installation path.
;; After linking this profile into ~/.config, provision it explicitly in this
;; order:
;; emacs --batch -Q -l ~/.config/emacs/install-packages.el
;; emacs --batch -Q -l ~/.config/emacs/install-tree-sitter-grammars.el
;; Package provisioning also installs Ghostel's required native module.
;; Normal startup and the first terminal use remain offline and never install
;; software implicitly.

(require 'package)

(setq my/config-directory
      (file-name-directory (or load-file-name user-init-file))
      config-path (expand-file-name "init.el" my/config-directory))

(setq package-archives '(("melpa" . "https://melpa.org/packages/")
                         ("elpa" . "https://elpa.gnu.org/packages/")))
(package-initialize)
(require 'use-package)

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
  :config (exec-path-from-shell-initialize)
)
(use-package load-env-vars
  :config
  (load-env-vars "~/.secrets")
  (load-env-vars "~/.zshrc")
)


(defun my/soft-reload ()
  "Reload local packages and the active Emacs configuration."
  (interactive)
  (dolist (file '("my-file-picker.el"
                  "my-completion-stack.el"
                  "my-search.el"
                  "my-org-datetree.el"
                  "my-projects.el"
                  "my-send-text.el"))
    (load (expand-file-name file my/config-directory) nil nil t))
  (load config-path nil nil t))

;; Basic editing, files, and TRAMP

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

(with-eval-after-load 'tramp
  (with-eval-after-load 'compile
    (remove-hook 'compilation-mode-hook #'tramp-compile-disable-ssh-controlmaster-options)))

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
(setq tramp-chunksize 2000)

;; iterate over all bindings
(setq ispell-program-name "aspell")
(setq ispell-dictionary "english")

;; line numbers
(column-number-mode 1)
(global-display-line-numbers-mode 0)
(setq display-line-numbers-type 'relative)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)




(defun copy-current-file-path ()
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

(defun my/cut () (interactive)
    (cond
          ((region-active-p) (kill-region (region-beginning) (region-end)))
          ('t (kill-whole-line))
    )
)

(defun my/copy () (interactive)
    (cond
          ((region-active-p) (kill-ring-save (region-beginning) (region-end)))
          ('t (kill-ring-save (line-beginning-position)
                              (line-beginning-position 2)))
    )
)

(defun region-to-some-buffer (beg end)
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

;; UI and Evil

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
  "Mode-line face remapping cookie set by `my/write-mode'.")

(defun my/update-write-mode-line-scale (enabled)
  "Replace the writing-mode mode-line remapping when ENABLED is non-nil."
  (when enabled
    (when my/write-mode-line-scale-cookie
      (face-remap-remove-relative my/write-mode-line-scale-cookie))
    (setq my/write-mode-line-scale-cookie
          (face-remap-add-relative
           'mode-line
           :height (expt text-scale-mode-step text-scale-mode-amount)))))

(defun my/increase-font-size () (interactive)
   (text-scale-adjust 0.5)
   (my/update-write-mode-line-scale my/write-mode-line-scale-cookie)
)

(defun my/decrease-font-size () (interactive)
   (text-scale-adjust -0.5)
   (my/update-write-mode-line-scale my/write-mode-line-scale-cookie)
)

(defun my/reset-font-size () (interactive)
   (text-scale-adjust 0)
   (my/update-write-mode-line-scale my/write-mode-line-scale-cookie)
)

(defun my/write-mode() (interactive)
   (setq olivetti-body-width 60)
   (olivetti-mode 1)
   (text-scale-set 3.0)
   (my/update-write-mode-line-scale t)
   (display-line-numbers-mode 0)
)

(defun my/write-mode-no-zoom() (interactive)
   (setq olivetti-body-width 120)
   (olivetti-mode 1)
   (text-scale-set 0.0)
   (when my/write-mode-line-scale-cookie
     (face-remap-remove-relative my/write-mode-line-scale-cookie))
   (setq my/write-mode-line-scale-cookie nil)
   (display-line-numbers-mode 0)
)

(defun my/default-mode() (interactive)
   (olivetti-mode 0)
   (text-scale-set 0.0)
   (when my/write-mode-line-scale-cookie
     (face-remap-remove-relative my/write-mode-line-scale-cookie))
   (setq my/write-mode-line-scale-cookie nil)
   (display-line-numbers-mode 1)
)
(defun my/center-window() (interactive) (olivetti-mode 1))

(use-package evil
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
   (defun my/finish-client-edit (&optional force)
     "Finish an Emacsclient edit before Evil closes its window."
     (when server-buffer-clients
       (if force
           (server-buffer-done (current-buffer))
         (server-edit))

       t))
   (advice-add 'evil-quit :before-until #'my/finish-client-edit)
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

(use-package evil-visualstar :after evil :config (global-evil-visualstar-mode 1))

(use-package evil-surround
  :after evil
  :config
  (global-evil-surround-mode 1))

(use-package evil-collection
  :after evil
  :config
  (evil-collection-init))

(use-package dired-subtree
  :after dired
  :demand t
  :bind (:map dired-mode-map
              ("TAB" . dired-subtree-toggle)))

(use-package evil-better-visual-line
  :config
  (evil-better-visual-line-on)
)

(use-package
  evil-numbers
  :config
  (evil-define-key '(normal visual) 'global (kbd "C-c +") 'evil-numbers/inc-at-pt)
  (evil-define-key '(normal visual) 'global (kbd "C-c -") 'evil-numbers/dec-at-pt)
)


;; Completion and navigation

;; completion
(defvar consult-async-split-style)

(setq consult-async-split-style nil)

(require 'my-projects
         (expand-file-name "my-projects.el" my/config-directory))
(require 'my-completion-stack
         (expand-file-name "my-completion-stack.el" my/config-directory))

(require 'my-search
         (expand-file-name "my-search.el" my/config-directory))

(use-package consult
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
  :commands ivy-occur)

(use-package counsel
  :commands (counsel-M-x
             counsel-imenu
             counsel-recentf
             counsel-switch-buffer
             counsel-yank-pop))

(use-package swiper
  :commands (swiper-all swiper-isearch))

(use-package embark
  :demand t
  :bind ("C-c ." . embark-act)
  :config
  (defvar-keymap my/embark-project-map
    "f" #'project-forget-project)
  (add-to-list 'embark-keymap-alist
               '(project my/embark-project-map))
  (keymap-set embark-collect-mode-map "m" #'embark-select))

(defun my/select-remembered-projects ()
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
  :after (consult embark))


(require 'my-file-picker
         (expand-file-name "my-file-picker.el" my/config-directory))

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

(defun my/completion-list-candidates ()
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
          #'my/completion-list-candidates -90)

(defun my/completion-collect ()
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

(defun my/completion-next-or-accept ()
  "Accept the sole candidate, or move to the next candidate."
  (interactive)
  (let ((single-candidate
         (with-minibuffer-completions-window
           (= (length (cdr (my/completion-list-candidates))) 1))))
    (minibuffer-next-completion)
    (when single-candidate
      (minibuffer-choose-completion))))

(keymap-set completion-in-region-mode-map "TAB"
            #'my/completion-next-or-accept)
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
(keymap-set completion-in-region-mode-map "C-q" #'my/completion-collect)
(evil-define-key 'insert 'completion-in-region-mode
  (kbd "C-q") #'my/completion-collect)

(keymap-set completion-list-mode-map "C-n" #'next-completion)
(keymap-set completion-list-mode-map "C-p" #'previous-completion)
(keymap-set completion-list-mode-map "C-q" #'my/completion-collect)
(evil-define-key 'normal completion-list-mode-map
  (kbd "C-q") #'my/completion-collect)

(keymap-set minibuffer-local-completion-map "C-n"
            #'minibuffer-next-completion)
(keymap-set minibuffer-local-completion-map "C-p"
            #'minibuffer-previous-completion)
(keymap-set minibuffer-local-completion-map "C-q" #'my/completion-collect)
(keymap-set minibuffer-local-filename-completion-map "C-n"
            #'minibuffer-next-completion)
(keymap-set minibuffer-local-filename-completion-map "C-p"
            #'minibuffer-previous-completion)
(keymap-set minibuffer-local-map "S-<return>" #'minibuffer-complete-and-exit)

(defun my/file-completion-at-point ()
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

(add-hook 'completion-at-point-functions #'my/file-completion-at-point t)
;; Buffer-local CAPFs run before global ones, so put file completion ahead of
;; Eglot in managed buffers.  It returns nil for ordinary code identifiers.
(add-hook 'eglot-managed-mode-hook
          (lambda ()
            (add-hook 'completion-at-point-functions
                      #'my/file-completion-at-point -90 t)
            (completion-preview-mode (if (eglot-managed-p) 1 -1))))

(global-completion-preview-mode -1)
(define-key evil-insert-state-map (kbd "C-SPC") #'completion-help-at-point)
(define-key evil-insert-state-map (kbd "M-/") #'dabbrev-expand)
(define-key evil-insert-state-map (kbd "C-M-/") #'dabbrev-completion)

(keymap-global-set "C-x b" #'my/select-buffer)
(keymap-global-set "M-x" #'my/select-command)

(require 'savehist)
(add-to-list 'savehist-additional-variables 'search-ring)
(add-to-list 'savehist-additional-variables 'regexp-search-ring)
(add-to-list 'savehist-additional-variables 'my/completion-stack-saved)
(savehist-mode 1)
(my/set-completion-stack
 (if (memq my/completion-stack-saved my/completion-stack-values)
     my/completion-stack-saved
   my/completion-stack-default))
(recentf-mode 1)


(defun my/set-default-directory-to-project-root ()
  "Set the current buffer's default directory to its project root."
  (interactive)
  (setq default-directory (project-root (project-current t))))

(defun my/set-default-directory-to-current-file ()
  "Set the current buffer's default directory to its file directory."
  (interactive)
  (unless buffer-file-name
    (user-error "Current buffer is not visiting a file"))
  (setq default-directory (file-name-directory buffer-file-name)))


;; Development

(use-package magit
  :commands (magit-status magit-status-setup-buffer))

(defun my/diff-hl-preview-revert-hunk ()
  "Close the hunk preview and revert its hunk after confirmation."
  (interactive)
  (diff-hl-show-hunk-hide)
  (diff-hl-revert-hunk))

(use-package diff-hl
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
  (keymap-set diff-hl-show-hunk-map "r" #'my/diff-hl-preview-revert-hunk))

(when (and (executable-find "difft")
           (package-installed-p 'difftastic))
  (require 'difftastic-bindings)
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

;; Install Dape explicitly with `install-packages.el'.  GUD remains the
;; default debugger and no Dape hook or global mode is enabled.  Invoke
;; `M-x dape', select `lldb-dap', and set `:program' to launch a local C,
;; C++, or Rust binary.  To attach, invoke `M-x dape' with
;; `lldb-dap :request "attach" :pid PID'.  Both forms work from a local or
;; TRAMP project, but lldb-dap must be on PATH on the machine where the
;; project lives.  Homebrew users can install it with `brew install llvm'.
(use-package dape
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
  :mode "\\.nim\\'")
(use-package odin-mode
  :mode ("\\.odin\\'" . odin-mode))
(use-package php-mode
  :mode ("\\.php\\'" . php-mode)
  :hook (php-mode . (lambda () (setq-local php-indent-offset 2))))
(use-package zig-mode
  :mode "\\.zig\\'")

(use-package markdown-mode
  :mode ("README\\.md\\'" . gfm-mode)
  :init
  (setq markdown-command "multimarkdown"
        markdown-indent-on-enter 'indent-and-new-item))

(use-package markdown-table-wrap-pretty
  :commands (markdown-table-wrap-pretty-mode
             markdown-table-wrap-pretty-toggle)
  :init
  (setq markdown-table-wrap-pretty-default-on-major-modes
        '(org-mode markdown-mode gfm-mode markdown-ts-mode))
  :hook
  ((org-mode . markdown-table-wrap-pretty-mode)
   (markdown-mode . markdown-table-wrap-pretty-mode)
   (markdown-ts-mode . markdown-table-wrap-pretty-mode)))

(defun my/markdown-return ()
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

(defun my/markdown-insert-tab ()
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

(defun my/markdown-insert-backtab ()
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
  (keymap-set markdown-mode-map "RET" #'my/markdown-return)
  (keymap-set markdown-mode-map "TAB" #'my/markdown-insert-tab)
  (keymap-set markdown-mode-map "<tab>" #'my/markdown-insert-tab)
  (keymap-set markdown-mode-map "S-TAB" #'my/markdown-insert-backtab)
  (keymap-set markdown-mode-map "<backtab>" #'my/markdown-insert-backtab))

(defun my/markdown-ts-return ()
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
  (keymap-set markdown-ts-mode-map "RET" #'my/markdown-ts-return)
  (keymap-set markdown-ts-mode-map "TAB" #'my/markdown-insert-tab)
  (keymap-set markdown-ts-mode-map "<tab>" #'my/markdown-insert-tab)
  (keymap-set markdown-ts-mode-map "S-TAB" #'my/markdown-insert-backtab)
  (keymap-set markdown-ts-mode-map "<backtab>" #'my/markdown-insert-backtab)
  (keymap-set markdown-ts-code-block-in-context-mode-map
              "<tab>" #'indent-for-tab-command)
  (keymap-set markdown-ts-code-block-in-context-mode-map
              "<backtab>" #'indent-for-tab-command)
  (keymap-set markdown-ts-in-table-mode-map
              "TAB" #'markdown-ts-table-next-cell)
  (keymap-set markdown-ts-in-table-mode-map
              "S-TAB" #'markdown-ts-table-previous-cell))

(defun my/markdown-structural-command (table-command ts-command fallback-command)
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

(defun my/markdown-swap-paragraphs (up)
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

(defun my/markdown-move-up ()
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
        (my/markdown-swap-paragraphs t))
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
      (my/markdown-swap-paragraphs t))))
   (t
    (user-error "Not in a Markdown buffer"))))

(defun my/markdown-move-down ()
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
        (my/markdown-swap-paragraphs nil))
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
      (my/markdown-swap-paragraphs nil))))
   (t
    (user-error "Not in a Markdown buffer"))))

(defun my/markdown-promote ()
  "Promote the current Markdown heading or list item, or move a table column left."
  (interactive)
  (my/markdown-structural-command #'markdown-ts-table-move-column-left
                                  #'markdown-ts-promote
                                  #'markdown-promote))

(defun my/markdown-demote ()
  "Demote the current Markdown heading or list item, or move a table column right."
  (interactive)
  (my/markdown-structural-command #'markdown-ts-table-move-column-right
                                  #'markdown-ts-demote
                                  #'markdown-demote))

(defun my/markdown-cycle ()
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

(defun my/markdown-cycle-buffer ()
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

(defun my/markdown-narrow-to-subtree ()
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

(defun my/markdown-align-table ()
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
(defun my/markdown-setup ()
  "Install buffer-local Markdown structural bindings for Evil."
  (interactive)
  (dolist (state '(normal visual))
    (evil-local-set-key state (kbd "M-h") #'my/markdown-promote)
    (evil-local-set-key state (kbd "M-j") #'my/markdown-move-down)
    (evil-local-set-key state (kbd "M-k") #'my/markdown-move-up)
    (evil-local-set-key state (kbd "M-l") #'my/markdown-demote)
    (evil-local-set-key state (kbd "TAB") #'my/markdown-cycle)
    (evil-local-set-key state (kbd "<tab>") #'my/markdown-cycle)
    (evil-local-set-key state (kbd "S-TAB") #'my/markdown-cycle-buffer)
    (evil-local-set-key state (kbd "<backtab>") #'my/markdown-cycle-buffer)
    (evil-local-set-key state (kbd "C-x n s") #'my/markdown-narrow-to-subtree)
    (evil-local-set-key state (kbd "SPC o m") #'my/markdown-align-table)
    (evil-local-set-key state (kbd "SPC o RET")
                        #'my/send-markdown-fenced-code-to-last-target)
    (evil-local-set-key state (kbd "SPC t b")
                        #'my/send-markdown-fenced-code-to-last-target)
    (evil-local-set-key state (kbd "SPC t B")
                        #'my/send-markdown-fenced-code-to-target)))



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

(defun my/parser-tools-mode ()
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
  (add-hook hook #'my/parser-tools-mode))
(add-hook 'markdown-ts-mode-hook #'my/markdown-setup)
(add-hook 'markdown-mode-hook #'my/markdown-setup)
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


(use-package flyspell
  :hook ((prog-mode . flyspell-prog-mode)
         (text-mode . flyspell-mode))
  :config
  (setq flyspell-prog-text-faces
      (delq 'font-lock-string-face
             flyspell-prog-text-faces))
)
(use-package git-commit
  :hook (git-commit-setup . git-commit-setup-flyspell))

;; Org and research

(defun my/org-return ()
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

(defun my/work-store-directory (store)
  "Return STORE's note directory, accepting only shared or private."
  (pcase store
    ("shared" my/work-shared-directory)
    ("private" my/work-private-directory)
    (_ (user-error "Unknown note store: %s" store))))

(defun my/work-store-read ()
  "Choose the store for an explicit cross-store command."
  (completing-read "Store: " '("shared" "private") nil t nil nil "shared"))

(defun my/work-store-for-file (file)
  "Return the general note store owning FILE."
  (when (and file (not (file-remote-p file)))
    (seq-find (lambda (store)
                (file-in-directory-p file (my/work-store-directory store)))
              '("shared" "private"))))

(defun my/workflow-current-store ()
  "Use the private store for a private file or private managed context."
  (let ((container (my/project-context t)))
    (if (or (equal (my/work-store-for-file buffer-file-name) "private")
            (and container (equal (car (my/project-paths container)) "private")))
        "private"
      "shared")))

(defun my/workflow-journal-file (&optional store time)
  "Return STORE's annual journal for TIME, defaulting to the current context."
  (expand-file-name
   (format-time-string "logs/%Y/journal.org" time)
   (my/work-store-directory (or store (my/workflow-current-store)))))

(defun my/workflow-journal-capture-file ()
  "Return the context's annual journal, creating its parent directory."
  (let ((file (my/workflow-journal-file)))
    (make-directory (file-name-directory file) t)
    file))

(defun my/workflow-reflections-capture-file ()
  "Return the context's annual reflections file, creating its directory."
  (let ((file (expand-file-name
               (format-time-string "logs/%Y/reflections.org")
               (my/work-store-directory (my/workflow-current-store)))))
    (make-directory (file-name-directory file) t)
    file))

(defun my/workflow-life-capture-file ()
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

(defun my/workflow-validate-one-line (text description)
  "Return TEXT trimmed when it is a nonempty single line for DESCRIPTION."
  (unless (and (stringp text)
               (not (string-empty-p (string-trim text)))
               (not (string-match-p "[\r\n]" text)))
    (user-error "%s must be one nonempty line" description))
  (string-trim text))

(defun my/workflow-validate-project-key (project-key)
  "Return PROJECT-KEY when it is a safe single path component.

Signal `user-error' before composing any project storage path otherwise."
  (let ((project-key (my/workflow-validate-one-line project-key "Project key")))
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

(defun my/work-roam-select-store (store)
  "Activate STORE's separately scoped Org-roam directory and database.

Private indexing is limited to projects because the private store also
contains legacy imports.  An unfinished capture must be finalized first."
  (require 'org-roam)
  (let ((directory (if (equal store "private")
                       (expand-file-name "projects/" (my/work-store-directory store))
                     (my/work-store-directory store)))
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

(defun my/work-roam-update-current-file ()
  "Update a saved note only in the currently selected Org-roam store."
  (when (and (bound-and-true-p org-roam-db-autosync-mode)
             (buffer-file-name)
             (org-roam-file-p (buffer-file-name)))
    (org-roam-db-update-file)))

(add-hook 'org-mode-hook
          (lambda ()
            (add-hook 'after-save-hook #'my/work-roam-update-current-file nil t)))

(defun my/work-roam-find-shared ()
  "Find a shared Org-roam node, capturing new titles into the shared inbox."
  (interactive)
  (my/work-roam-select-store "shared")
  (let ((node (org-roam-node-read)))
    (if (org-roam-node-file node)
        (org-roam-node-visit node current-prefix-arg)
      (my/work-roam-capture-note (org-roam-node-title node)
                                (expand-file-name "inbox/" my/work-shared-directory)))))

(defun my/work-roam-find-select-store ()
  "Choose a store and find one of its Org-roam notes."
  (interactive)
  (let ((store (my/work-store-read)))
    (if (equal store "shared")
        (my/work-roam-find-shared)
      (my/work-roam-select-store store)
      (org-roam-node-visit (org-roam-node-read nil nil nil t) current-prefix-arg))))

(defun my/work-roam-insert ()
  "Insert a node link from the current note store."
  (interactive)
  (let ((store (my/workflow-current-store)))
    (my/work-roam-select-store store)
    (if (equal store "shared")
        (org-roam-node-insert)
      (let ((node (org-roam-node-read nil nil nil t)))
        (org-insert-link nil (concat "id:" (org-roam-node-id node))
                         (org-roam-node-title node))))))

(defun my/work-roam-capture-note (title directory)
  "Capture TITLE as a new semantic filename in the active store's DIRECTORY.

Existing files and unsaved buffers at the destination are never reused."
  (let* ((title (my/workflow-validate-one-line title "Note title"))
         (node (org-roam-node-create :title title))
         (slug (my/workflow-validate-project-key (org-roam-node-slug node)))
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

(defun my/work-inbox-note-create ()
  "Create a shared inbox note without a timestamp in its filename."
  (interactive)
  (let ((title (read-string "Note title: ")))
    (my/work-roam-select-store "shared")
    (my/work-roam-capture-note title (expand-file-name "inbox/" my/work-shared-directory))))

(defun my/work-note-refile ()
  "Move the current Org note to a category or project while preserving IDs.

Require a saved, ordinary Org file and reject destination collisions."
  (interactive)
  (let* ((source (buffer-file-name))
         (source-store (my/work-store-for-file source)))
    (unless (and (derived-mode-p 'org-mode) source-store
                 (file-regular-p source) (not (file-symlink-p source)))
      (user-error "Visit an ordinary Org note in a note store first"))
    (when (member (file-name-nondirectory source) '("index.org" "project.org"))
      (user-error "Move descriptive notes, not managed project indexes"))
    (when (buffer-modified-p)
      (user-error "Save the note before moving it"))
    (let* ((store (my/work-store-read))
           (kind (if (equal store "private") "project"
                   (completing-read "Destination type: " '("project" "category") nil t)))
           (directory
            (if (equal kind "project")
                (let* ((root (expand-file-name "projects/" (my/work-store-directory store)))
                       (projects (seq-filter
                                  (lambda (name)
                                    (and (file-directory-p (expand-file-name (concat "./" name) root))
                                         (not (and (equal store "private") (equal name "imported")))))
                                  (directory-files root nil directory-files-no-dot-files-regexp)))
                       (project (expand-file-name
                                 (concat "./" (completing-read "Project: " projects nil t)) root)))
                  (my/project-check-directory project)
                  (unless (my/project-path-under-p project (my/work-store-directory store))
                    (user-error "Project is outside the selected note store: %s" project))
                  (if (file-exists-p (expand-file-name "project.org" project))
                      (let ((notes (expand-file-name "notes" project)))
                        (when (my/project-path-exists-p notes)
                          (my/project-check-directory notes))
                        notes)
                    project))
              (let* ((root (expand-file-name "notes/" my/work-shared-directory))
                     (choices (when (file-directory-p root)
                                (seq-filter
                                 (lambda (name) (file-directory-p (expand-file-name name root)))
                                 (directory-files root nil directory-files-no-dot-files-regexp))))
                     (category (my/workflow-validate-project-key
                                (completing-read "Category: " choices nil nil))))
                (expand-file-name (file-name-as-directory category) root))))
           (destination (expand-file-name (file-name-nondirectory source) directory))
           (buffer (get-file-buffer destination)))
      (when (or (file-exists-p destination) (file-symlink-p destination)
                (and buffer (buffer-modified-p buffer)))
        (user-error "Note destination already exists: %s" destination))
      (make-directory directory t)
      (my/work-roam-select-store source-store)
      (rename-file source destination nil)
      (set-visited-file-name destination t)
      (org-roam-db-sync)
      (unless (equal source-store store)
        (my/work-roam-select-store store))
      (org-id-update-id-locations (list destination) t)
      (message "Moved note to %s" destination))))

(use-package org
    :config
  (keymap-set org-mode-map "RET" #'my/org-return)
  (setq org-todo-keywords
	'((sequence "PROJ(P!)" "TODO(t!)" "REVIEW(r!)" "POST(p!)" "DOING(d!)" "BLOCKED(b!)" "|" "DONE(f!)" "CANCELED(c!@)"))
  )
  (setq org-directory my/work-shared-directory)
  (setq org-capture-templates
	`(
    ("r" "Reflections")
    ("rw" "Weekly Reflection" entry
    (file+datetree my/workflow-reflections-capture-file)
    (file ,(expand-file-name "templates/weekly.org" my/work-shared-directory))
    :empty-lines 1
    :tree-type week
    :clock-in t :clock-resume t
    ; :after-finalize my/remove-datetree-day-heading
    )
    ("rm" "Monthly Reflection" entry
    (file+datetree my/workflow-reflections-capture-file)
    (file ,(expand-file-name "templates/monthly.org" my/work-shared-directory))
    :empty-lines 1
    :tree-type month
    :clock-in t :clock-resume t
    )

    ;; journal
	  ("m" "Meeting" entry (file+datetree my/workflow-journal-capture-file)
	   "* %T %? :meeting:work:" :empty-lines 1)
	  ("l" "Log" entry (file+datetree my/workflow-journal-capture-file)
	   "* %T %? :log:" :empty-lines 1)
	  ("t" "Add Task" entry (file+datetree my/workflow-journal-capture-file)
	   "* TODO %? \n:LOGBOOK:\n- State \"TODO\" from  %U\n:END:" :empty-lines 1)
	  ("T" "Add Project Task" entry (function my/project-task-capture-target)
	   "* TODO %?" :empty-lines 1)
	  ("j" "Journal Entry" entry (file+datetree my/workflow-journal-capture-file)
	   "* %t :journal:\n%?" :empty-lines 1)

    ;; life
	  ("b" "Task: Backlog" entry (file+olp my/workflow-life-capture-file "Backlog" "Inbox")
	   "* TODO %? :backlog:\n:LOGBOOK:\n- State \"TODO\" from  %U\n:END:" :empty-lines 1)
	  ("n" "Note" entry (file+olp my/workflow-life-capture-file "Backlog" "Inbox")
	   "* %T %? :note:" :empty-lines 1)

	  ("i" "Idea" entry (file+olp my/workflow-life-capture-file "Areas" "Ideas")
	   "* %? :inbox:idea:\nAdded: %U" :empty-lines 1)
	  ("w" "Writing Idea" entry (file+olp my/workflow-life-capture-file "Areas" "Writing Ideas")
	   "* %? :writing:idea:\nAdded: %U" :empty-lines 1)
	  ("s" "Startup Idea" entry (file+olp my/workflow-life-capture-file "Areas" "Startup Ideas")
	   "* %? :startup:idea:\nAdded: %U" :empty-lines 1)
	  ("R" "Research Idea" entry (file+olp my/workflow-life-capture-file "Areas" "Research Ideas")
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

  (defun my/org-summary-todo (n-done n-not-done)
    "Set parent to DONE if all children are done, TODO if none, DOING otherwise."
    (let (org-log-done)  ;; suppress change logging
        (org-todo
        (cond ((= n-not-done 0)     "DONE")
            ((= n-done 0)         "TODO")
            (t                    "DOING")))))

  (add-hook 'org-after-todo-statistics-hook #'my/org-summary-todo)

  ;; Optional: For checkbox-based lists, update parent state too
  (defun my/org-summary-checkbox-cookie ()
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

  (add-hook 'org-checkbox-statistics-hook #'my/org-summary-checkbox-cookie)



)

(require 'org-tempo)

(use-package org-fragtog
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
  :after org
  :config
  (add-hook 'org-mode-hook #'evil-org-mode)
  (add-hook 'evil-org-mode-hook
            (lambda ()
              (evil-org-set-key-theme)))
  (require 'evil-org-agenda)
  (evil-org-agenda-set-keys))

(use-package org-roam
  :commands (org-roam-node-find org-roam-node-insert)
  :hook (after-init . org-roam-db-autosync-mode)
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
  :commands (org-ref-insert-cite-link
             org-ref-open-pdf-at-point
             org-ref-open-url-at-point))
(use-package org-roam-bibtex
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
  :commands gscholar-bibtex)


(use-package ob-async)


(require 'my-org-datetree
         (expand-file-name "my-org-datetree.el" my/config-directory))
(when (and (not noninteractive)
           (not (daemonp))
           (not (server-running-p server-name)))
  (server-start))

(defun my/refile-to-journal ()
  "Refile the current Org subtree into the journal datetree."
  (interactive)
  (save-excursion
    (my/org-refile-to-datetree (my/workflow-journal-capture-file))))

;; Terminal and execution workflows

(use-package ghostel
  :commands ghostel-project
  :init
  ;; install-packages.el provisions the native module; terminal use never
  ;; installs it implicitly.
  (setq ghostel-module-directory
        (expand-file-name "ghostel/" user-emacs-directory)
        ghostel-module-auto-install nil)
  (setopt ghostel-initial-input-mode 'char
          ghostel-readonly-fast-exit nil)
  :config
  (keymap-set ghostel-mode-map "s-r" #'ghostel-force-redraw)
  (keymap-set ghostel-char-mode-map "s-r" #'ghostel-force-redraw)
  (add-hook 'ghostel-exit-functions #'my/ghostel-close-pane-on-exit))

(defun my/ghostel-close-pane-on-exit (buffer _event)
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

(defun my/ghostel-enter-emacs-mode ()
  "Enter Ghostel command input with Evil normal state."
  (interactive)
  (ghostel-emacs-mode)
  (use-local-map my/ghostel-command-mode-map)
  (evil-normal-state))

(defun my/ghostel-enter-terminal-input ()
  "Return to the live terminal cursor and resume input."
  (interactive)
  (ghostel-char-mode)
  (evil-insert-state)
  (ghostel-force-redraw)
  (ghostel--anchor-window nil t))

(use-package evil-ghostel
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
  (defun my/evil-ghostel-insert-state-entry-when-cursor-ready (original)
    "Run ORIGINAL after Ghostel has published its cursor position."
    (when ghostel--cursor-pos
      (funcall original)))
  (advice-remove 'evil-ghostel--insert-state-entry
                 #'my/evil-ghostel-insert-state-entry-when-cursor-ready)
  (advice-add 'evil-ghostel--insert-state-entry :around
              #'my/evil-ghostel-insert-state-entry-when-cursor-ready)
  (set-keymap-parent my/ghostel-command-mode-map
                     (copy-keymap ghostel-readonly-mode-map))
  (keymap-set my/ghostel-command-mode-map "C-c"
              (keymap-lookup (current-global-map) "C-c"))
  (dolist (key '("i" "a" "I" "A" "o" "RET" "<return>" "s-<escape>"))
    (keymap-set my/ghostel-command-mode-map key
                #'my/ghostel-enter-terminal-input))
  (keymap-set ghostel-char-mode-map "s-<escape>"
              #'my/ghostel-enter-emacs-mode)
  (keymap-set ghostel-char-mode-map "s-:" #'my/ghostel-enter-emacs-mode)
  (keymap-set ghostel-char-mode-map "M-x" #'my/select-command)
  (dolist (map (list ghostel-semi-char-mode-map ghostel-char-mode-map))
    (keymap-set map "s-j" #'my/open-cwd-terminal)
    (keymap-set map "s-J" #'my/open-project-ghostel)
    (keymap-set map "s-a" #'my/project-agent))
  (evil-define-key 'insert evil-ghostel-mode-map
    (kbd "s-<escape>") #'my/ghostel-enter-emacs-mode
    (kbd "s-:") #'my/ghostel-enter-emacs-mode
    (kbd "M-x") #'my/select-command
    (kbd "S-<left>") #'ghostel--send-event)
  (evil-define-key 'normal evil-ghostel-mode-map
    (kbd "i") #'my/ghostel-enter-terminal-input
    (kbd "a") #'my/ghostel-enter-terminal-input
    (kbd "I") #'my/ghostel-enter-terminal-input
    (kbd "A") #'my/ghostel-enter-terminal-input
    (kbd "o") #'my/ghostel-enter-terminal-input
    (kbd "RET") #'my/ghostel-enter-terminal-input
    (kbd "<return>") #'my/ghostel-enter-terminal-input)
  (evil-define-key* 'normal evil-ghostel-mode-map
    (kbd "C-c") (keymap-lookup (current-global-map) "C-c")
    (kbd "C-x") (keymap-lookup (current-global-map) "C-x")
    (kbd "C-h") (keymap-lookup (current-global-map) "C-h")
    (kbd "M-x") #'my/select-command))

(defvar ghostel-compile-buffer-name)
(use-package ghostel-compile
  :commands (ghostel-compile ghostel-recompile))

(use-package term-sessions-core
  :defer t
  :init (setq term-sessions-preferred-frontend 'ghostel))
(use-package term-sessions-frontends
  :commands (term-sessions-open
             term-sessions-read-existing-session-entry
             term-sessions-open-with-frontend))
(use-package term-sessions-list
  :commands term-sessions-list)
(use-package term-sessions-zmx
  :commands (term-sessions-history term-sessions-send))
(use-package term-sessions-org
  :commands term-sessions-store-org-link)


(require 'my-send-text
         (expand-file-name "my-send-text.el" my/config-directory))
(setopt tab-bar-new-tab-choice #'my/project-index-terminal)
(defun my/project-magit-status ()
  "Open Magit for this tab's checkout, preserving ordinary Magit prompting elsewhere."
  (interactive)
  (if (my/project-context t)
      (magit-status (my/project-require-worktree))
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

(defun my/project-run-command ()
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


;; Gptel and AI

;; AI
(use-package gptel
  :commands (gptel gptel-rewrite gptel-send)
  :config
  (setq
    gptel-model 'claude-sonnet-4-20250514
    gptel-backend (
       gptel-make-anthropic
       "Claude"
       :stream t
       :models '(claude-sonnet-4-20250514)
       :key (getenv "ANTHROPIC_API_KEY")
    )
  )
)

(defun my/gptel-compose-region (begin end)
  "Open a new Gptel conversation composed from the region BEGIN to END."
  (interactive "r")
  (unless (use-region-p)
    (user-error "Select a region to compose"))
  (let ((prompt
         (format "Source: %s\nLines: %d-%d\nMode: %s\n\n```\n%s\n```\n\nRequest:\n"
                 (or buffer-file-name (buffer-name))
                 (line-number-at-pos begin)
                 (line-number-at-pos (max begin (1- end)))
                 major-mode
                 (buffer-substring-no-properties begin end))))
    (gptel (generate-new-buffer-name "*gptel-region*") nil prompt t)))

;; Global and leader bindings

(global-set-key [kp-delete] #'delete-word)
(global-set-key (kbd "s-c") #'my/copy)
(global-set-key (kbd "s-x") #'my/cut)
(global-set-key (kbd "s-v") #'yank)
(global-set-key (kbd "s-s") #'save-buffer)
(global-set-key (kbd "s-j") #'my/open-cwd-terminal)
(global-set-key (kbd "s-J") #'my/open-project-ghostel)
(global-set-key (kbd "s-a") #'my/project-agent)
(global-set-key (kbd "C-x C-f") #'my/find-file)
(global-set-key (kbd "C-=") #'my/increase-font-size)
(global-set-key (kbd "C--") #'my/decrease-font-size)
(global-set-key (kbd "C-0") #'my/reset-font-size)
(global-set-key
 (kbd "C-x C")
 (lambda ()
   (interactive)
   (find-file "~/.config/emacs/init.el")))
(global-set-key (kbd "C-x R") #'my/soft-reload)
(global-set-key (kbd "C-c C-c") #'eval-region)
(global-set-key
 (kbd "s-9")
 (lambda ()
   (interactive)
   (tab-select 9)))
(global-set-key (kbd "s-}") #'tab-bar-switch-to-next-tab)
(global-set-key (kbd "s-{") #'tab-bar-switch-to-prev-tab)
(global-set-key (kbd "s-t") #'tab-bar-new-tab)
(global-set-key (kbd "s-w") #'tab-bar-close-tab)

(evil-define-key '(normal visual insert) 'global
  (kbd "C-s") #'my/search-incremental)

(defun my/toggle-search-highlighting ()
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

(defun my/org-toggle-subtree-narrowing ()
  "Narrow to the current Org subtree, or widen the buffer."
  (interactive)
  (if (buffer-narrowed-p)
      (widen)
    (org-narrow-to-subtree)))

(defvar my/leader-map nil
  "Leader map shared by Evil normal and visual states.")

(setq my/leader-map (make-sparse-keymap))

(dolist (prefix '("a" "b" "c" "d" "f" "g" "h" "n" "o" "p" "q" "r" "s" "t" "w" "w t"))
  (keymap-set my/leader-map prefix (make-sparse-keymap)))

(dolist
    (binding
     '(("," . my/select-context-buffer)
       ("." . my/select-all-buffers)
       ("RET" . my/toggle-search-highlighting)
       ("/" . my/search-line)
       ("?" . my/select-isearch-history)
       ("m" . evil-show-marks)
       ("j" . evil-show-jumps)
       ("l" . display-line-numbers-mode)
       ("p o" . my/project-open)
       ("p c" . my/project-create)
       ("p a" . my/project-remember)
       ("p u" . my/project-forget)
       ("p e" . my/project-overview)
       ("p r" . my/project-rename)
       ("p d" . my/project-delete-code)
       ("p D" . my/project-delete-notes)
       ("p w" . my/project-switch-worktree)
       ("p b" . my/project-create-branch)
       ("p i" . my/project-index-terminal)
       ("p h" . my/project-archive)
       ("p H" . my/project-browse-archive)
       ("p x" . my/project-reset)
       ("n o" . my/project-note-open)
       ("n c" . my/project-note-create)
       ("n r" . my/project-note-rename)
       ("n d" . my/project-note-delete)
       ("n s" . my/project-note-search)
       ("n S" . my/project-note-search-all)
       ("n h" . my/project-note-archive)
       ("n H" . my/project-note-browse-archive)
       ("t o" . my/project-task-open)
       ("t c" . my/project-task-create)
       ("t r" . my/project-task-rename)
       ("t e" . my/project-task-open)
       ("t d" . my/project-task-delete)
       ("t s" . my/project-task-state)
       ("t a" . org-agenda)
       ("t h" . my/project-task-archive)
       ("t H" . my/project-task-browse-archive)
       ("x" . org-capture)
       ("n z" . my/org-toggle-subtree-narrowing)
       ("e" . org-set-effort)
       ("i" . my/work-roam-insert)
       ("Z" . my/write-mode)
       ("z" . my/write-mode-no-zoom)
       ("v" . my/default-mode)
       ("f f" . my/find-file-project)
       ("f F" . my/find-file-recursive-root)
       ("f p" . my/find-file-recursive-configured)
       ("f P" . my/file-picker-fzf-menu)
       ("f D" . my/find-file-recursive-current-directory)
       ("f h" . my/find-file)
       ("f y" . copy-current-file-path)
       ("f r" . my/set-default-directory-to-project-root)
       ("f d" . my/set-default-directory-to-current-file)
       ("f R" . my/connect-remote)
       ("f o" . my/select-recent-file)
       ("b b" . my/select-buffer)
       ("b B" . my/search-buffer-menu)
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
       ("w t q" . tab-bar-close-tab)
       ("w t [" . tab-bar-switch-to-prev-tab)
       ("w t ]" . tab-bar-switch-to-next-tab)
       ("s l" . my/search-line)
       ("s L" . my/search-line-menu)
       ("s b" . my/search-lines)
       ("s B" . my/search-lines-menu)
       ("s g" . my/search-ripgrep)
       ("s G" . my/search-ripgrep-menu)
       ("s w" . my/search-ripgrep-region-or-symbol)
       ("s W" . my/search-ripgrep-menu)
       ("s h" . my/select-isearch-history)
       ("s c" . my/select-command)
       ("s k" . my/select-kill-ring)
       ("s s" . my/select-imenu)
       ("s p" . completion-preview-mode)
       ("s v" . my/toggle-completion-stack)
       ("s V" . my/completion-stack-menu)
       ("s S" . xref-find-apropos)
       ("s d" . xref-find-definitions)
       ("s D" . eglot-find-declaration)
       ("s r" . xref-find-references)
       ("s i" . eglot-find-implementation)
       ("s t" . eglot-find-typeDefinition)
       ("s I" . (lambda ()
                    (interactive)
                    (eglot-show-call-hierarchy 'incoming)))
       ("s O" . (lambda ()
                    (interactive)
                    (eglot-show-call-hierarchy 'base)))
       ("s H" . describe-face)
       ("s m" . evil-show-marks)
       ("s j" . evil-show-jumps)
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
       ("g g" . my/project-magit-status)
       ("g p" . diff-hl-show-hunk)
       ("g s" . diff-hl-stage-current-hunk)
       ("g r" . diff-hl-revert-hunk)
       ("g a" . my/annotate-current-hunk)
       ("g h" . diff-hl-mode)
       ("g H" . global-diff-hl-mode)
       ("a a" . my/project-agent)
       ("a s" . gptel-send)
       ("q p" . my/project-terminal)
       ("q t" . my/project-zmx)
       ("q l" . term-sessions-list)
       ("q h" . term-sessions-history)
       ("q o" . term-sessions-store-org-link)
       ("q c" . my/project-run-command)
       ("q r" . my/send-region-or-buffer-to-last-target)
       ("q R" . my/send-region-or-buffer)
       ("q g" . my/create-ghostel-terminal-in-split)
       ("q z" . my/open-or-create-zmx-session-in-split)
       ("r s" . my/annotate-send-all)
       ("r v" . my/annotations-show)
       ("o a" . org-agenda)
       ("o c" . org-capture)
       ("o i" . my/work-roam-insert)
       ("o I" . my/work-inbox-note-create)
       ("o F" . my/work-roam-find-select-store)
       ("o t" . org-set-tags-command)
       ("o r" . org-table-recalculate-buffer-tables)
       ("o R" . my/work-note-refile)
       ("o v" . markdown-table-wrap-pretty-toggle)
       ("o RET" . org-babel-execute-src-block)
       ("h o" . customize)
       ("h h" . info)
       ("h m" . man)
       ("h f" . describe-function)
       ("h v" . describe-variable)
       ("h c" . describe-command)
       ("h k" . describe-key)
       ("h l" . display-line-numbers-mode)))
  (keymap-set my/leader-map (car binding) (cdr binding)))

(defvar my/editor-window-map nil
  "Window prefix map for Evil Normal and Visual states.")

(defun my/toggle-window-zoom ()
  "Toggle between the selected pane and the current tab's prior layout."
  (interactive)
  (let ((configuration
         (my/tab-current-property 'my/window-zoom-configuration)))
    (if (window-configuration-p configuration)
        (progn
          (my/tab-set-current-property 'my/window-zoom-configuration nil)
          (set-window-configuration configuration))
      (unless (one-window-p t)
        (my/tab-set-current-property 'my/window-zoom-configuration
                                     (current-window-configuration))
        (delete-other-windows)))))

(setq my/editor-window-map (make-sparse-keymap))
(set-keymap-parent my/editor-window-map
                   (keymap-lookup my/leader-map "w"))
(keymap-set my/editor-window-map "C-b" #'evil-scroll-page-up)
(keymap-set my/editor-window-map "v" #'my/create-zmx-terminal-right)
(keymap-set my/editor-window-map "%" #'my/create-zmx-terminal-right)
(keymap-set my/editor-window-map "s" #'my/create-zmx-terminal-below)
(keymap-set my/editor-window-map "\"" #'my/create-zmx-terminal-below)
(keymap-set my/editor-window-map "z" #'my/toggle-window-zoom)

(defvar my/terminal-window-map nil
  "Window prefix map for terminal input in Evil Insert state.")

(setq my/terminal-window-map (make-sparse-keymap))
(set-keymap-parent my/terminal-window-map
                   (keymap-lookup my/leader-map "w"))
(keymap-set my/terminal-window-map "C-b"
            (lambda ()
              (interactive)
              (ghostel-send-key "b" "ctrl")))
(keymap-set my/terminal-window-map "v" #'my/create-zmx-terminal-right)
(keymap-set my/terminal-window-map "%" #'my/create-zmx-terminal-right)
(keymap-set my/terminal-window-map "s" #'my/create-zmx-terminal-below)
(keymap-set my/terminal-window-map "\"" #'my/create-zmx-terminal-below)
(keymap-set my/terminal-window-map "z" #'my/toggle-window-zoom)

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
(defvar my/normal-ai-map nil
  "AI leader map for Evil normal state.")
(defvar my/visual-leader-map nil
  "Leader map for Evil visual state.")
(defvar my/visual-ai-map nil
  "AI leader map for Evil visual state.")
(defvar my/visual-review-map nil
  "Review leader map for Evil visual state.")

(setq my/normal-leader-map (make-sparse-keymap)
      my/normal-ai-map (make-sparse-keymap)
      my/visual-leader-map (make-sparse-keymap)
      my/visual-ai-map (make-sparse-keymap)
      my/visual-review-map (make-sparse-keymap))

(set-keymap-parent my/normal-leader-map my/leader-map)
(set-keymap-parent my/normal-ai-map (keymap-lookup my/leader-map "a"))
(keymap-set my/normal-ai-map "c" #'gptel)
(keymap-set my/normal-leader-map "a" my/normal-ai-map)
(set-keymap-parent my/visual-leader-map my/leader-map)
(set-keymap-parent my/visual-ai-map (keymap-lookup my/leader-map "a"))
(keymap-set my/visual-ai-map "c" #'my/gptel-compose-region)
(keymap-set my/visual-ai-map "r" #'gptel-rewrite)
(keymap-set my/visual-leader-map "a" my/visual-ai-map)
(set-keymap-parent my/visual-review-map (keymap-lookup my/leader-map "r"))
(keymap-set my/visual-review-map "a" #'my/annotate-region)
(keymap-set my/visual-leader-map "r" my/visual-review-map)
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
  (kbd "C-p") #'my/find-file-recursive-configured
  (kbd "M-p") #'my/file-picker-fzf-menu)
(evil-define-key 'visual 'global
  (kbd "C-c C-c") #'my/send-region-or-buffer-to-last-target)
(evil-define-key 'visual 'global
  (kbd "C-c C-r") #'my/send-region-or-buffer)

(evil-define-key '(normal visual insert) org-mode-map
  (kbd "C-c C-c") #'org-ctrl-c-ctrl-c
  (kbd "C-c C-t") #'org-todo
  (kbd "C-c C-o") #'org-open-at-point)
(with-eval-after-load 'org-capture
  (evil-define-key '(normal visual insert) org-capture-mode-map
    (kbd "C-c C-c") #'org-capture-finalize
    (kbd "C-c C-k") #'org-capture-kill))

(with-eval-after-load 'which-key
  (which-key-add-keymap-based-replacements
    my/normal-leader-map "a" (cons "ai" my/normal-ai-map))
  (which-key-add-keymap-based-replacements
    my/visual-leader-map "a" (cons "ai" my/visual-ai-map))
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
      "SPC s v" #'my/completion-stack-which-key-description
      "SPC s V" '("completion stack menu" . my/completion-stack-menu))
    (setq my/completion-stack-which-key-configured t))
  (which-key-add-keymap-based-replacements
    my/leader-map
    "a" "ai"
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
    "a a" "open coding agent"))
