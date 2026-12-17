-- Scope the animation set editor to the active lip channels. The model, native
-- flex inventory, other objects' controls and animation tracks stay untouched.
return function(L)
    local icon = "icon16/sound.png"
    local sheet, owner, signature
    local marked = setmetatable({}, {__mode="k"})

    local function proxy(e)
        return IsValid(e) and e:GetNW2Bool("gmfm_lips_track",false)
    end

    -- GM:FM keeps the entity-to-node map local. Only match unambiguous,
    -- explicitly named hosts. Never infer a host from the displayed prefix.
    local function trimTree(tree, ui, c, title)
        local root = tree.RootNode
        if not IsValid(root) or not IsValid(root.ChildNodes) or not c.BuildEntityList then return end
        local names = {}
        for _,obj in ipairs(c.BuildEntityList()) do
            local name = obj.name
            if names[name] ~= nil then
                names[name] = false
            else
                names[name] = obj.custom and proxy(obj.ent) and obj.ent or false
            end
        end
        local rows = root.ChildNodes:GetChildren()
        local seen = {}
        for _,node in ipairs(rows) do
            if IsValid(node) and node.GetText then
                local label = node:GetText()
                if seen[label] then names[label] = false end
                seen[label] = true
            end
        end
        for _,node in ipairs(rows) do
            local e = IsValid(node) and node.GetText and names[node:GetText()]
            if e and tree.GetSelectedItem and IsValid(node.Label) then
                local selected = tree:GetSelectedItem()==node
                if node.GMFMLipHighlight~=selected then
                    node.GMFMLipHighlight=selected
                    node.Label:SetTextColor(selected and Color(255,255,255) or ui.PAL.TEXT)
                end
            end
            if e and node.SetIcon and node.Clear and node.AddNode and node.DoClick and marked[node] ~= title then
                marked[node] = title
                node:SetIcon(icon)
                if IsValid(node.ChildNodes) then
                    local expanded = node:GetExpanded()
                    node:Clear()
                    local child = node:AddNode(title,icon)
                    if ui.NodeColor then ui.NodeColor(child,ui.PAL.TEXT) end
                    child.DoClick = function()
                        if IsValid(node) and proxy(e) then node:DoClick() end
                    end
                    if expanded and not node:GetExpanded() then node:SetExpanded(true,true) end
                    node:InvalidateLayout()
                end
            end
        end
    end

    -- Resolve only the known tree / presets / controls layout. If GM:FM
    -- changes this arrangement, leave its original property editor visible.
    local function propertyPane(tree)
        local host = tree:GetParent()
        local split = IsValid(host) and host:GetParent()
        if not IsValid(split) or not split.GetLeft or not split.GetRight or split:GetLeft() ~= host then return end
        local right = split:GetRight()
        if IsValid(right) and right.GetTop and right.GetBottom and
            IsValid(right:GetTop()) and IsValid(right:GetBottom()) then return right end
    end

    local function close()
        if IsValid(sheet) then sheet:SetVisible(false) sheet:Remove() end
        sheet,owner,signature = nil,nil,nil
    end

    local function show(right,ui,c,e,title,channels)
        local allowed = {}
        for id in channels:gmatch("%d+") do allowed[tonumber(id)] = true end
        local col = ui.PAL
        local pane = vgui.Create("DScrollPanel",right)
        sheet,owner,signature = pane,e,channels..title
        pane.GMFMLipControls = true
        if pane.SetName then pane:SetName("GMFMLipControls") end
        pane:SetZPos(1000)
        pane:Dock(FILL)
        pane:SetMouseInputEnabled(true)
        pane.Paint = function(_,w,h)
            surface.SetDrawColor(col.LIST_BG)
            surface.DrawRect(0,0,w,h)
        end

        local header = vgui.Create("DLabel",pane)
        header:Dock(TOP)
        header:DockMargin(5,2,2,2)
        header:SetTall(ui.S(20))
        header:SetTextColor(col.TEXT)
        header:SetFont("SPeditor.Small")
        header:SetText(title)

        local n = 0
        for _,flex in ipairs(c.GetFlexList(e)) do
            local id = flex.id
            if allowed[id] then
                local row = ui.Control(pane,{
                    label=flex.name, min=flex.min, max=flex.max, value=flex.weight,
                    default=math.Clamp(0,flex.min,flex.max),
                    getter=function() return IsValid(e) and SPeditor.FlexGet(e,id) or nil end,
                    onChange=function(v)
                        if sheet==pane and c.selected==e and proxy(e) then c.EditFlex(e,id,v) end
                    end
                })
                n = n+1
                row.alt = n%2==1
            end
        end
        if n==0 then header:SetText(L("尚无嘴型通道","No lip channels")) end
    end

    local nextTree = 0
    hook.Add("Think","gmfm_lipsync_proxy_ui",function()
        local c = SPeditor and SPeditor.Client
        local ui = SPeditor and SPeditor.UI
        local tree = ui and ui.ObjectTree
        if not c or not c.active or not IsValid(tree) or not ui.PAL then
            if owner then close() end
            return
        end
        local title = L("表情 / 嘴型","Face / Mouth")
        if RealTime()>=nextTree then
            nextTree = RealTime()+0.15
            trimTree(tree,ui,c,title)
        end
        local e = c.selected
        if not proxy(e) or not ui.Control or not ui.S or not c.EditFlex or not c.GetFlexList or not SPeditor.FlexGet then
            if owner then close() end
            return
        end
        local channels = e:GetNW2String("gmfm_lips_channels","")
        local right = propertyPane(tree)
        if owner==e and signature==channels..title and IsValid(sheet) and sheet:GetParent()==right then return end
        close()
        if IsValid(right) then show(right,ui,c,e,title,channels) end
    end)
end
