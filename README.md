![mr-fox-dotfiles](https://github.com/user-attachments/assets/5d1a16c9-8c86-45f3-9917-6b3d2d3ba7ae)

# .dotfiles

## Contents

### Table of contents

<!-- toc -->

- [Overview](#overview)
- [Installation](#installation)
  * [Post-install](#post-install)
  * [Customization](#customization)
    + [Git](#git)
    + [Color Schemes](#color-schemes)
- [Acknowledgements](#acknowledgements)

<!-- tocstop -->

## Overview

Dotfiles for my M3 Max MacBook Pro, running macOS 27.

- **Terminal** : [kitty](https://github.com/kovidgoyal/kitty) using fish w/ [starship prompt](https://github.com/starship/starship) and [eza](https://github.com/eza-community/eza)
- **Sessions** : [sesh](https://github.com/joshmedeski/sesh) on top of [tmux](https://github.com/tmux/tmux)
- **Window Management** : [yabai](https://github.com/koekeishiya/yabai) and [JankyBorders](https://github.com/FelixKratz/JankyBorders)
- **Launcher**: [Raycast](https://www.raycast.com)
- **Bar** : [Sketchybar](https://github.com/FelixKratz/SketchyBar), config in its own repo: [Okami-byte/sketchybar](https://github.com/Okami-byte/sketchybar)
- **File Management** : [yazi](https://github.com/sxyazi/yazi)
- **Hotkeys** : [skhd](https://github.com/koekeishiya/skhd) and [Karabiner-Elements](https://karabiner-elements.pqrs.org)
- **Vim** : [neovim](https://neovim.io) / [lazyvim](https://github.com/LazyVim/LazyVim) to manage plugins
- **Git** : [lazygit](https://github.com/jesseduffield/lazygit)
- **Media** : [mpv](https://mpv.io), [spotify-player](https://github.com/aome510/spotify-player), and [xytz](https://github.com/xdagiz/xytz) (a TUI YouTube downloader built on yt-dlp)
- **Tools** : [zoxide](https://github.com/ajeetdsouza/zoxide), [fzf](https://github.com/junegunn/fzf)
- **Browser**: [Zen-Browser](https://zen-browser.app/)

Also kept in the repo but not part of the daily setup: AeroSpace, WezTerm, Ghostty and kanata. Older bar versions live on [archive branches](https://github.com/Okami-byte/sketchybar#older-versions) in the sketchybar repo. The main bar is `sketchybar/`, a git submodule of [Okami-byte/sketchybar](https://github.com/Okami-byte/sketchybar). Cloning by hand? Use `git clone --recurse-submodules`, or run `git submodule update --init` afterwards.

## Installation

**Before you get started** make sure you give full disk access permission to your terminal (for writing macOS defaults). `System Settings -> Privacy & Security -> Full Disk Access`.


```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/Okami-byte/dotfiles/main/install.sh)"
```

### Post-install

The script does the rest (Homebrew, linking, fish, plugins, sketchybar, macOS defaults) and lists anything that failed when it finishes. macOS still needs a few steps by hand:

1. **Grant permissions** in `System Settings -> Privacy & Security`
   - **Accessibility** : yabai, skhd, kitty
   - **Input Monitoring** : skhd, Karabiner-Elements
   - Open Karabiner-Elements once and approve its driver extension when prompted

2. **yabai scripting addition** (needed for space switching, window moves, etc.)
   - Partially disable SIP: boot into Recovery and follow the [yabai wiki](https://github.com/koekeishiya/yabai/wiki/Disabling-System-Integrity-Protection)
   - The script already adds the sudoers entry for `yabai --load-sa`. Re-run it after upgrading yabai

3. **Finish plugin installs**
   - tmux: press `prefix + I` to install plugins with [tpack](https://github.com/tmuxpack/tpack) (`prefix + T` opens the tpack TUI)
   - neovim: open `nvim` once and lazy.nvim installs everything

4. **Log out and back in** so the login shell and macOS settings take effect

### Customization

#### Git

- Be sure to update the user name/email values in the global [gitconfig](./.gitconfig)

#### Color Schemes

Everything uses [Rosé Pine](https://rosepinetheme.com) and follows macOS light/dark mode automatically (Rosé Pine in dark, Rosé Pine Dawn in light).

- kitty color scheme is [Rosé Pine](https://github.com/rose-pine/kitty)
- Neovim color scheme is [Rosé Pine](https://github.com/rose-pine/neovim)
- yazi and starship use Rosé Pine to match

## Acknowledgements

- [huyvohcmc/dotfiles](https://github.com/huyvohcmc/dotfiles)
- [alrra/dotfiles](https://github.com/alrra/dotfiles)
- [mathiasbynens/dotfiles](https://github.com/mathiasbynens/dotfiles)
- [gretzky/dotfiles](https://github.com/gretzky/dotfiles)
- [waytoabv/dotfiles](https://github.com/waytoabv/Dotfiles)
- [Kcraft059/dotfiles](https://github.com/Kcraft059/sketchybar-config/?tab=readme-ov-file)
