local config_func = {}

-- =====================================================================
-- Russian Keyboard Mapping
-- Configures langmap for Russian/English layout switching
-- =====================================================================
local function setup_langmap()
    local function escape(str)
        local escape_chars = [[;,."|\]]
        return vim.fn.escape(str, escape_chars)
    end

    local en = [[`qwertyuiop[]asdfghjkl;'zxcvbnm]]
    local ru = [[ёйцукенгшщзхъфывапролджэячсмить]]
    local en_shift = [[~QWERTYUIOP{}ASDFGHJKL:"ZXCVBNM<>]]
    local ru_shift = [[ËЙЦУКЕНГШЩЗХЪФЫВАПРОЛДЖЭЯЧСМИТЬБЮ]]

    vim.opt.langmap = vim.fn.join({
        -- `to` should be first, `from` should be second
        escape(ru_shift) .. ';' .. escape(en_shift),
        escape(ru) .. ';' .. escape(en),
    }, ',')
end

-- =====================================================================
-- Core Neovim Options
-- Consolidated from config_func.lua and init.lua to resolve conflicts
-- =====================================================================
function config_func.setup_options()
    setup_langmap()

    -- Python LSP configuration
    vim.g.autopep8_max_line_length = 200

    -- Line numbers (relative per-window, absolute global)
    vim.wo.relativenumber = true
    vim.wo.number = true

    -- Terminal colors (set once, no conflict)
    vim.opt.termguicolors = true

    -- Indentation settings (single source of truth via vim.opt)
    vim.opt.tabstop = 4
    vim.opt.shiftwidth = 4
    vim.opt.softtabstop = 4
    vim.opt.expandtab = true

    -- fugitive git status pane
    vim.opt.splitbelow = true

    -- Search behavior
    vim.o.hlsearch = false
    vim.o.ignorecase = true
    vim.o.smartcase = true

    -- Mouse and clipboard
    vim.o.mouse = 'a'
    vim.schedule(function()
        vim.o.clipboard = 'unnamedplus'
    end)

    -- UI settings
    vim.o.signcolumn = 'yes'
    vim.o.breakindent = true
    vim.o.cursorline = true
    vim.o.showmode = false
    vim.o.confirm = true
    vim.o.inccommand = 'split'

    -- Scrolloff: lines kept above/below cursor (resolved: was 10 in init.lua, 20 here)
    vim.opt.scrolloff = 20

    -- Performance tuning
    vim.o.updatetime = 250
    vim.o.timeoutlen = 300

    -- Completion experience
    vim.o.completeopt = 'menuone,noselect'

    -- Whitespace visualization
    vim.o.list = true
    vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

    -- Undo history
    vim.o.undofile = true

    -- Auto-save on BufLeave for specific filetypes
    vim.api.nvim_create_augroup('AutoSave', { clear = true })
    vim.api.nvim_create_autocmd('BufLeave', {
        group = 'AutoSave',
        pattern = { '*.html', '*.py', '*.js', '*.lua', '*.sql', '*.txt' },
        callback = function()
            if not vim.bo.modifiable or vim.bo.readonly then
                return
            end
            vim.cmd('silent! write')
        end,
    })
end

-- =====================================================================
-- SQL Snippets (LuaSnip)
-- =====================================================================
function config_func.setup_custom_snippets()
    local ls = require('luasnip')
    local s = ls.snippet
    local t = ls.text_node

    -- Comment block (NOTE/TEST)
    ls.add_snippets('sql', {
        s('sndoc', t({
            '    /*',
            '        NOTE:',
            '        TEST:',
            '    */',
            '',
        })),
    })

    -- CASE WHEN/ELSE/END
    ls.add_snippets('sql', {
        ls.parser.parse_snippet('sncase', table.concat({
            'CASE',
            '   WHEN ${1:cond} THEN ${2:result}',
            '   ELSE ${3:result}',
            'END',
        }, '\n')),
    })

    -- IF/END IF
    ls.add_snippets('sql', {
        ls.parser.parse_snippet('snif', table.concat({
            '   IF ${1:cond} THEN',
            '',
            '   END IF;',
        }, '\n')),
    })

    -- IF/ELSE/END IF
    ls.add_snippets('sql', {
        ls.parser.parse_snippet('snifel', table.concat({
            '   IF ${1:cond} THEN',
            '',
            '   ELSE',
            '',
            '   END IF;',
        }, '\n')),
    })

    -- FOR loop
    ls.add_snippets('sql', {
        ls.parser.parse_snippet('snfor', table.concat({
            '   FOR ${1:record} IN {2:query}',
            '   LOOP',
            '',
            '   END LOOP;',
        }, '\n')),
    })

    -- DO $$ DECLARE/BEGIN/END $$
    ls.add_snippets('sql', {
        ls.parser.parse_snippet('sndop', table.concat({
            'DO $$ DECLARE',
            'BEGIN',
            '',
            'END $$;',
        }, '\n')),
    })

    -- name_update_json() call template
    ls.add_snippets('sql', {
        ls.parser.parse_snippet('snnoj', table.concat({
            "select * from name_update_json('${1:key}', '${2:set}', '${3:name}',NULL, NULL, 1, 1, 'ru');",
        }, '\n')),
    })

    -- *_json() function returning JSON object
    ls.add_snippets('sql', {
        ls.parser.parse_snippet('snfuncjsobj', table.concat({
            'CREATE OR REPLACE FUNCTION ${1:name}_json(',
            ') RETURNS JSON AS $$',
            'DECLARE',
            '    json_res JSON = NULL;',
            'BEGIN',
            '    /*',
            '        NOTE:',
            '        TEST:',
            '    */',
            '',
            '    SELECT json_build_object(',
            '    )',
            '    INTO',
            '        json_res',
            '    FROM',
            '        ${1:name}() ${2:short_name};',
            '',
            '    RETURN COALESCE(json_res, \'{}\'::json);',
            'END;',
            '$$ LANGUAGE plpgsql;',
        }, '\n')),
    })

    -- *_json() function returning JSON array
    ls.add_snippets('sql', {
        ls.parser.parse_snippet('snfuncjsarr', table.concat({
            'CREATE OR REPLACE FUNCTION ${1:name}_json(',
            ') RETURNS JSON AS $$',
            'DECLARE',
            '    json_res JSON = NULL;',
            'BEGIN',
            '    /*',
            '        NOTE:',
            '        TEST:',
            '    */',
            '',
            '    SELECT json_agg(json_build_object(',
            '    ))',
            '    INTO',
            '        json_res',
            '    FROM',
            '        ${1:name}() ${2:short_name};',
            '',
            '    RETURN COALESCE(json_res, \'[]\'::json);',
            'END;',
            '$$ LANGUAGE plpgsql;',
        }, '\n')),
    })

    -- Luasnip snippet expansion keymap
    vim.keymap.set('i', '<c-p>', function()
        if ls.expand_or_jumpable() then
            ls.expand_or_jump()
        end
    end)
end

-- =====================================================================
-- Custom Commands
-- =====================================================================
function config_func.setup_custom_commands()
    local gen_commit_file = (vim.env.XDG_CONFIG_HOME or vim.fn.expand('~/.config')) .. '/gen_commit.json'

    vim.api.nvim_create_user_command('GenCommitMessage', function(opts)
        local timeout = tonumber(opts.args)
        if not timeout or timeout <= 0 then
            timeout = 30
        end
        -- Read the private OpenAI-compatible config each time so edits apply without restarting nvim.
        local ok, gen_commit = false
        if vim.fn.filereadable(gen_commit_file) == 1 then
            ok, gen_commit = pcall(vim.json.decode, table.concat(vim.fn.readfile(gen_commit_file), '\n'))
        end
        if not ok or not gen_commit or not gen_commit.endpoint then
            vim.notify('GenCommitMessage: create ' .. gen_commit_file .. ' as {"endpoint": "...", "model": "...", "api_key": "..."}', vim.log.levels.ERROR)
            return
        end
        -- Only staged changes: those are what gets committed.
        local diff = vim.fn.system('git diff --cached')
        if vim.v.shell_error ~= 0 or diff == '' then
            vim.notify('GenCommitMessage: no staged changes', vim.log.levels.WARN)
            return
        end
        -- Collect the repo's commit template (git config commit.template), minus its # comments.
        local tpl_path = vim.trim(vim.fn.system('git config --get commit.template'))
        if tpl_path:sub(1, 1) == '~' then
            tpl_path = vim.fn.expand(tpl_path)
        end
        local template = {}
        if tpl_path ~= '' and vim.fn.filereadable(tpl_path) == 1 then
            template = vim.tbl_filter(function(line)
                return not line:match('^#')
            end, vim.fn.readfile(tpl_path))
        end
        if #diff > 32000 then
            diff = diff:sub(1, 32000) .. '\n... (truncated)'
        end
        local prompt = 'Write a single-line conventional commit message for the diff below, '
            .. 'with only a type from this template:\n' .. table.concat(template, '\n')
            .. '\n\nReturn only the commit message — no quotes, no explanation.\n\nDiff:\n' .. diff
        local payload = vim.json.encode({
            model = gen_commit.model,
            temperature = 0.4,
            messages = {
                { role = 'system', content = 'You write concise conventional git commit messages.' },
                { role = 'user', content = prompt },
            },
        })
        -- Configured value is the OpenAI-compatible base URL (e.g. http://host:1234/v1); chat lives at /chat/completions.
        local url = gen_commit.endpoint
        if not url:match('/chat/completions$') then
            url = url .. '/chat/completions'
        end
        local curl_args = { 'curl', '-sS', '-m', tostring(timeout), url, '-H', 'Content-Type: application/json' }
        -- Local servers (empty api_key) take no auth; only send a key when one is set.
        if gen_commit.api_key and gen_commit.api_key ~= '' then
            table.insert(curl_args, '-H')
            table.insert(curl_args, 'Authorization: Bearer ' .. gen_commit.api_key)
        end
        table.insert(curl_args, '-d')
        table.insert(curl_args, payload)
        local response = vim.fn.system(curl_args)
        local ok, decoded = pcall(vim.json.decode, response)
        local message = vim.v.shell_error == 0 and ok and decoded.choices and decoded.choices[1]
            and decoded.choices[1].message and decoded.choices[1].message.content
        if not message then
            vim.notify('GenCommitMessage: request failed: ' .. response, vim.log.levels.ERROR)
            return
        end
        vim.fn.append(vim.fn.line('.'), vim.tbl_filter(function(line)
            return line ~= ''
        end, vim.split(message, '\n')))
    end, { nargs = '?', desc = 'Generate commit message (optional curl timeout in seconds, default 30)' })
end

-- =====================================================================
-- Custom Keymaps
-- Consolidated from init.lua and plugins.lua
-- =====================================================================
function config_func.setup_keymaps()
    local telescope_builtin = require('telescope.builtin')
    local utils = require('utils')

    -- Helper functions for SQL search
    local function live_grep_sql_function()
        telescope_builtin.live_grep({})
        local regex_search_text = 'CREATE.*OR.*REPLACE.*'
        vim.api.nvim_feedkeys(regex_search_text, 't', false)
    end

    -- Save file keymap
    vim.keymap.set('n', '<Leader>fs', '<cmd>w<cr>')

    -- Copy current buffer path to system clipboard
    vim.keymap.set('n', '<Leader>fa', function()
        local path = vim.fn.expand('%:p')
        vim.fn.setreg('+', path)
        vim.notify(path)
    end, { desc = 'Copy absolute file path' })
    vim.keymap.set('n', '<Leader>fr', function()
        local path = vim.fn.expand('%:.')
        vim.fn.setreg('+', path)
        vim.notify(path)
    end, { desc = 'Copy relative file path' })

    -- Open selection (macOS `open` command)
    vim.keymap.set('v', '<Leader>fx', utils.open_selection, { noremap = true })

    -- Live grep SQL function keymap
    vim.keymap.set('n', '<leader>sq', live_grep_sql_function, { desc = '[S]earch by [Q]uery function' })

    -- Display line movement (j/k -> gj/gk)
    vim.api.nvim_set_keymap('n', 'j', 'gj', { noremap = true, silent = true })
    vim.api.nvim_set_keymap('n', 'k', 'gk', { noremap = true, silent = true })

    -- Display-aware line joining (J/K -> gJ/gK)
    vim.api.nvim_set_keymap('n', 'J', 'gJ', { noremap = true, silent = true })
    vim.api.nvim_set_keymap('n', 'K', 'gK', { noremap = true, silent = true })
end

return config_func
