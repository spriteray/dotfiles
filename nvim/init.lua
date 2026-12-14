local global = require('global')
local scheme = require('colorscheme')

-- ── 个人配置 ──────────────────────────────────────────────────────────────
local profile = {
    color_scheme = {
        -- lualine 默认 'auto' 跟随主配色；若某个主题下观感不理想，可显式指定（如 'solarized_light' / 'nightfox'）
        light = { scheme = 'solarized', lualine = 'auto' },
        -- dark  = { scheme = 'nightfox',  lualine = 'auto' },
        --dark = { scheme = 'ayu', lualine = 'auto' },
        dark = { scheme = 'catppuccin-mocha', lualine = 'auto' },
        -- light = { scheme = 'ayu', lualine = 'auto' },
    },
}

-- ── 文件类型 ───────────────────────────────────────────────────────────────
local cppfilelist    = { 'cpp', 'c', 'h', 'cc', 'hpp', 'objc' }
local scriptfilelist = { 'python', 'lua', 'cmake', 'sh' }

-- ── 插件根目录 ─────────────────────────────────────────────────────────────
local pluginpath = vim.fn.stdpath('data') .. '/plugin'

-- ── 启动顺序 ───────────────────────────────────────────────────────────────
global:init()
require('basic').setup(cppfilelist, scriptfilelist)
require('lsp').setup()

local plugins = require('plugins')
plugins.init(pluginpath)
plugins.load(pluginpath, cppfilelist, scriptfilelist)

scheme.apply_scheme(profile.color_scheme)
