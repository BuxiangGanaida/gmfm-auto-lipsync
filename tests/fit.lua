-- Native easing reconstruction and pause boundaries on mapped speech.
function include(name) return dofile("gmfm_auto_lipsync/lua/"..name) end
math.Clamp=function(x,l,h) return math.max(l,math.min(h,x)) end
math.Round=function(x) return math.floor(x+.5) end
local plan=include("gmfm_lipsync/plan.lua")
local profile=include("gmfm_lipsync/profile.lua")
local fit=include("gmfm_lipsync/fit.lua")
local names={"mouth_a","mouth_i","mouth_o","mouth_u"}
local actor={
    GetFlexNum=function() return #names end,
    GetFlexName=function(_,i) return names[i+1] end,
    GetFlexBounds=function() return 0,1 end
}
local defaults=include('gmfm_lipsync/recipe.lua').defaults
local convert=assert(profile({},actor))
local curves={
    sine=function(u) return (1-math.cos(u*math.pi))*.5 end,
    linear=function(u) return u end,
    ease_in=function(u) return u*u end,
    ease_out=function(u) return 1-(1-u)^2 end
}
local function measure(p,fps)
    local a=assert(plan(p,fps))
    local rows={}
    for i=0,a.n do
        rows[i]=convert({a.bytes:byte(i*7+1,i*7+7)},defaults.gain/25500)
    end
    local kept=fit(rows,a.n,{})
    local left,count,worst,nonlinear=0,1,0,0
    assert(kept[0] and kept[a.n])
    for r=1,a.n do
        if kept[r] then
            local name=kept[left]
            assert(curves[name])
            for j=left+1,r-1 do
                local u=curves[name]((j-left)/(r-left))
                for id,x in pairs(rows[left]) do
                    local y=x+(rows[r][id]-x)*u
                    worst=math.max(worst,math.abs(y-rows[j][id]))
                end
            end
            if name~="linear" and r-left>1 then nonlinear=nonlinear+1 end
            left,count=r,count+1
        end
    end
    assert(worst<=7/255 and count<a.n+1 and nonlinear>0)
    print(("%s %d fps | %d/%d keys, max error %.4f"):format(p.mode,fps,count,a.n+1,worst))
end
for _,fps in ipairs({30,60}) do
    measure({mode="text",text="早上好，今天一起去公园吧！",smooth=defaults.smooth},fps)
    measure({mode="text",text="妈妈{0.3s}爸爸，Hello!" ,smooth=defaults.smooth},fps)
end
local y={}
for i=0,1800 do y[i]={[0]=(i>=21 and i<=63) and .7 or 0} end
local z=fit(y,1800,{[250]=true})
assert(z[20] and z[64] and z[250] and z[251])
for name,fn in pairs(curves) do
    for i=0,16 do y[i]={[0]=fn(i/16)} end
    assert(fit(y,16,{})[0]==name)
end
local settle=include("gmfm_lipsync/settle.lua")
for _,fps in ipairs({30,60}) do
    local raw={}
    for i=0,fps do raw[i]={i>0 and i<fps-3 and .9 or 0,0,0,0,0,0,0} end
    raw[12]={0,0,0,0,0,1,0}
    local cooked=settle(raw,fps,fps,defaults.smooth)
    assert(cooked[12][1]==0 and cooked[12][6]==1)
    assert(cooked[fps-4][1]<.37 and cooked[fps-3][1]==0 and cooked[fps][1]==0)
    assert(settle(raw,fps,fps,0)==raw)
end
