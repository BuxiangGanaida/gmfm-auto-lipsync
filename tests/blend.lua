-- Run in a fresh Lua 5.1 or LuaJIT process from the repository root.
-- Exercise the real client draw hooks using stand-in entities and no game state.
local target="gmfm_auto_lipsync/lua/gmfm_lipsync/draw.lua"
local hooks,cv={},{}
hook={}
function hook.GetTable() return hooks end
function hook.Add(event,name,fn)
    hooks[event]=hooks[event] or {}
    hooks[event][name]=fn
end
function CreateClientConVar(name,default,save,share)
    assert(save and not share)
    cv[name]=cv[name] or {
        value=default,
        GetString=function(self) return tostring(self.value) end,
        GetFloat=function(self) return tonumber(self.value) end
    }
    return cv[name]
end
function IsValid(ent) return ent and not ent.removed end
function math.Clamp(x,lo,hi) return math.max(lo,math.min(x,hi)) end
local bounds={{0,1},{-1,1},{-2,1},{0,1}}
local function entity(values)
    local m={v=values,model="mock"}
    function m:GetFlexWeight(i) return self.v[i+1] end
    function m:SetFlexWeight(i,val) assert(val>=0 and val<=1) self.v[i+1]=val end
    function m:GetFlexBounds(i) return unpack(bounds[i+1]) end
    function m:GetModel() return self.model end
    function m:GetFlexName(i) return tostring(i) end
    function m:GetFlexNum() return #self.v end
    function m:GetNoDraw() return self.hidden end
    function m:SetNoDraw(v) self.hidden=v end
    function m:GetNW2Bool() return self.actor~=nil end
    function m:GetNW2String() return self.mask or "0,1,2" end
    function m:GetNW2Entity() return self.actor end
    return m
end
local actor=entity({.3,.75,.5,.44})
local proxy=entity({.72,.5,2/3,.55})
proxy.actor=actor
local objects={actor,proxy}
local sa={frame=1,tlFlags={},tracks={[12]={{f=1},{f=2},{f=10},{f=11}}}}
function sa.UID() return 2 end
function sa.FaceTrack(n) return n+10 end
function sa.TlFlag(n,key) return sa.tlFlags[n] and sa.tlFlags[n][key] end
SPeditor={Client={active=true,Objects=function() return objects end}}
function SPeditor.Component() return {SA=sa} end
function SPeditor.FlexGet(ent,i)
    local lo,hi=ent:GetFlexBounds(i)
    return lo+ent:GetFlexWeight(i)*(hi-lo)
end
local function pre() hooks.PreRender.gmfm_lipsync_overlay() end
local function restore() hooks.Think.gmfm_lipsync_restore_weights() end
local function equal(a,b) assert(math.abs(a-b)<1e-9,tostring(a).." / "..tostring(b)) end
dofile(target)
local mode=cv.gmfm_lipsync_blend
local weight=cv.gmfm_lipsync_weight
assert(mode.value=="replace" and weight:GetFloat()==65)
pre()
equal(actor.v[1],.72) equal(actor.v[4],.44)
assert(proxy.hidden)
mode.value="mix"
pre()
equal(actor.v[1],.573)
weight.value=0 pre() equal(actor.v[1],.30)
weight.value=100 pre() equal(actor.v[1],.72)
mode.value="add"
for n=1,360 do
    pre()
    equal(actor.v[1],1)
    equal(actor.v[2],.75)
    equal(actor.v[3],.5)
    equal(actor.v[4],.44)
end
local preview=dofile(target) -- auto refresh before the usual restoration hook
equal(actor.v[1],.3)
pre()
actor.v[1]=.06 -- a network update must survive the restore
restore() equal(actor.v[1],.06)
proxy.v={.27,0,0,.9}
pre() equal(actor.v[1],.33) equal(actor.v[2],.25) equal(actor.v[3],0)
mode.value="replace"
sa.frame=1.5 pre() equal(actor.v[1],.27)
sa.frame=0 pre() equal(actor.v[1],.06)
sa.frame=11.5 pre() equal(actor.v[1],.06)
sa.frame=5 proxy.v={0,.5,2/3,.4} pre() equal(actor.v[1],.06)
sa.frame=2 pre() equal(actor.v[1],0)
sa.tlFlags[2]={mute=true} pre() equal(actor.v[1],.06)
sa.tlFlags={[3]={solo=true}} pre() equal(actor.v[1],.06)
sa.tlFlags[2]={solo=true} pre() equal(actor.v[1],0)
sa.tlFlags={}
local keys=sa.tracks[12]
sa.tracks[12]=nil pre() equal(actor.v[1],.06)
sa.tracks[12]=keys
SPeditor.Client.active=false pre() equal(actor.v[1],.06)
sa.rendering=true pre() equal(actor.v[1],0)
sa.rendering=false SPeditor.Client.active=true
mode.value="add"
proxy.v[1]=.33
proxy.mask="0,0,0,99"
objects={actor,proxy,proxy}
pre() equal(actor.v[1],.39)
restore() equal(actor.v[1],.06)
proxy.mask=nil
objects={actor,proxy}
math.randomseed(31)
for _,name in ipairs({"replace","mix","add","unknown"}) do
    mode.value=name
    for k=1,500 do
        local w=math.random(0,100)
        weight.value=w
        local original={}
        for i=1,4 do
            actor.v[i],proxy.v[i]=math.random(), math.random()
            original[i]=actor.v[i]
        end
        pre()
        for i=1,3 do
            local lo,hi=unpack(bounds[i])
            local base,lip=lo+original[i]*(hi-lo),SPeditor.FlexGet(proxy,i-1)
            local expected=lip
            if name=="add" then expected=math.Clamp(base+lip,lo,hi) end
            if name=="mix" then expected=base*(1-w/100)+lip*w/100 end
            equal(SPeditor.FlexGet(actor,i-1),expected)
        end
        equal(actor.v[4],original[4])
        restore()
        for i,v in ipairs(original) do equal(actor.v[i],v) end
    end
end
print("PASS | 2000 sampled poses, 360 consecutive draws, signed sliders, idle gaps, mute, solo, network writes, reload")

-- A local preview takes priority over playback only while paused.
local clock=1
function RealTime() return clock end
local pop={IsVisible=function() return true end}
local values={[0]=.22,[1]=.75,[2]=-.5}
local before=actor.v[1]
preview(pop,actor,values)
pre()
equal(actor.v[1],.22)
equal(SPeditor.FlexGet(actor,1),.75)
equal(SPeditor.FlexGet(actor,2),-.5)
restore()
equal(actor.v[1],before)
clock=4
mode.value="replace"
pre() equal(actor.v[1],proxy.v[1]) restore()
preview(pop,actor,values)
sa.rendering=true
pre() equal(actor.v[1],proxy.v[1]) restore()
sa.rendering=false
preview(pop,actor,values)
pop.removed=true
pre() equal(actor.v[1],proxy.v[1]) restore()
print("PASS | preview, signed controls, timeout, panel close and render guard")
