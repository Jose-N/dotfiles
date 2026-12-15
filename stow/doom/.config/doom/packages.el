;; -*- no-byte-compile: t; -*-
;;; $DOOMDIR/packages.el

;; To install a package:
;;
;;   1. Declare them here in a `package!' statement,
;;   2. Run 'doom sync' in the shell,
;;   3. Restart Emacs.
;;
;; Use 'C-h f package\!' to look up documentation for the `package!' macro.


;; To install SOME-PACKAGE from MELPA, ELPA or emacsmirror:
;; (package! some-package)

;; To install a package directly from a remote git repo, you must specify a
;; `:recipe'. You'll find documentation on what `:recipe' accepts here:
;; https://github.com/radian-software/straight.el#the-recipe-format
;; (package! another-package
;;   :recipe (:host github :repo "username/repo"))

;; If the package you are trying to install does not contain a PACKAGENAME.el
;; file, or is located in a subdirectory of the repo, you'll need to specify
;; `:files' in the `:recipe':
;; (package! this-package
;;   :recipe (:host github :repo "username/repo"
;;            :files ("some-file.el" "src/lisp/*.el")))

;; If you'd like to disable a package included with Doom, you can do so here
;; with the `:disable' property:
;; (package! builtin-package :disable t)

;; You can override the recipe of a built in package without having to specify
;; all the properties for `:recipe'. These will inherit the rest of its recipe
;; from Doom or MELPA/ELPA/Emacsmirror:
;; (package! builtin-package :recipe (:nonrecursive t))
;; (package! builtin-package-2 :recipe (:repo "myfork/package"))

;; Specify a `:branch' to install a package from a particular branch or tag.
;; This is required for some packages whose default branch isn't 'master' (which
;; our package manager can't deal with; see radian-software/straight.el#279)
;; (package! builtin-package :recipe (:branch "develop"))

;; Use `:pin' to specify a particular commit to install.
;; (package! builtin-package :pin "1a2b3c4d5e")


;; Doom's packages are pinned to a specific commit and updated from release to
;; release. The `unpin!' macro allows you to unpin single packages...
;; (unpin! pinned-package)
;; ...or multiple packages
;; (unpin! pinned-package another-pinned-package)
;; ...Or *all* packages (NOT RECOMMENDED; will likely break things)
;; (unpin! t)

;; Full pinning: every package below is locked to the revision currently
;; installed (straight repos HEADs, harvested 2026-12-15) so `doom sync`
;; can't drift them and a new machine gets byte-identical code. To bump:
;; edit the sha, or point at a form and `M-x doom/bump-package-at-point`,
;; then `doom sync`.
(package! tldr :pin "1b09d2032491d3904bd7ee9bf5ba7c7503db6593")
(package! shell-maker :pin "6745635b4f5e62c3fe07a0f09b8dd4d92b79839d")
(package! acp :pin "d88257acea098a4777366a42c177a27f0b2ca103")
(package! agent-shell :pin "220d618d05ef123502224b6ead87f08afe2fbd2d")
;; agent-ui needs its bin/, skills/ and assets/ folders, not only its Lisp
;; files: keep them in the recipe's :files.
(package! agent-ui :pin "04710296d20939363a297eb9cc039fd14ce16a12"
  :recipe (:host github :repo "smyrgeorge/agent-ui"
           :files (:defaults "bin" "skills" "assets")))
;; agent-shell-pet: the Codex-style animated companion for agent-shell
;; sessions. Keep its bundled "pets" and "renderers" folders: the native
;; macOS helper and the frame extractor work off them.
(package! agent-shell-pet :pin "1bbfcc373bc28d8b36c4c4cce9310bd562f901d2"
  :recipe (:host github :repo "lgmoneda/agent-shell-pet"
           :files ("*.el" "pets" "renderers")))
