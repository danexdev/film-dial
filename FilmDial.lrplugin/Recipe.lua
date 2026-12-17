-- Only named EXIF and Fujifilm MakerNote fields. No file paths in the output.
local M = {}
M.tags = {
    'FileType', 'EXIF:Model', 'FujiFilm:FilmMode#', 'FujiFilm:Saturation#',
    'FujiFilm:DevelopmentDynamicRange#', 'FujiFilm:AutoDynamicRange#',
    'FujiFilm:DynamicRangeSetting', 'FujiFilm:GrainEffectRoughness',
    'FujiFilm:GrainEffectSize', 'FujiFilm:ColorChromeEffect', 'FujiFilm:ColorChromeFXBlue',
    'FujiFilm:WhiteBalance', 'FujiFilm:ColorTemperature', 'FujiFilm:WhiteBalanceFineTune#',
    'FujiFilm:HighlightTone', 'FujiFilm:ShadowTone', 'FujiFilm:Saturation',
    'FujiFilm:Sharpness', 'FujiFilm:NoiseReduction', 'FujiFilm:Clarity',
}
-- Camera names include X-T30 II, X-T30 III and the X-T1 IR.
function M.camera(model)
    if type(model)~='string' then return end
    local name=model:upper():gsub('^%s+',''):gsub('^FUJIFILM%s+',''):gsub('%s+$','')
    local body, suffix=name:match('^(X%-T%d+)(.*)$')
    if body and (suffix=='' or suffix:match('^%s+I+$') or suffix==' IR') then
        return name
    end
end
local film = {
    [0]='Provia', [0x120]='Astia', [0x200]='Velvia', [0x400]='Velvia',
    [0x500]='Pro Neg. Std', [0x501]='Pro Neg. Hi', [0x600]='Classic Chrome',
    [0x700]='Eterna', [0x800]='Classic Neg.', [0x900]='Eterna Bleach Bypass',
    [0xa00]='Nostalgic Neg.', [0xb00]='Reala Ace', [0xc00]='Forte Chrome',
}
-- Monochrome modes are encoded in Saturation, sometimes alongside FilmMode=0.
local mono = {
    [0x300]='Monochrome', [0x301]='Monochrome + R', [0x302]='Monochrome + Ye',
    [0x303]='Monochrome + G', [0x310]='Sepia',
    [0x500]='Acros', [0x501]='Acros + R', [0x502]='Acros + Ye', [0x503]='Acros + G',
}
local function signed(n)
    if n > 0 then return '+'..tostring(n) end
    return tostring(n)
end
local function number(s)
    local n = s and tonumber(s:match('^([%+%-]?%d+%.?%d*)'))
    if n then return signed(n) end
end
local function wb(s)
    if not s then return end
    local r,b = s:match('^([%+%-]?%d+)%s+([%+%-]?%d+)$')
    if not r then return end
    r,b=tonumber(r),tonumber(b)
    -- Modern bodies use increments of 20. Do not invent fractional camera settings.
    if r%20==0 and b%20==0 then
        return 'R '..signed(r/20)..'   B '..signed(b/20)
    end
    return 'Raw R '..signed(r)..'   B '..signed(b)
end
function M.parse(text)
    local t, count = {}, 0
    local line = text:match('^([^\r\n]+)[\r\n]*$')
    if not line then return nil, 'Invalid ExifTool response' end
    for v in (line..'\t'):gmatch('([^\t]*)\t') do
        count = count+1
        if v ~= '-' and v ~= '' then t[count] = v end
    end
    if count ~= #M.tags then return nil, 'Unexpected number of fields' end
    local model = M.camera(t[2])
    if (t[1]~='JPEG' and t[1]~='RAF') or not model then return nil,'Skipped' end
    local bw = mono[tonumber(t[4])]
    local sim = bw or film[tonumber(t[3])]
    local dr = tonumber(t[5]) or tonumber(t[6])
    local range = dr and dr>0 and ('DR'..dr) or t[7]
    if range and t[7]=='Auto' and dr and dr>0 then range = range..' (Auto)' end
    local grain = t[8]
    if grain and grain~='Off' and t[9] and t[9]~='Off' and not grain:find('/') then
        grain = grain..' / '..t[9]
    end
    local balance = t[12]
    if balance=='Kelvin' and t[13] then balance = t[13]..' K' end
    local data = {
        simulation=sim, range=range, grain=grain, chrome=t[10], blue=t[11],
        balance=balance, shift=wb(t[14]), highlights=number(t[15]), shadows=number(t[16]),
        sharpness=number(t[18]), noise=number(t[19]), clarity=number(t[20]),
        source=model..'  /  '..t[1],
    }
    if not bw then data.color=number(t[17]) end
    if not sim then
        data.source = t[3] and ('Unknown film mode '..t[3]) or 'No simulation tag'
    end
    return data
end
return M
