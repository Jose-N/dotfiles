#!/usr/bin/env zsh
# Pick a wallpaper from ~/anime-bg with an fzf image preview, then apply it.
# macOS: sets the desktop picture on every display.
# Omarchy: aether --generate extracts a palette from the image and retints
#          the whole system (bar, terminals, neovim, browsers, lock screen).
set -euo pipefail

dir="${CHANGE_BG_DIR:-$HOME/anime-bg}"
if [[ ! -d $dir ]]; then
  print -u2 "change-bg: no such directory: $dir"
  exit 1
fi

# chafa draws the image as ANSI blocks, so previews work even in
# Terminal.app, and downsamples huge images automatically. Without it,
# fall back to showing the file metadata.
if (( $+commands[chafa] )); then
  preview='chafa --size=60 --animate=false {}'
else
  preview='magick identify {}'
fi

# fzf exits non-zero when the user aborts (Esc); treat that as "no change".
bg=$(find $dir -maxdepth 1 -type f \
      \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) -print |
     fzf --prompt='wallpaper> ' --height=80% --reverse --border \
         --preview-window='right:55%' --preview="$preview") || exit 0

case "$OSTYPE" in
  darwin*)
    # escape embedded quotes so odd filenames can't break the AppleScript
    osascript -e 'tell application "System Events" to tell every desktop to set picture to POSIX file "'"${bg//\"/\\\"}"'"'
    ;;
  linux*)
    if (( $+commands[aether] )); then
      aether --generate "$bg"
    else
      print -u2 'change-bg: aether not found — install it with: yay -S aether'
      exit 1
    fi
    ;;
  *)
    print -u2 "change-bg: unsupported platform: $OSTYPE"
    exit 1
    ;;
esac

print "wallpaper set: ${bg:t}"
