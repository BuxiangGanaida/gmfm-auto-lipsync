-- One native face track on a hidden editor object per speaker, single player.
-- Scene indices, never runtime entity indices, identify the link on disk.
local T={}
local links=setmetatable({},{__mode="k"})
local R=include("gmfm_lipsync/recipe.lua")
local profile=include("gmfm_lipsync/profile.lua")

function T.find(actor)
    local link=links[actor]
    if link and IsValid(link.host) and link.host:GetModel()==actor:GetModel() then return link.host end
end

local function bind(actor,host,ids)
    local s=SPeditor.Server
    s.SetFlags(host,true,false)
    host:SetNotSolid(true)
    host:DrawShadow(false)
    host:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
    for i=0,host:GetPhysicsObjectCount()-1 do
        local phys=host:GetPhysicsObjectNum(i)
        if IsValid(phys) then phys:EnableCollisions(false) end
    end
    host:SetNW2Bool("gmfm_lips_track",true)
    host:SetNW2Entity("gmfm_lips_actor",actor)
    links[actor]={host=host,ids=ids or {}}
end

function T.create(ply,actor,zh)
    local s=SPeditor.Server
    if not game.SinglePlayer() or not s.SpawnModel or not s.SetFlags then return end
    local pos,ang=s.GetTransform(actor)
    local host=s.SpawnModel(ply,actor:GetModel(),pos,ang)
    if not IsValid(host) then return end
    local name=actor:GetNW2String("SPeditor_Name","")
    if name=="" then name=string.StripExtension(string.GetFileFromFilename(actor:GetModel())) end
    host.SPeditor_Name=(zh and "嘴型" or "Lip Sync").." #"..actor.SPeditor_UID.." · "..name
    host:SetNW2String("SPeditor_Name",host.SPeditor_Name)
    bind(actor,host)
    return host
end

function T.channels(actor,ids)
    local link=links[actor]
    if not link or not IsValid(link.host) then return end
    for i in pairs(ids) do link.ids[i]=true end
    local list={}
    for i in pairs(link.ids) do list[#list+1]=i end
    table.sort(list)
    link.host:SetNW2String("gmfm_lips_channels",table.concat(list,","))
end

function T.save(index)
    local list={}
    for actor,l in pairs(links) do
        if index[actor] and index[l.host] and T.find(actor) then
            local names={}
            for i in pairs(l.ids) do names[#names+1]=actor:GetFlexName(i) end
            list[#list+1]={actor=index[actor],host=index[l.host],model=actor:GetModel(),channels=names}
        end
    end
    return list
end

function T.load(ply,objects,row,sa)
    local actor,host=objects[row.actor],objects[row.host]
    if not IsValid(actor) or not IsValid(host) or actor==host or actor.SPeditor_Owner~=ply
        or host.SPeditor_Owner~=ply or T.find(actor) or T.find(host)
        or actor:GetNW2Bool("gmfm_lips_track",false) or host:GetNW2Bool("gmfm_lips_track",false)
        or actor:GetModel()~=row.model or host:GetModel()~=row.model
        or not host:GetNW2Bool("SPeditor_Hidden",false) then return end
    local convert=profile(sa,actor)
    local auto=convert and convert({0,0,0,0,0,0,0},1) or {}
    local ids,allow={},{}
    for _,name in ipairs(row.channels) do allow[name]=true end
    for i=0,actor:GetFlexNum()-1 do
        local name=actor:GetFlexName(i)
        if allow[name] and (auto[i]~=nil or R.mouth(name)) then ids[i]=true end
    end
    if not next(ids) then return end
    bind(actor,host,ids)
    T.channels(actor,ids)
end
return T
