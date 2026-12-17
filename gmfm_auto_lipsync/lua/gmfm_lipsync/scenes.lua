-- Native component extension. Resolve scene indices only after all components
-- have loaded, since component callback order is unspecified.
local R=include("gmfm_lipsync/recipe.lua")
local profile=include("gmfm_lipsync/profile.lua")
local layer=include("gmfm_lipsync/layer.lua")
local channel="gmfm_lipsync_scene"
local nextRestored=2000000000
local epochs=setmetatable({},{__mode="k"})

local function pack(rec,tr,idx,owner)
    local saved={object=idx,model=rec.model,fps=rec.fps,params=rec.params,
        n=rec.last-rec.first,samples=util.Base64Encode(rec.bytes,true),base={},channels={}}
    for i in pairs(rec.ids) do saved.channels["f"..i]=rec.ent:GetFlexName(i) end
    local owned=false
    saved.steps={}
    for f=rec.first,rec.last do
        if not rec.written[f] and layer.touches(tr.keys[f],rec.ids) then return end
    end
    for f in pairs(rec.written) do
        saved.steps["k"..f]=rec.written[f].e or ""
        local k=tr.keys[f]
        if not layer.matches(k,rec.written[f],rec.ids) or (owner[k] and owner[k]~=rec) then return end
        owned=owned or owner[k]==rec
        local old=rec.base[f]
        if old then
            local row={}
            for i in pairs(rec.ids) do
                local p="f"..i
                if old.st.skip and old.st.skip[p] then row[p]="skip"
                elseif not old.st.only or old.st.only[p] then row[p]=(old.st.flex or {})[i] or 0 end
            end
            saved.base["k"..f]=row
        elseif not k.st.only then
            -- Keep independently edited full-face baselines on later deletion.
            local original=rec.written[f].st
            local changed=original.only~=nil or k.st.eye~=original.eye or next(k.pe or {}) or next(k.st.skip or {})
            for i,x in pairs(k.st.flex or {}) do if not rec.ids[i] and original.flex[i]~=x then changed=true end end
            for i,x in pairs(original.flex or {}) do if not rec.ids[i] and k.st.flex[i]~=x then changed=true end end
            if changed then saved.base["k"..f]={} end
        end
    end
    if owned then return saved end
end

local function unpackClip(sa,a,objects,item,owner,track)
    local ent=objects[item.object]
    if not IsValid(ent) or not ent.SPeditor_UID or ent:GetModel()~=item.model or a.fps~=item.fps then return end
    local p=R.clean(item.params)
    local n=item.n
    if not p or type(n)~="number" or n%1~=0 or n<2 or n>math.min(1800,a.fps*30)
        or p.first+n>a.frames or type(item.samples)~="string" or #item.samples>20000 then return end
    local bytes=util.Base64Decode(item.samples)
    if not bytes or #bytes~=(n+1)*7 then return end
    local target=ent
    if p.separate then target=track.find(ent) end
    if not IsValid(target) then return end
    local tr=a.tracks[sa.FaceTrack(target.SPeditor_UID)]
    local project=profile(sa,ent,p.map)
    if not tr or not project then return end
    local ids=project({0,0,0,0,0,0,0},1)
    if table.Count(ids)~=table.Count(item.channels) then return end
    for i in pairs(ids) do if item.channels["f"..i]~=ent:GetFlexName(i) then return end end
    local rec={params=p,target=target,scene=a,fps=a.fps,ent=ent,model=item.model,bytes=bytes,ids=ids,
        first=p.first,last=p.first+n,base={},written={}}
    -- Earlier scene records were dense. Only explicitly recorded offsets
    -- belong to a new clip, and a fresh mouth edit between them blocks recovery.
    local offsets={}
    for f=rec.first,rec.last do
        if item.steps==nil or item.steps["k"..f]~=nil then
            offsets[#offsets+1]=f
        elseif layer.touches(tr.keys[f],ids) then return end
    end
    if offsets[1]~=rec.first or offsets[#offsets]~=rec.last then return end
    for _,f in ipairs(offsets) do
        local k=tr.keys[f]
        if not k or owner[k] then return end
        if item.steps and item.steps["k"..f]~=(k.e or "") then return end
        local offset=(f-rec.first)*7
        local values=project({bytes:byte(offset+1,offset+7)},p.gain/25500)
        for i,value in pairs(values) do
            local part="f"..i
            if k.st.only and not k.st.only[part] or k.st.skip and k.st.skip[part] then return end
            if math.abs((k.st.flex[i] or 0)-(math.abs(value)>.001 and value or 0))>.00011 then return end
        end
        local prev=item.base["k"..f]
        if prev then
            local st={flex={},only={},skip={}}
            for i in pairs(ids) do
                local part="f"..i
                local value=prev[part]
                if value=="skip" then st.skip[part]=true
                elseif type(value)=="number" then
                    local lo,hi=ent:GetFlexBounds(i)
                    st.only[part]=true
                    if value~=0 then st.flex[i]=math.Clamp(value,lo or 0,hi or 1) end
                end
            end
            rec.base[f]={st=st}
        end
        rec.written[f]=table.Copy(k)
    end
    nextRestored=nextRestored+1
    rec.id=nextRestored
    for f in pairs(rec.written) do owner[tr.keys[f]]=rec end
    return rec
end

return function(owner,lookup,track)
    if not game.SinglePlayer() then return end
    util.AddNetworkString(channel)
    local function attach()
        if not SPeditor or not SPeditor.Component then return end
        local comp=SPeditor.Component("gmfm_auto_lipsync")
        if not comp.SceneData then return end
        local sa=SPeditor.Component("saeditor").SA
        if not sa or not sa.Anim then return end
        timer.Remove("gmfm_lipsync_scene_setup")
        comp:SceneData(function(ply,ctx)
            local a=sa.Anim(ply)
            local saved,visited={},{}
            for ent,idx in pairs(ctx.indexOf) do
                local tr=ent.SPeditor_UID and a.tracks[sa.FaceTrack(ent.SPeditor_UID)]
                if tr then
                    for _,k in pairs(tr.keys) do
                        local r=owner[k]
                        if r and not visited[r] and (r.target or r.ent)==ent and ctx.indexOf[r.ent] and r.params and r.fps==a.fps then
                            visited[r]=true
                            local item=pack(r,tr,ctx.indexOf[r.ent],owner)
                            if item then saved[#saved+1]=item end
                        end
                    end
                end
            end
            local links=track.save(ctx.indexOf)
            if #saved>0 or #links>0 then return {version=1,clips=saved,links=links} end
        end,function(ply,data,ctx)
            local epoch=(epochs[ply] or 0)+1
            epochs[ply]=epoch
            timer.Simple(0,function()
                if not IsValid(ply) or epochs[ply]~=epoch then return end
                lookup[ply]=setmetatable({},{__mode="v"})
                if not data or data.version~=1 or not istable(data.clips) then return end
                local a=sa.Anim(ply)
                for _,row in ipairs(istable(data.links) and data.links or {}) do
                    pcall(track.load,ply,ctx.ents,row,sa)
                end
                for _,item in ipairs(data.clips) do
                    local ok,rec=pcall(unpackClip,sa,a,ctx.ents,item,owner,track)
                    if ok and rec then lookup[ply][rec.id]=rec end
                end
            end)
        end)
    end
    timer.Create("gmfm_lipsync_scene_setup",.25,120,attach)
    hook.Add("Initialize","gmfm_lipsync_scene_setup",attach)
    net.Receive(channel,function(_,ply)
        local list={}
        for _,rec in pairs(lookup[ply] or {}) do
            if rec.id>=2000000000 and IsValid(rec.ent) then list[#list+1]=rec end
        end
        local epoch=epochs[ply]
        for i,rec in ipairs(list) do
            timer.Simple((i-1)*.04,function()
                if not IsValid(ply) or not IsValid(rec.ent) or epochs[ply]~=epoch then return end
                net.Start(channel)
                net.WriteUInt(rec.id,32)
                net.WriteUInt(rec.ent.SPeditor_UID,32)
                net.WriteUInt(rec.fps,8)
                net.WriteString(util.TableToJSON(rec.params))
                net.WriteUInt(#rec.bytes,16)
                net.WriteData(rec.bytes,#rec.bytes)
                net.Send(ply)
            end)
        end
    end)
end
