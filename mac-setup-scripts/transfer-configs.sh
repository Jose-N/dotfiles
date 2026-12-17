#!/usr/bin/env bash
# Deploy this repo's configs into HOME with GNU Stow (brew install stow).
# Each stow/<pkg> mirrors exactly what it links under HOME, so there is
# one source of truth: edit ~/.config/doom and you edit the repo.
# Re-runnable: stow reports conflicts and links nothing if a target
# already exists, so it never overwrites live files.
set -euo pipefail

stow -d ~/dotfiles/stow -t ~ doom mise opencode pets scripts zsh
