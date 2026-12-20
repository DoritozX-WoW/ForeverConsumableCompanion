local boot=...
local saved={language=2,showMissing=false,showCombat=true,locked=true,maxColumns=8}
local ns,client
local function load()
    ns,client=boot(saved)
    world.class,world.tree,world.shadow="PRIEST",11608,false
    world.bag={[20748]=2,[18269]=2,[13511]=1,[13446]=3,[10646]=1,[15993]=2}
    client.fire("PLAYER_ENTERING_WORLD")
    client.drain()
end
local function option(key)
    local body=world.panel.children[1].children[1]
    for _,label in ipairs(body.strings) do
        if label.text==ns.locale()["option_"..key] then return label.point[2] end
    end
    error(key)
end
local function toggle(key,enabled)
    local control=option(key)
    control:SetChecked(enabled)
    control.scripts.OnClick(control)
    client.drain()
end
local function find(caption)
    for _,w in ipairs(client.frames) do
        if w.text==caption or (w.caption and w.caption.text==caption) then return w end
    end
    error(caption)
end
local function click(caption)
    local b=find(caption)
    b.scripts.OnClick(b)
    client.drain()
end
local function layer(row)
    for _,f in ipairs(client.frames) do if f.row==row and f.dragButton then return f end end
    error("Missing drag layer")
end
local function swap(a,b)
    local source,target=layer(a),layer(b)
    assert(source.mouseEnabled and source:IsShown() and target:IsShown())
    assert(source.level>a.button.level and target.level>b.button.level)
    world.cursorX,world.cursorY=500,300
    source.scripts.OnDragStart(source)
    target.mouseOver=true
    source.scripts.OnDragStop(source)
    target.mouseOver=false
end

load()
local L=ns.locale()
assert(saved.showQuickMenu and saved.showEffectText and not ns.sorting)
local menu=find(L.menuFold).parent
local grip=menu.parent.children[1]
assert(menu:IsShown() and not grip:IsShown() and menu.strings[1].text:find("戒律牧"))
click(L.menuUnlock)
assert(not saved.locked and grip:IsShown() and not grip.strings[1]:IsShown())
click(L.menuLock)
assert(saved.locked and menu:IsShown() and not grip:IsShown())
click(L.menuSettings)
assert(world.opened==9)
local rows=ns.engine.rows
local oil,drink,bomb,grenade=rows[30],rows[50],rows[53],rows[54]
assert(oil.visible and drink.visible and bomb.visible and grenade.visible)
local drinkFrame=drink.button.parent
local caption=drinkFrame.children[3]
assert(caption:IsShown() and caption.strings[1].text=="10耐")
assert(ns.effectText({cfg=rows[6].cfg,first=13512},L)=="150法伤")
assert(ns.effectText({cfg=rows[1].cfg,first=13452},L)=="25敏")
assert(ns.effectText({cfg=rows[1].cfg,first=13452},ns.enUS)=="25Agi")
assert(ns.effectText({cfg=rows[6].cfg,first=13512,effect={},effectItem=13511},L)=="2000蓝")
assert(ns.effectText({cfg=rows[6].cfg,first=13512,effect={}},L)=="合剂")
toggle("showEffectText",false)
assert(not caption:IsShown() and drinkFrame.children[2].strings[1].text=="2")
toggle("showEffectText",true)
assert(caption:IsShown())
click(L.menuFold)
assert(menu:IsShown() and not drink.visible and not bomb.visible and not bomb.button:IsShown())
assert(not bomb.button:GetAttribute("item1"))
click(L.menuExpand)
assert(drink.visible and bomb.visible and bomb.button:GetAttribute("item1")=="item:10646")
click(L.menuHide)
assert(not menu.parent:IsShown() and not saved.showPanel)
SlashCmdList.FOREVERCONSUMABLECOMPANION("show")
client.drain()
assert(menu.parent:IsShown() and saved.showPanel)
click(L.menuUnlock)
click(L.menuFold)
toggle("showQuickMenu",false)
assert(not menu:IsShown() and grip:IsShown() and grip.strings[1]:IsShown() and drink.visible)
toggle("showQuickMenu",true)
assert(menu:IsShown() and oil.panelY<drink.panelY)
click(L.menuSort)
assert(ns.sorting and option("freeSort"):GetChecked() and not saved.separateWeapons)
assert(oil.panelY==drink.panelY)
local a,b=oil.panelX,drink.panelX
local function checkBindings()
    assert(oil.button:GetAttribute("item1")=="item:20748" and oil.button:GetAttribute("target-slot1")==16)
    assert(drink.button:GetAttribute("item1")=="item:18269")
end
checkBindings()
swap(oil,drink)
assert(oil.panelX==b and drink.panelX==a and saved.iconOrder)
checkBindings()
local c,d=bomb.panelX,grenade.panelX
swap(oil,bomb)
assert(oil.panelX==b and bomb.panelX==c)
swap(bomb,grenade)
assert(bomb.panelX==d and grenade.panelX==c)
click(L.menuDone)
assert(not ns.sorting and not option("freeSort"):GetChecked() and not layer(oil):IsShown())
load()
rows=ns.engine.rows
oil,drink,bomb,grenade=rows[30],rows[50],rows[53],rows[54]
assert(not ns.sorting and oil.panelX==b and drink.panelX==a and bomb.panelX==d)
checkBindings()
toggle("freeSort",true)
assert(ns.sorting and find(L.menuDone))
local drag=layer(oil)
drag.scripts.OnDragStart(drag)
world.combat=true
client.fire("PLAYER_REGEN_DISABLED")
client.drain()
assert(not ns.sorting and not drag:IsShown() and not option("freeSort"):GetChecked())
assert(bomb.button:GetAttribute("item1")=="item:10646")
click(L.menuSort)
assert(not ns.sorting)
world.combat=false
client.fire("PLAYER_REGEN_ENABLED")
client.drain()
click(L.resetOrder)
assert(not saved.iconOrder and oil.panelX==a and drink.panelX==b)
print("PASS menu controls, labels, folding, drag swaps, persistence, combat cancellation and reset")
