local base="gmfm_auto_lipsync/lua/gmfm_lipsync/"
local time=dofile(base.."timing.lua")
local engine=dofile(base.."speech.lua")(dofile(base.."mandarin.lua"),"auto")
local function render(t,fps,lang)
 return time.render(engine,t,fps,0,1,.48,1,lang)
end
local function compare(a,b,fps,levels)
 local x,n,s=render(a,fps)
 local y,m,t=render(b,fps)
 assert(x,n) assert(y,m)
 assert(n==m and #s==#t,b)
 for i,v in ipairs(s) do
  local w=t[i]
  assert(w.py==v.py and w.en==v.en and v.py and not v.level,b)
  assert(v.first==w.first and v.last==w.last,b)
  local expected=levels[i] or nil
  assert(w.level==expected,b.." "..i)
 end
 for i=0,n do for j=1,7 do assert(x[i][j]==y[i][j],b) end end
 return t
end
for _,fps in ipairs({24,30,60}) do
 compare("我们一起去看雨吧！","我｛ＳＯＦＴ：们一｝起{STRONG:去看}雨吧！",fps,{[2]="soft",[3]="soft",[5]="strong",[6]="strong"})
 compare("银行行长","银{soft:行}{strong:行}长",fps,{[2]="soft",[3]="strong"})
 compare("好{+0.3}{0.5s}等一下","{strong:好}{+0.3}{0.5s}{soft:等一下}",fps,{"strong","soft","soft","soft"})
 compare("你好，世界！","{soft:你好}，{strong:世界}！",fps,{"soft","soft","strong","strong"})
 local e=compare("hello world","{soft:hello} {strong:world}",fps,{"soft","soft","strong"})
 assert(e[1].en)
 for _,bad in ipairs({"{soft}","{soft:}","{strong: }","{strong:！}","{soft:{strong:别}}","{soft:我","{loud:我}"}) do
  local a,z=render(bad,fps,"zh")
  local b,y=render(bad,fps,"en")
  assert(not a and not b and z:find("第 1") and y:find("Timing tag 1"),bad)
 end
end
print("OK | intensity markers, spans, unchanged speech and timing, localized errors")