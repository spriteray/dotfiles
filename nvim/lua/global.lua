local global = {}

-- 判断当前缓冲区是否为指定类型的普通文件
function global:is_filetype(filetypes)
    return vim.bo.buftype == '' and vim.tbl_contains(filetypes, vim.bo.filetype)
end

-- ── 平台信息 ───────────────────────────────────────────────────────────────
function global:init()
    self.os_name   = vim.uv.os_uname().sysname
    self.is_mac    = self.os_name == 'Darwin'
    self.is_linux  = self.os_name == 'Linux'
    self.is_windows = self.os_name == 'Windows_NT'
    self.is_wsl    = vim.fn.has('wsl') == 1
	self.distro_name = self:distro()
end

function global:distro()
    if self.is_mac then return 'mac' end
    -- 读取 /etc/os-release 判断发行版
    local f = io.open('/etc/os-release', 'r')
    if not f then return 'unknown' end
    local content = f:read('*a')
    f:close()
    if content:match('ubuntu') or content:match('debian') then return 'ubuntu' end
    if content:match('centos') or content:match('rhel') or content:match('fedora') then return 'centos' end
    return 'unknown'
end

-- ── 包管理器安装 ───────────────────────────────────────────────────────────
function global:install(app)
    local name
    local brew_pkg, apt_pkg, yum_pkg
    if type(app) == 'string' then
        brew_pkg = app
        apt_pkg  = app
        yum_pkg  = app
    elseif type(app) == 'table' then
        -- dict：各平台单独指定，cmd 是检测命令，其余是包名
        brew_pkg = app.brew
        apt_pkg  = app.apt
        yum_pkg  = app.yum
    else
        vim.notify('install: invalid argument', vim.log.levels.ERROR)
        return
    end
    -- 检查是否已安装（用 cmd 字段，没有就用 brew_pkg 代替）
    local cmd = (type(app) == 'table' and app.cmd) or brew_pkg
    if vim.fn.executable(cmd) == 1 then return end
    if self.distro_name == 'mac' and brew_pkg then
        name = brew_pkg
        vim.notify('Installing ' .. name .. ' via brew...', vim.log.levels.INFO)
        vim.fn.system({ 'brew', 'install', name })
    elseif self.distro_name == 'ubuntu' and apt_pkg then
        name = apt_pkg
        vim.notify('Installing ' .. name .. ' via apt...', vim.log.levels.INFO)
        vim.fn.system({ 'sudo', 'apt', 'install', '-y', name })
    elseif self.distro_name == 'centos' and yum_pkg then
        name = yum_pkg
        vim.notify('Installing ' .. name .. ' via yum...', vim.log.levels.INFO)
        vim.fn.system({ 'sudo', 'yum', 'install', '-y', name })
    else
        vim.notify('Cannot install ' .. cmd .. ': unsupported platform or missing pkg name', vim.log.levels.WARN)
        return
    end
    -- 验证安装结果
    if vim.fn.executable(cmd) == 1 then
        vim.notify(cmd .. ' installed successfully', vim.log.levels.INFO)
    else
        vim.notify(cmd .. ' install failed, please install manually', vim.log.levels.ERROR)
    end
end

-- ── 获取 visual 选中文本 ───────────────────────────────────────────────────
function global:selection()
    vim.cmd('noau normal! "vy"')
    local text = vim.fn.getreg('v')
    vim.fn.setreg('v', {})
    text = string.gsub(text, '\n', '')
    return #text > 0 and text or ''
end

-- ── clangd 头文件/源文件互跳 ──────────────────────────────────────────────
function global:clangd_switch(split_cmd)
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
function global:diagnostic()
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
        update_in_insert = false, -- 强制刷新当前缓冲区的显示
    })
end

-- ── 快捷键 ─────────────────────────────────────────────────────────────────
function global:keymap()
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

-- ── autocmd ────────────────────────────────────────────────────────────────
function global:autocmd(cppfilelist, scriptfilelist)
    -- 修复：原来 register 调用时漏传 scriptfilelist

    -- a.vim 风格的 clangd 跳转命令
    vim.api.nvim_create_user_command('A',  function() self:clangd_switch() end, {})
    vim.api.nvim_create_user_command('AV', function() self:clangd_switch('vsplit') end, {})
    vim.api.nvim_create_user_command('AS', function() self:clangd_switch('split') end, {})
    vim.api.nvim_create_user_command('AT', function() self:clangd_switch('tabedit') end, {})

    local allfiles = {}
    -- cpp/script 文件：软 tab + 行末空白高亮
    local editgroup = vim.api.nvim_create_augroup('FileEditSettings', { clear = true })
    vim.list_extend(allfiles, cppfilelist)
    vim.list_extend(allfiles, scriptfilelist)

    vim.api.nvim_create_autocmd('FileType', {
        group   = editgroup,
        pattern = allfiles,     -- 修复：原来语法错误，两个列表要合并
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
            local enable = self:is_filetype(allfiles)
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
            if not self:is_filetype(allfiles) then return end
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

    -- LSP 快捷键
    vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('UserLspConfig', { clear = true }),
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
        group = editgroup,
        callback = function()
            local lnum = vim.api.nvim_win_get_cursor(0)[1] - 1
            local diagnostics = vim.diagnostic.get(0, { lnum = lnum })
            if #diagnostics > 0 then
                vim.api.nvim_echo({ { diagnostics[1].message, 'Normal' } }, false, {})
            end
        end,
    })
end

-- ── 对外入口 ───────────────────────────────────────────────────────────────
function global:register(cppfilelist, scriptfilelist)
    self:keymap()
    self:autocmd(cppfilelist, scriptfilelist)
end

return global
