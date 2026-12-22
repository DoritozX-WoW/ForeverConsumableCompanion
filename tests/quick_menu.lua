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
local sortButton=find("排序/局部隐藏")
local function checkMenu(locale)
    local function checkRow(y,right,keys)
        for _,key in ipairs(keys) do
            local b=find(locale[key])
            local p=b.point
            assert(p[1]=="TOPLEFT" and p[2]==menu and p[3]=="TOPLEFT")
            assert(p[4]>=right+2 and p[5]==y and b.height==20)
            assert(b.width>=b.caption:GetStringWidth())
            right=p[4]+b.width
        end
        assert(right==menu.width-2)
    end
    assert(menu.height==46 and grip.height<=22 and grip.point[5]==0)
    checkRow(-2,grip.width,{"menuFold","menuUnlock"})
    checkRow(-24,0,{"menuSort","menuFit","menuHide","menuSettings"})
    assert(sortButton.width>=sortButton.caption:GetStringWidth()+10)
    local anchor=menu.parent
    assert(menu.clamped and anchor.clamped and anchor.insets[3]==menu.height+2)
    assert(anchor.insets[1]==0 and anchor.insets[2]==0)
end
checkMenu(L)
assert(menu.width<=6*40) -- fits the six-column grid even without icon spacing
saved.maxColumns=1
ns.render()
assert(menu.parent.width==40 and menu.width>menu.parent.width)
checkMenu(L)
saved.language=3
ns.configure()
client.drain()
checkMenu(ns.locale())
saved.language,saved.maxColumns=2,8
ns.configure()
client.drain()
checkMenu(L)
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
assert(grip.clamped and menu.parent.insets[1]==0 and menu.parent.insets[2]==0)
toggle("showQuickMenu",true)
assert(menu:IsShown() and oil.panelY<drink.panelY)
local sortWidth=sortButton.width
click(L.menuSort)
assert(sortButton.caption.text==L.menuDone and sortButton.width==sortWidth)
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

local function right(row)
    local button=layer(row)
    assert(button.kind=="Button" and button.clicks[1]=="RightButtonUp" and button.dragButton=="LeftButton")
    button.scripts.OnClick(button,"RightButton")
end
local function event(name)
    client.fire(name)
    client.drain()
end
click(L.menuSort)
local restore=find(L.restoreHidden)
local guide=restore.parent
assert(guide.clamped and guide.parent.insets[1]==0 and guide.parent.insets[2]==0)
assert(guide.point[5]==find(L.menuDone).parent.height+4)
assert(guide.parent.insets[3]==guide.point[5]+guide.height)
assert(guide:IsShown() and guide.strings[1].text==L.sortHint and guide.strings[2].text==L.sortDetail)
local beforeX,beforeY=drink.panelX,drink.panelY
local edit=layer(drink)
edit.scripts.OnEnter(edit)
assert(GameTooltip:IsOwned(edit) and client.lines()[2]==L.sortHide)
edit.scripts.OnClick(edit,"LeftButton")
assert(drink.visible and not next(saved.hiddenIcons))
right(drink)
assert(saved.hiddenIcons[18269] and not drink.visible and not drink.button:IsShown())
assert(client.lines()[2]==L.sortShow)
edit.scripts.OnLeave(edit)
assert(not GameTooltip:IsOwned(edit))
assert(drink.panelX==beforeX and drink.panelY==beforeY and drink.panelPlaceholder)
assert(edit:IsShown() and edit.strings[1]:IsShown() and edit.texture==drink.icon)
right(drink)
assert(not next(saved.hiddenIcons) and drink.visible and not edit.strings[1]:IsShown())
checkBindings()
right(drink)
swap(drink,oil)
assert(drink.panelX==a and drink.panelPlaceholder and oil.panelX==b)
click(L.menuDone)
assert(not guide:IsShown() and not drink.visible and not edit:IsShown())
assert(not drink.panelPlaceholder and not drink.button.parent:IsShown() and oil.panelX~=b)
load()
rows=ns.engine.rows
oil,drink,bomb,grenade=rows[30],rows[50],rows[53],rows[54]
assert(not drink.visible and saved.hiddenIcons[18269])
-- An unrelated item taking over the same slot should remain visible.
world.bag[18269],world.bag[18284]=nil,2
event("BAG_UPDATE_DELAYED")
assert(drink.visible and drink.first==18284)
world.bag[18269],world.bag[18284]=2,nil
event("BAG_UPDATE_DELAYED")
assert(not drink.visible)
click(L.resetOrder)
assert(not saved.iconOrder and not drink.visible)
toggle("showQuickMenu",false)
toggle("freeSort",true)
guide=find(L.restoreHidden).parent
assert(guide:IsShown() and guide.children[2]:IsShown() and layer(drink):IsShown())
right(drink)
assert(drink.visible and not saved.hiddenIcons[18269])
right(bomb)
assert(not bomb.visible and not bomb.button:IsShown() and not bomb.button:GetAttribute("item1"))
local hiddenLayer=layer(bomb)
world.combat=true
right(bomb)
event("PLAYER_REGEN_DISABLED")
assert(not ns.sorting and not guide:IsShown() and not hiddenLayer:IsShown())
assert(not bomb.visible and not bomb.button.parent:IsShown() and not bomb.button:GetAttribute("item1"))
assert(grenade.visible and grenade.button:GetAttribute("item1")=="item:15993")
world.combat=false
event("PLAYER_REGEN_ENABLED")
world.bag[10646]=nil
event("BAG_UPDATE_DELAYED")
toggle("freeSort",true)
assert(not hiddenLayer:IsShown())
click(L.restoreHidden)
assert(not next(saved.hiddenIcons))
world.bag[10646]=1
event("BAG_UPDATE_DELAYED")
assert(bomb.visible and bomb.button:GetAttribute("item1")=="item:10646")
-- Manual hiding wins over the automatic last-five-minute reveal, even with no stock.
world.auras={{spellId=22789,name="Drink",icon=1,auraInstanceID=1,duration=900,timeMod=1,expirationTime=GetTime()+240}}
world.bag[18269]=nil
event("PLAYER_ENTERING_WORLD")
toggle("hideActiveBuffs",true)
toggle("showLastFiveMinutes",true)
assert(drink.effectItem==18269 and drink.visible)
right(drink)
assert(saved.hiddenIcons[18269])
guide.children[2].scripts.OnClick()
assert(not ns.sorting and not drink.visible)
toggle("freeSort",true)
right(drink)
toggle("freeSort",false)
assert(drink.visible and not next(saved.hiddenIcons))
-- A hidden coating must not return as a second generic weapon timer.
toggle("hideActiveBuffs",false)
world.enchant[0]={{hasEnchant=true,enchantType=Enum.ItemEnchantType.Temporary,
    enchantID=assert(ns.recommendations.enchants[20748]),timeLeft=90000,enchantIconID=134400}}
event("WEAPON_ENCHANT_CHANGED")
assert(oil.visible and oil.coatItem==20748)
toggle("freeSort",true)
right(oil)
toggle("freeSort",false)
assert(not oil.visible and not rows[43].visible)
toggle("freeSort",true)
right(oil)
toggle("freeSort",false)
assert(oil.visible and not rows[43].visible and not next(saved.hiddenIcons))
print("PASS manual item visibility, editor placeholders, item changes, saved order, combat and active effects")
