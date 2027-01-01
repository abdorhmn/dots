#!/usr/bin/env bash
set -euo pipefail

DOTS="${1:-$HOME/dots}"
BUILD_OUT="/tmp/gtklock-runshell-module"

CONFIG_DIRS=(
  dunst
  fastfetch
  foot
  gtklock
  nvim
  rofi
  sway
  vimiv
  wal
  waybar
  waywall
  zathura
)

SCRIPTS=(
  AthanModule.sh
  clock.sh
  define
  FalseKawaseBlur.sh
  screensave
  walpicker
  walset
  wttr
)

mkdir -p "$HOME/.config" "$HOME/.local/bin"

link_item() {
  local src="$1"
  local dst="$2"

  if [ ! -e "$src" ]; then
    echo "SKIP (missing source): $src"
    return
  fi

  ln -sfn "$src" "$dst"
  echo "Linked $dst -> $src"
}

# 1. Build runshell.nix via callPackage outside dots/nixos/
if [ -f "$DOTS/nixos/runshell.nix" ]; then
  nix-build -E "with import <nixpkgs> {}; callPackage $DOTS/nixos/runshell.nix {}" -o "$BUILD_OUT"
else
  echo "WARNING: $DOTS/nixos/runshell.nix not found; skipping module build"
fi

# 2. Link NixOS config files if hardware-configuration.nix is already generated
if [ -f /etc/nixos/hardware-configuration.nix ]; then
  for nixfile in configuration.nix zsh.nix; do
    if [ -f "$DOTS/nixos/$nixfile" ]; then
      sudo ln -sfn "$DOTS/nixos/$nixfile" "/etc/nixos/$nixfile"
    fi
  done
  sudo nixos-rebuild switch
else
  echo "SKIP nixos-rebuild: generate /etc/nixos/hardware-configuration.nix first"
fi

# 3. Symlink config folders into ~/.config
for dir in "${CONFIG_DIRS[@]}"; do
  link_item "$DOTS/$dir" "$HOME/.config/$dir"
done

# 4. Symlink scripts one by one into ~/.local/bin
for script in "${SCRIPTS[@]}"; do
  link_item "$DOTS/RandomBashScripts/$script" "$HOME/.local/bin/$script"
done

# 5. Symlink zsh folder to ~/.zsh (expects ZDOTDIR to point there)
link_item "$DOTS/zsh" "$HOME/.zsh"

echo "Checking for broken symlinks..."
find -L "$HOME/.config" "$HOME/.local/bin" -maxdepth 2 -type l || true
