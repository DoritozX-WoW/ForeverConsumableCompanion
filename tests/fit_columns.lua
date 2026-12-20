local boot=...
local cfg={language=2,showCombat=true,showMissing=false,layoutMode=2,maxRows=5,maxColumns=23}
local ns,client=boot(cfg)
local L=ns.locale()
local function button(text)
    for _,f in ipairs(client.frames) do
        if f.text==text or f.caption and f.caption.text==text then return f end
    end
    error(text)
end
local function click(text)
    local b=button(text)
    b.scripts.OnClick(b)
    client.drain()
end
local function reload()
    client.fire("PLAYER_ENTERING_WORLD")
    client.drain()
end
UIParent:SetSize(1280,720)
world.class,world.tree,world.shadow="PRIEST",11608,false
world.bag={}
reload()
local fit=button(L.menuFit)
local menu=fit.parent
local panel=menu.parent
fit.scripts.OnEnter(fit)
assert(GameTooltip:IsOwned(fit) and client.lines()[2]==L.fitHint)
fit.scripts.OnLeave(fit)
assert(not GameTooltip:IsOwned(fit))
click(L.menuFit)
assert(cfg.layoutMode==2 and cfg.maxColumns==23) -- nothing visible
world.bag={[18269]=2,[13511]=1}
reload()
click(L.menuFit)
assert(cfg.layoutMode==1 and cfg.maxColumns==2 and cfg.maxRows==5)
local columns,rows
for _,f in ipairs(client.frames) do
    if f.kind=="Slider" and f.value==2 and f:IsShown() then columns=f end
    if f.kind=="Slider" and f.value==5 and not f:IsShown() then rows=f end
end
assert(columns and rows)
local drink=ns.engine.rows[50]
click(L.menuSort)
local layer
for _,f in ipairs(client.frames) do if f.row==drink then layer=f end end
layer.scripts.OnClick(layer,"RightButton")
assert(drink.panelPlaceholder)
click(L.menuFit)
assert(ns.sorting and cfg.maxColumns==1 and cfg.hiddenIcons[18269] and columns.value==1)
click(L.menuDone)
assert(not drink.visible)
world.slots[17]=nil
world.bag[20748]=1
reload()
assert(cfg.maxColumns==1) -- a one-shot operation
click(L.fitColumns)
assert(cfg.maxColumns==2 and cfg.maxRows==5)
cfg.hiddenIcons[18269]=nil
cfg.hideActiveBuffs=true
world.auras={{spellId=22789,name="Drink",icon=1,auraInstanceID=1,duration=900,timeMod=1,expirationTime=GetTime()+240}}
reload()
click(L.menuFit)
assert(not drink.visible and cfg.maxColumns==2)
cfg.showLastFiveMinutes=true
click(L.menuFit)
assert(drink.visible and cfg.maxColumns==3)
cfg.maxColumns=23
world.combat=true
click(L.menuFit)
assert(cfg.maxColumns==23)
world.combat=false
fit.scripts.OnClick(fit)
world.combat=true
client.drain()
assert(cfg.maxColumns==23)
world.combat=false
world.auras={}
for _,list in ipairs(ns.data.lists) do for _,id in ipairs(list) do world.bag[id]=3 end end
reload()

-- Compare the selected column count against the frame bounds actually rendered
-- by all 30 manual settings, including the header and separate lower sections.
local function compare(text)
    local order,hidden=cfg.iconOrder,cfg.hiddenIcons
    cfg.layoutMode=1
    local expected,area,edge
    for n=1,30 do
        cfg.maxColumns=n
        ns.render()
        local w,h=panel.width,panel.height
        if cfg.showQuickMenu then w,h=math.max(w,menu.width),h+menu.height+2
        elseif not cfg.locked then w,h=math.max(w,180),h+24 end
        w,h=w*cfg.scale,h*cfg.scale
        local a,m=w*h,math.max(w,h)
        if w<=UIParent.width and h<=UIParent.height and
            (not area or a<area or a==area and m<edge) then expected,area,edge=n,a,m end
    end
    cfg.layoutMode,cfg.maxColumns=2,23
    ns.render()
    click(text)
    assert(expected and cfg.maxColumns==expected and cfg.layoutMode==1)
    assert(cfg.iconOrder==order and cfg.hiddenIcons==hidden and cfg.maxRows==5)
end
cfg.iconOrder={50,6,30}
cfg.separateWeapons=true
compare(L.menuFit)
cfg.language=3
cfg.showCategories=true
cfg.scale=1.25
cfg.iconSpacing=12
ns.configure()
client.drain()
ns.refreshSettings()
compare(ns.locale().fitColumns)
cfg.showQuickMenu=false
cfg.showEffectText=false
cfg.separateWeapons=false
compare(ns.locale().fitColumns)
cfg.locked=true
cfg.iconSpacing=0
ns.position()
compare(ns.locale().fitColumns)
UIParent:SetSize(30,30)
cfg.layoutMode,cfg.maxColumns=2,17
click(ns.locale().fitColumns)
assert(cfg.layoutMode==2 and cfg.maxColumns==17)
print("PASS one-click column fitting, measured area, settings, hidden items, active buffs and combat")
