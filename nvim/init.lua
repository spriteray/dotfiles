local global = require('global')
local scheme = require('colorscheme')

-- ── 个人配置 ──────────────────────────────────────────────────────────────
local profile = {
    color_scheme = {
        light = { scheme = 'solarized', lualine = 'solarized_light' },
        dark  = 'catppuccin-mocha',
    },
}

-- ── 文件类型 ───────────────────────────────────────────────────────────────
local cppfilelist    = { 'cpp', 'c', 'objc' }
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
