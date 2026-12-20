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
;; Org-id's cache defaults into ~/.emacs.d, which doesn't exist in this XDG
;; setup; that made id: links unresolvable and left Org-roam writing a stray
;; .orgids file into the notes dir. Pin it to Doom's own cache dir instead.
(setq org-id-locations-file (expand-file-name ".org-id-locations" user-emacs-directory))

(setq org-hide-emphasis-markers t)
(setq org-log-done 'time)

(with-eval-after-load 'org (global-org-modern-mode))

;; org-roam organizes by tag + links, not folders, so notes are captured flat
;; into `org-roam-directory' and categorized with lowercase filetags. Tags are
;; case-sensitive in Org, so keep them lowercase; the agenda filter below folds
;; case anyway, so a stray capital still matches.
;; A note enters the Org Agenda if it carries one of these filetags: `ticket'
;; is a note generated from a work Jira ticket, `todo' is a personal to-do
;; (own machine, projects, misc).
(setq my/org-roam-agenda-tags '("ticket" "todo"))

;; Load TODOs from tags-tagged roam notes into the Org Agenda (case-insensitive).
(defun my/org-roam-filter-by-tag (tag-name)
  (let ((tag (downcase tag-name)))
    (lambda (node)
      (member tag (mapcar #'downcase (org-roam-node-tags node))))))

(defun my/org-roam-list-notes-by-tag (tag-name)
  (mapcar #'org-roam-node-file
          (seq-filter
           (my/org-roam-filter-by-tag tag-name)
           (org-roam-node-list))))

(defun my/org-roam-refresh-agenda-list ()
  (interactive)
  (setq org-agenda-files
        (seq-uniq (mapcan #'my/org-roam-list-notes-by-tag
                          my/org-roam-agenda-tags))))

;; Populate `org-agenda-files' from tagged roam notes once org-roam loads.
(with-eval-after-load 'org-roam
  (my/org-roam-refresh-agenda-list))

;; Capture templates: flat files, distinguished by tag (not folder).
;;   n -> note,  r -> reference
(setq org-roam-capture-templates
      '(("n" "note" plain
        "%?"
        :if-new (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                          "#+title: ${title}\n#+filetags: note\n")
        :unnarrowed t)
        ("r" "reference" plain
        "%?"
        :if-new (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                          "#+title: ${title}\n#+filetags: reference\n")
        :unnarrowed t)
        ;; Plan: a plan from a local-model conversation, not tied to a repo.
        ("p" "plan" plain
        "* Goal\n%?\n\n* Steps\n\n\n* Notes\n"
        :if-new (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                          "#+title: ${title}\n#+filetags: plan\n")
        :unnarrowed t)
        ;; Blog post: tag `blog' + a status tag (`draft' writing, `ready' complete).
        ("b" "blog" plain
        "* Summary\n\n* Draft\n%?\n\n* Publish\n- [ ] ready to publish\n"
        :if-new (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                          "#+title: ${title}\n#+filetags: blog draft\n")
        :unnarrowed t)
        ;; Personal to-do: same shape as a ticket note, just not born from Jira.
        ("t" "todo" plain
        "* TODO ${title}\nSCHEDULED: %^t\n\n* Notes\n"
        :if-new (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                          "#+title: ${title}\n#+filetags: todo\n")
        :unnarrowed t)))

;; Dailies: a dated journal file (in journal/ under org-roam-directory) that
;; acts as a scratchpad to capture thoughts, then refine into atomic notes.
(setq org-roam-dailies-directory "journal/")
(setq org-roam-dailies-capture-templates
      '(("d" "default" entry
         "* %?"
         :if-new (file+head "%<%Y-%m-%d>.org"
                           "#+title: %<%Y-%m-%d>\n"))))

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
                                      :if-new (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                                                          "#+title: ${title}\n#+filetags: ticket\n")
                                      :unnarrowed t)))))

;; Blog post status. A blog note carries a `blog' tag plus exactly one status
;; tag: `draft' (still writing) or `ready' (complete, ready to publish).
(defun my/org-roam-set-blog-status (status)
  "Set STATUS (`draft' or `ready') on the current blog post's filetags."
  (interactive
   (list (completing-read "Blog status: " '("draft" "ready") nil t "ready")))
  (unless (derived-mode-p 'org-mode)
    (user-error "Not in an org buffer"))
  (save-excursion
    (save-restriction
      (widen)
      (goto-char (point-min))
      (let ((case-fold-search t))
        (if (re-search-forward "^[ \t]*#\\+filetags:[ \t]*\\(.*\\)$" nil t)
            (let* ((tags (delete-dups
                          (seq-remove (lambda (t_) (member t_ '("draft" "ready")))
                                      (split-string (match-string 1)))))
                   (tags (append tags (list status))))
              (replace-match (concat "#+filetags: " (mapconcat #'identity tags " ")) t t))
          (goto-char (point-min))
          (if (re-search-forward "^[ \t]*#\\+title:.*$" nil t)
              (end-of-line)
            (goto-char (point-min)))
          (insert "\n#+filetags: blog " status)))))
  (when (and (fboundp 'org-roam-db-update-file) (buffer-file-name))
    (org-roam-db-update-file (buffer-file-name)))
  (message "Blog post marked %s" status))

;; Reference blog posts by status through the Vertico completion UI.
(defun my/org-roam-blog-find (&optional status)
  "Open a blog post, filtered by STATUS (draft, ready, or all)."
  (interactive
   (list (completing-read "Filter: " '("draft" "ready" "all") nil t "all")))
  (let* ((nodes (seq-filter
                 (lambda (node)
                   (let ((ts (mapcar #'downcase (org-roam-node-tags node))))
                     (and (member "blog" ts)
                          (or (equal status "all") (member status ts)))))
                 (org-roam-node-list)))
         (alist (mapcar
                 (lambda (n)
                   (cons (format "%s  [%s]"
                                 (org-roam-node-title n)
                                 (or (car (seq-intersection (org-roam-node-tags n)
                                                            '("draft" "ready")))
                                     "unset"))
                         n))
                 nodes)))
    (if (null nodes)
        (message "No %s blog posts" status)
      (let ((sel (completing-read "Blog post: " alist nil t)))
        (org-roam-node-open (cdr (assoc sel alist)))))))

;; Bind to SPC n r j
(map! :leader
      :desc "Jira capture from URL" "n r j" #'my/org-roam-capture-jira
      :desc "Find blog post"        "n r b" #'my/org-roam-blog-find
      :desc "Set blog status"       "n r s" #'my/org-roam-set-blog-status)

;; Set the image in the startup screen
(setq fancy-splash-image "~/anime-bg/doom-splash-screen.png")

;; Wallpaper picker: vertico/consult list with full-resolution image
;; previews; applying goes through scripts/change-bg.sh, which on macOS
;; sets the desktop picture and on Omarchy retints the system via aether.
(defun my/wallpaper-candidates ()
  "Image files in the wallpaper dir (CHANGE_BG_DIR, default ~/anime-bg)."
  (let ((dir (expand-file-name (or (getenv "CHANGE_BG_DIR") "~/anime-bg"))))
    (when (file-directory-p dir)
      (seq-filter (lambda (f)
                    (and (file-regular-p f)
                         (member (downcase (file-name-extension f))
                                 '("png" "jpg" "jpeg" "webp"))))
                  (directory-files dir t nil t)))))

(defun my/change-bg ()
  "Pick a wallpaper and apply it via scripts/change-bg.sh."
  (interactive)
  ;; consult previews files over 1MiB (the default
  ;; `consult-preview-partial-size') by reading only their first chunk,
  ;; which it then rejects as "No preview of binary file". Wallpapers
  ;; are mostly larger than that, so open them in full and let
  ;; image-mode render them.
  (let ((consult-preview-partial-size most-positive-fixnum)
        (cands (my/wallpaper-candidates)))
    (unless cands
      (user-error "No wallpapers in %s"
                  (expand-file-name (or (getenv "CHANGE_BG_DIR") "~/anime-bg"))))
    (when-let* ((bg (consult--read cands
                       :prompt "wallpaper: "
                       :sort t
                       :require-match t
                       :state (consult--file-preview))))
      (with-temp-buffer
        (if (zerop (process-file (expand-file-name "~/.config/scripts/change-bg.sh")
                                 nil t nil bg))
            (message "%s" (string-trim (buffer-string)))
          (user-error "change-bg failed: %s" (string-trim (buffer-string))))))))

;; set transparency
(set-frame-parameter (selected-frame) 'alpha '(85 85))
(add-to-list 'default-frame-alist '(alpha 85 85))

;; Folder to projectile to search for projects (recognized a project by it having a VCS file)
;; Reload config after adding folder SPC h r r
;; Run M-x projectile-discover-projects-in-search-path after you update/add a new folder below
(setq projectile-project-search-path '("~/Code/" "~/dotfiles/" ))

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

;; agent-ui: a canvas (progress, steps, tables, questions...) under each
;; agent-shell session's pane. Its bin/agent-ui CLI reaches Emacs through
;; emacsclient, so a running Emacs server is required: start one, guarded
;; in case a server is already up. agent-ui-mode ties the canvas, the
;; agents' system prompt and its MCP tools to agent-shell sessions.
(use-package! agent-ui
  :after agent-shell
  :config
  (require 'server)
  (unless (server-running-p) (server-start))
  (agent-ui-mode +1))

;; agent-shell-pet: a Codex-style animated buddy that subscribes to
;; agent-shell events and floats a pixel pet in an always-on-top
;; overlay near the session.
;;
;; The pet folder (shigure-ui) is stowed by this repo: the `pets`
;; package links stow/pets/.config/agent-shell-pet/pets into HOME, and
;; agent-shell-pet-user-pets-directory below points at it.  That is
;; not cosmetic: Doom rebinds user-emacs-directory to the profile's
;; cache dir (lisp/doom.el "HACK"), so the package default would park
;; the pet under ~/.config/emacs/.local/cache where doom clean or a
;; reinstall may wipe it.
;;
;; Pet: shigure-ui, whose codex v2 spritesheet is 11 rows
;; (1536x2288) but the package validates only the 9-row 1536x1872
;; atlas, so it was cropped with magick; the untouched sheet lives in
;; the sibling orig/ folder.
;;
;; More pets: https://codex-pets.net/
;;   - download: https://codex-pets.net/api/pets/<id>/download
;;   - unpack under agent-shell-pet-user-pets-directory/<id>/
;;   - v2 (11-row) sheets: crop to 1536x1872 with magick
;;   - install by hand: the bundled `agent-shell-pet-install-from-codex-pets'
;;     points at a stale API host
;;
;; Maintenance:
;;   - macOS: if a resync or package reinstall wipes the Swift helper
;;     binary and the pet stops appearing, run
;;     M-x agent-shell-pet-macos-build-helper once to rebuild it.
;;   - Omarchy/Linux: rebuild the pet-overlay helper with
;;         make -C ~/dotfiles/stow/pets/.config/agent-shell-pet/renderer
;;         stow -d ~/dotfiles/stow -R pets
;;     then restart Emacs; without the binary, config.el below falls
;;     back to the child-frame renderer on purpose.
(use-package! agent-shell-pet
  :after agent-shell
  :config
  (defvar my/agent-shell-pet-linux-helper
    (expand-file-name "~/.config/agent-shell-pet/renderer/pet-overlay")
    "Qt Quick helper (pets stow package) rendering the pet natively
on GNU/Linux in a wlr-layer-shell surface.  It speaks the same NDJSON
protocol as the package's macOS helper, so the whole `macos-native'
renderer path works unchanged on Linux once this is pointed at it.")
  (unless (eq system-type 'darwin)
    (setq agent-shell-pet-macos-helper-path my/agent-shell-pet-linux-helper))
  ;; The package's native spawner refuses to run off macOS to protect
  ;; its Swift binary, but the protocol and payload code beside it are
  ;; OS-neutral.  Re-implement just that `make-process' call without
  ;; the guard so pet-overlay gets launched like the Swift helper.
  (defun my/agent-shell-pet--linux-ensure-helper (fn runtime)
    "Call FN, but run the native-helper spawn on GNU/Linux too.
FN is `agent-shell-pet--macos-ensure-process'; its Darwin guard is
the only non-OS-neutral part, so locally rebind `system-type' and
let the compiled original spawn against
`agent-shell-pet-macos-helper-path' (redirected above).  Rebinding
is required because config.el runs interpreted, and interpreted
`setf' cannot reach the inlined setters of the compiled runtime
struct."
    (if (eq system-type 'darwin)
        (funcall fn runtime)
      (let ((system-type 'darwin))
        (funcall fn runtime))))
  (advice-add 'agent-shell-pet--macos-ensure-process
              :around #'my/agent-shell-pet--linux-ensure-helper)
  (setq agent-shell-pet-user-pets-directory
        (expand-file-name "~/.config/agent-shell-pet/pets/")
        agent-shell-pet-id "shigure-ui"
        ;; The renderer is platform-dependent:
        ;;
        ;; macOS: `macos-native' -- native AppKit overlay drawn by the
        ;; Swift helper under renderers/macos/ (built with make in the
        ;; straight build dir).  No Emacs redisplay, no pose flash.
        ;; Omarchy/Linux: also `macos-native', but pointed at the
        ;; pet-overlay helper (renderer/ in the `pets' stow package),
        ;; a transparent wlr-layer-shell surface Hyprland composites.
        ;; Fallback while the helper is unbuilt: `child-frame', kept
        ;; as flash-free as an in-Emacs renderer can be by the
        ;; image-cache advice below.
        agent-shell-pet-renderer
        (cond
         ((eq system-type 'darwin) 'macos-native)
         ((file-executable-p my/agent-shell-pet-linux-helper) 'macos-native)
         (t 'child-frame)))
  (global-agent-shell-pet-mode 1)
  ;; The child-frame renderer erases its buffer and calls create-image
  ;; every animation tick.  Emacs evicts cached images 0.3s after last
  ;; use (`image-cache-eviction-delay'), slower than an animation lap,
  ;; so each pose re-decodes its PNG during redisplay: the child frame
  ;; clears to its background and the sprite lands a beat later, a
  ;; visible flash.  Hand back the same image object per frame file:
  ;; referenced images stay in the image cache, so redisplay only
  ;; composites a decoded image.
  (defvar my/agent-shell-pet--image-cache
    (make-hash-table :test 'equal)
    "Memoized image objects keyed by (FRAME-FILE WIDTH HEIGHT).")
  (defun my/agent-shell-pet--cached-image (file width height)
    (let ((key (list file width height)))
      (or (gethash key my/agent-shell-pet--image-cache)
          (puthash key (create-image file 'png nil
                                     :width width :height height)
                   my/agent-shell-pet--image-cache))))
  (defun my/agent-shell-pet--smooth-set-frame (fn runtime frame-file)
    "Repaint the child frame with cached image objects, avoiding the
    flash of re-decoded PNGs.  Mirrors the original, speech bubble
    included; FN is the original, unused."
    (declare (ignore fn))
    (when (frame-live-p (agent-shell-pet--runtime-child-frame runtime))
      (agent-shell-pet--child-frame-show runtime))
    (let ((size (agent-shell-pet--child-image-size)))
      (with-current-buffer (agent-shell-pet--child-buffer runtime)
        (let ((inhibit-read-only t))
          (erase-buffer)
          (when (agent-shell-pet--speech-bubble-visible-p runtime)
            (let* ((text (or (agent-shell-pet--runtime-status-text runtime) ""))
                   (width (max 1 (window-width (frame-root-window
                                                (agent-shell-pet--runtime-child-frame
                                                 runtime)))))
                   (label (truncate-string-to-width text width nil nil "...")))
              (insert (propertize label 'face 'agent-shell-pet-speech-bubble))
              (insert "\n")))
          (insert-image (my/agent-shell-pet--cached-image
                         frame-file (car size) (cdr size)))))))
  (advice-add 'agent-shell-pet--child-frame-set-frame
              :around #'my/agent-shell-pet--smooth-set-frame))
