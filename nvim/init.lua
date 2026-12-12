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
global:init()                                         -- 1. 全局平台信息
require('basic')                                      -- 2. 基础 vim 选项
global:diagnostic()                                   -- 3. 诊断 UI 配置

local plugins = require('plugins')
plugins.init(pluginpath)                              -- 4. 初始化 lazy.nvim
plugins.load(pluginpath, cppfilelist, scriptfilelist) -- 5. 加载所有插件

global:register(cppfilelist, scriptfilelist)          -- 6. 快捷键 & autocmd
scheme.apply_scheme(profile.color_scheme)             -- 7. 应用配色
