-- Only Library's Info 2 first line. This preference is undocumented by Adobe.
local tasks = import 'LrTasks'
local paths = import 'LrPathUtils'
local files = import 'LrFileUtils'
local uuid = import 'LrUUID'
local dialogs = import 'LrDialogs'
local prefs = import 'LrPrefs'.prefsForPlugin()
local M = {}
local app = 'com.adobe.LightroomClassicCC7'
local key = 'AgLibrary_loupeInfo2Text1_v4'
local heading = 'io.github.danexdev.filmdial.loupeHeading'
local filename = 'com.adobe.filenameAndCopyname'
local function quote(s)
    return "'"..s:gsub("'", "'\\''").."'"
end
local function read()
    local temp = paths.child(paths.getStandardFilePath('temp'), 'film-dial-'..uuid.generateUUID()..'.txt')
    local ok, value = tasks.pcall(function()
        local rc = tasks.execute('umask 077 && /usr/bin/defaults read '..app..' '..key..' > '..quote(temp)..' 2>/dev/null')
        if rc~=0 then return nil end
        return files.readFile(temp):match('^([%w%._%-]+)%s*$')
    end)
    if files.exists(temp)=='file' then files.delete(temp) end
    if ok then return value end
end

function M.enabled()
    return prefs.loupeEnabled == true
end

function M.text(path,simulation)
    local leaf = path and path:match('([^/]+)$')
    if not leaf then return nil end
    if simulation and simulation~='' then return simulation..'  ·  '..leaf end
    return leaf
end

local function warn(message)
    dialogs.message('Film Dial — Loupe Info 2',message,'warning')
end

local function configure()
    local current = read()
    if not current then
        warn('Choose View → View Options → Loupe View, set the first line of Loupe Info 2 to File Name, restart Lightroom Classic and try again. No setting was changed.')
        return
    end
    local restore = current==heading
    local action = restore and 'Restore Previous Line' or 'Enable'
    local detail
    if restore then
        detail='Restore the previous first line of Library → Loupe Info 2. If the saved setting is missing, File Name and Copy Name will be used.'
    else
        detail='Show the film simulation and file name together. Photos without a known simulation show the file name alone. This experimental option changes only the first line of Library → Loupe Info 2 using a macOS preference. It caches the heading in the catalog for each photo you view. Use this menu again to restore the previous line.'
    end
    if dialogs.confirm('Film Dial — Loupe Info 2',detail..' Restart Lightroom Classic after the change.',action,'Cancel')~='ok' then return end
    if read()~=current then
        warn('The setting changed while the dialog was open. Reopen this menu to try again.')
        return
    end
    local target = heading
    if restore then
        target = prefs.loupePrevious or filename
        if type(target)~='string' or not target:match('^[%w%._%-]+$') or target==heading then target=filename end
    else
        prefs.loupePrevious=current
    end
    local rc=tasks.execute('/usr/bin/defaults write '..app..' '..key..' -string '..quote(target))
    if rc~=0 or read()~=target then
        warn('Could not verify the preference. Check Library → View Options → Loupe View after restarting.')
        return
    end
    prefs.loupeEnabled=not restore
    if restore then prefs.loupePrevious=nil end
    dialogs.message('Film Dial', 'Restart Lightroom Classic and choose View → Loupe Info → Info 2 in Library.', 'info')
end

function M.menu()
    tasks.startAsyncTask(function()
        local ok = tasks.pcall(configure)
        if not ok then warn('Could not access the Lightroom Classic preference. Check Loupe Info 2 in View Options.') end
    end)
end
return M
