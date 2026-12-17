-- Adapter exercise without a running game. Only test-owned state is used.
local root="gmfm_auto_lipsync/lua/"
function include(path) return dofile(root..path) end
function table.Copy(t)
    local s={}
    for k,v in pairs(t) do s[k]=type(v)=="table" and table.Copy(v) or v end
    return s
end
math.Clamp=function(x,lo,hi) return math.max(lo,math.min(hi,x)) end
function IsValid(x) return x~=nil end
function istable(x) return type(x)=="table" end
function RealTime() return os.clock()+_G.now end
function ErrorNoHalt(s) error(s) end
local names={"blink","mouth_a","mouth_i","mouth_o","mouth_u","mouth_smile","brow"}
local actor={GetFlexNum=function() return #names end,GetFlexName=function(_,i) return names[i+1] end,
    GetFlexBounds=function() return 0,1 end,GetModel=function() return "fixture" end}
local scene={tracks={},cur=0,frames=800,fps=30}
local sa={Anim=function() return scene end,Ops={},ApplyAll=function() end,SendSummary=function() end,MAX_KEYS=1000,FaceTrack=function() return 101 end}
SPeditor={Component=function() return {SA=sa} end,Server={FindUID=function() return actor end,IsAux=function() return false end,GetTransform=function() return 0,0 end},
    FlexGet=function() return 0 end,FlexSet=function() end}
local cb,input,reply
local function take() return table.remove(input,1) end
local function noop() end
util={AddNetworkString=noop}
net={Receive=function(_,f) cb=f end,ReadUInt=take,ReadBool=take,ReadData=take,ReadEntity=take,
    Start=noop,Send=noop,WriteUInt=noop,WriteString=function(s) reply=s end}
include("gmfm_lipsync/server.lua")
local user={}
local function write(id,first,parent,erase,force)
    now=id
    input={id,1,actor,first,30,4,parent or 0,erase or false,1000,force or false,string.rep(string.char(127,30,0,0,0,0,0),5)}
    reply=nil
    cb(0,user)
    return reply
end
local function keys() return scene.tracks[101].keys end
assert(write(1,0)=="ok")
assert(write(2,0)=="reserved")
keys()[2].st.flex[0]=.83
keys()[2].st.only.f0=true
assert(write(3,10,1)=="ok")
assert(keys()[2].st.flex[0]==.83 and not keys()[2].st.only.f1)
assert(write(4,0,3,true)=="ok" and #scene.tracks[101].order==2)
assert(not keys()[0].st.only and keys()[2].st.only.f0 and keys()[2].st.flex[0]==.83)
assert(write(5,50)=="ok")
keys()[52].st.flex[1]=.99
assert(write(6,90,5)=="stale")
assert(keys()[52].st.flex[1]==.99 and not keys()[90])
assert(write(7,799)=="range")
assert(write(8,50,nil,false,true)=="reserved")
keys()[52].st.flex[1]=.88
assert(write(9,0,5,true)=="stale")
keys()[150]={st={kind="face",flex={[1]=.99}}}
table.insert(scene.tracks[101].order,150)
assert(write(10,150,nil,false,true)=="ok")
assert(write(11,0,10,true)=="ok" and keys()[150].st.flex[1]==.99)
-- Native face writes replace the key object, even for a single slider.
scene.tracks[101]=nil
assert(write(20,0)=="ok")
keys()[2]=table.Copy(keys()[2])
keys()[2].st.flex[6]=.6
keys()[2].st.only.f6=true
assert(write(21,0,20)=="ok" and not keys()[0].st.only)
assert(write(22,0,21,true)=="ok" and #scene.tracks[101].order==2)
assert(not keys()[0].st.only and keys()[2].st.flex[6]==.6)
scene.tracks[101]=nil
assert(write(23,0)=="ok" and write(24,12)=="ok")
assert(write(25,0,23,true)=="ok" and write(26,0,24,true)=="ok")
assert(scene.tracks[101]==nil)
assert(write(27,0)=="ok")
keys()[1]=table.Copy(keys()[1])
keys()[1].st.only=nil
assert(write(28,0,27,true)=="ok" and keys()[1] and not keys()[1].st.only)
local backup=scene.tracks[101]
sa.SendSummary=function() error("test rollback") end
assert(write(29,100)=="version" and scene.tracks[101]==backup and not sa.Ops[user].items[29])
print("OK | local key merge, stale clip rejection, edit preservation, replacement, range, rollback")

-- Empty fitted spans stay reserved. A new mouth key in a gap blocks all
-- automatic changes. An unrelated brow key in the same gap can survive.
scene.tracks[101]=nil
sa.SendSummary=noop
local function sparse(id,parent,erase)
    now=id
    input={id,1,actor,100,30,45,parent or 0,erase or false,1000,false,string.rep(string.char(110,0,0,0,0,0,0),46)}
    reply=nil
    cb(0,user)
    return reply
end
assert(sparse(30)=="ok" and #scene.tracks[101].order==2)
assert(write(31,120)=="reserved")
local gap={e="ease_out",st={kind="face",only={f1=true},flex={[1]=.4}}}
keys()[120]=gap
table.insert(scene.tracks[101].order,2,120)
assert(sparse(32,30,true)=="stale" and keys()[120]==gap)
gap.st.only={f6=true}
gap.st.flex={[6]=.4}
assert(sparse(33,30)=="ok")
assert(keys()[120].e=="ease_out" and keys()[120].st.flex[6]==.4)
assert(sparse(34,33,true)=="ok" and keys()[120].st.flex[6]==.4)
assert(not keys()[120].st.only.f1)
print("PASS fitted interval ownership and unrelated keys")

-- One decimal percent must survive transport, including half the old 85% preset.
scene.tracks[101]=nil
now=40
input={40,1,actor,10,30,4,0,false,425,false,string.rep(string.char(255,0,0,0,0,0,0),5)}
cb(0,user)
assert(reply=="ok" and math.abs(keys()[10].st.flex[1]-.425*.88)<.00001)
print("PASS | 42.5 percent strength round trip")
