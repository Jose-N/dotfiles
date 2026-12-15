# MAC Setup Instructions

Order of scripts for a fresh macOS install. The full bootstrap story,
including stow and Doom, is in the top-level README; this file only
covers the pieces in this directory.

* `./install-homebrew.sh`, then restart the terminal
* `./homebrew/install-formulae.sh` — brew formulae/casks
* `./homebrew/install-emacs.sh` — Emacs build dependencies
* `./homebrew/install-1password.sh`, `install-raycast.sh`,
  `install-zen.sh`, `install-nerd-front.sh` — apps and fonts
* (clone the repo, run `../mac-setup-scripts/transfer-configs.sh`,
  then `mise install` — see top-level README)
* `./setup-langs.sh` — language-server tooling
* Restart terminal, run `doctor.sh`, and `~/.config/emacs/bin/doom doctor`
