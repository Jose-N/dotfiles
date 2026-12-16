#!/usr/bin/env zsh
# Set the desktop wallpaper: pick one from ~/anime-bg interactively (fzf with
# a chafa image preview), or pass an image path to apply it directly (what
# the Doom command my/change-bg uses).
# macOS: sets the desktop picture on every display.
# Omarchy: aether --generate extracts a palette from the image and retints
#          the whole system (bar, terminals, neovim, browsers, lock screen).
set -euo pipefail

case "$#" in
  0)
    dir="${CHANGE_BG_DIR:-$HOME/anime-bg}"
    if [[ ! -d $dir ]]; then
      print -u2 "change-bg: no such directory: $dir"
      exit 1
    fi

    # chafa draws the image as ANSI blocks, so previews work even in
    # Terminal.app, and downsamples huge images automatically. -c full
    # forces 24-bit color, which vterm renders despite its 256-color TERM.
    # Without chafa, fall back to showing the file metadata.
    if (( $+commands[chafa] )); then
      preview='chafa --size=70 -c full --animate=false {}'
    else
      preview='magick identify {}'
    fi

    # fzf exits non-zero when the user aborts (Esc); treat that as "no change".
    bg=$(find $dir -maxdepth 1 -type f \
          \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) -print |
         fzf --prompt='wallpaper> ' --height=80% --reverse --border \
             --preview-window='right:55%' --preview="$preview") || exit 0
    ;;
  1)
    bg=$1
    if [[ ! -f $bg ]]; then
      print -u2 "change-bg: no such file: $bg"
      exit 1
    fi
    ;;
  *)
    print -u2 "usage: change-bg [image]"
    exit 1
    ;;
esac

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
