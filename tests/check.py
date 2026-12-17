"""Offline smoke tests. Synthetic EXIF containers have no user image or pixel data."""
import os, struct, tempfile, subprocess
from pathlib import Path
from lupa.lua51 import LuaRuntime

exiftool=next(p for p in ['/opt/homebrew/bin/exiftool','/usr/local/bin/exiftool'] if Path(p).is_file())
root=Path(__file__).resolve().parents[1]
os.chdir(root/'FilmDial.lrplugin')
def data(sim=0x600,sat=128,raw=False,model=b'X-T50'):
    def short(tag,v):
        return struct.pack('<HHIHxx',tag,3,1,v)
    def long(tag,v):
        return struct.pack('<HHIi',tag,9,1,v)
    def ptr(tag,kind,n,off):
        return struct.pack('<HHII',tag,kind,n,off)
    def directory(entries):
        return struct.pack('<H',len(entries))+b''.join(entries)+bytes(4)
    tags=[short(0x1001,130),short(0x1002,0),short(0x1003,sat),ptr(0x100a,9,2,0),
          short(0x100e,0x2e0),long(0x100f,2000),long(0x1040,-24),long(0x1041,16),
          long(0x1047,32),long(0x1048,64),short(0x104c,16),long(0x104e,32),short(0x1402,1),short(0x1403,400)]
    if sim!=None: tags.insert(-2,short(0x1401,sim))
    tags[3]=ptr(0x100a,9,2,12+len(directory(tags)))
    maker=b'FUJIFILM'+struct.pack('<I',12)+directory(tags)+struct.pack('<ii',40,-80)
    make=b'FUJIFILM\0'; model+=b'\0'
    offset=8+6+3*12
    exif=offset+len(make)+len(model)
    ifd=directory([ptr(271,2,len(make),offset),ptr(272,2,len(model),offset+len(make)),ptr(0x8769,4,1,exif)])
    exifdir=directory([ptr(0x927c,7,len(maker),exif+18)])
    segment=b'Exif\0\0II*\0\x08\0\0\0'+ifd+make+model+exifdir+maker
    jpg=b'\xff\xd8\xff\xe1'+struct.pack('>H',len(segment)+2)+segment+b'\xff\xd9'
    if raw:
        hdr=bytearray(148)
        hdr[:16]=b'FUJIFILMCCD-RAW '
        hdr[16:20]=b'0201'
        hdr[28:28+len(model)]=model
        hdr[84:92]=struct.pack('>II',len(hdr),len(jpg))
        return bytes(hdr)+jpg
    return jpg
lua=LuaRuntime()
lua.execute("package.path='./?.lua;'..package.path")
for f in Path('.').glob('*.lua'):
    lua.execute('assert(loadfile(...))',str(f))
info=lua.eval("require 'Info'")
schema=lua.eval("require 'Metadata'")
tagset=lua.eval("require 'Tagset'")
fields={f.id for f in schema.metadataFieldsForPhotos.values()}
assert len(fields)==16 and schema.schemaVersion==2
assert {s.split('.')[-1] for s in tagset['items'].values() if s.startswith(info.LrToolkitIdentifier+'.')}==fields-{'stamp','loupeHeading'}
recipe=lua.eval("require 'Recipe'")
with tempfile.TemporaryDirectory(prefix="Exif test ") as tmp:
    lua.globals().tmp=tmp
    lua.execute("""
    _PLUGIN={}
    calls=0
    local prefs={}
    allowed=true
    local tasks={pcall=pcall,execute=function(cmd) calls=calls+1 return os.execute(cmd) end,
        startAsyncTask=function(fn) fn() end, yield=function() end}
    local files={
        exists=function(s) local f=io.open(s,'rb') if f then f:close() return 'file' end end,
        delete=function(s) assert(os.remove(s)) end,
        readFile=function(s) local f=assert(io.open(s,'r')) local t=f:read('*a') f:close() return t end,
        fileAttributes=function(s) return {fileSize=2048,fileModificationDate=100} end}
    local mods={LrTasks=tasks,LrPathUtils={child=function(a,b) return a..'/'..b end,getStandardFilePath=function() return tmp end},
      LrUUID={generateUUID=function() return 'test' end},LrFileUtils=files,
      LrApplication={activeCatalog=function() return catalog end},
      LrPrefs={prefsForPlugin=function() return prefs end},
      LrDialogs={confirm=function() return allowed and 'ok' or 'cancel' end,message=function(_,msg) lastMessage=msg end},
      LrProgressScope=function() return {setCancelable=function() end, isCanceled=function() return false end, setPortionComplete=function() end, done=function() end} end}
    function import(s) return assert(mods[s],s) end
    function simulate(path)
        local photo={values={},getRawMetadata=function() return path end, getFormattedMetadata=function() return 'X-T50' end,
            getPropertyForPlugin=function(p,_,k) return p.values[k] end,
            setPropertyForPlugin=function(p,plugin,k,v) assert(plugin==_PLUGIN) p.values[k]=v end}
        catalog={getTargetPhoto=function() return photo end,getTargetPhotos=function() return {photo} end,
           withPrivateWriteAccessDo=function(_,fn) fn() return 'executed' end}
        local engine=require 'Engine'
        local i=0
        tasks.sleep=function() i=i+1 if i>3 then engine.stopped=true end end
        local before=calls
        engine.start()
        assert(photo.values.simulation=='Classic Chrome', 'auto scan failed')
        local loupe=require 'Loupe'
        assert(not photo.values.loupeHeading and not loupe.enabled())
        prefs.loupeEnabled=true
        i=0
        engine.start()
        assert(photo.values.loupeHeading=='Classic Chrome  ·  '..path:match('([^/]+)$'))
        assert(calls==before+1, 'cached photo was scanned twice')
        engine.stopped=false
        engine.selected()
        assert(lastMessage=='Read  1',lastMessage)
        assert(photo.values.simulation=='Classic Chrome')
        local oldpath=path
        path='/offline/Example 02.RAF'
        photo.values={}
        photo.getFormattedMetadata=function() return 'Other Camera' end
        local n=calls
        i=0
        engine.start()
        assert(calls==n and photo.values.loupeHeading=='Example 02.RAF')
        assert(not photo.values.simulation)
        photo.getFormattedMetadata=function() return 'X-T50' end
        photo.values={simulation='Reala Ace'}
        i=0
        engine.start()
        assert(photo.values.loupeHeading=='Reala Ace  ·  Example 02.RAF')
        photo.values={}
        path=oldpath
        i=0
        engine.start()
        assert(photo.values.loupeHeading=='Classic Chrome  ·  '..path:match('([^/]+)$'))
        assert(loupe.text('/abc/File.JPG',nil)=='File.JPG')
        assert(loupe.text('/abc/File.JPG','')=='File.JPG')
        assert(loupe.text('/abc/Renamed.JPG','Provia')=='Provia  ·  Renamed.JPG')
        engine.toggle()
        assert(prefs.paused)
        require('Engine').stopped=true
    end
    """)
    # Simulate the macOS preferences command. Never access a user's Lightroom settings.
    lua.globals().formatter=info.LrToolkitIdentifier+'.loupeHeading'
    lua.execute('''
    local loupe=require 'Loupe'
    local tasks=import 'LrTasks'
    local execute=tasks.execute
    local previous='com.adobe.copynameOrFilename'
    local current=previous
    local deny=false
    local count=0
    tasks.execute=function(cmd)
        assert(cmd:find('AgLibrary_loupeInfo2Text1_v4',1,true))
        if cmd:find('defaults read',1,true) then
            local file=assert(io.open(tmp..'/film-dial-test.txt','w'))
            file:write(current)
            file:close()
            return 0
        end
        assert(cmd:find('defaults write',1,true))
        if deny then return 1 end
        current=assert(cmd:match("%-string '([%w%._%-]+)'$"))
        count=count+1
        return 0
    end
    allowed=false
    loupe.menu()
    assert(count==0 and current==previous)
    allowed=true
    deny=true
    loupe.menu()
    assert(count==0 and not loupe.enabled())
    deny=false
    loupe.menu()
    assert(count==1 and current==formatter and loupe.enabled(),lastMessage)
    loupe.menu()
    assert(count==2 and current==previous and not loupe.enabled(),lastMessage)
    current='invalid value'
    loupe.menu()
    assert(count==2 and not loupe.enabled())
    tasks.execute=execute
    ''')
    reader=lua.eval("require 'Reader'")
    for ext,mode,sat,expected in [('jpg',0x600,128,'Classic Chrome'),('RAF',0xb00,0,'Reala Ace'),('JPEG',0,0x501,'Acros + R'),('raf',None,0x310,'Sepia'),('jpg',0,0,'Provia'),('jpg',None,0,None)]:
        path=Path(tmp)/("A photo's $(echo hello)."+ext)
        content=data(mode,sat,ext.lower()=='raf')
        path.write_bytes(content)
        command=[exiftool,'-config','','-T']+['-'+tag for tag in recipe.tags.values()]+[str(path)]
        raw=subprocess.check_output(command,text=True)
        print(ext,expected,raw.strip())
        out=reader.read(str(path))
        assert not isinstance(out,tuple),out
        assert out.simulation==expected,(out.simulation,expected)
        assert out.grain=='Weak / Small' and out.shift=='R +2   B -4' and out.range=='DR400'
        assert out.highlights=='-1' and out.shadows=='+1.5' and out.sharpness=='-1' and out.noise=='-4'
        if expected=='Classic Chrome':
            lua.globals().simulate(str(path))
        if sat>=0x500: assert out.color is None
        assert path.read_bytes()==content
    assert not list(Path(tmp).glob('*.txt'))
    assert reader.read('relative.raf')[0] is None
    names = {0:'Provia', 0x120:'Astia', 0x200:'Velvia', 0x500:'Pro Neg. Std', 0x501:'Pro Neg. Hi',
        0x600:'Classic Chrome', 0x700:'Eterna', 0x800:'Classic Neg.', 0x900:'Eterna Bleach Bypass',
        0xa00:'Nostalgic Neg.', 0xb00:'Reala Ace'}
    mono = {0x300:'Monochrome',0x301:'Monochrome + R',0x302:'Monochrome + Ye',0x303:'Monochrome + G',
        0x310:'Sepia',0x500:'Acros',0x501:'Acros + R',0x502:'Acros + Ye',0x503:'Acros + G'}
    for raw in (False,True):
        f=Path(tmp)/('fixture.RAF' if raw else 'fixture.JPG')
        for mode,sat,name in [(m,0,n) for m,n in names.items()]+[(0,s,n) for s,n in mono.items()]:
            contents=data(mode,sat,raw)
            f.write_bytes(contents)
            result=reader.read(str(f))
            assert result.simulation==name,(raw,mode,sat,name,result.simulation)
            assert f.read_bytes()==contents
        f.write_bytes(data(raw=raw,model=b'X-S20'))
        assert reader.read(str(f))[0] is None
        f.write_bytes(data(0xf00,0,raw))
        assert reader.read(str(f)).simulation is None
        for body in (b'X-T1',b'X-T1 IR',b'X-T2',b'X-T5',b'X-T6',b'X-T10',b'X-T30 II',b'X-T30 III',b'X-T100',b'X-T200'):
            f.write_bytes(data(raw=raw,model=body))
            check=reader.read(str(f))
            assert check.simulation=='Classic Chrome' and check.source.startswith(body.decode()+'  /')
    assert not list(Path(tmp).glob('*.txt'))
    print('All checks passed. Verified 20 simulations in each of two containers.')
