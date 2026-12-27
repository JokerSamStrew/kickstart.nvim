#!/usr/bin/env bash
# One-time setup for a fresh machine:
#   1. Symlink THIS repo to the Neovim config path (~/.config/nvim), backing up
#      any existing config first (never silently overwrites).
#   2. Install/update all plugins (lazy.nvim bootstraps itself on first run;
#      LSP servers/formatters install via mason during the first boot).
#   3. Run ./verify.sh to confirm the install.
# Safe to re-run: an already-linked repo is left alone.
set -euo pipefail
cd "$(dirname "$0")"

repo="$PWD"
cfgdir="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"

command -v nvim >/dev/null || { echo 'error: nvim not found on PATH' >&2; exit 2; }
command -v git >/dev/null || { echo 'error: git is required (lazy.nvim clones plugins)' >&2; exit 2; }
command -v make >/dev/null || echo 'warning: make not found (needed to build telescope-fzf-native and LuaSnip)'
command -v rg >/dev/null || echo 'warning: ripgrep not found (needed by telescope and blink-cmp-rg)'

echo "== link config =="
if [ -e "$cfgdir" ] || [ -L "$cfgdir" ]; then
  if [ "$(readlink -f "$cfgdir" 2>/dev/null || true)" = "$repo" ]; then
    echo "already linked: $cfgdir -> $repo"
  else
    backup="$cfgdir.bak.$(date +%Y%m%d%H%M%S)"
    mv "$cfgdir" "$backup"
    echo "backed up existing config to: $backup"
    ln -s "$repo" "$cfgdir"
    echo "linked: $cfgdir -> $repo"
  fi
else
  ln -s "$repo" "$cfgdir"
  echo "linked: $cfgdir -> $repo"
fi

echo "== install/update plugins =="
nvim --headless "+Lazy! sync" +qa

echo "== verify =="
./verify.sh
