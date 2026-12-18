local path='gmfm_auto_lipsync/lua/gmfm_lipsync/'
local src=assert(io.open(path..'panel.lua','rb')):read('*a')
assert(loadstring(src))
local fn=src:match('(local function emphasisEdit.-)return function%(api%)')
local edit,selected=assert(loadstring(fn..'return emphasisEdit,selectedSpan'))()
local norm=dofile(path..'timing.lua').normalize
utf8={}
local function each(s) return s:gmatch('[%z\1-\127\194-\244][\128-\191]*') end
function utf8.len(s) local i=0 for c in each(s) do i=i+1 end return i end
function utf8.sub(s,a,b) local t={} for c in each(s) do t[#t+1]=c end return table.concat(t,'',a,b or #t) end
local line='你好朋友'
local soft,at=edit(line,4,2,'soft',norm)
assert(soft=='你好{soft:朋友}' and at==11)
assert(edit(soft,at,at,'strong',norm)=='你好{strong:朋友}')
assert(edit(soft,9,9,nil,norm)==line)
assert(edit('你好｛ｓｏｆｔ：朋友｝',9,9,nil,norm)==line)
assert(not edit('A{x2:你好}',5,7,'strong',norm))
assert(not edit('A{0.3s}B',0,8,'strong',norm))
assert(not edit('你好',1,1,'soft',norm))
assert(selected(line,4,'朋友')==2 and selected(line,2,'朋友')==2)
assert(not selected('妈妈',1,'妈'))
print('UTF8, selection directions, mark, fullwidth, replacement, removal and timing conflicts OK')
