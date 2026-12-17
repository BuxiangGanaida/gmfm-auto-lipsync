-- LuaJIT from the repository root. Only file.Size and file.Read are simulated.
function include(name) return dofile("gmfm_auto_lipsync/lua/"..name) end
math.Clamp=function(n,a,b) return math.max(a,math.min(n,b)) end
math.Round=function(n) return math.floor(n+.5) end
local picker=include("gmfm_lipsync/audio_picker.lua")
local recipe=include("gmfm_lipsync/recipe.lua")
local plan=include("gmfm_lipsync/plan.lua")
assert(picker.path("录音.wav")=="data/speditor/sounds/录音.wav")
assert(picker.path("garrysmod\\sound\\custom\\clip.WAV")=="sound/custom/clip.WAV")
assert(picker.path(" data/demo.wav ")=="data/demo.wav")
for _,bad in ipairs({"../v.wav","/abs.wav","C:\\test.wav","sound/foo/../x.wav","garrysmod/data/..\\v.wav","foo/bar.wav","data/a.ogg","data/.wav","data/*.wav","data/x.wav\n"}) do
    assert(not picker.path(bad),bad)
end
local function le(n,len)
    local s=""
    for i=1,len do s=s..string.char(n%256) n=math.floor(n/256) end
    return s
end
local samples={}
for i=1,16000 do
    local s=i>3000 and i<13000 and math.sin(i*math.pi*.025)*14000 or 0
    samples[i]=le(math.floor(s),2)
end
local pcm=table.concat(samples)
local wave="RIFF"..le(#pcm+36,4).."WAVEfmt "..le(16,4)..le(1,2)..le(1,2)..le(16000,4)..le(32000,4)..le(2,2)..le(16,2).."data"..le(#pcm,4)..pcm

file={Size=function(path,realm) assert(realm=="GAME") return path=="data/missing.wav" and -1 or #wave end,
    Read=function(path,realm) assert(realm=="GAME") return wave end}
for _,fps in ipairs({30,60}) do
    for _,mode in ipairs({"audio","combined"}) do
        for _,path in ipairs({"data/speditor/sounds/录音.wav","sound/voice/test.wav"}) do
            local p=assert(recipe.clean({clip={path=path,manual=true,f=3},first=3,mode=mode,text="你好"}))
            p=assert(recipe.clean(p))
            assert(p.clip.manual==true and p.clip.path==path and p.clip.f==3)
            local a=assert(plan(p,fps,true))
            local b=assert(plan(p,fps))
            assert(a.n==fps and b.n==fps and b.first==3 and #b.bytes==7*(fps+1))
        end
    end
end
local old=recipe.clean({mode="audio",clip={path="data/v.wav",f=1,cin=.2,cout=.2,pitch=100}})
assert(not old.clip.manual and assert(plan(old,30,true)).n==18)
local p,err=plan({mode="audio",clip={path="data/missing.wav"}},30,true)
assert(not p and err=="wav")
print("audio picker: paths, recipe, audio + combined 30/60, timeline trims, missing source OK")
-- Isolated VGUI doubles exercise both selection branches without a game process.
function Color() return {} end
local all={}
local methods={SetText=function(self,s) self.text=s end,GetValue=function(self) return self.text end,
    Close=function(self) self.closed=true end,Remove=function(self) self.closed=true end,
    SetBaseFolder=function(self,x) self.root=x end}
vgui={Create=function(kind)
    local el=setmetatable({kind=kind,closed=false},{__index=function(_,k) return methods[k] or function() end end})
    all[#all+1]=el
    return el
end}
local function find(name)
    for _,el in ipairs(all) do if not el.closed and (el.kind==name or el.text==name) then return el end end
    error(name)
end
function ScrW() return 1320 end
function ScrH() return 720 end
function IsValid(el) return type(el)=="table" and not el.closed end
file.IsDir=function() return true end
local api={plan=plan,L=function(zh,en) return en end,message=function(s) return s end}
local sa={fps=30,frames=180,sounds={}}
function sa.AddSound(path,opts)
    assert(opts.uid==0 and not opts.voice)
    local clip={f=opts.f,path=path,id=#sa.sounds+1}
    sa.sounds[clip.id]=clip
    return clip
end
local selected
local function open()
    all={}
    selected=nil
    return picker.open({},api,sa,nil,25,function() end,function(v) selected=v end)
end
local w=open()
assert(find("DFileBrowser").root=="data/speditor/sounds")
find("Game sounds").DoClick()
assert(find("DFileBrowser").root=="sound")
find("All data folders").DoClick()
assert(find("DFileBrowser").root=="data")
find("DFileBrowser").OnDoubleClick(nil,"data/test.wav")
assert(w.closed and selected.manual and #sa.sounds==0)
w=open()
find("DTextEntry"):SetText("line.wav")
find("Add to timeline and use  ·  25 f").DoClick()
assert(w.closed and selected.path=="data/speditor/sounds/line.wav" and selected.f==25 and #sa.sounds==1)
w=open()
find("DTextEntry"):SetText("line.wav")
find("Add to timeline and use  ·  25 f").DoClick()
assert(not w.closed and not selected and #sa.sounds==1)
print("mock browser: three roots, manual, add and duplicate guard OK")
