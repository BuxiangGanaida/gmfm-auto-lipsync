-- A local pixel glyph keeps the menu available without external materials.
local glyph={
    ".......kk.......",
    ".....kkppkk.....",
    "...kkhpppppkk...",
    "..khhppppppppk..",
    ".khhpppppppppvk.",
    ".khppppfppfppvk.",
    "kpppfffpfpffppvk",
    "kppffkffffkffpvk",
    "kpvffkffffkffpvk",
    "kpfrffffffffrfvk",
    "kvfffttttttfffvk",
    "kvfffkmmmmkfffvk",
    ".kvffkmrrmkffvk.",
    "..kkffkkkkffkk..",
    "....kkffffkk....",
    "......kkkk......"
}
local colors={
    k=Color(58,36,85), p=Color(169,130,242), h=Color(226,208,255),
    v=Color(117,81,188), f=Color(255,229,204), r=Color(255,134,153),
    t=Color(255,255,255), m=Color(149,41,79)
}
local function icon(size)
    local function px(i) return math.floor(i*size/16+.5) end
    local spans={}
    for y,row in ipairs(glyph) do
        local x=1
        while x<=#row do
            local key=row:sub(x,x)
            local last=row:find("[^"..key.."]",x+1) or #row+1
            if colors[key] then
                spans[#spans+1]={colors[key],px(x-1),px(y-1),px(last-1)-px(x-1),px(y)-px(y-1)}
            end
            x=last
        end
    end
    return function(x,y)
        for _,s in ipairs(spans) do
            surface.SetDrawColor(s[1])
            surface.DrawRect(x+s[2],y+s[3],s[4],s[5])
        end
    end
end

return function(L,open)
    local id="gmfm_lipsync_menu"
    local button
    local function refresh()
        if not IsValid(button) then return end
        local ui=SPeditor.UI
        local bar=button:GetParent()
        local pad=ui.S(8)
        local size=math.min(ui.S(16),bar:GetTall()-2)
        local label=L("自动对口型","Auto Lip Sync")
        local available=bar:GetWide()
        for _,child in ipairs(bar:GetChildren()) do
            if child~=button and child:IsVisible() then
                available=available-child:GetWide()
                if child.GetDockMargin then
                    local left,_,right=child:GetDockMargin()
                    available=available-left-right
                end
            end
        end
        surface.SetFont("SPeditor.Small")
        local width=pad*2+size+ui.S(5)+surface.GetTextSize(label)
        local compact=available<width
        button:SetWide(compact and size+pad or width)
        button:SetVisible(available>=size+pad)
        button:SetText(compact and "" or label)
        button:SetTextInset(pad+size+ui.S(5),0)
        button:SetTextColor(ui.ChromeText("MenuBar") or ui.PAL.TEXT)
        button:SetTooltip(label)
        local drawIcon=icon(size)
        button.Paint=function(self,w,h)
            ui.PaintChrome("MenuButton",self,w,h)
            drawIcon(compact and math.floor((w-size)/2) or pad,math.floor((h-size)/2))
        end
        bar:InvalidateLayout()
    end
    local function attach()
        local ui=SPeditor and SPeditor.UI
        local bar=ui and ui.TopBar
        if not IsValid(bar) or not ui.S or not ui.PaintChrome or not ui.ChromeText then return end
        if IsValid(button) and button:GetParent()==bar then refresh() return end
        if IsValid(bar.GMFMLipButton) then bar.GMFMLipButton:Remove() end
        button=vgui.Create("DButton",bar)
        bar.GMFMLipButton=button
        button:Dock(LEFT)
        button:SetFont("SPeditor.Small")
        button:SetContentAlignment(4)
        button.DoClick=function()
            local ent=SPeditor.Client.selected
            if IsValid(ent) and ent:GetNW2Bool("gmfm_lips_track",false) then
                ent=ent:GetNW2Entity("gmfm_lips_actor")
            end
            open(IsValid(ent) and ent or nil)
        end
        refresh()
    end
    hook.Add("SPeditor_UIBuilt",id,attach)
    for _,var in ipairs({"gmfm_lipsync_lang","gmod_language"}) do
        cvars.RemoveChangeCallback(var,id)
        cvars.AddChangeCallback(var,function() timer.Simple(0,refresh) end,id)
    end
    timer.Simple(0,attach)
end
