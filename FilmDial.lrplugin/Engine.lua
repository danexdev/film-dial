local app = import 'LrApplication'
local tasks = import 'LrTasks'
local files = import 'LrFileUtils'
local dialogs = import 'LrDialogs'
local progress = import 'LrProgressScope'
local prefs = import 'LrPrefs'.prefsForPlugin()
local fields = require 'Metadata'
local reader = require 'Reader'
local recipe = require 'Recipe'
local M = { stopped=false, busy=false }
local function readOne(catalog,photo,refresh)
    local path = photo:getRawMetadata('path')
    local ext = path and path:lower():match('%.([a-z]+)$')
    if ext~='jpg' and ext~='jpeg' and ext~='raf' then return 'Skipped' end
    local model = photo:getFormattedMetadata('cameraModel')
    if model and model~='' and not recipe.camera(model) then return 'Skipped' end
    if files.exists(path)~='file' then return 'Offline' end
    local attr = files.fileAttributes(path)
    if not attr then return 'Offline' end
    local stamp = '1/'..ext..'/'..tostring(attr.fileSize)..'/'..tostring(attr.fileModificationDate)
    if not refresh and photo:getPropertyForPlugin(_PLUGIN,'stamp')==stamp then return 'Cached' end
    local data, problem = reader.read(path)
    if not data then return problem end
    if M.stopped or photo:getRawMetadata('path')~=path then return 'Skipped' end
    data.stamp = stamp
    -- Only this plug-in's private catalog fields. No Develop settings or XMP.
    local result = catalog:withPrivateWriteAccessDo(function()
        for _,field in ipairs(fields.metadataFieldsForPhotos) do
            local value=data[field.id]
            if photo:getPropertyForPlugin(_PLUGIN,field.id)~=value then
                photo:setPropertyForPlugin(_PLUGIN,field.id,value)
            end
        end
    end,{timeout=3})
    if result~='executed' then return 'Catalog busy' end
    return data.simulation and 'Read' or 'No simulation tag'
end

function M.start()
    if M.running then return end
    M.stopped, M.running = false, true
    tasks.startAsyncTask(function()
        local last, pending, failures
        while not M.stopped do
            tasks.sleep(0.35)
            if M.stopped then break end
            if M.busy or prefs.paused then
                pending, last = nil, nil
            else
                local ok = tasks.pcall(function()
                    local cat = app.activeCatalog()
                    local photo = cat:getTargetPhoto()
                    -- Ignore fleeting selections while holding down an arrow key.
                    if photo~=pending then pending,failures=photo,0
                    elseif photo and photo~=last then
                        local state = readOne(cat,photo,false)
                        if state=='Catalog busy' or state=='Offline' then
                            failures=(failures or 0)+1
                            if failures<3 then tasks.sleep(1) return end
                        end
                        last=photo
                    end
                    if not photo then last=nil end
                end)
                if not ok then last=pending tasks.sleep(1) end
            end
        end
        M.running=false
    end)
end

function M.toggle()
    prefs.paused = not prefs.paused
    if not prefs.paused then M.start() end
    dialogs.message('Film Dial',prefs.paused and 'Auto Read is paused.' or 'Auto Read is on. Select a photo in Library.', 'info')
end

function M.selected()
    if M.busy then return end
    M.busy=true
    tasks.startAsyncTask(function()
        local scope
        local ok, summary = tasks.pcall(function()
            local cat=app.activeCatalog()
            if not cat:getTargetPhoto() then return 'Select one or more Fujifilm X-T photos in Library first.' end
            local photos=cat:getTargetPhotos()
            scope=progress{title='Reading Fujifilm settings'}
            scope:setCancelable(true)
            local counts,lines={},{}
            for i,photo in ipairs(photos) do
                if scope:isCanceled() or M.stopped then break end
                local worked, state = tasks.pcall(readOne,cat,photo,true)
                if not worked then state='Catalog error' end
                counts[state]=(counts[state] or 0)+1
                scope:setPortionComplete(i,#photos)
                tasks.yield()
            end
            for state,n in pairs(counts) do lines[#lines+1]=state..'  '..n end
            table.sort(lines)
            if scope:isCanceled() then lines[#lines+1]='Canceled' end
            return table.concat(lines,'\n')
        end)
        M.busy=false
        if scope then scope:done() end
        if not M.stopped then
            dialogs.message('Film Dial',ok and summary or tostring(summary),ok and 'info' or 'warning')
        end
    end)
end
return M
