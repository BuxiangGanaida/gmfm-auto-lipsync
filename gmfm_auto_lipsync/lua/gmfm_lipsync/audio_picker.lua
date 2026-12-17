-- GM:FM stores sound paths relative to GAME, including user recordings in data/.
local M={}
local userFolder="data/speditor/sounds"
function M.path(raw)
    if type(raw)~="string" or raw:find("[%c:*?<>|\"]") then return end
    local path=raw:gsub("^%s+",""):gsub("%s+$",""):gsub("\\","/"):gsub("^garrysmod/","")
    if path:find("..",1,true) or path:find("//",1,true) or path:find("/./",1,true) then return end
    if not path:find("/",1,true) then path=userFolder.."/"..path end
    if #path>256 or not path:lower():match("/[^/]+%.wav$") then return end
    if path:match("^data/") or path:match("^sound/") then return path end
end

function M.open(owner,api,sa,current,first,entry,selected)
    local L=api.L
    local w=vgui.Create("DFrame")
    local width,height=math.min(610,ScrW()-16),math.min(462,ScrH()-16)
    w:SetSize(width,height)
    w:SetTitle(L("选择 WAV 文件","Choose a WAV file"))
    w.Paint=function(_,w,h)
        draw.RoundedBox(6,0,0,w,h,Color(23,31,43))
    end
    if IsValid(w.lblTitle) then w.lblTitle:SetTextColor(Color(245,250,255)) end
    w:Center()
    w:MakePopup()
    w:DoModal()
    local think=w.Think
    w.Think=function(self)
        if not IsValid(owner) then self:Close() return end
        think(self)
    end
    local function control(kind,x,y,a,b,text)
        local el=vgui.Create(kind,w)
        el:SetPos(x,y)
        el:SetSize(a,b)
        if text then el:SetText(text) end
        if kind=="DButton" then
            el:SetTextColor(Color(23,36,51))
            el.Paint=function(self,w,h)
                local bg=self:IsHovered() and Color(200,233,251) or Color(243,247,252)
                draw.RoundedBox(4,0,0,w,h,self:IsEnabled() and bg or Color(107,225,202))
            end
        end
        return el
    end
    local roots={}
    local col=math.floor((width-136)/3)
    local function rootButton(i,folder,name)
        roots[folder]=control("DButton",12+(i-1)*(col+6),34,col,28,name)
    end
    rootButton(1,userFolder,L("我的配音","My recordings"))
    rootButton(2,"sound",L("游戏声音","Game sounds"))
    rootButton(3,"data",L("全部数据目录","All data folders"))
    local refresh=control("DButton",width-104,34,92,28,L("刷新","Refresh"))
    local hint=control("DLabel",12,62,width-24,26,
        L("请先将 PCM WAV 放到 ","Copy PCM WAV files into ").."garrysmod/data/speditor/sounds/")
    hint:SetTextColor(Color(245,250,255))
    local pathBox=control("DTextEntry",12,height-109,width-24,28)
    entry(pathBox)
    pathBox:SetPlaceholderText(L("相对路径或文件名","Relative path or filename").."   ·   data/speditor/sounds/voice.wav")
    if current then pathBox:SetText(current.path) end
    local result=control("DLabel",12,height-79,width-24,28,
        L("「仅使用」不添加音轨。双击文件也可仅使用。","Double-click or choose Use only to leave the timeline unchanged."))
    result:SetTextColor(Color(245,250,255))
    local function fail(s)
        result:SetTextColor(Color(255,203,142))
        result:SetText(s)
    end
    local function choose(raw,add)
        local path=M.path(raw)
        if not path then return fail(L("请使用文件名或 data/、sound/ 相对路径。","Use a filename or a path under data/ or sound/.")) end
        local clip={manual=true,path=path,f=first,pitch=100,cin=0,cout=0}
        local info,err=api.plan({mode="audio",first=first,clip=clip},sa.fps,true)
        if not info then
            if err=="wav" then return fail(L("找不到文件或超过 64 MB，请检查相对路径。","File not found or over 64 MB. Check the relative path.")) end
            return fail(api.message(err))
        end
        if add then
            if first+info.n>sa.frames then return fail(L("超出工程时长，请调整起始帧或延长工程。","Past scene end. Change the start or extend the scene.")) end
            for _,v in ipairs(sa.sounds or {}) do
                if v.path==path and v.f==first then
                    return fail(L("此帧已有同一音频，请从时间线列表选择。","Already at this frame. Select it from the timeline list."))
                end
            end
            if #path>200 then return fail(L("原生音频路径最多 200 字节。","Timeline paths are limited to 200 bytes.")) end
            clip=sa.AddSound(path,{f=first,uid=0,voice=false})
            if not clip then return fail(L("无法添加到时间线。","Could not add to timeline.")) end
        end
        w:Close()
        if IsValid(owner) then selected(clip) end
    end
    local half=math.floor((width-32)/2)
    local use=control("DButton",12,height-46,half,34,L("仅使用 WAV","Use only"))
    use.DoClick=function() choose(pathBox:GetValue(),false) end
    pathBox.OnEnter=use.DoClick
    local add=control("DButton",20+half,height-46,half,34,L("添加到时间线并使用","Add to timeline and use").."  ·  "..first.." f")
    add:SetEnabled(type(sa.AddSound)=="function")
    add.DoClick=function() choose(pathBox:GetValue(),true) end
    local browser,root
    local function show(folder)
        if IsValid(browser) then browser:Remove() end
        if root and root~=folder then pathBox:SetText("") end
        root=folder
        for key,b in pairs(roots) do b:SetEnabled(key~=root) end
        browser=control("DFileBrowser",12,88,width-24,height-207)
        browser:SetPath("GAME")
        browser:SetBaseFolder(root)
        browser:SetName(root)
        browser:SetFileTypes("*.wav")
        browser:SetOpen(true)
        browser:SetCurrentFolder(root)
        browser.OnSelect=function(_,path) pathBox:SetText(path) end
        browser.OnDoubleClick=function(_,path) choose(path,false) end
    end
    for key,b in pairs(roots) do b.DoClick=function() show(key) end end
    refresh.DoClick=function() show(root) end
    if not file.IsDir("speditor/sounds","DATA") then file.CreateDir("speditor/sounds") end
    show(userFolder)
    return w
end
return M
