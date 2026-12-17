#!/usr/bin/env zsh
# Health check for this repo's two assumptions: the toolchain its
# bootstrap installs, and the stow links that point HOME at the repo.
# Run it from an interactive shell (mise shims for mmdc/doom must be
# on PATH). Exits 1 when something required is missing.
set -euo pipefail

# :P resolves the PATH symlink back to the repo file; five steps up from
# the file: scripts -> .config -> <pkg> -> stow -> repo root
script="${(%):-%x}"
repo_dir="${script:P:h:h:h:h:h}"

# How to fix each tool, keyed by command name.
typeset -A hint=(
  git    "xcode-select --install"
  brew   "mac-setup-scripts/install-homebrew.sh"
  stow   "brew install stow"
  mise   "brew install mise"
  make   "xcode-select --install"
  magick "brew install imagemagick (agent-shell-pet sprite cropping)"
  unzip  "brew install unzip (normally a system tool)"
  doom   "git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs"
  swiftc "xcode-select --install (agent-shell-pet mac renderer helper)"
  qmake6 "omarchy-pkg-add base-devel qt6-base qt6-declarative (pet-overlay linux renderer helper)"
  mmdc   "mise install (agent-ui mermaid renderer)"
  fzf    "brew install fzf (scripts/change-bg.sh)"
  chafa  "brew install chafa (scripts/change-bg.sh preview)"
)
required=(git brew stow mise make magick unzip doom)
optional=(swiftc qmake6 mmdc fzf chafa)

failures=0

echo "toolchain:"
for name in $required $optional; do
  if command -v "$name" &>/dev/null; then
    echo "  ok    $name"
  elif (( ${required[(Ie)$name]} )); then
    echo "  MISS  $name -> ${hint[$name]}"
    failures=$((failures + 1))
  else
    echo "  -opt  $name -> ${hint[$name]}"
  fi
done

# Packages transfer-configs.sh links into HOME: live path -> package path.
typeset -A link=(
  ["$HOME/.config/doom"]="stow/doom/.config/doom"
  ["$HOME/.config/mise"]="stow/mise/.config/mise"
  ["$HOME/.config/opencode"]="stow/opencode/.config/opencode"
  ["$HOME/.config/scripts"]="stow/scripts/.config/scripts"
  ["$HOME/.config/agent-shell-pet"]="stow/pets/.config/agent-shell-pet"
  ["$HOME/.zshrc"]="stow/zsh/.zshrc"
)

echo "stow links:"
for target pkg in "${(@kv)link}"; do
  if [[ -L "$target" && "$(realpath "$target")" == "$repo_dir/$pkg" ]]; then
    echo "  ok    $target"
  elif [[ -e "$target" ]]; then
    echo "  MISS  $target is not linked into the repo -> transfer-configs.sh"
    failures=$((failures + 1))
  else
    echo "  MISS  $target does not exist -> transfer-configs.sh"
    failures=$((failures + 1))
  fi
done

# The pets package ships the Linux renderer helper's sources; the binary
# is built, not stowed content, so call out it being unbuilt (config.el
# then falls back to the child-frame renderer).
helper="$HOME/.config/agent-shell-pet/renderer/pet-overlay"
echo "pet renderer:"
if [[ -x "$helper" ]]; then
  echo "  ok    $helper"
elif [[ "$(uname)" == "Darwin" ]]; then
  echo "  -n/a  macOS uses the Swift helper inside agent-shell-pet"
else
  echo "  -opt  $helper not built -> make -C $repo_dir/stow/pets/.config/agent-shell-pet/renderer && stow -d $repo_dir/stow -R pets"
fi

if (( failures )); then
  echo "$failures problem(s)"
  exit 1
fi
echo "all good"
