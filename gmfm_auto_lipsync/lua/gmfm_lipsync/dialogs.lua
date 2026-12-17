-- First-run help and the per-model vowel inspector.
local M={}
local ink,paper=Color(23,36,51),Color(243,247,252)
local bright,muted,accent=Color(244,249,255),Color(196,214,231),Color(107,225,202)
local function control(parent,kind,x,y,width,height,label)
    local v=vgui.Create(kind,parent)
    v:SetPos(x,y)
    v:SetSize(width,height)
    if label then v:SetText(label) end
    if kind=="DLabel" then
        v:SetTextColor(bright)
    elseif kind=="DButton" then
        v:SetTextColor(ink)
        v.Paint=function(self,w,h)
            draw.RoundedBox(4,0,0,w,h,self:IsHovered() and Color(197,230,246) or self.primary and accent or paper)
        end
    end
    return v
end

local function dialog(owner,width,height,title)
    local w=vgui.Create("DFrame")
    w:SetSize(width,height)
    w:SetTitle("")
    w:ShowCloseButton(false)
    w:SetDraggable(true)
    w.Paint=function(_,x,y)
        draw.RoundedBox(8,0,0,x,y,Color(23,31,43))
        draw.SimpleText(w.pageTitle or title,"DermaDefaultBold",15,20,bright,0,1)
        draw.RoundedBox(0,0,39,x,2,accent)
    end
    local close=control(w,"DButton",width-42,6,32,27,"×")
    close.DoClick=function() w:Close() end
    w:Center()
    w:MakePopup()
    owner:SetVisible(false)
    local old=w.Think
    w.Think=function(self)
        if not IsValid(owner) then self:Remove() return end
        old(self)
    end
    w.OnRemove=function()
        if IsValid(owner) then owner:SetVisible(true) owner:MakePopup() end
    end
    return w
end

function M.guide(owner,L,more,first)
    local width=math.min(538,ScrW()-16)
    local height=math.min(538,ScrH()-16)
    local w=dialog(owner,width,height,L("自动对口型 · 快速入门","Auto Lip Sync · Quick start"))
    local items={
        {L("01   选择角色","01   Choose a character"),
         L("选中角色后点顶部「自动对口型」，也可在「目标角色」切换。","Select a speaker and click Auto Lip Sync at the top. Switch speakers under Character.")},
        {L("02   确认元音","02   Check the vowels"),
         L("默认自动匹配。在高级设置的「模型嘴型映射」中预览 A、E、I、O、U，按需调整并保存。","Check auto-matched A, E, I, O, U in Advanced → Model flex mapping. Preview, adjust and save.")},
        {L("03   生成新片段","03   Generate a clip"),
         L("文字用台词，语音用 WAV，联合用两者。移好播放头，点「生成新片段」。","Text uses words, Audio a WAV, Combined both. Set the playhead and click Generate new.")},
        {L("04   独立嘴型轨","04   Separate lip track"),
         L("单人模式下，展开带喇叭的「嘴型」对象调口型，在角色本体调眉眼。播放需保留插件。","In single player, edit speech under Lip Sync and expressions on the actor. Keep the addon installed.")},
        {L("05   修改或删除","05   Revise or remove"),
         L("选中片段后点「更新嘴型」或「删除片段」。更新保留起点。Ctrl+Z 撤销，? 重看引导。","Select a clip to update or remove it. Updates keep its start. Ctrl+Z undoes. ? reopens this guide.")}
    }
    if width>=475 then
        local credit=control(w,"DLabel",width-222,6,167,27,"BiliBili:不想干挨打")
        credit:SetContentAlignment(6)
        credit:SetTextColor(muted)
    end
    local function page(items)
        local scroll=control(w,"DScrollPanel",14,48,width-20,height-105)
        for _,v in ipairs(items) do
            local heading=control(scroll,"DLabel",0,0,width-48,23,v[1])
            heading:Dock(TOP)
            heading:SetTextColor(accent)
            heading:SetFont("DermaDefaultBold")
            local desc=control(scroll,"DLabel",0,0,width-48,47,v[2])
            desc:Dock(TOP)
            desc:DockMargin(0,1,10,9)
            desc:SetTextColor(muted)
            desc:SetWrap(true)
            desc:SetAutoStretchVertical(true)
        end
        return scroll
    end
    local intro=page(items)
    local topics={
        L("文字读音","Pronunciation"),L("时间标记","Timing tags"),
        L("语音与联合","Audio and Combined"),L("帧率与片段","Frame rate and clips"),
        L("嘴型轨与设置","Lip tracks and settings"),L("保存与分享","Saving and sharing")
    }
    local tips={}
    for i,line in ipairs(string.Explode("\n\n",more())) do
        tips[i]={topics[i] or "",line}
    end
    local extended=page(tips)
    extended:SetVisible(false)
    local y=height-45
    local help=control(w,"DButton",14,y,150,32,L("语法与说明","Syntax & tips"))
    help.DoClick=function()
        local showTips=not extended:IsVisible()
        extended:SetVisible(showTips)
        intro:SetVisible(not showTips)
        w.pageTitle=showTips and L("自动对口型 · 语法与说明","Auto Lip Sync · Syntax & tips") or nil
        help:SetText(showTips and L("快速入门","Quick start") or L("语法与说明","Syntax & tips"))
    end
    if first then
        local skip=control(w,"DButton",width-238,y,78,32,L("跳过","Skip"))
        skip.DoClick=function() w:Close() end
    end
    local done=control(w,"DButton",width-152,y,138,32,first and L("开始使用","Get started") or L("返回","Back"))
    done.primary=true
    done.DoClick=function() w:Close() end
end

function M.mapping(owner,api,sa,actor,mapping,gain,onSave)
    local L=api.L
    local model=actor:GetModel()
    local width=math.min(448,ScrW()-16)
    local pop=dialog(owner,width,390,L("模型嘴型映射","Model flex mapping"))
    pop:SetPos(ScrW()-width-18,math.max(8,(ScrH()-390)/2))
    local draft=table.Copy(mapping)
    local auto,_,ids=api.profile(sa,actor)
    local function valid()
        return IsValid(owner) and IsValid(actor) and actor:GetModel()==model
    end
    local status=control(pop,"DLabel",14,272,width-28,60,"")
    status:SetWrap(true)
    local function notice(s,bad)
        status:SetTextColor(bad and Color(255,202,140) or muted)
        status:SetText(s)
    end
    local tip=L("暂停后点「预览」，在主视口查看角色。预览自动结束，不写关键帧。","Pause and click Preview to watch the actor in the viewport. Preview ends automatically. No keys are written.")
    notice(tip)
    local vowels={{"A",1},{"E",4},{"I",2},{"O",5},{"U",3}}
    for row,item in ipairs(vowels) do
        local ch,index=item[1],item[2]
        local y=53+(row-1)*43
        local label=control(pop,"DLabel",16,y,30,32,ch)
        label:SetFont("DermaDefaultBold")
        label:SetTextColor(accent)
        local drop=control(pop,"DComboBox",44,y,width-162,32)
        drop:SetSortItems(false)
        drop:SetTextColor(ink)
        drop.Paint=function(_,w,h) draw.RoundedBox(4,0,0,w,h,paper) end
        local name=ids and ids[index] and actor:GetFlexName(ids[index])
        local caption=L("自动 · ","Auto · ")..(name or (auto and L("组合映射","Blended") or L("未匹配","Unmapped")))
        drop:AddChoice(caption,"")
        for j=0,actor:GetFlexNum()-1 do
            local flex=actor:GetFlexName(j)
            if api.recipe.mouth(flex) then drop:AddChoice(flex,flex) end
        end
        drop:SetValue(draft[ch] or caption)
        drop.OnSelect=function(_,_,_,value)
            api.preview(pop)
            draft[ch]=value~="" and value or nil
            notice(tip)
        end
        local btn=control(pop,"DButton",width-108,y,94,32,L("预览 ","Preview ")..ch)
        btn.DoClick=function()
            if not valid() then pop:Close() return end
            if sa.playing or sa.rendering then return notice(L("请先暂停播放或渲染。","Pause playback or rendering first."),true) end
            local project=api.profile(sa,actor,draft)
            if not project then return notice(api.message("mapped"),true) end
            local unit={0,0,0,0,0,0,0}
            unit[index]=1
            local sample=project(unit,gain/100)
            local moves=false
            for _,v in pairs(sample) do if math.abs(v)>.001 then moves=true end end
            if not moves then return notice(L("此元音没有可用通道，请手动指定。","Choose a control for this vowel."),true) end
            if auto then
                for id in pairs(auto(unit,0)) do if not sample[id] then sample[id]=0 end end
            end
            api.preview(pop,actor,sample)
            notice(L("主视口预览 · ","Viewport preview · ")..ch.."   "..math.Round(gain).."%")
        end
    end
    local save=control(pop,"DButton",14,339,width-28,34,L("保存到此模型","Save for this model"))
    save.primary=true
    save.DoClick=function()
        if not valid() then pop:Close() return end
        if not api.profile(sa,actor,draft) then return notice(api.message("mapped"),true) end
        api.preview(pop)
        onSave(draft)
        pop:Close()
    end
end
return M
