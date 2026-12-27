#!/usr/bin/env bash
# Verify this Neovim config after any change.
#   1. Parse-checks every .lua file (syntax only, nothing is executed).
#   2. Boots THIS repo as the config (headless), force-loads every plugin's
#      config, and fails (exit 1) on any boot/runtime error.
# Requires only: nvim. Plugins must already be installed under
# ~/.local/share/nvim (run `nvim +'Lazy! sync' +qa` once if not).
set -euo pipefail
cd "$(dirname "$0")"

command -v nvim >/dev/null || { echo 'error: nvim not found on PATH' >&2; exit 2; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Boot the repo as the config regardless of ~/.config/nvim on this machine.
ln -s "$PWD" "$tmp/nvim"

cat > "$tmp/syntax.lua" <<'LUA'
local failed = false
for line in io.lines() do
  line = line:gsub('%s+$', '')
  if line ~= '' then
    local fn, err = loadfile(line)
    if not fn then
      io.stderr:write('syntax error in ' .. line .. ':\n' .. tostring(err) .. '\n')
      failed = true
    end
  end
end
if failed then os.exit(1) end
LUA

cat > "$tmp/boot.lua" <<'LUA'
local errors = {}
local function try(desc, fn)
  local ok, err = pcall(fn)
  if not ok then table.insert(errors, desc .. ': ' .. tostring(err)) end
end

-- A boot error aborts init.lua while headless nvim still exits 0, so detect
-- it: if lazy never initialized, init.lua died before lazy.nvim started.
local ok_lazy, lazy = pcall(require, 'lazy')
if not ok_lazy then
  io.stderr:write('VERIFY FAIL: init.lua aborted before lazy.nvim started\n')
  vim.api.nvim_command('cquit 1')
  return
end

-- Sentinel that init.lua ran to completion (its last call maps j -> gj).
try('init.lua tail', function()
  if vim.fn.maparg('j', 'n') ~= 'gj' then
    error('setup_keymaps did not run - init.lua aborted before its final setup calls')
  end
end)

local plugins = lazy.plugins()
for _, p in ipairs(plugins) do
  local name = p.name or p[1]
  try('plugin ' .. tostring(name), function()
    lazy.load { plugins = { name } }
  end)
end

if #errors > 0 then
  io.stderr:write('VERIFY FAIL:\n' .. table.concat(errors, '\n') .. '\n')
  vim.api.nvim_command('cquit 1')
  return
end
LUA

echo '== 1/2 Lua syntax (all .lua) =='
find . -name '*.lua' -not -path './.git/*' | XDG_CONFIG_HOME="$tmp" nvim --headless -l "$tmp/syntax.lua"

echo '== 2/2 boot config + load every plugin =='
set +e
XDG_CONFIG_HOME="$tmp" nvim --headless -c "lua dofile('$tmp/boot.lua')" -c 'qa' >"$tmp/out" 2>"$tmp/err"
rc=$?
set -e
# Headless nvim exits 0 even after boot errors, so also scan its output for
# the error markers nvim emits for failed plugin configs / Lua errors.
if [ "$rc" -ne 0 ] || grep -Eq 'VERIFY FAIL|E[0-9]{3,}:|Error in command line|Failed to run|# stacktrace|stack traceback:|Lua chunk' "$tmp/err" "$tmp/out"; then
  echo 'VERIFY FAIL' >&2
  cat "$tmp/err" >&2
  cat "$tmp/out" >&2
  exit 1
fi

echo 'verify OK'
