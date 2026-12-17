-- Only these fields can travel with a local scene. No sample data or absolute paths.
local R={}
-- Default for new drafts only. Historical clips keep their own settings.
R.defaults={gain=45,smooth=.48,speed=1,pause=1,speech="auto",seconds=0,pauseSeconds=.1}
local function number(value,default,lo,hi)
    local n=tonumber(value)
    if not n or n~=n then return default end
    return math.Clamp(n,lo,hi)
end
function R.mouth(name)
    if type(name)~="string" or name=="" or #name>100 then return false end
    local k=name:lower():gsub("[%s%._%-]","")
    for _,s in ipairs({"eye","blink","brow","smile","corner","frown","wink","cheek","nose","笑","眉","目","眼"}) do
        if k:find(s,1,true) then return false end
    end
    for _,s in ipairs({"jaw","mouth","lip","vrcv","viseme","phoneme","口","あ","い","う","え","お"}) do
        if k:find(s,1,true) then return true end
    end
    return k:match("^[aiueo]$") or k:match("^aa$")
end
function R.clean(p)
    if type(p)~="table" then return end
    if p.mode~="text" and p.mode~="audio" and p.mode~="combined" then return end
    local text=p.mode=="audio" and "" or p.text
    if type(text)~="string" or #text>4096 or text:find("%z") then return end
    local clean={separate=p.separate==true,zh=p.zh==true,mode=p.mode,text=text,first=math.floor(number(p.first,0,0,10000000)),
        gain=math.floor(number(p.gain,R.defaults.gain,1,200)*10+.5)/10,smooth=number(p.smooth,R.defaults.smooth,0,1),
        seconds=number(p.seconds,0,0,30),speed=number(p.speed,1,.5,2),pause=number(p.pause,1,.25,3),
        speech=(p.speech=="en" or p.speech=="pinyin") and p.speech or "auto",map={}}
    if type(p.map)=="table" then
        for _,ch in ipairs({"A","I","U","E","O"}) do
            local name=p.map[ch]
            if name~=nil and not R.mouth(name) then return end
            clean.map[ch]=name
        end
    end
    if p.mode~="text" then
        local c=p.clip
        if type(c)~="table" or type(c.path)~="string" then return end
        local path=c.path
        if #path>256 or path:find("..",1,true) or path:find("[%c:\\]") or not path:lower():match("%.wav$")
            or not (path:match("^sound/") or path:match("^data/")) then return end
        clean.clip={path=path,manual=c.manual==true,cin=number(c.cin,0,0,86400),cout=number(c.cout,0,0,86400),
            f=number(c.f,0,0,10000000),pitch=number(c.pitch,100,1,500)}
    end
    return clean
end
return R
