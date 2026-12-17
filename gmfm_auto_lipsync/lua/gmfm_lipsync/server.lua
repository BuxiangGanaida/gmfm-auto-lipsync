local profile = include("gmfm_lipsync/profile.lua")
local channel = "gmfm_lipsync_v3"
util.AddNetworkString(channel)

-- A track snapshot never shares a mutable key with the live track.
local function snapshot(track)
    if not track then return false end
    return {order = table.Copy(track.order), keys = table.Copy(track.keys)}
end

local layer = include("gmfm_lipsync/layer.lua")
-- Session ownership is external to serialized keys. GM:FM restores history
-- using the same key objects, so ownership follows native undo and redo.
local owner = setmetatable({}, {__mode="k"})
local fit=include("gmfm_lipsync/fit.lua")
local function overlaps(tr,first,last)
    for _,k in pairs(tr.keys) do
        local r=owner[k]
        if r and first<=r.last and last>=r.first then return true end
    end
end

local lookup=setmetatable({},{__mode="k"})
local recipe=include("gmfm_lipsync/recipe.lua")
local track=game and game.SinglePlayer() and include("gmfm_lipsync/track.lua")
if game then include("gmfm_lipsync/scenes.lua")(owner,lookup,track) end
local function remember(from, to)
    if not from or not to then return end
    for f,k in pairs(to.keys) do owner[k]=owner[from.keys[f]] end
end

local function apply(ply, id, uid, ent, first, fps, n, gain, replace, data, parent, remove, params)
    local component = SPeditor and SPeditor.Component("saeditor")
    local sa, s = component and component.SA, SPeditor and SPeditor.Server
    if not (sa and sa.Anim and sa.Ops and sa.ApplyAll and sa.SendSummary and s and s.FindUID) then return "version" end
    if not IsValid(ent) or s.FindUID(ply, uid) ~= ent or s.IsAux(ent) then return "actor" end
    local a = sa.Anim(ply)
    if a.playing or a.fps ~= fps or (not remove and first+n > a.frames) then return "range" end
    local convert = profile(sa, ent, params and params.map)
    if not convert then return "flex" end
    if track and ent:GetNW2Bool("gmfm_lips_track",false) then return "actor" end
    local separate=track and params and params.separate
    local host=track and track.find(ent)
    if separate and not host and parent~=0 then return "stale" end
    local target=ent
    if separate then target=host end
    local fid=target and sa.FaceTrack(target.SPeditor_UID or uid)
    local old,body=a.tracks[fid],not separate and a.tracks[uid]
    if not remove and host then
        local other=a.tracks[sa.FaceTrack(separate and uid or host.SPeditor_UID)]
        if other then
            if overlaps(other,first,first+n) then return "reserved" end
        end
    end
    local ops = sa.Ops[ply] or {order={},items={}}
    if not ops.items or ops.items[id] then return "history" end
    local tr = snapshot(old) or {order={},keys={}}
    remember(old,tr)
    -- A dedicated face track supersedes the face embedded in legacy pose keys.
    if not old and body then
        for f, key in pairs(body.keys) do
            local st = key.st
            if st.kind == "prop" and not st.only then
                local k = {e=key.e, bz=key.bz and table.Copy(key.bz)}
                for p, easing in pairs(key.pe or {}) do
                    if p:sub(1,1) == "f" or p == "e0" then
                        k.pe = k.pe or {}
                        k.pe[p] = istable(easing) and table.Copy(easing) or easing
                    end
                end
                k.st = {kind="face",pos=st.pos,ang=st.ang,eye=st.eye,flex=table.Copy(st.flex or {})}
                tr.keys[f] = k
                tr.order[#tr.order+1] = f
            end
        end
    end
    local ids = convert({0,0,0,0,0,0,0},1)
    lookup[ply]=lookup[ply] or setmetatable({},{__mode="v"})
    local previous
    if parent ~= 0 then
        local op = ops.items[parent]
        local rec = lookup[ply][parent] or (op and op.autoLip)
        if not rec or rec.ent ~= ent or rec.fps ~= fps or rec.model ~= ent:GetModel()
            or rec.scene ~= a or (rec.target or rec.ent)~=target then return "stale" end
        local owned=false
        for f in pairs(rec.written) do
            local k=tr.keys[f]
            if not k or (owner[k] and owner[k]~=rec) then return "stale" end
            owned = owned or owner[k]==rec
        end
        if not owned or not layer.lift(tr,rec,rec.ids,owner) then return "stale" end
        previous=rec
        for f in pairs(rec.written) do
            local k=tr.keys[f]
            if k then owner[k]=nil end
        end
    end
    local rec = {id=id,params=params,bytes=data,ids=ids,ent=ent,model=ent:GetModel(),fps=fps,scene=a,first=first,last=first+n,base={},written={}}
    local pos, ang = s.GetTransform(ent)
    local empty = #tr.order == 0
    if not remove and overlaps(tr,first,first+n) then return "reserved" end
    local rows,pins={},{}
    local moving=previous and first~=previous.first and previous.bytes==data
        and previous.params and params and params.gain==previous.params.gain
    local relocate=moving and not remove
    for offset=0,(remove and -1 or n) do
        local values = convert({data:byte(7*offset+1, 7*offset+7)}, gain/255)
        if moving and previous.written[previous.first+offset] then
            local source=previous.written[previous.first+offset].st.flex
            for i in pairs(values) do
                if previous.ids[i]~=nil then values[i]=source[i] or 0 end
            end
        end
        rows[offset]=values
        pins[offset]=tr.keys[first+offset]~=nil
        if pins[offset] then relocate=false end
    end
    -- Moving onto a clean range preserves the original spacing, even for
    -- older dense clips. Shared native keys need a new fit around their pins.
    local kept={}
    if relocate then
        for f,k in pairs(previous.written) do
            if k.bz or k.pe or not k.e then relocate=false break end
            kept[f-previous.first]=k.e
        end
    end
    if not remove and not relocate then kept=fit(rows,n,pins) end
    for offset,ease in pairs(kept) do
        local values=rows[offset]
        local f = first + offset
        local k = tr.keys[f]
        if k and owner[k] then return "reserved" end
        if k then rec.base[f] = table.Copy(k) end
        if not k then
            k = {e=ease, st={kind="face",pos=pos,ang=ang,flex={},only={}}}
            if empty and offset == 0 and not separate then
                k.st.only = nil
                k.st.eye = ent.SPeditor_Eye
                for i=0,ent:GetFlexNum()-1 do
                    local v = SPeditor.FlexGet(ent,i)
                    if math.abs(v) > .001 then k.st.flex[i] = v end
                end
            end
            tr.keys[f] = k
            tr.order[#tr.order+1] = f
        end
        local inherited=previous and f>=previous.first and f<=previous.last
        if inherited then
            for i in pairs(ids) do
                if previous.ids[i]==nil and math.abs(k.st.flex[i] or 0)>.001 then return "overlap" end
            end
        end
        if not layer.merge(k.st, values, inherited or (not previous and replace)) then return "overlap" end
        owner[k]=rec
        rec.written[f]=table.Copy(k)
    end
    if #tr.order > sa.MAX_KEYS then return "range" end
    table.sort(tr.order)
    local spawned=false
    if separate then
        if not target then
            target=track.create(ply,ent,params.zh)
            if not IsValid(target) then return "proxy" end
            spawned=true
            fid=sa.FaceTrack(target.SPeditor_UID)
        end
        rec.target=target
        track.channels(ent,ids)
    end
    local history = {before={[fid]=snapshot(old)},after={[fid]=snapshot(tr)}}
    remember(old,history.before[fid])
    remember(tr,history.after[fid])
    if not remove then history.autoLip = rec end
    if #tr.order == 0 then
        history.after[fid] = false
        a.tracks[fid] = nil
    else
        a.tracks[fid] = tr
    end
    local ok = pcall(function()
        sa.SendSummary(ply)
        sa.ApplyAll(ply,a.cur)
        if not separate and not a.tracks[fid] and not body then
            for i in pairs(ids) do SPeditor.FlexSet(ent,i,0) end
        end
    end)
    if not ok then
        a.tracks[fid] = old
        if spawned and IsValid(target) then target:Remove() end
        pcall(sa.SendSummary,ply)
        pcall(sa.ApplyAll,ply,a.cur)
        return "version"
    end
    if not remove then lookup[ply][id]=rec end
    sa.Ops[ply] = ops
    ops.items[id] = history
    ops.order[#ops.order+1] = id
    if #ops.order > 60 then ops.items[table.remove(ops.order,1)] = nil end
    return "ok"
end

local cooldown = setmetatable({}, {__mode="k"})
net.Receive(channel, function(_, ply)
    local id, uid, ent = net.ReadUInt(32), net.ReadUInt(32), net.ReadEntity()
    local first, fps, n = net.ReadUInt(32), net.ReadUInt(8), net.ReadUInt(16)
    local parent, remove = net.ReadUInt(32), net.ReadBool()
    if remove and parent == 0 then return end
    local gain, replace = net.ReadUInt(11)/10, net.ReadBool()
    if not IsValid(ply) or n < 2 or n > 1800 or fps == 0 or n > fps*30 or gain < 1 or gain > 200 then return end
    local data = net.ReadData((n+1)*7)
    if not data or #data ~= (n+1)*7 then return end
    local params
    if net.ReadString then
        local json=net.ReadString()
        if #json>12000 then return end
        params=recipe.clean(util.JSONToTable(json))
        if not params then return end
        params.first,params.gain=first,gain
    end
    local msg = "busy"
    if (cooldown[ply] or 0) <= RealTime() then
        cooldown[ply] = RealTime()+.4
        local ok, value = pcall(apply, ply,id,uid,ent,first,fps,n,gain/100,replace,data,parent,remove,params)
        if not ok then ErrorNoHalt("[Auto Lip Sync] "..tostring(value).."\n") end
        msg = ok and value or "version"
    end
    net.Start(channel)
    net.WriteUInt(id,32)
    net.WriteString(msg)
    net.Send(ply)
end)
