-- Run from repository root. Verify safety after packing the seven controls.
math.Clamp=function(x,lo,hi) return math.min(hi,math.max(lo,x)) end
math.Round=function(x) return math.floor(x+.5) end
include=function(name) return dofile('gmfm_auto_lipsync/lua/'..name) end
local plan=include('gmfm_lipsync/plan.lua')
for _,fps in ipairs{24,30,60,120} do
    local function render(chunk)
        return assert(plan({text='我说，'..chunk..'{0.3s}好的',mode='text',smooth=.48},fps))
    end
    local base=render('别碰面包')
    for _,style in ipairs{'soft','strong'} do
        local res=render('{'..style..':别碰面包}')
        assert(res.n==base.n)
        local hits=0
        for f=0,res.n do
            for j=1,7 do
                local i=f*7+j
                local a,b=res.bytes:byte(i),base.bytes:byte(i)
                if j>=6 or f==0 or f==res.n then assert(a==b) end
                if a~=b then
                    assert((a<b)==(style=='soft'))
                    hits=hits+1
                end
            end
        end
        assert(hits>0)
    end
end
print('OK contact channels, intensity direction and length')