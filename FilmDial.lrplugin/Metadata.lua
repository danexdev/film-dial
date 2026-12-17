local fields = {}
local function add(id, title, indexed)
    fields[#fields+1] = {
        id = id, title = title, dataType = 'string', version = 1,
        readOnly = true, searchable = indexed or false, browsable = indexed or false,
    }
end
add('simulation', 'Film Simulation', true)
add('range', 'Dynamic Range', true)
add('grain', 'Grain Effect', true)
add('chrome', 'Color Chrome', true)
add('blue', 'Chrome FX Blue', true)
add('balance', 'White Balance', true)
add('shift', 'WB Shift', true)
add('highlights', 'Highlight Tone')
add('shadows', 'Shadow Tone')
add('color', 'Color')
add('sharpness', 'Sharpness')
add('noise', 'High ISO NR')
add('clarity', 'Clarity')
add('source', 'Camera Data')
add('loupeHeading', 'Loupe Heading')
fields[#fields+1] = { id='stamp', version=1, dataType='string' }
return { schemaVersion = 2, metadataFieldsForPhotos = fields }
