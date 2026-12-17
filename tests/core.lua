-- Run with Lua 5.1 or LuaJIT from the repository root.
local base="gmfm_auto_lipsync/lua/"
local function load(name) return dofile(base.."gmfm_lipsync/"..name..".lua") end
for _,name in ipairs({"server","client","panel","scenes","speech","recipe","profile","layer","mandarin","acoustics","timing","plan","notices"}) do
    assert(loadfile(base.."gmfm_lipsync/"..name..".lua"))
end
assert(loadfile(base.."autorun/gmfm_auto_lipsync.lua"))
local engine, time, audio, layer = load("mandarin"),load("timing"),load("acoustics"),load("layer")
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
assert(audio.duration(wave)==1 and not audio.duration("bad data"))
for _,fps in ipairs({24,25,30,50,60}) do
    local rows,n=time.render(engine,"{x1.5:你好}{0.5s}好{+0.3}{2s:晚安}",fps,5,1,.3)
    assert(rows,n)
    assert(n==fps*5 and #rows==n and rows[0])
    local d=assert(audio.analyze(wave,0,1,fps,fps,.4))
    assert(d.activity[0]<.05 and d.activity[math.floor(fps*.5)]>.5)
    local tokens=assert(engine.parse("好"))
    local spans=assert(audio.align(d,tokens))
    local result=assert(engine.frames(tokens,fps,fps,.3,spans))
    assert(result[0][1]==0 and result[fps][1]==0)
end
local a,n=time.render(engine,"妈妈，爸爸。",30,0,1,.4,.5)
local b,m=time.render(engine,"妈妈，爸爸。",30,0,1,.4,2)
assert(a and b and m>n)
local c,x=time.render(engine,"妈{0.5s}爸",30,0,1,.4,.25)
local d,y=time.render(engine,"妈{0.5s}爸",30,0,1,.4,3)
assert(c and d and x==y)
local function face(v)
    return {st={flex={[1]=.7,[4]=v},only={f1=true,f4=true}}}
end
local tr={keys={[20]=face(.6)},order={20}}
local rec={first=20,last=20,written={[20]=face(.6)},base={[20]={st={flex={[1]=.4},only={f1=true}}}}}
assert(not layer.merge(tr.keys[20].st,{[4]=.1},false))
assert(layer.lift(tr,rec,{[4]=0}))
assert(tr.keys[20].st.flex[1]==.7 and not tr.keys[20].st.only.f4)
assert(layer.merge(tr.keys[20].st,{[4]=.8},false))
assert(not layer.lift(tr,rec,{[4]=0}))
print("OK | timing, audio, alignment, local edit and conflict protection")
