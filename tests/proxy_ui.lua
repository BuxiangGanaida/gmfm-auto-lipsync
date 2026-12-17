-- Lua 5.1 smoke test with simulated editor controls. No game files are loaded.
local function noop() end
local tick,clock,locale,pane= nil,0,'zh'
local function step() clock=clock+.25; tick() end
function RealTime() return clock end
function IsValid(p) return type(p)=='table' and not p.removed end
hook={Add=function(event,key,fn) assert(event=='Think'); tick=fn end}
math.Clamp=function(n,m,M) return math.max(m,math.min(n,M)) end
local function entity(track,spec)
    return {
        spec=spec,
        GetNW2Bool=function(self,key) assert(key=='gmfm_lips_track'); return track end,
        GetNW2String=function(self,key) assert(key=='gmfm_lips_channels'); return self.spec end
    }
end
local actor=entity(false)
local lip=entity(true,'0,3')
local other=entity(true,'3')
local function panel(parent)
    return {
        parent=parent,GetParent=function(self) return self.parent end,
        Dock=noop,DockMargin=noop,SetZPos=noop,SetMouseInputEnabled=noop,SetVisible=noop,
        SetTall=noop,SetTextColor=noop,SetFont=noop,SetText=function(self,t) self.text=t end,
        Remove=function(self) self.removed=true end
    }
end
local split=panel()
local host=panel(split)
local right=panel(split)
local originalTop,originalBottom=panel(right),panel(right)
split.GetLeft=function() return host end
split.GetRight=function() return right end
right.GetTop=function() return originalTop end
right.GetBottom=function() return originalBottom end
local tree=panel(host)
local c={active=true,selected=actor}
local ui={ObjectTree=tree,PAL={},S=function(i) return i end}
local objects={
    {ent=actor,name='Normal',custom=true},
    {ent=lip,name='Lip Sync #2',custom=true},
    {ent=other,name='Lip Sync #3',custom=true}
}
local function node(obj)
    local n=panel()
    n.ChildNodes={{label='face'},{label='eyes'},{label='legs'}}
    n.GetText=function() return obj.name end
    n.SetIcon=function(self,i) self.icon=i end
    n.GetExpanded=function(self) return self.expanded end
    n.SetExpanded=function(self,v) self.expanded=v end
    n.expanded=true
    n.Clear=function(self) self.ChildNodes={}; self.expanded=false end
    n.AddNode=function(self,title) local item={label=title}; table.insert(self.ChildNodes,item); return item end
    n.DoClick=function() c.selected=obj.ent end
    n.InvalidateLayout=noop
    return n
end
local rows={node(objects[1]),node(objects[2]),node(objects[3])}
tree.RootNode={ChildNodes={GetChildren=function() return rows end}}
c.BuildEntityList=function() return objects end
c.GetFlexList=function(e)
    local out={}
    for i,name in ipairs({'mouth_a','eyes','eyebrow','mouth_o'}) do
        out[i]={id=i-1,name=name,min=0,max=1,weight=.2}
    end
    return out
end
local edits={}
c.EditFlex=function(e,id,v) table.insert(edits,{e,id,v}) end
ui.Control=function(parent,spec)
    assert(parent==pane)
    table.insert(parent.fields,spec)
    return panel(parent)
end
SPeditor={UI=ui,Client=c,FlexGet=function(e,id) assert(e==c.selected); return id/10 end}
vgui={Create=function(class,p)
    local widget=panel(p)
    if class=='DScrollPanel' then
        assert(p==right)
        pane=widget
        widget.fields={}
    else
        assert(class=='DLabel')
        p.title=widget
    end
    return widget
end}

dofile("gmfm_auto_lipsync/lua/gmfm_lipsync/proxy_ui.lua")(function(zh,en) return locale=='zh' and zh or en end)
step()
assert(#rows[1].ChildNodes==3 and not pane and not rows[1].icon)
assert(#rows[2].ChildNodes==1 and rows[2].expanded and rows[2].icon)
rows[2].ChildNodes[1].DoClick()
step()
assert(c.selected==lip and pane.GMFMLipControls and #pane.fields==2)
assert(pane.fields[1].label=='mouth_a' and pane.fields[2].label=='mouth_o')
assert(pane.fields[2].getter()==.3)
pane.fields[2].onChange(.7)
assert(#edits==1 and edits[1][1]==lip and edits[1][2]==3 and edits[1][3]==.7)
local prev=pane
step()
assert(prev==pane)
c.selected=actor
prev.fields[2].onChange(.42)
step()
assert(#edits==1 and prev.removed and not originalTop.removed and not originalBottom.removed)
c.selected=other
step()
assert(#pane.fields==1 and pane.fields[1].label=='mouth_o')
locale='en'
step()
assert(pane.title.text=='Face / Mouth' and rows[2].ChildNodes[1].label=='Face / Mouth')
other.spec='0,3'
step()
assert(#pane.fields==2)
objects[1].name=objects[2].name
rows={node(objects[1]),node(objects[2])}
step()
assert(#rows[1].ChildNodes==3 and #rows[2].ChildNodes==3)
split.GetRight=nil
step()
assert(pane.removed)
c.active=false
step()
print('PASS proxy UI mock: nodes, duplicate labels, native edits, channel 0, stale selection, language, remapping, layout fallback')
