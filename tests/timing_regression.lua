-- Run from the repository root with Lua 5.1 or LuaJIT.
local base = "gmfm_auto_lipsync/lua/gmfm_lipsync/"
local time = dofile(base.."timing.lua")
local engine = dofile(base.."speech.lua")(dofile(base.."mandarin.lua"),"auto")
local draw, spans, tokens = engine.frames
engine.frames = function(t, fps, n, smooth, s)
    spans, tokens = s, t
    return draw(t, fps, n, smooth, s)
end
local function render(text, fps, speed, pause, duration)
    local rows, n = time.render(engine,text,fps,duration or 0,speed or 1,.5,pause)
    assert(rows,n)
    assert(rows[0] and #rows==n)
    return rows,n
end
local standard = "{x1.5:等一下}，好{+0.3}{0.5s}{2s:我们一起走吧}"
local wide = "｛Ｘ１．５：等一下｝，好｛＋０．３｝｛０．５Ｓ｝｛２Ｓ：我们一起走吧｝"
assert(time.normalize("﹛１ｓ﹜︷０．５Ｓ︸")=="{1s}{0.5S}")
for _,fps in ipairs({24,25,30,50,60}) do
    local a,n = render(standard,fps)
    local b,m = render(wide,fps)
    assert(m==n)
    for k=0,n do
        for c=1,7 do assert(a[k][c]==b[k][c]) end
    end
    render("{x1.5:ni hao} ma{+0.3}{0.5s}{2s:wan an}",fps)
    render("{x2:啊}",fps,2,.25)
    for _,scale in ipairs({.25,1,3}) do
        local r,last = render("{1s:妈}，｛０．５秒｝。{1s:爸}",fps,2,scale)
        local gap = math.floor(fps*.5+.5)
        assert(last==2*fps+gap and spans[2].first==fps+gap)
        for k=fps,fps+gap-1 do
            for c=1,7 do assert(r[k][c]==0) end
        end
    end
end
render("重{×1.5:庆}银{1s:行} Hello 世界",30)
assert(tokens[1].py=="chong" and tokens[4].py=="hang")
assert(spans[1].last==spans[2].first and spans[3].last==spans[4].first)
local english = false
for _,token in ipairs(tokens) do if token.en then english=true end end
assert(english)
render("Hello {x1.5:123}",30)
assert(tokens[#tokens].en)
local guard = {parse=function() error("Invalid control syntax reached pronunciation") end}
for _,bad in ipairs({"你｝","你｛１s","{x1.5:你｛1s:好｝}","你{0.1.2s}","{x2}","{x2.1:你}"}) do
    local r,zh = time.render(guard,bad,30,0,1,.5,1)
    local s,en = time.render(guard,bad,30,0,1,.5,1,"en")
    assert(not r and not s and zh:find("标记") and en:find("Timing tag"))
end
assert(not time.render(engine,"{.02s:两个字}",30,0,1,.5))
assert(not time.render(engine,"{2s:好}",30,3,1,.5))
assert(not time.render(engine,"好{+0.3}{+0.2}",30,0,1,.5))
print("OK | timing markers, mixed speech, exact pauses and localized errors")
