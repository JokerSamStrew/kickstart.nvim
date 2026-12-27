# AGENTS.md

Personal Neovim configuration (fork of [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim)). This is a config, not a library: no build, test, lint, or CI pipeline exists. Code is plain Lua run only by Neovim on startup.

## First-time setup on a new machine

Run `./setup.sh`: it symlinks this repo to the Neovim config path (`~/.config/nvim`, backing up any existing config first), installs/updates all plugins via `Lazy! sync`, then runs `./verify.sh`. Safe to re-run.

## Verify after any change

Run `./verify.sh` (requires only `nvim`). It exits non-zero on any problem:
1. Parse-checks every `.lua` file (syntax only).
2. Boots **this repo** as the config headless (via a temp `XDG_CONFIG_HOME`, so it checks the repo even when `~/.config/nvim` differs) and force-loads every plugin's config, reporting errors from `init.lua`, plugin configs, or the boot sequence.

It will not catch: LSP-server/formatting runtime failures (they need files + LSP attached), external tools (pg_format/prettier/vifm), or GitLab/network actions. For those, open `nvim` and use `:checkhealth`.

## Load order — read before editing

1. `init.lua` requires `config_func.lua` and calls `setup_options()` **before** plugins load (leader key, langmap, options, auto-save autocmd).
2. `lazy.setup(...)`: inline plugin specs live in `init.lua`; extended specs come from `plugins.lua` **factory functions called explicitly** at the end of the setup list (lines ~1121-1135 in `init.lua`).
3. After `lazy.setup`, `config_func.lua` runs `setup_custom_snippets()`, `setup_custom_commands()`, `setup_keymaps()`.

The explicit `plugins.name()` call list is the source of truth for which `plugins.lua` factories are active.

## What is (and is not) loaded — the usual mistake

**Active** factories in `plugins.lua`: `neoformat`, `harpoon`, `langmapper`, `nvim_surround`, `vim_fugitive`, `vim_dadbod_ui`, `nvim_treesitter_context`, `nvim_emmet`, `blink_cmp_rg`, `gitlab`, `fm_nvim`, `dooing`, `opencode`, `markdown_preview`, `toggleterm`.

**Defined but NOT called** — editing them changes nothing:
- `plugins.minuet_ai()` (Ollama FIM autocomplete) — not invoked; its blink.cmp source is also commented out of the `default` source list.
- `plugins.leetcode()`, `plugins.venv_selector()` — commented out in `init.lua` (so `<leader>vs` is inert).

**Not loaded either:**
- `lua/custom/plugins/` — exists but the `{ import = 'custom.plugins' }` line in `init.lua` is commented out.
- `lua/kickstart/plugins/debug.lua` (DAP) and `autoformat.lua` — templates, not imported; conform.nvim handles formatting.
- `nvim-treesitter` — commented out in `init.lua` (only `nvim-treesitter-context` config remains).

## Files

- `init.lua` — options, inline plugin specs, LSP server table + `LspAttach` keymaps, main autocmds.
- `plugins.lua` — one `plugins.name()` factory per extended plugin.
- `config_func.lua` — base options, `langmap`, SQL snippets, user commands, extra keymaps, auto-save autocmd.
- `utils.lua` — `open_selection()` (open URL), `select_up_down_patterns()` (used by the dadbod SQL exec keymaps).

## Editing conventions

- Lua is formatted with **stylua** per `.stylua.toml` (column_width 160, 2-space indent, single quotes). In Neovim, Lua buffers are auto-formatted with stylua on save via conform (save-formatting is disabled only for `c`, `cpp`, `js`, `html`, `htmldjango`), so keep edits stylua-clean or the formatter will fight you. `<leader>ff` formats manually; `<leader>nf` runs Neoformat (SQL `pg_format`, JS/CSS/json `prettier`).
- To add an LSP server: add a key to the `servers` table inside the `nvim-lspconfig` `config` function in `init.lua`. It is auto-installed by mason-tool-installer (`ensure_installed` = server keys + `stylua`).
- blink.cmp's active `default` source list is `lsp, path, snippets, buffer, lazydev, ripgrep_words`. The `minuet` and `ripgrep_expressions` providers are fully configured but commented out of `default`; enabling them needs editing that list (and Ollama for minuet).

## Keymaps that override defaults — don't collide

- `j`/`k` → `gj`/`gk` (display lines); `J`/`K` → `gJ`/`gK`.
- `<C-P>`/`<C-N>` → Harpoon next/prev (not file/inline history). In insert mode `<C-p>` → LuaSnip expand/jump.
- `<Esc>` (normal) → `nohlsearch`.
- `<leader>a` / `<C-o>` (terminal) → toggle OpenCode.

Active leaders: `s` search (Telescope) and `t` toggle and `h` git-hunk are which-key groups; `ff` conform, `nf` Neoformat, `D` Dooing, `V` Vifm, `G` Fugitive, `mp` render-markdown, `tt` toggleterm, `xe` Emmet wrap, `fx` open selection (visual), `fs` save; Harpoon `H`/`hm`/`hc`/`1-5`; SQL `sq`/`ese`/`efq`/`fq`/`se`.

SQL keymaps run/select SQL via dadbod; the shared selection logic lives in `utils.select_up_down_patterns`: `<leader>ese` execute expression, `<leader>efq` execute function (selects `CREATE OR REPLACE` → `plpgsql;` block), `<leader>fq` select function only, `<leader>se` select expression, `<leader>sq` live-grep `CREATE.*OR.*REPLACE.*`.

## Gotchas

- **Auto-save**: a `BufLeave` autocmd writes buffers automatically for `*.html|py|js|lua|sql|txt` (skips readonly/`nomodifiable`). Beware when scripting by hand.
- **macOS-specific bits**: `utils.open_selection()` runs `open <selection>` (the `xdg-open` Linux line is commented out), and `:GenCommitMessage` runs `/Users/Semen/.pyenv/versions/diffsense/bin/python` with `$SCRIPTS_PATH/generate_commit_message.py`. These fail unless rewritten for the current platform; `:GenCommitMessage` also needs `$SCRIPTS_PATH` set.
- **Langmap**: Russian↔English remap is configured in `setup_options()` — keybindings behave differently while Russian (Cyrillic) input is active.
- **minuet** (if re-enabled) expects Ollama serving `qwen2.5-coder:7b` at `http://localhost:11434/v1/completions`.
- **gitlab.nvim** builds a Go binary on plugin update (`build = require('gitlab.server').build(true)`) and needs GitLab auth before any `GitLab*` command works.

## Reference (short)

- SQL snippets registered in `setup_custom_snippets()`: `sndoc`, `sncase`, `snif`, `snifel`, `snfor`, `sndop`, `snnoj`, `snfuncjsobj`, `snfuncjsarr`.
- GitLab commands registered in `plugins.gitlab()`: `GitLabChooseMR`, `GitLabMRPipeline`, `GitLabMergeCurrentMR`, `GitLabMRSummary`, `GitLabMainMergeRequest` (main ← test_dev), `GitLabTestMergeRequest` (→ test_dev, delete branch + auto-merge).
