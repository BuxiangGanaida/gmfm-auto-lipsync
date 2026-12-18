local dialogs=include("gmfm_lipsync/dialogs.lua")
local picker=include("gmfm_lipsync/audio_picker.lua")
local ink, paper = Color(23,36,51), Color(243,247,252)
local bright, muted = Color(244,249,255), Color(181,201,222)
local function entry(el)
    el:SetTextColor(ink)
    el:SetCursorColor(ink)
    el:SetHighlightColor(Color(133,202,245))
    el.Paint=function(self,x,y)
        draw.RoundedBox(4,0,0,x,y,self:IsEnabled() and paper or Color(193,206,219))
        self:DrawTextEntryText(ink,self:GetHighlightColor(),ink)
        if self:GetText()=="" and self:GetPlaceholderText() and not self:HasFocus() then
            draw.SimpleText(self:GetPlaceholderText(),"DermaDefault",6,7,Color(65,84,109))
        end
    end
end
-- UTF-8 caret offsets, zero-based and half-open. Never normalize displayed text.
local function emphasisEdit(raw,lo,hi,style,normalize)
    if not lo or not hi then return end
    if lo>hi then lo,hi=hi,lo end
    if lo<0 or hi>utf8.len(raw) then return end
    local function slice(i,j)
        if i>=j then return "" end
        return utf8.sub(raw,i+1,j)
    end
    local normalized=normalize(raw):lower()
    local from=1
    while true do
        local a,b,key=normalized:find("{([a-z]+):[^{}]+}",from)
        if not a then break end
        if key=="soft" or key=="strong" then
            local start,stop=utf8.len(normalized:sub(1,a-1)),utf8.len(normalized:sub(1,b))
            if lo>=start and hi<=stop and (lo<stop or lo==hi) then
                local body=slice(start+#key+2,stop-1)
                local part=style and ("{"..style..":"..body.."}") or body
                return slice(0,start)..part..slice(stop,utf8.len(raw)),start+utf8.len(part)
            end
        end
        from=b+1
    end
    if lo==hi or not style then return nil,"range" end
    local body=slice(lo,hi)
    if not body:find("%S") or normalize(body):find("[{}]") or normalize(slice(0,lo)):find("{[^}]*$") then return end
    local part="{"..style..":"..body.."}"
    return slice(0,lo)..part..slice(hi,utf8.len(raw)),lo+utf8.len(part)
end
local function selectedSpan(raw,pos,sel)
    if type(sel)~="string" or sel=="" then return end
    local len=utf8.len(sel)
    local left=pos>=len and utf8.sub(raw,pos-len+1,pos)==sel
    local right=pos+len<=utf8.len(raw) and utf8.sub(raw,pos+1,pos+len)==sel
    if left and not right then return pos-len,pos end
    if right and not left then return pos,pos+len end
    return nil,nil,"ambiguous"
end

return function(api)
local L,cn=api.L,api.cn
local seen=CreateClientConVar("gmfm_lipsync_intro","0",true,false)
local follow=CreateClientConVar("gmfm_lipsync_playhead","1",true,false)
local advanced=CreateClientConVar("gmfm_lipsync_advanced","0",true,false)
-- Drafts live in client memory for this scene only. Never persist unsent lines.
local drafts=setmetatable({}, {__mode="k"})
local unassigned={}
hook.Add("SPeditor_SceneLoaded","gmfm_lipsync_drafts",function() table.Empty(drafts) end)
local prefs="gmfm_auto_lipsync/preferences.json"
local function read()
    local t=util.JSONToTable(file.Read(prefs,"DATA") or "{}")
    if type(t)~="table" then t={} end
    if type(t.models)~="table" then t.models={} end
    return t
end
local function open(ent,state,selection)
    local sa,c = api.editor()
    if not sa or not c or not c.active then
        notification.AddLegacy(L("请先打开 GM:FM","Open GM:FM first."),1,4)
        return
    end
    local w = vgui.Create("DFrame")
    api.setWindow(w)
    local detailed=advanced:GetBool()
    local settings=read()
    local defaults=api.recipe.defaults
    -- Migrate the untouched previous preset once. Clip recipes remain intact.
    local remembered=settings.defaults
    if type(remembered)~="table" then settings.defaults=nil
    elseif not remembered.tuned and remembered.gain==85 and remembered.smooth==.32 then
        remembered.gain,remembered.smooth=defaults.gain,defaults.smooth
    end
    w:SetSize(math.min(514,ScrW()-16),math.min(736,ScrH()-16))
    w:SetTitle("")
    w:ShowCloseButton(false)
    if IsValid(w.lblTitle) then w.lblTitle:SetTextColor(bright) end
    w:SetDraggable(true)
    w:Center()
    w:MakePopup()
    w.Paint=function(_,x,y)
        draw.RoundedBox(8,0,0,x,y,Color(23,31,43))
        draw.RoundedBox(0,0,39,x,2,Color(90,213,194))
        draw.SimpleText(L("自动对口型","Auto Lip Sync"),"DermaDefaultBold",14,20,bright,0,1)
    end
    local scroll = vgui.Create("DScrollPanel",w)
    scroll:SetPos(14,53)
    scroll:SetSize(w:GetWide()-26,w:GetTall()-60)
    local panel = vgui.Create("DPanel",scroll)
    panel:SetSize(w:GetWide()-46,676)
    panel:SetPaintBackground(false)
    local width=panel:GetWide()
    local function make(class,x,y,a,b,label)
        local el = vgui.Create(class,panel)
        el:SetPos(x,y)
        el:SetSize(a,b)
        if label then el:SetText(label) end
        if class=="DLabel" then el:SetTextColor(bright)
        elseif class=="DCheckBoxLabel" then el.Label:SetTextColor(bright)
        elseif class=="DTextEntry" or class=="DNumberWang" then entry(el)
        elseif class=="DButton" or class=="DComboBox" then
            el:SetTextColor(ink)
            el.Paint=function(self,sx,sy)
                local bg=self:IsHovered() and Color(200,233,251) or paper
                draw.RoundedBox(4,0,0,sx,sy,self:IsEnabled() and bg or Color(173,192,210))
            end
        end
        return el
    end
    local function button(x,y,a,txt,fn)
        local b=make("DButton",x,y,a,28,txt)
        b.DoClick=fn
        return b
    end
    local function combo(x,y,a)
        local b=make("DComboBox",x,y,a,28)
        b:SetSortItems(false)
        return b
    end
    local function slider(y,label,lo,hi,initial)
        local b=make("DNumSlider",0,y,width,28,label)
        b.Label:SetTextColor(bright)
        entry(b.TextArea)
        b.TextArea:SetWide(66)
        b:SetMinMax(lo,hi)
        b:SetDecimals(hi==200 and 1 or 2)
        b:SetValue(initial)
        return b
    end
    local selected,choice,clip,prior,mapping,spoken
    local restore,params,layout,refresh,execute,estimate
    local function tool(x,width,txt,tip,fn)
        local b=button(0,0,width,txt,fn)
        b:SetParent(w)
        b:SetPos(w:GetWide()-x,6)
        b:SetTooltip(tip)
        b:SetTextColor(bright)
        b.Paint=function(el,a,h) draw.RoundedBox(4,0,0,a,h,el:IsHovered() and Color(56,91,107) or Color(43,59,77)) end
        return b
    end
    local function reopen()
        local x,y=w:GetPos()
        local nextWindow=open(selected,params(),prior)
        if IsValid(nextWindow) then
            nextWindow:SetPos(x,math.Clamp(y,0,ScrH()-nextWindow:GetTall()))
        end
    end
    tool(42,32,"×",L("关闭","Close"),function() w:Close() end)
    local function details()
        return L(
            "文字模式输入中文、拼音或英文。自动判断有歧义时，在高级模式指定读法。\n\n{x1.5:快说} 局部变速，啊{+0.3} 延长，{0.5s} 停顿，{2s:谢谢} 定长。支持全角符号，请勿嵌套。\n\n语音和联合模式可选时间线或浏览 PCM WAV。浏览时可选仅分析或添加到音轨。联合模式填写对应原话，不加时间标记。\n\n建议 30 FPS，快速连读可用 60。单段最多 30 秒或 1800 帧。更新保留起点。移动仅移动嘴型。\n\n单人默认将嘴型键写到隐藏的「嘴型」对象，需保留插件才能驱动角色。旧片段仍用原表情轨。恢复默认参数会重置总时长，不改变台词或起始帧。\n\n单人工程会随场景保存台词及嘴型设置，不嵌入录音。分享工程前请检查台词。",
            "Enter Chinese, pinyin or English. Set pronunciation under Advanced if Auto guesses incorrectly.\n\n{x1.5:quick} speed, go{+0.3} extension, {0.5s} rest, {2s:thank you} duration. Full-width marks work. No nesting.\n\nChoose a timeline PCM WAV or browse to analyze a file or add it to the timeline. Combined needs matching words without timing tags.\n\nTry 30 FPS or 60 for fast lines. Up to 30 s or 1800 frames. Update keeps the start. Move shifts mouth keys only.\n\nSingle player uses a hidden Lip Sync object. Keep this addon to drive the actor. Existing face clips stay on the actor. Reset clears fixed length but keeps text and start.\n\nSingle-player scenes include the transcript and settings. Audio is not embedded. Check text before sharing."
        )
    end
    tool(82,34,"?",L("快速入门与帮助","Guide and help"),function()
        dialogs.guide(w,L,details,false)
    end)
    tool(139,51,L("EN","中文"),L("语言","Language"),function()
        api.language:SetString(cn() and "en" or "zh")
        reopen()
    end)
    tool(243,98,detailed and L("返回简洁","Basic") or L("高级设置","Advanced"),L("切换操作模式","Switch mode"),function()
        advanced:SetBool(not detailed)
        reopen()
    end)
    local indent=112
    local function label(zh,en)
        local el=make("DLabel",0,0,indent-4,28,L(zh,en))
        el:SetTextColor(bright)
        return el
    end
    local actorLabel=label("目标角色","Character")
    local modeLabel=label("生成方式","Mode")
    local textLabel=label("台词内容","Dialogue")
    local audioLabel=label("音频来源","WAV file")
    local actor=combo(indent,0,width-indent)
    local modeButtons={}
    local clips=combo(98,0,width-200)
    local browse=button(width-94,0,94,L("浏览…","Browse…"))
    local text=make("DTextEntry",0,0,width,70)
    text:SetMultiline(true)
    text:SetPlaceholderText(L("输入中文、拼音或英文台词","Enter Mandarin, pinyin or English"))
    local feedback
    local pauseBox=make("DNumberWang",width-268,0,86,28)
    pauseBox:SetDecimals(2)
    pauseBox:SetInterval(.1)
    pauseBox:SetMinMax(.01,30)
    pauseBox:SetValue(state and state.pauseSeconds or defaults.pauseSeconds)
    pauseBox:SetTooltip(L("停顿秒数，默认 0.1 秒","Seconds of silence, default 0.1"))
    local secondsLabel=make("DLabel",width-176,0,24,28,L("秒","s"))
    local caret
    local mark,marked,span,markButton
    -- Some TextEntry builds expose only the caret. Track a drag in
    -- character offsets and discard it if the buffer or caret changes.
    local drag,startPos,endPos,source
    local function forgetDrag()
        drag,startPos,endPos,source=nil,nil,nil,nil
    end
    local function rememberSpan(self)
        caret=self:GetCaretPos()
        local raw=self:GetValue()
        local down=input.IsMouseDown(MOUSE_LEFT)
        if source~=raw then forgetDrag() end
        if down and not drag and self:IsHovered() and self:HasFocus() then
            drag,startPos,source=true,caret,raw
        end
        if drag then
            endPos=caret
            if not down then drag=false end
        elseif endPos~=caret then forgetDrag() end
        span=nil
        if type(self.GetSelectedText)=="function" then
            local ok,sel=pcall(self.GetSelectedText,self)
            if ok and type(sel)=="string" and sel~="" then span={self:GetValue(),sel} end
        end
    end
    local function clearSpan()
        mark,marked,span=nil,nil,nil
        forgetDrag()
        markButton:SetText(L("标起点","Mark start"))
    end
    local count=detailed and 4 or 3
    local unit=math.floor((width+6)/count)-6
    local offset=detailed and unit+6 or 0
    markButton=button(0,0,unit,L("标起点","Mark start"),function()
        if mark and marked==text:GetValue() then clearSpan() return end
        marked=text:GetValue()
        mark=caret or utf8.len(marked)
        markButton:SetText(L("取消标记","Cancel mark"))
        feedback(L("将光标移到结束位置，再点轻声或强调。","Move the caret to the end, then choose Soft or Strong."))
        text:RequestFocus()
        text:SetCaretPos(mark)
    end)
    local function applyStyle(style)
        if text:HasFocus() then rememberSpan(text) end
        local raw=text:GetValue()
        local pos=caret or utf8.len(raw)
        local lo,hi=pos,pos
        if mark and marked==raw then lo=mark
        elseif span and span[1]==raw then
            lo,hi=selectedSpan(raw,pos,span[2])
            if not lo and source==raw and endPos==pos and startPos~=pos then lo,hi=startPos,pos end
            if not lo then return feedback(L("请重新拖选，或在高级设置中标起点。","Select again or use Mark start in Advanced."),true) end
        elseif source==raw and endPos==pos and startPos~=pos then lo,hi=startPos,pos
        end
        local value,after=emphasisEdit(raw,lo,hi,style,api.normalize)
        if not value then
            if after=="range" then return feedback(L("请拖选文字，或将光标放在已有强度标记内。","Drag to select text or click inside a Soft or Strong tag."),true) end
            return feedback(L("请避开时间标记和空白。","Avoid timing tags and blank ranges."),true)
        end
        if #value>4096 then return feedback(L("台词过长。","Dialogue too long."),true) end
        clearSpan()
        text:SetText(value)
        text:RequestFocus()
        text:SetCaretPos(after)
        caret=after
        timer.Simple(0,function()
            if IsValid(text) and text:GetValue()==value and text:HasFocus() then text:SetCaretPos(after) end
        end)
        feedback(L("已修改台词标记，生成或更新后生效。","Tag edited. Generate or update to apply."))
    end
    local soft=button(offset,0,unit,L("轻声","Soft"),function() applyStyle("soft") end)
    local normal=button(offset+unit+6,0,unit,L("正常","Normal"),function() applyStyle(nil) end)
    local strong=button(offset+2*(unit+6),0,width-offset-2*(unit+6),L("强调","Strong"),function() applyStyle("strong") end)
    for _,b in ipairs({markButton,soft,normal,strong}) do
        b:SetTooltip(not detailed and L("拖选文字后选择强度。点进已有标记，选正常即可取消。","Drag to select words. Click inside a tag and choose Normal to remove it.") or L("拖选文字，或标起点后移动光标。光标在标记内可修改整段，正常移除标记。","Drag to select text or mark the start and move the caret. Inside a tag, edit the whole tag or use Normal to remove it."))
    end

    local originalBlur=text.OnLoseFocus
    text.OnLoseFocus=function(self)
        rememberSpan(self)
        originalBlur(self)
    end
    local addPause=button(width-150,0,150,L("插入停顿","Insert Pause"),function()
        local raw=text:GetValue()
        local pos=math.Clamp(caret or utf8.len(raw),0,utf8.len(raw))
        local left=pos>0 and utf8.sub(raw,1,pos) or ""
        local right=utf8.sub(raw,pos+1)
        local seconds=pauseBox:GetValue()
        if seconds<=0 or seconds>30 or math.Round(seconds*sa.fps)<1 then
            feedback(L("停顿至少占一帧，最长 30 秒。","Use at least one frame and up to 30 seconds."),true)
            return
        end
        if api.normalize(left):match("{[^}]*$") then
            feedback(L("请将光标放在时间标记外。","Place the caret outside a timing tag."),true)
            return
        end
        local tag="{"..string.format("%.2f",seconds):gsub(",","."):gsub("0+$",""):gsub("%.$","").."s}"
        local value=left..tag..right
        local nextPos=pos+#tag
        text:SetText(value)
        text:RequestFocus()
        text:SetCaretPos(nextPos)
        caret=nextPos
        timer.Simple(0,function()
            if IsValid(text) and text:GetValue()==value and text:HasFocus() then text:SetCaretPos(nextPos) end
        end)
        feedback(L("已插入停顿  ","Pause inserted  ")..tag)
    end)
    addPause:SetTooltip(L("在光标处插入停顿，仍可直接编辑标记。","Insert at the caret. You can edit the tag directly."))
    local pronunci=combo(0,0,width)
    pronunci:AddChoice(L("读音 · 自动判断中英混合","Speech · Auto (mixed)"),"auto")
    pronunci:AddChoice(L("读音 · 英文字母按英语读","Speech · English for Latin text"),"en")
    pronunci:AddChoice(L("读音 · 英文字母按拼音读","Speech · Pinyin for Latin text"),"pinyin")
    pronunci.OnSelect=function(_,_,_,v) spoken=v end
    local startLabel=label("起始帧","Start frame")
    local first=make("DNumberWang",indent,0,87,28)
    first:SetMinMax(0,sa.frames)
    first:SetDecimals(0)
    local use=make("DCheckBoxLabel",indent+98,0,153,26,L("自动获取播放头","Auto Playhead"))
    use:SetTooltip(L("新建和移动使用当前播放头。更新片段始终保留原起点。","New clips and moves use the playhead. Updates always keep the clip start."))
    use:SetChecked(follow:GetBool())
    local function startFrame()
        return math.Clamp(math.Round(use:GetChecked() and sa.frame or first:GetValue()),0,sa.frames)
    end
    local function followFrame()
        if use:GetChecked() then
            local f=startFrame()
            if first:GetValue()~=f then first:SetValue(f) end
        end
    end
    use.OnChange=function()
        follow:SetBool(use:GetChecked())
        first:SetEnabled(not use:GetChecked())
        followFrame()
    end
    first:SetEnabled(not use:GetChecked())
    local rate=make("DLabel",width-91,0,91,28,sa.fps.." FPS")
    rate:SetContentAlignment(6)
    rate:SetTooltip(L("建议 30 FPS，快速连读或特写可用 60 FPS。","30 FPS for dialogue, 60 for fast speech or close-ups."))
    local seconds=slider(0,L("时长 · 秒，0 自动","Length · 0 auto"),0,30,0)
    local speed=slider(0,L("语速倍数","Speech speed"),.5,2,1)
    local gain=slider(0,L("嘴型幅度 %","Mouth size %"),10,200,defaults.gain)
    local smooth=slider(0,L("平滑程度","Smoothing"),0,1,defaults.smooth)
    local pause=slider(0,L("标点停顿倍数","Pause scale"),.25,3,1)
    local replace=make("DCheckBoxLabel",0,0,width,24,L("新建时允许替换未归属的嘴型键","Replace unassigned mouth keys on creation"))
    local preview=make("DLabel",0,0,width-154,40,"")
    preview:SetWrap(true)
    preview:SetTextColor(muted)
    local status=make("DLabel",0,0,width,44,"")
    status:SetWrap(true)
    feedback=function(s,bad)
        status:SetTextColor(bad and Color(255,202,140) or Color(127,235,207))
        status:SetText(s)
    end
    local blend=combo(0,0,width)
    local modeVar,weightVar=GetConVar("gmfm_lipsync_blend"),GetConVar("gmfm_lipsync_weight")
    local weight=slider(0,L("独立嘴型占比 %","Lip share %"),0,100,weightVar and weightVar:GetInt() or 65)
    weight:SetDecimals(0)
    local mode=modeVar and modeVar:GetString() or "replace"
    local options={
        {"replace","覆盖 · 优先独立嘴型","Replace · lip track wins"},
        {"add","叠加 · 相加并限制幅度","Add · clamp the sum"},
        {"mix","混合 · 保留部分原表情","Mix · blend with face"}
    }
    for i,v in ipairs(options) do
        blend:AddChoice(L("全局合成  ","Global blend  ")..L(v[2],v[3]),v[1],v[1]==mode)
    end
    blend:SetTooltip(L("仅影响本机所有独立嘴型轨与原表情的同名通道，立即生效，不改键。","Applies immediately to shared channels on all separate lip tracks on this computer. Keys stay unchanged."))
    blend.OnSelect=function(_,_,_,v)
        mode=v
        if modeVar then modeVar:SetString(v) end
        layout()
    end
    weight.OnValueChanged=function(_,v)
        if weightVar then weightVar:SetInt(math.Round(math.Clamp(v,0,100))) end
    end
    local reset=button(width-148,0,148,L("恢复默认参数","Reset defaults"),function()
        local p=params()
        for k,v in pairs(defaults) do p[k]=v end
        p.replace=false
        pauseBox:SetValue(defaults.pauseSeconds)
        restore(p)
        settings.defaults=nil
        file.CreateDir("gmfm_auto_lipsync")
        file.Write(prefs,util.TableToJSON(settings))
        feedback(L("已恢复默认参数，未改动关键帧。","Defaults restored. Keys unchanged."))
    end)
    reset:SetTooltip(L("恢复语速、幅度、平滑和时间设置，保留台词、起点和模型映射。","Reset speech and timing. Keep dialogue, start and model mapping."))
    local hasClips=false
    local independent=make("DCheckBoxLabel",0,0,width,24,L("新片段使用独立嘴型轨","Use a separate track for new clips"))
    independent:SetChecked(game.SinglePlayer())
    independent:SetTooltip(L("每个角色使用一个隐藏的轨道对象。保留插件以播放，取消勾选可直接写进角色表情轨。","One hidden object per actor. Keep the addon to play it. Uncheck for direct face keys."))
    local title=make("DLabel",0,0,width,24,L("嘴型片段   /   表情轨 · 局部键","Lip Sync clips   /   Face track · local keys"))
    title:SetTextColor(Color(117,231,211))
    local segment=combo(0,0,width)
    local new=button(0,0,width,L("生成新片段","Generate new"),function() execute("new") end)
    local update=button(0,0,width,L("更新嘴型","Update Lip Sync"),function() execute("update") end)
    local col=math.floor((width-16)/3)
    local seek=button(0,0,col,L("定位片段","Go to clip"),function()
        if prior then sa.Seek(prior.result.first) first:SetValue(prior.result.first) end
    end)
    local move=button(col+8,0,col,L("移至起始帧","Move to start"),function() execute("move") end)
    local del=button(2*col+16,0,col,L("删除片段","Remove clip"),function() execute("delete") end)
    local function accent(_,x,y) draw.RoundedBox(4,0,0,x,y,Color(107,225,202)) end
    local function neutral(_,x,y) draw.RoundedBox(4,0,0,x,y,paper) end
    local clipsList
    local cachedWav,cachedLength
    local function audioKey()
        if choice=="text" or not clip then return "" end
        return table.concat({clip.path,clip.pitch or 100,clip.cin or 0,clip.cout or 0,sa.fps},"|")
    end
    local function change(key)
        choice=key
        if key~="text" then clipsList() end
        for name,b in pairs(modeButtons) do b.Paint=name==key and accent or neutral end
        layout()
    end
    local tab=math.floor((width-indent-12)/3)
    for i,v in ipairs({{"text","文字","Text"},{"audio","语音","Audio"},{"combined","联合","Combined"}}) do
        local key=v[1]
        modeButtons[key]=button(indent+(i-1)*(tab+6),0,tab,L(v[2],v[3]),function() change(key) end)
    end
    local map=button(0,0,width,L("模型嘴型映射…","Model flex mapping…"),function()
        if not IsValid(selected) then feedback(api.message("actor"),true) return end
        dialogs.mapping(w,api,sa,selected,mapping,gain:GetValue(),function(draft)
            mapping=draft
            settings.models[selected:GetModel()]=table.Copy(draft)
            file.CreateDir("gmfm_auto_lipsync")
            file.Write(prefs,util.TableToJSON(settings))
            feedback(L("已保存映射。点击生成或更新后生效。","Mapping saved. Generate or update to apply."))
        end)
    end)
    layout=function()
        local y=0
        local function row(visible,h,...)
            for _,el in ipairs({...}) do
                el:SetVisible(visible)
                if visible then el:SetY(y) end
            end
            if visible then y=y+h+7 end
        end
        local txt=choice=="text"
        local active=prior~=nil
        row(true,28,actorLabel,actor)
        row(true,28,modeLabel,modeButtons.text,modeButtons.audio,modeButtons.combined)
        row(not txt,28,audioLabel,clips,browse)
        row(txt,28,textLabel,pauseBox,secondsLabel,addPause)
        if not txt then row(choice=="combined",28,textLabel) end
        row(choice~="audio",70,text)
        markButton:SetVisible(txt and detailed)
        if txt and detailed then markButton:SetY(y) end
        row(txt,28,soft,normal,strong)
        row(detailed and choice~="audio",28,pronunci)
        startLabel:SetText(active and L("新建或移动","New / move") or L("起始帧","Start frame"))
        row(true,28,startLabel,first,use,rate)
        row(txt and (detailed or seconds:GetValue()>0),28,seconds)
        row(detailed and txt,28,speed)
        row(detailed and txt,28,pause)
        row(detailed,28,gain)
        row(detailed,28,smooth)
        row(detailed,28,map)
        row(detailed and game.SinglePlayer(),24,independent)
        row(detailed,24,replace)
        local separate=independent:GetChecked()
        if prior then separate=prior.p.separate==true end
        local showBlend=detailed and game.SinglePlayer() and separate
        row(showBlend,28,blend)
        row(showBlend and mode=="mix",28,weight)
        title:SetText(separate and L("嘴型片段   /   独立轨道","Lip Sync clips   /   Separate track") or L("嘴型片段   /   表情轨 · 局部键","Lip Sync clips   /   Face track · local keys"))
        row(true,40,preview,reset)
        row(hasClips,24,title)
        row(hasClips,28,segment)
        new:SetWide(active and math.floor(width/2)-4 or width)
        new.Paint=active and neutral or accent
        update:SetX(math.floor(width/2)+4)
        update:SetWide(math.floor(width/2)-4)
        update.Paint=accent
        update:SetVisible(active)
        if active then row(true,28,new,update) else row(true,28,new) end
        row(active,28,seek,move,del)
        row(true,44,status)
        panel:SetTall(y)
        w:SetTall(math.min(ScrH()-16,y+64))
        scroll:SetTall(w:GetTall()-60)
        if w:GetY()+w:GetTall()>ScrH() then w:SetY(math.max(0,ScrH()-w:GetTall()-8)) end
    end
    independent.OnChange=function() layout() end
    clipsList=function()
        cachedLength=nil
        clips:Clear()
        local prefix=clip and (clip.manual and L("文件  ","File  ") or (clip.f.." f  "))
        clips:SetValue(clip and (prefix..string.GetFileFromFilename(clip.path)) or L("选择时间线上的 WAV","Select a timeline WAV"))
        clips:SetTooltip(clip and clip.path or L("选择已添加至 GM:FM 的配音。","Select a recording on the timeline."))
        for _,v in ipairs(sa.sounds or {}) do
            if v.path and v.path:lower():match("%.wav$") then
                clips:AddChoice(v.f.." f  "..string.GetFileFromFilename(v.path),v)
            end
        end
    end
    clips.OnSelect=function(_,_,_,v)
        cachedLength=nil
        clip=v
        clips:SetTooltip(v.path)
        feedback("")
    end
    browse.DoClick=function()
        picker.open(w,api,sa,clip,startFrame(),entry,function(v)
            clip=v
            clipsList()
            feedback(v.manual and L("已选择文件，未添加到时间线。","File selected. Timeline unchanged.")
                or L("已添加到时间线 · Ctrl+Z 撤销添加","Added to timeline · Ctrl+Z to undo"))
        end)
    end
    restore=function(p)
        clearSpan()
        if p.separate~=nil and not prior then independent:SetChecked(game.SinglePlayer() and p.separate==true) end
        clip=p.clip
        text:SetText(p.text or "")
        caret=p.caret or utf8.len(text:GetValue())
        text:SetCaretPos(caret)
        if p.pauseSeconds then pauseBox:SetValue(p.pauseSeconds) end
        first:SetValue(use:GetChecked() and startFrame() or p.first or math.Round(sa.frame))
        seconds:SetValue(p.seconds or 0)
        gain:SetValue(p.gain or defaults.gain)
        smooth:SetValue(p.smooth or defaults.smooth)
        speed:SetValue(p.speed or 1)
        pause:SetValue(p.pause or 1)
        mapping=table.Copy(p.map or (IsValid(selected) and settings.models[selected:GetModel()]) or {})
        pronunci:ChooseOptionID(({auto=1,en=2,pinyin=3})[p.speech] or 1)
        replace:SetChecked(p.replace==true)
        change(p.mode or "text")
    end
    params=function()
        return {separate=independent:GetChecked(),caret=caret,pauseSeconds=pauseBox:GetValue(),first=startFrame(),mode=choice,speech=spoken,map=mapping,
          text=text:GetValue(),gain=gain:GetValue(),smooth=smooth:GetValue(),pause=pause:GetValue(),
          seconds=seconds:GetValue(),speed=speed:GetValue(),clip=clip,replace=detailed and replace:GetChecked(),ui=cn() and "zh" or "en"}
    end
    local function saveDraft()
        if not IsValid(text) or (selected and not IsValid(selected)) then return end
        local p=params()
        p.replace=false
        if text:HasFocus() then p.caret=text:GetCaretPos() end
        drafts[selected or unassigned]={p=p,id=prior and prior.id}
    end
    w.saveDraft=saveDraft
    local close=w.Close
    w.Close=function(self)
        saveDraft()
        return close(self)
    end
    local function resume(e)
        local d=drafts[e or unassigned]
        if not d then return end
        local r=d.id and api.records[d.id]
        if r and r.ent~=e then r=nil end
        return d.p,r
    end
    segment.OnSelect=function(_,_,_,r)
        prior=r or nil
        if prior then
            restore(prior.p)
            feedback(L("已选嘴型  ","Selected clip  ")..prior.result.first.." – "..(prior.result.first+prior.result.n).." f")
        else
            local p=params()
            p.first=startFrame()
            p.map=nil
            local preset=settings.defaults or defaults
            p.gain,p.smooth=preset.gain,preset.smooth
            p.text=""
            p.replace=false
            restore(p)
            feedback("")
        end
    end
    refresh=function(preferred)
        segment:Clear()
        segment:SetValue(L("新片段","New clip"))
        segment:AddChoice(L("＋ 新片段","＋ New clip"),false)
        local list={}
        for _,r in pairs(api.records) do if r.ent==selected then list[#list+1]=r end end
        table.sort(list,function(a,b) return a.result.first<b.result.first end)
        hasClips=#list>0
        local match
        for i,r in ipairs(list) do
            local a=r.result
            local label
            if r.p.mode=="audio" then
                label=string.GetFileFromFilename(r.p.clip.path)
            else
                local words=api.normalize(r.p.text):gsub("{[^{}]-:([^{}]+)}","%1"):gsub("{[^{}]*}"," "):gsub("%s+"," ")
                label=utf8.sub(words,1,15)
            end
            segment:AddChoice((r.p.separate and L("嘴型  ","Lip Sync  ") or L("表情  ","Face  "))..a.first.." – "..(a.first+a.n).."   "..label,r)
            if preferred==r then match=i+1 end
        end
        if match then segment:ChooseOptionID(match) else prior=nil layout() end
    end
    w.syncRecords=function(r)
        if not r or r.ent==selected then refresh(r) end
    end
    local last
    local opening=true
    actor:SetValue(L("选择角色","Select actor"))
    actor.OnSelect=function(_,_,_,e)
        if not opening and selected==e then return end
        local lastActor=selected
        if not opening then saveDraft() end
        selected=e
        prior=nil
        mapping=table.Copy(settings.models[e:GetModel()] or {})
        if opening then
            refresh()
        else
            local draft,r=resume(e)
            refresh(r)
            if draft then restore(draft)
            elseif IsValid(lastActor) then restore(settings.defaults or {}) end
        end
        local _,count=api.profile(sa,e,mapping)
        feedback(count and (count==0 and L("使用通用嘴型映射","Generic mouth mapping")
            or L("已匹配元音通道  ","Matched vowels  ")..count.." / 5") or api.message("flex"),not count)
    end
    local picked,total=nil,0
    for _,e in ipairs(c.Objects()) do
        if IsValid(e) and e:GetFlexNum()>0 and not e:GetNW2Bool("gmfm_lips_track",false) then
            total=total+1
            actor:AddChoice(c.DisplayName(e).."   #"..sa.UID(e),e)
            if e==(ent or c.selected) then picked=total end
        end
    end
    if picked or total==1 then actor:ChooseOptionID(picked or 1) end
    opening=false
    if not state and not selection then state,selection=resume(selected) end
    if not state and not selection then
        for _,r in pairs(api.records) do
            if r.ent==selected and (not selection or r.result.first>selection.result.first) then selection=r end
        end
    end
    refresh(selection)
    if state or not prior then restore(state or settings.defaults or {}) end
    w:Center()
    local function timingLine(a)
        return string.format("%d – %d f   ·   %.2f s",a.first,a.first+a.n,a.n/a.fps)
    end
    estimate=function()
        local p=params()
        if p.mode=="text" and p.text=="" then preview:SetText(L("输入台词后显示预计时长","Enter dialogue to estimate timing.")) return end
        if p.mode~="text" and not p.clip then preview:SetText(api.message("wav")) return end
        if #p.text>4096 then preview:SetText(api.message("invalid")) return end
        if prior then p.first=prior.result.first end
        -- Scrubbing must not re-read the entire recording on each frame.
        local a,err
        if p.mode~="text" and audioKey()==cachedWav and cachedLength
            and (p.mode=="audio" or not api.normalize(p.text):find("[{}]")) then
            a={first=p.first,n=cachedLength,fps=sa.fps}
        else
            a,err=api.plan(p,sa.fps,true)
            if p.mode~="text" then cachedWav,cachedLength=audioKey(),a and a.n end
        end
        if not a then preview:SetText(api.message(err)) return end
        local note=a.first+a.n>sa.frames and L("超出工程  ","Past end  ") or prior and L("更新  ","Update  ") or L("预计  ","Estimate  ")
        for _,r in pairs(api.records) do
            local b=r.result
            if r.ent==selected and r~=prior and a.first<=b.first+b.n and a.first+a.n>=b.first then
                note=L("片段重叠  ","Overlap  ") break
            end
        end
        preview:SetText(note..timingLine(a))
    end
    local due=0
    local think=w.Think
    w.Think=function(self)
        think(self)
        followFrame()
        if mark and marked~=text:GetValue() then clearSpan() end
        if text:HasFocus() then rememberSpan(text) end
        if RealTime()<due then return end
        due=RealTime()+.25
        local stamp=table.concat({choice,spoken,text:GetValue(),prior and prior.result.first or startFrame(),speed:GetValue(),seconds:GetValue(),
            pause:GetValue(),sa.fps,sa.frames,tostring(clip),audioKey(),tostring(prior)},"|")
        if last~=stamp then
            last=stamp
            rate:SetText(sa.fps.." FPS")
            first:SetMax(sa.frames)
            estimate()
        end
    end
    execute=function(action)
        local item=action~="new" and prior or nil
        if action~="new" and not item then return end
        local p=params()
        p.move=action=="move"
        if item then p.replace=false end
        if action=="update" then p.first=item.result.first end
        local target=selected
        feedback(L("正在处理…","Working…"))
        api.submit(target,p,item,action=="delete",function(code,r)
            if not IsValid(w) or selected~=target then return end
            if code~="ok" then feedback(api.message(code)..(code=="range" and r and ("   "..(r.first+r.n).." f") or ""),true) return end
            if action=="new" or action=="update" then
                settings.defaults={tuned=true,gain=r.p.gain,smooth=p.smooth,speed=p.speed,pause=p.pause,speech=p.speech}
                file.CreateDir("gmfm_auto_lipsync")
                file.Write(prefs,util.TableToJSON(settings))
            end
            local verb=action=="update" and L("已更新  ","Updated  ") or action=="move" and L("已移动  ","Moved  ") or L("已生成  ","Created  ")
            feedback((action=="delete" and L("已移除嘴型","Clip removed") or verb..timingLine(r.result)).."   ·   Ctrl+Z")
            replace:SetChecked(false)
        end)
    end
    if not seen:GetBool() then
        dialogs.guide(w,L,details,true)
        seen:SetBool(true)
    end
    return w
end
return open
end
