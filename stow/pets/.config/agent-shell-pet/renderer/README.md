# pet-overlay — Linux renderer for agent-shell-pet

The pet's portable default renderer is an Emacs child frame, and under
Hyprland its redraws flash on pose changes (turn-complete and friends).
This helper is the GNU/Linux twin of the package's macOS native renderer:
Emacs still owns agent-shell events, animation timing, and sprite-sheet
frame extraction, and sends PNG paths over a pipe; this binary draws them
in a transparent, borderless **wlr-layer-shell** surface that Hyprland
composites — no Emacs redisplay involved.

- Protocol: the same NDJSON commands as `renderers/macos` upstream —
  `show`, `frame`, `collapse`, `clear`, `hide`, `quit` on stdin.
- Config: `stow/doom/.config/doom/config.el` selects this renderer on
  Linux when `~/.config/agent-shell-pet/renderer/pet-overlay` exists,
  and falls back to the child-frame renderer when it does not.

Build and activate:

```sh
make -C ~/dotfiles/stow/pets/.config/agent-shell-pet/renderer
stow -d ~/dotfiles/stow -R pets   # links the binary under ~/.config
# then restart Emacs (or re-evaluate the agent-shell-pet block)
```

Debug it without Emacs — speak the protocol by hand:

```sh
{
  printf '{"type":"show","scale":1.0,"marginX":24,"marginY":24,"position":"bottom-right"}\n'
  printf '{"type":"frame","path":"/path/to/running-00.png","body":"Thinking","cardStatus":"thinking","showBubble":true}\n'
  sleep 5
  printf '{"type":"quit"}\n'
} | ~/.config/agent-shell-pet/renderer/pet-overlay
```
