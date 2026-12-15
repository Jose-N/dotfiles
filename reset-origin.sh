#!/usr/bin/env bash
# Fresh clones arrive over HTTPS; switch this repo's origin to SSH.
# Anchored to the repo beside this script, so it is safe to run from
# anywhere: it can no longer rewrite the remote of some other repo.
set -euo pipefail

ssh_url="git@github.com:Jose-N/dotfiles.git"
repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

old="$(git -C "$repo_dir" remote get-url origin)"
git -C "$repo_dir" remote set-url origin "$ssh_url"
echo "origin: $old -> $ssh_url"
