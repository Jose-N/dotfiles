# dotfiles

Configuration and scripts for my macOS setup. The live config paths are
**GNU Stow symlinks into this repo**, so the file you edit is the file
git tracks — there is no sync step and drift cannot happen.

## Layout

```
stow/                  one dir per package; each mirrors what it links into HOME
  doom/.config/doom            Doom Emacs config      ->  ~/.config/doom
  mise/.config/mise            mise tool versions     ->  ~/.config/mise
  opencode/.config/opencode    OpenCode config        ->  ~/.config/opencode
  pets/.config/agent-shell-pet agent-shell pet assets ->  ~/.config/agent-shell-pet
  scripts/.config/scripts      small scripts (on PATH)->  ~/.config/scripts
  zsh/.zshrc                   zsh config             ->  ~/.zshrc
mac-setup-scripts/     one-shot bootstrap installers (homebrew, apps, langs)
reset-origin.sh        switch this repo's git origin from HTTPS to SSH
```

Runtime state that happens to live inside the packages (Doom's
`.agent-shell/`, OpenCode's `service.json`) is gitignored.

## Day to day

Edit whatever you always edit (`~/.config/doom/config.el`, `~/.zshrc`, ...)
— that *is* the repo. To save a working change:

```sh
cd ~/dotfiles && git diff && git commit -a
```

## Adding a new managed config

A stow package is just a picture of where things live under HOME: the tree
under `stow/<pkg>/` gets linked one-for-one into `~`. To put a new config
under management, mirror its HOME path and link it:

```sh
# example: manage ~/.config/starship.toml as package "starship"
mkdir -p ~/dotfiles/stow/starship/.config
mv ~/.config/starship.toml ~/dotfiles/stow/starship/.config/   # move first:
stow -d ~/dotfiles/stow -t ~ starship                          # stow never
cd ~/dotfiles && git add stow/starship && git commit            # overwrites
```

- Stow refuses to link when the target already exists, so always **move
  the live file aside first**; a conflict means "something is unlinked",
  never "something was clobbered".
- Whole-directory packages (`doom`, `mise`, `opencode`, `scripts`) link the
  directory itself: any file you create inside the live path is instantly
  part of the repo, no per-file ceremony.
- Undo with `stow -d ~/dotfiles/stow -D <pkg>` (unlinks; the file stays in
  the repo). After pulling the repo on another machine, re-link everything
  with `stow -R -d ~/dotfiles/stow -t ~ <pkg>` or just run
  `mac-setup-scripts/transfer-configs.sh`.

## New machine, in order

1. `xcode-select --install` (git, make, swiftc)
2. `brew install stow mise`
3. `mac-setup-scripts/install-homebrew.sh`, then restart the terminal
4. Run the `mac-setup-scripts/homebrew/install-*.sh` scripts (formulae,
   Emacs deps, apps)
5. `git clone git@github.com:Jose-N/dotfiles.git ~/dotfiles`
   (after an HTTPS clone, `~/dotfiles/reset-origin.sh` switches to SSH)
6. `~/dotfiles/mac-setup-scripts/transfer-configs.sh` — stows every package
7. `cd ~ && mise install`, then restart the terminal (PATH shims)
8. Doom Emacs:
   `git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs && ~/.config/emacs/bin/doom sync`
9. `mac-setup-scripts/setup-langs.sh`
10. `doctor.sh` (in ~/.config/scripts, on PATH) — verifies steps 1–9

agent-shell-pet extras: the pet itself is the `pets` stow package
(~/.config/agent-shell-pet/pets; the Doom config pins the package's
pets directory there so `doom clean`/cache wipes can't lose it). The
Codex-pet install workaround is documented in the header comment of
`stow/doom/.config/doom/config.el`; after a Doom reinstall rebuild the
macOS renderer helper with `M-x agent-shell-pet-macos-build-helper`
(needs `swiftc`).

## change-bg.sh (macOS and Omarchy)

`scripts/change-bg.sh` picks a wallpaper from `~/anime-bg` (override with
`CHANGE_BG_DIR`) with an fzf image preview. On macOS it sets the desktop
picture on every display; on Omarchy it runs `aether --generate`, which
extracts a palette from the chosen image and retints the whole system
(bar, terminals, neovim, browsers, lock screen). Passing a path applies
it without the picker: `change-bg.sh ~/anime-bg/foo.png`.

In Doom Emacs, `M-x my/change-bg` (defined in `config.el`) is the same
flow with vertico/consult and full-resolution image previews.

The same stow works on the Omarchy machine; install its deps there:

```sh
yay -S aether        # theme generation (needs Omarchy 4.5+)
sudo pacman -S chafa fzf   # fzf preview + picker
```

Keep `~/anime-bg` in sync there (rsync or a clone of your image collection).

