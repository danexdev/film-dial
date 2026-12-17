local files = import 'LrFileUtils'
local paths = import 'LrPathUtils'
local tasks = import 'LrTasks'
local uuid = import 'LrUUID'
local recipe = require 'Recipe'
local M = {}
local function quote(s)
    return "'"..s:gsub("'", "'\\''").."'"
end
local exe = '/opt/homebrew/bin/exiftool'
if files.exists(exe)~='file' then exe='/usr/local/bin/exiftool' end
local cmd = "umask 077 && "..exe.." -config '' -q -q -T"
for _,tag in ipairs(recipe.tags) do cmd = cmd..' '..quote('-'..tag) end

function M.read(path)
    if path:sub(1,1)~='/' or path:find('%z') then return nil,'Invalid path' end
    if files.exists(exe)~='file' then return nil,'ExifTool is unavailable' end
    local output = paths.child(paths.getStandardFilePath('temp'), 'film-dial-'..uuid.generateUUID()..'.txt')
    local ok, text = tasks.pcall(function()
        local rc = tasks.execute(cmd..' '..quote(path)..' > '..quote(output))
        if rc==0 then return files.readFile(output) end
    end)
    if files.exists(output)=='file' then files.delete(output) end
    if not ok or not text then return nil,'Cannot read camera data' end
    return recipe.parse(text)
end
return M
