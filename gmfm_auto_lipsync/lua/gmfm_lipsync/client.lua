local recipe=include("gmfm_lipsync/recipe.lua")
local plan = include("gmfm_lipsync/plan.lua")
local profile = include("gmfm_lipsync/profile.lua")
local preview=include("gmfm_lipsync/draw.lua")
local chan = "gmfm_lipsync_v3"
local language = CreateClientConVar("gmfm_lipsync_lang","auto",true,false)
local function cn()
    local lang = language:GetString()
    if lang=="auto" then
        local gameLang=GetConVar("gmod_language")
        lang=gameLang and gameLang:GetString() or ""
        if lang=="" and os.setlocale then lang=os.setlocale(nil,"ctype") or "" end
    end
    lang=lang:lower()
    return lang:sub(1,2)=="zh" or lang:find("chinese",1,true)~=nil
end
local function L(a,b) return cn() and a or b end
if game.SinglePlayer() then include("gmfm_lipsync/proxy_ui.lua")(L) end
local errors = {
    proxy={"独立轨道创建失败，请检查对象数量上限。","Cannot create lip track. Check the object limit."},
    tags={"联合模式按配音定时，请去掉时间标记。","Remove timing tags in combined mode. Audio sets the timing."},
    invalid={"请检查输入、映射及文件名。台词最多 4096 字节。","Check text (4096 bytes max), mapping and clip path."},
    mapped={"手动映射未匹配，请检查重复项和 A 通道。","Check mapped flex names, duplicates and the A channel."},
    version={"需要支持表情轨的 GM:FM 版本","Update GM:FM to a version with face tracks."},
    actor={"请在编辑器中选择角色","Choose a character in the editor."},
    range={"请停止播放，检查帧率和时间线长度","Stop playback and check FPS and timeline length."},
    history={"撤销记录不可用","Undo history unavailable."},
    flex={"未找到可用的口型控制器","No usable mouth flexes."},
    busy={"请稍后再试","Please wait and try again."},
    reserved={"与另一段已生成嘴型重叠。请缩短或改选片段。","Another lip clip owns these frames. Shorten or select it."},
    overlap={"已有嘴型，若要替换请勾选覆盖选项","Mouth keys found. Enable replacement to overwrite them."},
    stale={"片段已被编辑或历史已失效，保留现状","Segment edited or expired. No changes made."},
    wav={"选择或浏览 PCM WAV（最大 64 MB）","Select or browse for a PCM WAV (64 MB max)."},
    pcm={"需要单声道或双声道整数 PCM WAV","Use a mono or stereo integer PCM WAV."},
    length={"每段至少 2 帧，最长 30 秒且不超过 1800 帧","Use 2 frames to 30 seconds, up to 1800 frames."},
    quiet={"未检测到声音","No audible signal detected."},
    align={"无法对齐，请缩短台词或检查录音","Check the recording or shorten the transcript."},
    timeout={"无回执，请先检查时间线和服务端安装","No reply. Check timeline and server installation."}
}
local english = {
    ["定时或变速片段内需要汉字或拼音"]="Include text inside a duration or speed tag.",
    ["时间标记需要成对的半角花括号，不能嵌套"]="Use paired { } without nested tags.",
    ["局部语速范围为 0.5 至 2 倍"]="Local speed must be between 0.5 and 2.",
    ["标记时长需至少占一帧且不超过 30 秒"]="Tag duration must span at least one frame and at most 30 seconds.",
    ["{+秒数} 只能紧跟未定长的音节，且不能重复"]="Place one extension after a flexible syllable.",
    ["请输入汉字或拼音"]="Enter Chinese text or pinyin.",
    ["时长超过 30 秒或 1800 帧，请缩短文本或分段生成"]="Use shorter lines (30 seconds or 1800 frames max).",
    ["固定片段、停顿和延长时间之和超过总时长"]="The fixed sections exceed the total duration.",
    ["全部片段均已定长，请使用自动时长或匹配固定总时长"]="Use automatic length when all phrases have fixed durations.",
    ["定长片段过短，无法容纳所有音节与停顿"]="Allow more time for the fixed phrase.",
    ["总时长过短，无法容纳所有音节与停顿"]="Allow more time for all syllables and pauses."
}
local function message(key)
    if not cn() and english[key] then return english[key] end
    if not cn() and tostring(key):find("^时间标记格式") then return "Check tags, for example {x1.5:ni hao} or {0.5s}." end
    local pair = errors[key]
    return pair and L(pair[1],pair[2]) or tostring(key)
end
local pending,window
local records,edits = {},{}
local function activate(change, undo)
    local before,after=change.before,change.after
    if undo then before,after=after,before end
    if before then records[before.id]=nil end
    if after then records[after.id]=after end
    if IsValid(window) and window.syncRecords then window.syncRecords(after) end
end
hook.Add("SPeditor_HistoryStep","gmfm_lipsync_clips",function(label,undo)
    if edits[label] then activate(edits[label],undo) end
end)
local function editor()
    local comp = SPeditor and SPeditor.Component("saeditor")
    return comp and comp.SA, SPeditor and SPeditor.Client
end

net.Receive(chan,function()
    local id,code = net.ReadUInt(32),net.ReadString()
    local job = pending
    if not job or job.id ~= id then return end
    pending = nil
    if code == "ok" then
        local label=L("嘴型","Lip Sync").." #"..id
        local change={before=job.parent,id=id}
        if not job.remove then change.after=job.record end
        edits[label]=change
        job.sa.PushOpHistory(label,id)
        for key,op in pairs(edits) do if id-op.id>=60 then edits[key]=nil end end
        activate(change,false)
        for k,v in pairs(records) do
            if not IsValid(v.ent) then records[k]=nil end
        end
    end
    job.callback(code,job.record)
end)

local function submit(ent,p,parent,remove,callback)
    local sa,c = editor()
    if pending then return callback("busy") end
    if not sa or not c or not c.active or not IsValid(ent) or not c.IsMine(ent) then return callback("actor") end
    if not sa.NextOp or not sa.PushOpHistory or util.NetworkStringToID(chan)==0 then return callback("version") end
    if sa.playing or sa.rendering then return callback("range") end
    if parent and (records[parent.id]~=parent or parent.ent~=ent) then return callback("stale") end
    local cfg=recipe.clean((remove or p.move) and parent.p or p)
    if not cfg then return callback("invalid") end
    if parent then cfg.separate=parent.p.separate==true
    else cfg.separate=game.SinglePlayer() and p.separate~=false end
    cfg.zh=cn()
    if not profile(sa,ent,cfg.map) then return callback(next(cfg.map) and "mapped" or "flex") end
    local result,err
    if remove then
        result = {first=0,n=2,fps=sa.fps,bytes=string.rep(string.char(0),21)}
    elseif p.move then
        result = table.Copy(parent.result)
        result.first = p.first
    else
        if parent then p.first=parent.result.first end
        cfg.first=p.first
        cfg.ui=cn() and "zh" or "en"
        result,err = plan(cfg,sa.fps)
    end
    if not result then return callback(err) end
    if result.first < 0 or result.first+result.n > sa.frames or result.fps ~= sa.fps then
        return callback("range",result)
    end
    if sa.FlushAutoKey then sa.FlushAutoKey() end
    local id = sa.NextOp()
    local rec = {id=id,ent=ent,p=cfg,result=result}
    rec.p.first = result.first
    pending = {id=id,parent=parent,remove=remove,record=rec,sa=sa,callback=callback}
    net.Start(chan)
    net.WriteUInt(id,32)
    net.WriteUInt(sa.UID(ent),32)
    net.WriteEntity(ent)
    net.WriteUInt(result.first,32)
    net.WriteUInt(sa.fps,8)
    net.WriteUInt(result.n,16)
    net.WriteUInt(parent and parent.id or 0,32)
    net.WriteBool(remove)
    net.WriteUInt(math.Round(rec.p.gain*10),11)
    net.WriteBool(p.replace or false)
    net.WriteData(result.bytes,#result.bytes)
    local meta=game.SinglePlayer() and cfg or {mode="text",text="",map=cfg.map}
    net.WriteString(util.TableToJSON(meta))
    net.SendToServer()
    timer.Simple(15,function()
        if pending and pending.id==id then pending=nil callback("timeout") end
    end)
end

local open=include("gmfm_lipsync/panel.lua")({
    normalize=include("gmfm_lipsync/timing.lua").normalize,
    editor=editor,cn=cn,L=L,language=language,message=message,records=records,
    setWindow=function(w)
        if IsValid(window) then
            if window.saveDraft then window.saveDraft() end
            window:Remove()
        end
        window=w
    end,
    profile=profile,preview=preview,submit=submit,plan=plan,recipe=recipe
})

if game.SinglePlayer() then
    local epoch=0
    hook.Add("SPeditor_SceneLoaded","gmfm_lipsync_restore",function()
        epoch=epoch+1
        pending=nil
        if IsValid(window) then window:Remove() end
        table.Empty(records)
        table.Empty(edits)
        timer.Create("gmfm_lipsync_reload",.6,1,function()
            if util.NetworkStringToID("gmfm_lipsync_scene")==0 then return end
            net.Start("gmfm_lipsync_scene")
            net.SendToServer()
        end)
    end)
    net.Receive("gmfm_lipsync_scene",function()
        local id,uid,fps=net.ReadUInt(32),net.ReadUInt(32),net.ReadUInt(8)
        local p=recipe.clean(util.JSONToTable(net.ReadString()))
        local len=net.ReadUInt(16)
        local data=net.ReadData(len)
        if not p or len%7~=0 or len>12607 then return end
        local current=epoch
        local function resolve(n)
            if epoch~=current then return end
            local sa,c=editor()
            if c and sa then
                for _,ent in ipairs(c.Objects()) do
                    if IsValid(ent) and sa.UID(ent)==uid then
                        records[id]={id=id,ent=ent,p=p,result={bytes=data,first=p.first,fps=fps,n=len/7-1}}
                        if IsValid(window) and window.syncRecords then window.syncRecords() end
                        return
                    end
                end
            end
            if n>0 then timer.Simple(.3,function() resolve(n-1) end) end
        end
        resolve(15)
    end)
end

include("gmfm_lipsync/menubar.lua")(L,open)
if not concommand.GetTable().gmfm_lipsync then
    concommand.Add("gmfm_lipsync",function() open() end)
end
local function register()
    if not SPeditor or not SPeditor.Component then return end
    local comp = SPeditor.Component("saeditor")
    if not comp or not comp.SA or not comp.AddMenu then return end
    comp:AddMenu("object",function(menu,ent)
        if IsValid(ent) and ent:GetFlexNum()>0 and not ent:GetNW2Bool("gmfm_lips_track",false) then
            menu:AddOption(L("自动对口型","Auto Lip Sync"),function() open(ent) end)
        end
    end,"gmfm_auto_lipsync")
    timer.Remove("gmfm_lipsync_register")
end
timer.Create("gmfm_lipsync_register",1,120,register)
return {open=open,submit=submit,records=records}
