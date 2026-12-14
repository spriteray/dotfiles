local develop = {}
local global   = require('global')

function develop.load(cppfilelist)
    return {

        -- ── todo-comments ──────────────────────────────────────────────────
        {
            'folke/todo-comments.nvim',
            opts = {
                keywords = {
                    NOTICE = { icon = ' ', color = 'warning', alt = { 'WARNING', 'XXX' } },
                },
            },
        },

        -- ── C++ 增强高亮 ───────────────────────────────────────────────────
        {
            'octol/vim-cpp-enhanced-highlight', ft = cppfilelist,
            init = function()
                vim.g.cpp_class_scope_highlight              = 1
                vim.g.cpp_member_variable_highlight          = 1
                vim.g.cpp_class_decl_highlight               = 1
                vim.g.cpp_experimental_simple_template_highlight = 1
                vim.g.cpp_concepts_highlight                 = 1
                vim.g.cpp_posix_standard                     = 1
            end,
        },

        -- ── telescope ──────────────────────────────────────────────────────
        {
            'nvim-telescope/telescope-fzf-native.nvim', build = 'make',
        },

        {
            'nvim-telescope/telescope.nvim',
            dependencies = {
                'nvim-lua/plenary.nvim',
                'nvim-telescope/telescope-ui-select.nvim',
                'nvim-telescope/telescope-fzf-native.nvim',
            },
            build = function()
                global:install({
                    cmd  = 'rg',
                    brew = 'ripgrep',
                    apt  = 'ripgrep',
                    yum  = 'ripgrep',
                })
            end,
            config = function()
                local telescope = require('telescope')
                telescope.setup({
                    defaults = {
                        mappings = {
                            i = { ['<C-h>'] = 'which_key' },
                            n = { ['q'] = require('telescope.actions').close },
                        },
                    },
                    extensions = {
                        fzf = {
                            fuzzy                   = true,
                            override_generic_sorter  = true,
                            override_file_sorter     = true,
                            case_mode               = 'smart_case',
                        },
                        ['ui-select'] = {
                            require('telescope.themes').get_dropdown({
                                previewer        = true,
                                initial_mode     = 'normal',
                                sorting_strategy = 'ascending',
                                layout_strategy  = 'horizontal',
                                layout_config    = {
                                    horizontal = { width = 0.5, height = 0.4, preview_width = 0.6 },
                                },
                            }),
                        },
                    },
                })
                telescope.load_extension('fzf')
                telescope.load_extension('ui-select')

                local builtin = require('telescope.builtin')
                vim.keymap.set({ 'n', 'v' }, '<leader>ff', builtin.find_files,  { desc = 'Find files' })
                vim.keymap.set({ 'n', 'v' }, '<leader>fb', builtin.buffers,     { desc = 'Find buffers' })
                vim.keymap.set('n',          '<leader>fw', builtin.grep_string, { desc = 'Find word under cursor' })
                vim.keymap.set({ 'n', 'v' }, '<leader>fs', function()
                    local data = global:selection()
                    if data == '' then
                        builtin.live_grep({})
                    else
                        builtin.live_grep({ default_text = data })
                    end
                end, { desc = 'Live grep (with selection)' })
            end,
        },

        -- ── 悬浮终端 ───────────────────────────────────────────────────────
        {
            'akinsho/toggleterm.nvim',
            opts = {
                open_mapping = [[<C-\>]],
                direction    = 'float',
            },
        },

        -- ── asyncrun ───────────────────────────────────────────────────────
        {
            'skywind3000/asyncrun.vim', ft = cppfilelist,
            config = function()
                vim.g.asyncrun_open = 6
                vim.g.asyncrun_bell = 1
            end,
            keys = {
                { '<F10>', ':call asyncrun#quickfix_toggle(6)<cr>', mode = 'n', desc = 'AsyncQuickfix',          noremap = true, silent = true },
                { '<F7>',  ':AsyncRun ./buildproject.sh<cr>',       mode = 'n', desc = 'AsyncBuild',             noremap = true, silent = true },
                { '<F8>',  ':AsyncRun ./buildproject.sh -e<cr>',    mode = 'n', desc = 'AsyncBuildExportConfig', noremap = true, silent = true },
                { '<F9>',  ':AsyncRun ./buildproject.sh -s<cr>',    mode = 'n', desc = 'AsyncBuildSqlbind',      noremap = true, silent = true },
            },
        },

        -- ── 补全引擎 ───────────────────────────────────────────────────────
        {
            'hrsh7th/nvim-cmp',
            event = 'InsertEnter',                      -- 只有进入插入模式才加载，省内存
            dependencies = {
                'hrsh7th/cmp-nvim-lsp',
                'onsails/lspkind.nvim',
            },
            config = function()
                local cmp     = require('cmp')
                local lspkind = require('lspkind')
                cmp.setup({
                    formatting = {
                        format = lspkind.cmp_format({
                            mode = 'symbol_text',       -- 显示图标 + 文字
                            maxwidth = 50,              -- 自动截断长文本
                            ellipsis_char = '...',      -- 截断后缀
                            show_labelDetails = true,   -- 在较新的 nvim-cmp 中，可以把函数参数单列出来显示
                            menu = {
                                nvim_lsp = '●',
                            },
                        }),
                    },
                    snippet = {
                        expand = function(args) vim.snippet.expand(args.body) end,
                    },
                    mapping = cmp.mapping.preset.insert({
                        ['<C-b>']     = cmp.mapping.scroll_docs(-4),
                        ['<C-f>']     = cmp.mapping.scroll_docs(4),
                        ['<C-Space>'] = cmp.mapping.complete(),
                        ['<CR>']      = cmp.mapping.confirm({ select = true }),
                    }),
                    sources = cmp.config.sources({
                        { name = 'nvim_lsp' },
                    }),
                })
            end,
        },
    }
end

return develop
