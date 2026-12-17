-- Use the editor's evaluated proxy, including its easing and manual edits.
-- Only the rendered face receives the overlay. Native face capture stays clean.
local blendMode=CreateClientConVar("gmfm_lipsync_blend","replace",true,false,
    "Separate lip tracks: replace, add, mix")
local blendWeight=CreateClientConVar("gmfm_lipsync_weight","65",true,false,
    "Lip share in mix mode (%)",0,100)

-- Flex weights use [0,1] even for signed sliders. In additive mode subtract
-- the weight at slider zero once, or a neutral signed pose would add 0.5.
local function neutralWeight(actor,i)
    local lo,hi=actor:GetFlexBounds(i)
    if not lo or not hi or hi<=lo then return 0 end
    return math.Clamp(-lo/(hi-lo),0,1)
end

local function blend(base,lip,mode,share,neutral)
    if mode=="add" then return math.Clamp(base+(lip-neutral),0,1) end
    if mode=="mix" then
        if share<=0 then return base end
        if share<1 then return math.Clamp(base+(lip-base)*share,0,1) end
    end
    return lip
end

-- A vowel audition is a temporary, client-only override. Save each raw
-- weight before drawing so even signed Flex controllers can be restored.
local audition
local function preview(panel,actor,values)
    if not values then
        if audition and audition.panel==panel then audition=nil end
        return
    end
    audition={panel=panel,actor=actor,model=actor:GetModel(),values=values,untilTime=RealTime()+1.65}
end

local saved={}
local masks=setmetatable({},{__mode="k"})
local function restore()
    for actor,row in pairs(saved) do
        if IsValid(actor) then
            for i,v in pairs(row.before) do
                -- A new networking update can arrive before this callback.
                if actor:GetFlexWeight(i)==row.after[i] then actor:SetFlexWeight(i,v) end
            end
        end
        saved[actor]=nil
    end
end

local function composite(sa,host,mode,share)
    local actor=host:GetNW2Entity("gmfm_lips_actor")
    if not IsValid(actor) or actor==host or saved[actor] or actor:GetModel()~=host:GetModel() then return end
    local id=sa.UID(host)
    local keys=sa.tracks[sa.FaceTrack(id)]
    if not keys or not keys[1] then return end
    if sa.TlFlag and sa.TlFlag(id,"mute") then return end
    if not (sa.TlFlag and sa.TlFlag(id,"solo")) then
        for _,flags in pairs(sa.tlFlags or {}) do if flags.solo then return end end
    end
    local frame=sa.frame or 0
    if frame<keys[1].f or frame>keys[#keys].f then return end
    -- A silent interval between clips should leave the original lips visible.
    local lo,hi=1,#keys
    while hi-lo>1 do
        local mid=math.floor((lo+hi)/2)
        if keys[mid].f<=frame then lo=mid else hi=mid end
    end
    local gap=keys[hi].f-keys[lo].f>1 and frame>keys[lo].f and frame<keys[hi].f
    local spec=host:GetNW2String("gmfm_lips_channels","")
    local mask=masks[host]
    if not mask or mask.spec~=spec or mask.model~=actor:GetModel() then
        mask={spec=spec,model=actor:GetModel(),neutral={}}
        for item in spec:gmatch("%d+") do
            local i=tonumber(item)
            if i<actor:GetFlexNum() and not mask.neutral[i] and actor:GetFlexName(i)==host:GetFlexName(i) then
                mask[#mask+1]=i
                mask.neutral[i]=neutralWeight(actor,i)
            end
        end
        masks[host]=mask
    end
    if gap then
        local silent=true
        for _,i in ipairs(mask) do
            if math.abs(SPeditor.FlexGet(host,i))>.001 then silent=false break end
        end
        if silent then return end
    end
    local row={before={},after={}}
    saved[actor]=row
    for _,i in ipairs(mask) do
        local base=actor:GetFlexWeight(i)
        local value=blend(base,host:GetFlexWeight(i),mode,share,mask.neutral[i])
        if base~=value then
            row.before[i]=base
            actor:SetFlexWeight(i,value)
            row.after[i]=actor:GetFlexWeight(i)
        end
    end
end

-- Release any transient overlay first when this file is hot-reloaded.
local prior=hook.GetTable().Think
if prior and prior.gmfm_lipsync_restore_weights then prior.gmfm_lipsync_restore_weights() end
hook.Add("PreRender","gmfm_lipsync_overlay",function()
    restore()
    local c=SPeditor and SPeditor.Client
    if not c or not c.Objects then return end
    local sa=SPeditor.Component("saeditor").SA
    if not sa or not sa.tracks or not sa.UID then return end
    if audition then
        local a=audition
        local actor=a.actor
        if not IsValid(actor) or not IsValid(a.panel) or not a.panel:IsVisible()
            or actor:GetModel()~=a.model or not c.active or sa.rendering or sa.playing
            or RealTime()>=a.untilTime then
            audition=nil
        else
            local row={before={},after={}}
            saved[actor]=row
            for i,x in pairs(a.values) do
                local low,high=actor:GetFlexBounds(i)
                if low and high and high>low then
                    row.before[i]=actor:GetFlexWeight(i)
                    actor:SetFlexWeight(i,math.Clamp((x-low)/(high-low),0,1))
                    row.after[i]=actor:GetFlexWeight(i)
                end
            end
        end
    end
    if game and not game.SinglePlayer() then return end
    local mode=blendMode:GetString()
    local share=math.Clamp(blendWeight:GetFloat()/100,0,1)
    for _,host in ipairs(c.Objects()) do
        if IsValid(host) and host:GetNW2Bool("gmfm_lips_track",false) then
            if not host:GetNoDraw() then host:SetNoDraw(true) end
            if c.active or sa.rendering then composite(sa,host,mode,share) end
        end
    end
end)
-- GM:FM also captures offscreen frames in PostRender, in unspecified order.
-- Delay restoration until all render callbacks for this frame have finished.
hook.Add("Think","gmfm_lipsync_restore_weights",restore)
return preview
