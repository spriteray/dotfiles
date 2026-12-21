local colorscheme = {}

-- ── 内部状态 ───────────────────────────────────────────────────────────────
local schemes = {}
local applying = false

-- ── 插件列表 ───────────────────────────────────────────────────────────────
function colorscheme.load()
    return {
        -- solarized
        {
            'maxmx03/solarized.nvim',
            opts = {
                theme = 'neovim',
                on_highlights = function()
                    if vim.o.background == 'light' then
                        return {
                            Whitespace = { fg = '#d6d0be' }, -- 想要几乎隐身可改回 '#eee8d5'
                        }
                    end
                    return {}
                end,
            },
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

        -- nord
        'rmehri01/onenord.nvim',

        -- molokai
        'tomasr/molokai',

        -- catppuccin
        {
            "catppuccin/nvim",
            name = "catppuccin",
            priority = 1000
        },
    }
end

-- ── 按当前 background 应用配色 ───────────────────────────────────────────
local function current_scheme()
    local entry = schemes[vim.o.background] or schemes.light or schemes.dark
    return type(entry) == 'table' and entry or { scheme = entry }
end

-- 手动切换到其他配色时仍由 lualine 自动选择主题。
function colorscheme.lualine_theme()
    local entry = current_scheme()
    return entry.scheme == vim.g.colors_name and entry.lualine or 'auto'
end

local function apply_by_background()
    if applying then return end

    local target_scheme = current_scheme().scheme
    if not target_scheme then return end

    applying = true
    local ok, err = pcall(vim.cmd.colorscheme, target_scheme)
    applying = false

    if not ok then
        vim.notify('colorscheme ' .. target_scheme .. ' not found: ' .. tostring(err), vim.log.levels.WARN)
    end
end

-- ── 应用配色（随终端 background 自动切换） ────────────────────────────────
function colorscheme.apply_scheme(config)
    schemes = config
    local group = vim.api.nvim_create_augroup('UserColorScheme', { clear = true })

    -- 监听终端 OSC 11 探测结果及运行中切深/浅色
    vim.api.nvim_create_autocmd('OptionSet', {
        group    = group,
        pattern  = 'background',
        nested   = true, -- 允许 ColorScheme 事件通知 lualine
        callback = apply_by_background,
    })

    -- 启动时按当前默认 background 先应用一次
    apply_by_background()
end

return colorscheme
