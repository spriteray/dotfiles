local colorscheme = {}

-- ── 内部状态 ───────────────────────────────────────────────────────────────
local applying = false

-- ── 插件列表 ───────────────────────────────────────────────────────────────
function colorscheme.load()
    return {
        -- solarized
        {
            'maxmx03/solarized.nvim',
            opts = { theme = 'neovim' },
        },

        -- nightfox
        {
            'EdenEast/nightfox.nvim',
            opts = {
                options = {
                    terminal_colors = true,
                    styles = {
                        keywords = 'bold',
                        types    = 'bold',
                    },
                },
            },
        },

        -- tokyonight
        {
            'folke/tokyonight.nvim',
            opts = { transparent = false },
        },

        -- ayu
        'Shatur/neovim-ayu',

        -- gruvbox
        {
            'ellisonleao/gruvbox.nvim',
            dependencies = { 'rktjmp/lush.nvim' },
        },

        -- nord
        'rmehri01/onenord.nvim',

        -- molokai
        'tomasr/molokai',

        -- claude
        'ThorstenRhau/token',

        -- catppuccin
        {
            "catppuccin/nvim",
            name = "catppuccin",
            priority = 1000
        },
    }
end

-- ── 按当前 background 应用主配色与 lualine 主题 ───────────────────────────
local function apply_by_background(schemes)
    if applying then return end

    local entry = schemes[vim.o.background] or schemes.light or schemes.dark
    if not entry then return end

    -- 同时兼容纯字符串 ('solarized') 和表 ({ scheme = 'solarized', lualine = 'auto' })
    local target_scheme  = type(entry) == 'table' and entry.scheme  or entry
    local target_lualine = (type(entry) == 'table' and entry.lualine) or 'auto'
    if not target_scheme then return end

    applying = true
    local ok, err = pcall(vim.cmd.colorscheme, target_scheme)
    applying = false

    if not ok then
        vim.notify('colorscheme ' .. target_scheme .. ' not found: ' .. tostring(err), vim.log.levels.WARN)
        return
    end

    -- 同步更新 lualine 主题（通过 get_config 保留原有的 sections / tabline 配置）
    local ok_ll, lualine = pcall(require, 'lualine')
    if ok_ll then
        local cfg = lualine.get_config()
        if cfg and cfg.options and cfg.options.theme ~= target_lualine then
            cfg.options.theme = target_lualine
            lualine.setup(cfg)
        end
    end
end

-- ── 应用配色（随终端 background 自动切换） ────────────────────────────────
function colorscheme.apply_scheme(schemes)
    local group = vim.api.nvim_create_augroup('UserColorScheme', { clear = true })

    -- Solarized Light 专属高亮修正：每次切回浅色都生效
    vim.api.nvim_create_autocmd('ColorScheme', {
        group    = group,
        pattern  = 'solarized',
        callback = function()
            if vim.o.background == 'light' then
                vim.api.nvim_set_hl(0, 'NonText',    { fg = '#93a1a1', ctermfg = 246 })
                vim.api.nvim_set_hl(0, 'SpecialKey', { fg = '#93a1a1', ctermfg = 246 })
                vim.api.nvim_set_hl(0, 'Whitespace', { fg = '#eee8d5' })
            end
        end,
    })

    -- 监听终端 OSC 11 探测结果及运行中切深/浅色
    vim.api.nvim_create_autocmd('OptionSet', {
        group    = group,
        pattern  = 'background',
        callback = function() apply_by_background(schemes) end,
    })

    -- 启动时按当前默认 background 先应用一次
    apply_by_background(schemes)
end

return colorscheme
