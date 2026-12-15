#!/usr/bin/env zsh
set -euo pipefail

# Install homebrew if needed
if command -v brew &>/dev/null; then
  echo "homebrew is already installed"
else
  echo "installing homebrew"
  bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  # locate the new install (Apple Silicon or Intel)
  if [ -x /opt/homebrew/bin/brew ]; then
    brew_bin=/opt/homebrew/bin/brew
  elif [ -x /usr/local/bin/brew ]; then
    brew_bin=/usr/local/bin/brew
  else
    echo "could not find brew after install" >&2
    exit 1
  fi

  # set up shellenv for this session and future ones
  eval "$("$brew_bin" shellenv)"
  grep -q 'brew shellenv' "$HOME/.zprofile" 2>/dev/null ||
    echo "eval \"\$($brew_bin shellenv)\"" >> "$HOME/.zprofile"
fi
