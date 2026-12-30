#!/usr/bin/env bash
#
# Okami dotfiles: set up a fresh Mac from scratch.
#
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/Okami-byte/dotfiles/main/install.sh)"
#
# Safe to run again: every step checks what's already done and skips it.
# A failed step is reported at the end instead of stopping the whole run,
# except for the steps everything else depends on (Command Line Tools,
# Homebrew, cloning the repo).
#
# Overrides:
#   DOTFILES_DIR   where to clone the repo   (default: ~/.dotfiles)
#   DOTFILES_REPO  what to clone             (default: the GitHub repo over HTTPS)

set -uo pipefail

DOTFILES_DIR="${DOTFILES_DIR:-$HOME/.dotfiles}"
DOTFILES_REPO="${DOTFILES_REPO:-https://github.com/Okami-byte/dotfiles.git}"
LOG_FILE="$HOME/dotfiles-install.log"
WARNINGS=()

# ── Output helpers ───────────────────────────────────────────────────────

header() {
  echo ""
  echo "=========================================="
  echo "  $1"
  echo "=========================================="
  echo ""
}
info() { printf '  -> %s\n' "$1"; }
ok() { printf '  ✓ %s\n' "$1"; }
warn() {
  printf '  ! %s\n' "$1"
  WARNINGS+=("$1")
}
die() {
  printf '\n  ✗ %s\n  See %s\n\n' "$1" "$LOG_FILE"
  exit 1
}

# Copy everything to a log file too, so a long unattended run can be reviewed.
exec > >(tee -a "$LOG_FILE") 2>&1

header "Okami Dotfiles - Installation"

# ── Preflight ────────────────────────────────────────────────────────────

[[ "$(uname -s)" == "Darwin" ]] || die "This script only runs on macOS."
[[ $EUID -ne 0 ]] || die "Run this as your normal user, not with sudo."

info "Your password is needed for Homebrew, the login shell and yabai."
sudo -v || die "Could not get sudo."
# Keep sudo alive until the script exits.
while true; do
  sudo -n true
  sleep 60
  kill -0 "$$" || exit
done 2>/dev/null &
SUDO_KEEPALIVE_PID=$!
trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null' EXIT

# ── Xcode Command Line Tools ─────────────────────────────────────────────

header "Xcode Command Line Tools"

if xcode-select -p &>/dev/null; then
  ok "Already installed"
else
  info "Opening the installer. Click Install in the dialog; this script waits for it."
  xcode-select --install &>/dev/null
  until xcode-select -p &>/dev/null; do
    sleep 10
  done
  ok "Installed"
fi

# ── Homebrew ─────────────────────────────────────────────────────────────

header "Homebrew"

if [[ -x /opt/homebrew/bin/brew ]]; then
  BREW=/opt/homebrew/bin/brew
elif [[ -x /usr/local/bin/brew ]]; then
  BREW=/usr/local/bin/brew
else
  BREW=""
fi

if [[ -n "$BREW" ]]; then
  ok "Already installed"
else
  info "Installing Homebrew"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" ||
    die "Homebrew failed to install."
  if [[ -x /opt/homebrew/bin/brew ]]; then BREW=/opt/homebrew/bin/brew; else BREW=/usr/local/bin/brew; fi
fi

eval "$("$BREW" shellenv)"
brew analytics off
BREW_PREFIX="$(brew --prefix)"

# ── Dotfiles repo ────────────────────────────────────────────────────────

header "Dotfiles repo"

if [[ -d "$DOTFILES_DIR/.git" ]]; then
  ok "Already cloned at $DOTFILES_DIR"
  if git -C "$DOTFILES_DIR" pull --ff-only --quiet; then
    ok "Up to date"
  else
    warn "Could not fast-forward $DOTFILES_DIR (local changes?). Using it as is."
  fi
  # Submodules (e.g. sketchybar/, its own repo): set up only the ones not checked
  # out yet, so a submodule you're working in isn't reset to the pinned commit.
  while read -r _ sub; do
    [[ -e "$DOTFILES_DIR/$sub/.git" ]] && continue
    if git -C "$DOTFILES_DIR" submodule update --init --recursive --quiet -- "$sub"; then
      ok "Submodule $sub ready"
    else
      warn "Could not set up submodule $sub. If $DOTFILES_DIR/$sub has leftover files, move them aside, then run: git -C $DOTFILES_DIR submodule update --init -- $sub"
    fi
  done < <(git -C "$DOTFILES_DIR" config -f .gitmodules --get-regexp '\.path$')
else
  info "Cloning into $DOTFILES_DIR"
  git clone --recurse-submodules "$DOTFILES_REPO" "$DOTFILES_DIR" || die "Could not clone $DOTFILES_REPO."
fi

# ── Homebrew packages ────────────────────────────────────────────────────

header "Homebrew packages"

# mas can't sign in to the App Store itself, so ask before brew bundle gets
# to the App Store apps. Skipping still installs everything else.
MAS_IDS="$(grep -oE '^mas .*id: [0-9]+' "$DOTFILES_DIR/Brewfile" | grep -oE '[0-9]+$' | tr '\n' ' ')"
if [[ -n "$MAS_IDS" && -t 0 ]]; then
  echo "  The Brewfile has App Store apps. Sign in to the App Store app now."
  read -r -p "  Press Enter once you're signed in, or type 's' to skip them: " reply
  if [[ "$reply" == "s" ]]; then
    export HOMEBREW_BUNDLE_MAS_SKIP="$MAS_IDS"
    warn "Skipped App Store apps. Install them later with: brew bundle --file=$DOTFILES_DIR/Brewfile"
  fi
fi

info "Running brew bundle (this takes a while)"
if brew bundle --file="$DOTFILES_DIR/Brewfile"; then
  ok "All packages installed"
else
  warn "Some Brewfile entries failed. Re-run: brew bundle --file=$DOTFILES_DIR/Brewfile"
fi

# ── Link configs ─────────────────────────────────────────────────────────

header "Link configs"

# Link one file into $HOME, moving any real file out of the way first.
link_home() {
  local src="$DOTFILES_DIR/$1" dest="$HOME/$1"
  if [[ -L "$dest" ]]; then
    ln -sfn "$src" "$dest"
  elif [[ -e "$dest" ]]; then
    mv "$dest" "$dest.backup-$(date +%Y%m%d%H%M%S)"
    ln -s "$src" "$dest"
    info "Backed up existing $dest"
  else
    ln -s "$src" "$dest"
  fi
  # shellcheck disable=SC2088 # literal ~ for display
  ok "~/$1"
}

mkdir -p "$HOME/.config"
# .stowrc in the repo sets the target (~/.config) and what to leave out.
if (cd "$DOTFILES_DIR" && stow --restow --target="$HOME/.config" .); then
  # shellcheck disable=SC2088
  ok "~/.config linked with stow"
else
  warn "stow reported conflicts. Move the files it named out of ~/.config, then run: cd $DOTFILES_DIR && stow ."
fi

for f in .zshrc .zprofile .bashrc .gitconfig; do
  link_home "$f"
done

# ── Login shell ──────────────────────────────────────────────────────────

header "Login shell"

FISH="$BREW_PREFIX/bin/fish"
if [[ ! -x "$FISH" ]]; then
  warn "fish isn't installed, so the login shell wasn't changed."
else
  grep -qxF "$FISH" /etc/shells || echo "$FISH" | sudo tee -a /etc/shells >/dev/null
  if [[ "$(dscl . -read "/Users/$USER" UserShell | awk '{print $2}')" == "$FISH" ]]; then
    ok "fish is already the login shell"
  elif sudo chsh -s "$FISH" "$USER"; then
    ok "Login shell set to fish"
  else
    warn "Could not set fish as the login shell. Run: chsh -s $FISH"
  fi
fi

# ── Plugins ──────────────────────────────────────────────────────────────

header "Plugins"

# fish: fisher installs everything listed in fish/fish_plugins
if [[ -x "$FISH" ]]; then
  if "$FISH" -c 'curl -fsSL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source && fisher update' &>/dev/null; then
    ok "fish plugins (fisher)"
  else
    warn "fisher failed. In fish, run: fisher update"
  fi
fi

# tmux: tpack, cloned into tpm's folder (tmux.conf runs ~/.tmux/plugins/tpm/tpm)
TPACK_DIR="$HOME/.tmux/plugins/tpm"
if [[ -d "$TPACK_DIR" ]]; then
  ok "tpack already installed"
elif git clone --quiet https://github.com/tmuxpack/tpack "$TPACK_DIR"; then
  ok "tpack installed (press prefix + I in tmux to install plugins)"
else
  warn "Could not clone tpack."
fi

# bat: load the themes in bat/themes
if command -v bat &>/dev/null && bat cache --build &>/dev/null; then
  ok "bat themes"
else
  warn "bat cache --build failed."
fi

# rift-pip: picture-in-picture plugin for rift (shift + alt - p in rift/config.toml).
# Built from source, pinned to the reviewed commit, with rift/rift-pip-size.patch
# (595x341 instead of 480x480). Rift needs Screen Recording access.
if [[ -x "$HOME/.cargo/bin/rift-pip" ]]; then
  ok "rift-pip already installed"
else
  RIFTPIP_TMP="$(mktemp -d)"
  if command -v cargo &>/dev/null &&
    git clone --quiet https://github.com/acsandmann/rift-pip "$RIFTPIP_TMP" &&
    git -C "$RIFTPIP_TMP" checkout --quiet 1e50ee7 &&
    git -C "$RIFTPIP_TMP" apply "$DOTFILES_DIR/rift/rift-pip-size.patch" &&
    cargo install --quiet --path "$RIFTPIP_TMP" --locked &>/dev/null; then
    ok "rift-pip"
  else
    warn "rift-pip failed. Clone acsandmann/rift-pip at 1e50ee7, apply rift/rift-pip-size.patch, then cargo install --path ."
  fi
  rm -rf "$RIFTPIP_TMP"
fi

# ── Sketchybar ───────────────────────────────────────────────────────────

header "Sketchybar"

# SbarLua: the Lua module sketchybar/sketchybarrc loads
if [[ -f "$HOME/.local/share/sketchybar_lua/sketchybar.so" ]]; then
  ok "SbarLua already installed"
else
  SBARLUA_TMP="$(mktemp -d)"
  if git clone --quiet https://github.com/FelixKratz/SbarLua.git "$SBARLUA_TMP" &&
    make -C "$SBARLUA_TMP" install &>/dev/null; then
    ok "SbarLua installed"
  else
    warn "SbarLua failed to build. The bar won't load until it's installed."
  fi
  rm -rf "$SBARLUA_TMP"
fi

# sketchybar-app-font: the app icons in the spaces item
APP_FONT="$HOME/Library/Fonts/sketchybar-app-font.ttf"
if [[ -f "$APP_FONT" ]]; then
  ok "sketchybar-app-font already installed"
elif curl -fsSL -o "$APP_FONT" https://github.com/kvndrsslr/sketchybar-app-font/releases/latest/download/sketchybar-app-font.ttf; then
  ok "sketchybar-app-font installed"
else
  warn "Could not download sketchybar-app-font. Later, run: ~/.config/sketchybar/helpers/update_app_font.sh"
fi

# ── yabai ────────────────────────────────────────────────────────────────

header "yabai"

# yabairc runs `sudo yabai --load-sa`; this lets it do that without a password.
# The hash pins the current binary, so re-run this script after upgrading yabai.
YABAI="$(command -v yabai || true)"
if [[ -z "$YABAI" ]]; then
  warn "yabai isn't installed, so the sudoers entry wasn't written."
else
  SUDOERS_TMP="$(mktemp)"
  echo "$USER ALL=(root) NOPASSWD: sha256:$(shasum -a 256 "$YABAI" | cut -d ' ' -f 1) $YABAI --load-sa" >"$SUDOERS_TMP"
  if sudo visudo -cf "$SUDOERS_TMP" &>/dev/null &&
    sudo install -m 0440 -o root -g wheel "$SUDOERS_TMP" /private/etc/sudoers.d/yabai; then
    ok "sudoers entry for yabai --load-sa"
  else
    warn "Could not write /private/etc/sudoers.d/yabai."
  fi
  rm -f "$SUDOERS_TMP"
fi

# ── macOS settings ───────────────────────────────────────────────────────

header "macOS settings"

# Dock
defaults write com.apple.dock "orientation" -string "bottom"
defaults write com.apple.dock "tilesize" -int "30"
defaults write com.apple.dock "autohide" -bool "true"
defaults write com.apple.dock "autohide-time-modifier" -float "0"
defaults write com.apple.dock "autohide-delay" -float "0"
defaults write com.apple.dock "show-recents" -bool "false"
defaults write com.apple.dock "mineffect" -string "scale"
defaults write com.apple.dock "scroll-to-open" -bool "true"
defaults write com.apple.dock "mru-spaces" -bool "false"
defaults write com.apple.dock "expose-group-apps" -bool "false"

# Finder
defaults write com.apple.finder "QuitMenuItem" -bool "true"
defaults write com.apple.finder "DisableAllAnimations" -bool "true"
defaults write com.apple.finder "ShowExternalHardDrivesOnDesktop" -bool "false"
defaults write com.apple.finder "ShowHardDrivesOnDesktop" -bool "false"
defaults write com.apple.finder "ShowMountedServersOnDesktop" -bool "false"
defaults write com.apple.finder "ShowRemovableMediaOnDesktop" -bool "false"
defaults write com.apple.finder "ShowPathbar" -bool "true"
defaults write com.apple.finder "FXPreferredViewStyle" -string "Nlsv"
defaults write com.apple.finder "_FXSortFoldersFirst" -bool "true"
defaults write com.apple.finder "FXDefaultSearchScope" -string "SCev"
defaults write com.apple.finder "FXRemoveOldTrashItems" -bool "true"
defaults write com.apple.finder "FXEnableExtensionChangeWarning" -bool "true"
defaults write com.apple.finder "CreateDesktop" -bool "false"

# General
defaults write NSGlobalDomain "AppleShowAllExtensions" -bool "true"
defaults write NSGlobalDomain "NSTableViewDefaultSizeMode" -int "1"
defaults write com.apple.universalaccess "showWindowTitlebarIcons" -bool "true"
defaults write com.apple.screencapture "disable-shadow" -bool "true"

# Menu bar clock
defaults write com.apple.menuextra.clock "FlashDateSeparators" -bool "true"
defaults write com.apple.menuextra.clock "DateFormat" -string "EEE d MMM HH:mm:ss"

# Mouse and trackpad
defaults write NSGlobalDomain com.apple.mouse.scaling -float "3.0"
defaults write com.apple.AppleMultitouchTrackpad "FirstClickThreshold" -int "0"
defaults write com.apple.AppleMultitouchTrackpad "DragLock" -bool "false"
defaults write com.apple.AppleMultitouchTrackpad "Dragging" -bool "false"
defaults write com.apple.AppleMultitouchTrackpad "TrackpadThreeFingerDrag" -bool "true"

killall Dock Finder SystemUIServer &>/dev/null
ok "Defaults written (some need a log out to take effect)"

# ── Services ─────────────────────────────────────────────────────────────

header "Services"

info "macOS will ask for permissions as these start. Allow them."
start_service() {
  if "$@" &>/dev/null; then ok "$*"; else warn "Could not run: $*"; fi
}
command -v yabai &>/dev/null && start_service yabai --start-service
command -v skhd &>/dev/null && start_service skhd --start-service
start_service brew services start sketchybar
start_service brew services start borders

# ── Done ─────────────────────────────────────────────────────────────────

header "Installation complete"

if ((${#WARNINGS[@]})); then
  echo "  Things to look at:"
  for w in "${WARNINGS[@]}"; do printf '    - %s\n' "$w"; done
  echo ""
fi

cat <<EOF
  Still to do by hand (macOS requires it):
    1. System Settings -> Privacy & Security
         Accessibility:    yabai, skhd, kitty (and Rift, if you switch to it)
         Input Monitoring: skhd, Karabiner-Elements
    2. Open Karabiner-Elements and approve its driver extension.
    3. For yabai's scripting addition, partly disable SIP from Recovery:
         https://github.com/koekeishiya/yabai/wiki/Disabling-System-Integrity-Protection
       SIP status now: $(csrutil status 2>/dev/null | sed 's/.*: //')
    4. Open tmux and press prefix + I to install plugins.
    5. Open nvim once so lazy.nvim installs plugins.
    6. Log out and back in (or restart) so the shell and settings take effect.

  Full log: $LOG_FILE

EOF
