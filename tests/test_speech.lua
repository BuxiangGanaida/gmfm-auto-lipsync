-- Run with Lua 5.1 in the directory containing mandarin.lua and speech.lua,
-- or pass that directory as the first argument to this test.
local path=(arg and arg[1] and arg[1].."/") or "gmfm_auto_lipsync/lua/gmfm_lipsync/"
local base=dofile(path.."mandarin.lua")
local build=dofile(path.."speech.lua")
local auto,en,py=build(base,"auto"),build(base,"en"),build(base,"pinyin")
local function flatten(tokens)
    local result={}
    for _,t in ipairs(tokens) do
        result[#result+1]=t.en or t.py or "_"
    end
    return table.concat(result," ")
end
local function check(engine,line,expected)
    local parsed=assert(engine.parse(line))
    local actual=flatten(parsed)
    assert(expected==actual,line.." => "..actual.." expected "..expected)
    assert(engine.duration(parsed)>0)
    return parsed
end
check(auto,"你好，Hello world!", "ni hao _ hE lG wRld _")
check(auto,"重庆银行，music 音乐","chong qing yin hang _ mU zIk yin yue")
check(auto,"Nǐ hǎo, wo ai ni","ni hao _ wo ai ni")
check(auto,"ni3hao3 shi4jie4","ni hao shi jie")
check(auto,"I love you.", "Y lXv yU _")
check(auto,"AI和CPU", "D Y he sI pI yU")
check(auto,"It's OK, don't go!", "Its G kD _ dGnt gG _")
check(auto,"你好I'm ready","ni hao Ym rE dI")
check(auto,"Mike: OpenAI", "mYk _ G pXn D Y")
check(auto,"I love you, ni hao","Y lXv yU _ ni hao")
check(en,"one two 3 你好","wXn tU sI ni hao")
check(en,"you:", "yU _")
check(py,"you ai ni","you ai ni")
check(auto,"xi'an lǜe nǚ","xi an lve nv")
assert(not py.parse("hello world"))
for _,bad in ipairs({"", "   ", "???", "\255", "hello{0.5s}", "｛x2:你好｝","hello\1world"}) do
    assert(not auto.parse(bad),bad)
end
local cn="重庆银行行长重新播放音乐，快乐长大。"
local original=assert(base.parse(cn))
local mixed=check(auto,cn,flatten(original))
local ref=assert(base.frames(original,30,96,.65))
local rows=assert(auto.frames(mixed,30,96,.65))
for i=0,96 do for j=1,7 do assert(ref[i][j]==rows[i][j]) end end
local tokens=assert(auto.parse("Mom, five!"))
local spans={{first=3,last=15},{first=21,last=33}}
local t=assert(auto.frames(tokens,30,36,.2,spans))
assert(t[4][6]>.7 and t[22][7]>.7)
assert(t[15][6]>.7 and t[33][7]>.7)
for i=16,20 do for j=1,7 do assert(t[i][j]==0) end end
assert(not auto.frames(tokens,30,36,.2,{}))
for _,rate in ipairs({12,30,60}) do
    for _,smooth in ipairs({0,.5,1}) do
        local line=assert(auto.parse("Hello, 大家好! Supercalifragilistic, quizzical..."))
        local n=rate*4
        local curve=assert(auto.frames(line,rate,n,smooth))
        for i=0,n do
            assert(#curve[i]==7)
            for j=1,7 do
                local v=curve[i][j]
                assert(v>=0 and v<=1)
                if i==0 or i==n then assert(v==0) end
            end
        end
    end
end
print("PASS speech: English, Han, pinyin, controls, aligned consonants, pauses and bounded curves.")

