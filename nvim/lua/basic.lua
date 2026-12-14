local basic = {}
local global = require('global')

local function options()
    -- ── Leader ────────────────────────────────────────────────────────────────
    vim.g.mapleader = ','

    -- ── 编辑行为 ───────────────────────────────────────────────────────────────
    vim.opt.mouse       = 'a'
    vim.opt.mousemodel  = 'popup'
    vim.opt.selection   = 'inclusive'
    vim.opt.magic       = true
    vim.opt.wildmenu    = true
    vim.opt.completeopt = { 'menu', 'menuone', 'noselect', 'longest' }
    vim.opt.formatoptions = 'tcqmM'
    vim.opt.autoindent  = true
    vim.opt.smartindent = true
    vim.opt.whichwrap:append('b,s,<,>,[,],h,l')

    -- ── Tab / 缩进 ─────────────────────────────────────────────────────────────
    vim.opt.tabstop    = 4
    vim.opt.shiftwidth = 4
    vim.opt.showtabline = 1

    -- ── 文件 ───────────────────────────────────────────────────────────────────
    vim.opt.autoread   = true
    vim.opt.autowrite  = true
    vim.opt.backup     = false
    vim.opt.writebackup = false
    vim.opt.swapfile   = false

    -- ── 搜索 ───────────────────────────────────────────────────────────────────
    vim.opt.incsearch  = true
    vim.opt.ignorecase = true
    vim.opt.smartcase  = true
    vim.opt.syntax     = 'on'

    -- ── UI ────────────────────────────────────────────────────────────────────
    vim.opt.number         = true
    vim.opt.cursorline     = true
    vim.opt.splitbelow     = true
    vim.opt.splitright     = false
    vim.opt.termguicolors  = true
    vim.opt.showmode       = false
    vim.opt.signcolumn     = 'yes'
    vim.opt.ruler          = true
    vim.opt.showmatch      = true
    vim.opt.scrolloff      = 3
    vim.opt.sidescrolloff  = 3
    vim.opt.updatetime     = 500        -- 加快 CursorHold 触发

    -- ── 折叠 ───────────────────────────────────────────────────────────────────
    vim.opt.foldenable  = true
    vim.opt.foldlevel   = 100
    vim.opt.foldmethod  = 'indent'
    vim.opt.foldexpr    = ''

    -- ── 不可见字符 ─────────────────────────────────────────────────────────────
    vim.opt.list = true
    vim.opt.listchars = {
        tab      = '» ',   -- 仅在开头显示一个小箭头，后面跟空格
        trail    = '·',   -- 行尾多余空格显示为小点
        nbsp     = '␣',
        extends  = '→',
        precedes = '←',
    }

    -- ── Python ─────────────────────────────────────────────────────────────────
    vim.g.python3_host_prog = vim.env['PYTHON3_BIN']
end

-- ── 快捷键 ─────────────────────────────────────────────────────────────────
local function keymap()
    local k = vim.keymap.set
    -- gcc、gc{motion} 和 Visual gc 直接使用 Neovim 内置映射。
    -- 补回原注释插件的插入注释快捷键；不再提供 gb/gbc 块注释。
    local function insert_comment(where)
        local left, right = vim.bo.commentstring:match('^(.-)%%s(.-)$')
        if not left then
            vim.notify('当前文件类型未设置有效的 commentstring', vim.log.levels.WARN)
            return
        end
        left = vim.trim(left) .. ' '
        local row = vim.api.nvim_win_get_cursor(0)[1]
        local line = vim.api.nvim_get_current_line()
        local prefix = where == 'end' and (line .. ' ') or line:match('^%s*')
        local text = prefix .. left .. right
        if where == 'end' then
            vim.api.nvim_set_current_line(text)
        else
            local index = where == 'above' and (row - 1) or row
            vim.api.nvim_buf_set_lines(0, index, index, false, { text })
            row = index + 1
        end
        local col = #prefix + #left
        vim.api.nvim_win_set_cursor(0, { row, math.min(col, #text - 1) })
        vim.cmd.startinsert({ bang = col == #text })
    end
    k('n', 'gco', function() insert_comment('below') end, { desc = 'Insert comment below' })
    k('n', 'gcO', function() insert_comment('above') end, { desc = 'Insert comment above' })
    k('n', 'gcA', function() insert_comment('end') end, { desc = 'Append comment' })
    k('n', '<leader>c',  '<cmd>nohls<cr>', { desc = 'Clear HighLight' })
    k('n', '<leader>co', '<cmd>copen<cr>', { desc = 'Open qf Window' })
    k('n', '<leader>cc', '<cmd>cclose<cr>', { desc = 'Close qf Window' })
    k('n', '<leader>fd', '<cmd>set ff=dos<cr>', { desc = 'Set File-Format DOS' })
    k('n', '<leader>fu', '<cmd>set ff=unix<cr>', { desc = 'Set File-Format UNIX' })
    k('n', '<leader>fm', '<cmd>set ff=mac<cr>', { desc = 'Set File-Format MAC' })
    k('n', '<space>', "@=((foldclosed(line('.')) < 0) ? 'zc':'zo')<cr>", { desc = 'Code Fold', noremap = true })
end

local function autocmd(cppfilelist, scriptfilelist)
    local allfiles = {}
    -- cpp/script 文件：软 tab + 行末空白高亮
    local editgroup = vim.api.nvim_create_augroup('FileEditSettings', { clear = true })
    vim.list_extend(allfiles, cppfilelist)
    vim.list_extend(allfiles, scriptfilelist)

    vim.api.nvim_create_autocmd('FileType', {
        group   = editgroup,
        pattern = allfiles,
        callback = function()
            vim.opt_local.softtabstop = 4
            vim.opt_local.expandtab   = true
        end,
    })

    -- 行尾多余空格高亮（直接复用 allfiles）
    vim.api.nvim_create_autocmd('ColorScheme', {
        group    = editgroup,
        callback = function()
            local err = vim.api.nvim_get_hl(0, { name = 'DiagnosticWarn', link = false })
            vim.api.nvim_set_hl(0, 'TrailingWhitespace', {
                bg = err.fg or '#dc322f',
                ctermbg = 'red',
            })
        end,
    })
    vim.api.nvim_create_autocmd({ 'FileType', 'BufWinEnter', 'WinEnter' }, {
        group    = editgroup,
        callback = function()
            local enable = global:is_filetype(allfiles)
            if enable and not vim.w.trailing_ws_match then
                vim.w.trailing_ws_match = vim.fn.matchadd('TrailingWhitespace', [[\s\+\%#\@<!$]])
            elseif not enable and vim.w.trailing_ws_match then
                pcall(vim.fn.matchdelete, vim.w.trailing_ws_match)
                vim.w.trailing_ws_match = nil
            end
        end,
    })

    -- 仅清理启用了行末空白高亮的文件类型
    vim.api.nvim_create_autocmd('BufWritePre', {
        group = editgroup,
        pattern = '*',
        callback = function()
            if not global:is_filetype(allfiles) then return end
            local view = vim.fn.winsaveview()
            vim.cmd([[keeppatterns %s/\s\+$//e]])
            vim.fn.winrestview(view)
        end,
    })

    -- 恢复上次光标位置
    vim.api.nvim_create_autocmd('BufReadPost', {
        group = editgroup,
        pattern = '*',
        callback = function()
            local line = vim.fn.line('\'"')
            if line > 0 and line <= vim.fn.line('$') then
                vim.cmd('normal! g`"')
            end
        end,
    })
end

function basic.setup(cppfilelist, scriptfilelist)
    options()
    keymap()
    autocmd(cppfilelist, scriptfilelist)
end

return basic
