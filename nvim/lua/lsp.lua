
local lsp = {}
local global = require('global')

-- ── clangd 头文件/源文件互跳 ──────────────────────────────────────────────
local function clangd_switch(split_cmd)
    local bufnr = vim.api.nvim_get_current_buf()
    local params = { uri = vim.uri_from_bufnr(bufnr) }
    vim.lsp.buf_request(bufnr, 'textDocument/switchSourceHeader', params,
        function(err, result)
            if err then
                vim.notify('LSP error: ' .. tostring(err), vim.log.levels.ERROR)
                return
            end
            if result == nil or result == vim.NIL or result == '' then
                vim.notify('对应的头文件/源文件未找到', vim.log.levels.WARN)
                return
            end
            if split_cmd then vim.cmd(split_cmd) end
            vim.cmd('edit ' .. vim.uri_to_fname(result))
        end
    )
end

-- ── 诊断 UI ────────────────────────────────────────────────────────────────
local function diagnostic()
    vim.diagnostic.config({
        signs = {
            text = {
                [vim.diagnostic.severity.ERROR] = '✘',
                [vim.diagnostic.severity.WARN]  = '▲',
                [vim.diagnostic.severity.HINT]  = '⚑',
                [vim.diagnostic.severity.INFO]  = '',
            },
        },
        virtual_text    = false,
        underline       = true,
        update_in_insert = false,
    })
end

function lsp.setup()
    diagnostic()
    local group = vim.api.nvim_create_augroup('UserLspConfig', { clear = true })

    -- a.vim 风格的 clangd 跳转命令
    vim.api.nvim_create_user_command('A',  function() clangd_switch() end, {})
    vim.api.nvim_create_user_command('AV', function() clangd_switch('vsplit') end, {})
    vim.api.nvim_create_user_command('AS', function() clangd_switch('split') end, {})
    vim.api.nvim_create_user_command('AT', function() clangd_switch('tabedit') end, {})

    -- LSP 快捷键
    vim.api.nvim_create_autocmd('LspAttach', {
        group = group,
        callback = function(ev)
            local map = function(lhs, rhs, desc)
                vim.keymap.set('n', lhs, rhs, { buffer = ev.buf, desc = 'LSP: ' .. desc })
            end
            map('<leader>cr', vim.lsp.buf.rename,       'Rename Symbol')
            map('gd', vim.lsp.buf.definition,           'Goto Definition')
            map('gD', vim.lsp.buf.declaration,          'Goto Declaration')

            local client = vim.lsp.get_client_by_id(ev.data.client_id)
            if client and client.name == 'clangd' then
                vim.keymap.set({ 'n', 'x' }, '<leader>cf', function()
                    -- 字符选区和块选区都按整行格式化
                    local mode = vim.fn.mode()
                    if mode == 'v' or mode == '\22' then
                        vim.cmd('normal! V')
                    end
                    vim.lsp.buf.format({ name = 'clangd', timeout_ms = 3000 })
                end, { buffer = ev.buf, desc = 'LSP: Format C++ code' })
            end
        end,
    })

    -- 光标停留时在底部显示诊断信息
    vim.api.nvim_create_autocmd('CursorHold', {
        group = group,
        callback = function()
            local lnum = vim.api.nvim_win_get_cursor(0)[1] - 1
            local diagnostics = vim.diagnostic.get(0, { lnum = lnum })
            if #diagnostics > 0 then
                vim.api.nvim_echo({ { diagnostics[1].message, 'Normal' } }, false, {})
            end
        end,
    })
end

-- 在 nvim-lspconfig 加载后配置并启用 clangd
function lsp.load()
    return {
        'neovim/nvim-lspconfig',
        dependencies = { 'hrsh7th/cmp-nvim-lsp' },
        init = function()
            global:install({
                cmd  = 'clangd',
                brew = 'llvm',
                apt  = 'clangd',
                yum  = 'clang-tools-extra',
            })
        end,
        config = function()
            vim.lsp.config('clangd', {
                cmd = {
                    'clangd',
                    '--background-index',
                    '--clang-tidy',
                    '--header-insertion=iwyu',
                    '-j=12',
                    '--offset-encoding=utf-16',
                    '--compile-commands-dir=build',
                    '--query-driver=/usr/bin/g++,/usr/bin/c++',
                },
                root_markers = { '.git', '.clangd', },
                -- 在握手阶段就关闭语义高亮，不会有任何闪烁
                on_init = function(client)
                    client.server_capabilities.semanticTokensProvider = nil
                end,
            })
            vim.lsp.enable('clangd')
        end,
    }
end

return lsp
