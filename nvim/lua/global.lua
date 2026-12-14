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
    local mode = vim.fn.mode()
    if mode ~= 'v' and mode ~= 'V' and mode ~= vim.keycode('<C-v>') then
        return ''
    end

    local lines = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = mode })
    return table.concat(lines, ' ')
end

return global
