;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!

;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
;; (setq user-full-name "John Doe"
;;       user-mail-address "john@doe.com")

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-symbol-font' -- for symbols
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
;;(setq doom-font (font-spec :family "Fira Code" :size 12 :weight 'semi-light)
;;      doom-variable-pitch-font (font-spec :family "Fira Sans" :size 13))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
(setq doom-theme 'doom-outrun-electric)

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type 'relative)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/Documents/org-roam/")
(setq org-roam-directory "~/Documents/org-roam/")
(setq org-roam-node-display-template (concat "${title:*} " (propertize "${tags:10}" 'face 'org-tag)))

(setq org-hide-emphasis-markers t)
(setq org-log-done 'time)

(with-eval-after-load 'org (global-org-modern-mode))

;; Load TODO's from Ticket tags roam notes to Org Agenda
(defun my/org-roam-filter-by-tag (tag-name)
  (lambda (node)
    (member tag-name (org-roam-node-tags node))))

(defun my/org-roam-list-notes-by-tag (tag-name)
  (mapcar #'org-roam-node-file
          (seq-filter
           (my/org-roam-filter-by-tag tag-name)
           (org-roam-node-list))))

(defun my/org-roam-refresh-agenda-list ()
  (interactive)
  (setq org-agenda-files (my/org-roam-list-notes-by-tag "Ticket")))

(setq org-roam-capture-templates
      '(("n" "Notes" plain
        "%?"
        :if-new (file+head "notes/%<%Y%m%d%H%M%S>-${slug}.org"
                          "#+title: ${title}\n")
        :unnarrowed t)
        ("n" "References" plain
        "%?"
        :if-new (file+head "references/%<%Y%m%d%H%M%S>-${slug}.org"
                          "#+title: ${title}\n")
        :unnarrowed t)
        ))

(defun my/org-roam-capture-jira (url)
  "Create an org-roam note for a Jira ticket from its URL.
Extracts the ticket key (e.g. ABC-123) from URL, uses it as the
note title, and creates a Link section and a Notes section."
  (interactive (list (read-string "Jira URL: " (current-kill 0))))
  (let* ((ticket (if (string-match "\\([A-Z][A-Z0-9]+-[0-9]+\\)" url)
                      (match-string 1 url)
                    (user-error "Could not find a Jira ticket key in URL: %s" url)))
         (body (format "* Link\n\n%s\n\n* Notes\n\n" url)))
    (org-roam-capture- :node (org-roam-node-create :title ticket)
                        :templates `(("j" "JIRA" plain ,body
                                      :if-new (file+head "work/%<%Y%m%d%H%M%S>-${slug}.org"
                                                          "#+title: ${title}\n#+filetags: Ticket")
                                      :unnarrowed t)))))

;; Bind to SPC n r j
(map! :leader
      :desc "Jira capture from URL" "n r j" #'my/org-roam-capture-jira)

;; Set the image in the startup screen
(setq fancy-splash-image "~/anime-bg/doom-splash-screen.png")
;; set transparency
(set-frame-parameter (selected-frame) 'alpha '(85 85))
(add-to-list 'default-frame-alist '(alpha 85 85))

;; Folder to projectile to search for projects (recognized a project by it having a VCS file)
;; Reload config after adding folder SPC h r r
;; Run M-x projectile-discover-projects-in-search-path after you update/add a new folder below
(setq projectile-project-search-path '("~/Code/" ))

;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `with-eval-after-load' block, otherwise Doom's defaults may override your
;; settings. E.g.
;;
;;   (with-eval-after-load 'PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look them up).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.

;; Generate a commit message using Claude CLI with rational and prepend JIRA ticket number
(defun my/claude-generate-commit-with-rationale ()
  "Pipe staged git diff to Claude CLI and insert a commit message with rationale."
  (interactive)
  (let* ((buf (current-buffer))
         (diff (shell-command-to-string "git diff --cached"))
         (prompt (concat
                  "Write a concise Git commit message for the staged diff provided via stdin. "
                  "Start with the Jira ticket number followed by a : then space"
                  "Use a 50-character imperative subject line, followed by a blank line, "
                  "and a brief body explaining both WHAT changed and the RATIONALE (WHY) behind it. "
                  "Output ONLY the raw commit message with no markdown code fences or conversational filler.")))
    (if (string-empty-p diff)
        (message "No staged changes found.")
      (message "Generating commit message with Claude CLI...")
      (let ((proc (start-process "claude-commit" "*claude-commit-output*"
                                 "claude" "-p" prompt)))
        (set-process-sentinel
         proc
         (lambda (process event)
           (when (string= event "finished\n")
             (let ((result (with-current-buffer (process-buffer process)
                             (string-trim (buffer-string)))))
               (when (buffer-live-p buf)
                 (with-current-buffer buf
                   (save-excursion
                     (goto-char (point-min))
                     (insert result "\n\n"))))
               (kill-buffer (process-buffer process))
               (message "Commit message inserted.")))))
        (process-send-string proc diff)
        (process-send-eof proc)))))

;; Rebind the magit-commit Generate with rational to my custom gnerate commit function
(after! magit
  (transient-append-suffix 'magit-commit "c"
    '("r" "Generate commit message with rational" my/claude-generate-commit-with-rationale)))

(defun my/run-core-server ()
  "Select a cmd/* entrypoint and optional .env file, then run `go run`."
  (interactive)
  (let* ((root (or (projectile-project-root) default-directory))
         (default-directory root)
         ;; 1. Find all main.go files inside cmd/ subdirectories
         (cmd-mains (when (file-directory-p "cmd")
                      (directory-files-recursively "cmd" "^main\\.go$")))
         ;; Convert full paths to relative package paths (e.g., "./cmd/api")
         (targets (append
                   (mapcar (lambda (f)
                             (concat "./" (directory-file-name
                                           (file-name-directory (file-relative-name f root)))))
                           cmd-mains)
                   (when (file-exists-p "main.go") '("."))))
         ;; Prompt if multiple targets exist; auto-select if only one
         (target (cond
                  ((= (length targets) 1) (car targets))
                  ((> (length targets) 1) (completing-read "Select Go target: " targets nil t))
                  (t (read-string "Go package target: " "."))))
         ;; 2. Find env files in _dev/config
         (env-dir (expand-file-name "_dev/config" root))
         (env-files (when (file-directory-p env-dir)
                      ;; Matches files containing "env" (e.g., .env, dev.env, local.env)
                      (mapcar (lambda (f) (file-relative-name f root))
                              (directory-files env-dir t "env"))))
         (env-file (cond
                    ((= (length env-files) 1) (car env-files))
                    ((> (length env-files) 1)
                     (completing-read "Select env file (empty for none): "
                                      (cons "None" env-files) nil t))
                    (t nil)))
         ;; 3. Build the final command
         (env-flag (if (and env-file (not (string= env-file "None")) (not (string-empty-p env-file)))
                       (format "--env-file %s " (shell-quote-argument env-file))
                     ""))
         (cmd (format "go run %s %s | jq" target env-flag)))
    (compile cmd)))

;; Bind to SPC c r (Code -> Run) for Go buffers
(map! :after go-mode
      :map (go-mode-map go-ts-mode-map)
      :localleader
      :desc "Go run with env-file" "r" #'my/run-core-server)

(defun my/go-mod-tidy ()
  "Run `go mod tidy` at the project root."
  (interactive)
  (let* ((root (or (locate-dominating-file default-directory "go.mod")
                   (projectile-project-root)
                   default-directory))
         (default-directory root))
    (compile "go mod tidy")))

;; Bind to SPC m t (, t in normal mode) for Go buffers
(map! :after go-mode
      :map (go-mode-map go-ts-mode-map)
      :localleader
      :desc "Go mod tidy" "t" #'my/go-mod-tidy)

;; agent-shell: advertise the ACP `elicitation.form' client capability.
;; Without it OpenCode never sends its in-band asks over ACP, so they are
;; auto-cancelled: the `question' tool reports "couldn't be shown to the
;; user in this client" and websearch dies with "Web search cancelled".
;; agent-shell has the form renderer already; this internal flag is off
;; by default upstream while the feature soaks (see agent-shell #981).
(after! agent-shell
  (setq agent-shell-elicitation--experimental-feature-enabled t))
