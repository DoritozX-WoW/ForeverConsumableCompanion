-- Boot fresh addon instances against the same saved table to exercise a real reload boundary.
local function boot(saved)
    local client=dofile("tests/client.lua")
    local ns={}
    for path in io.lines("ForeverConsumableCompanion.toc") do
        path=path:gsub("%s+$","")
        if path:match("%.lua$") then assert(loadfile(path))("ForeverConsumableCompanion",ns) end
    end
    ForeverConsumableCompanionDB=saved
    local icons=LibStub("LibDBIcon-1.0")
    local collected
    icons.RegisterCallback("testCollector","LibDBIcon_IconCreated",function(_,frame) collected=frame end)
    client.fire("ADDON_LOADED","ForeverConsumableCompanion")
    client.fire("PLAYER_LOGIN")
    client.drain()
    local name="ForeverConsumableCompanion"
    assert(icons:GetButtonList()[1]==name and icons:GetMinimapButton(name)==collected)
    assert(collected:GetName()=="LibDBIcon10_"..name and LibStub("LibDataBroker-1.1"):GetDataObjectByName(name).type=="launcher")
    return ns,client,collected
end

local function panelAnchor()
    for _,frame in ipairs(UIParent.children) do
        if frame.children[1] and frame.children[1].dragButton=="LeftButton" then return frame end
    end
    error("Missing drag handle")
end

local fresh=boot(nil)
local grip=panelAnchor().children[1]
assert(fresh.config.locked==false and fresh.panelShown)
assert(grip:IsShown() and grip.strings[1].text==fresh.locale().drag)

local saved={locked=false,x=15,scale=1.25,extra="keep"}
local ns,client,button=boot(saved)
assert(ns.config==saved and saved.showMinimap and saved.minimapAngle==225)
assert(saved.locked==false and saved.x==15 and saved.scale==1.25 and saved.extra=="keep")
assert(button:IsShown() and button.template==nil and button.dragButton=="LeftButton")
assert(table.concat(button.clicks,",")=="anyUp" and not button.scripts.OnUpdate)
local function click(mouse)
    button.scripts.OnMouseDown(button,mouse)
    button.scripts.OnClick(button,mouse)
end
local function option(key)
    local body=world.panel.children[1].children[1]
    for _,label in ipairs(body.strings) do
        if label.text==ns.locale()["option_"..key] then return label.point[2] end
    end
    error(key)
end
local function toggle(key,checked)
    local w=option(key)
    w:SetChecked(checked)
    w.scripts.OnClick(w)
end
local function lockButton()
    local L=ns.locale()
    for _,w in ipairs(world.panel.children) do
        if w.text==(saved.locked and L.unlockPanel or L.lockPanel) then return w end
    end
    error("Missing position button")
end
click("LeftButton")
local category=world.opened
world.opened=nil
SlashCmdList.FOREVERCONSUMABLECOMPANION()
assert(category==9 and world.opened==category and world.openCount==2)

local messages={}
local output=print
print=function(line) messages[#messages+1]=line end
for _,language in ipairs({2,3}) do
    saved.language=language
    world.panel:OnRefresh()
    local L=ns.locale()
    button.scripts.OnEnter(button)
    local lines=client.lines()
    assert(lines[1]==ns.productName and lines[2]==L.iconsUnlocked and lines[3]==L.minimapOpen
        and lines[4]==L.minimapLock and lines[5]==L.minimapDrag)
    click("RightButton")
    assert(saved.locked and lockButton().text==L.unlockPanel and client.lines()[2]==L.iconsLocked)
    assert(messages[#messages]==L.iconsLocked)
    local control=lockButton()
    control.scripts.OnClick(control)
    assert(not saved.locked and control.text==L.lockPanel and client.lines()[2]==L.iconsUnlocked)
    control.scripts.OnClick(control)
    assert(saved.locked and control.text==L.unlockPanel and client.lines()[2]==L.iconsLocked)
    click("RightButton")
    assert(messages[#messages]==L.iconsUnlocked and control.text==L.lockPanel)
end

world.shift=true
click("LeftButton")
client.drain()
assert(not saved.showPanel and not ns.panelShown and not option("showPanel"):GetChecked())
assert(button:IsShown() and world.openCount==2)
local function hasHint(text)
    for _,s in ipairs(world.panel.strings) do if s.text==text then return true end end
end
assert(hasHint(ns.locale().hiddenHint))
world.shift=false
SlashCmdList.FOREVERCONSUMABLECOMPANION(" SHOW ")
client.drain()
assert(ns.panelShown and option("showPanel"):GetChecked() and hasHint(ns.locale().dragHint))
local anchor=panelAnchor()
local handle=anchor.children[1]
lockButton().scripts.OnClick(lockButton())
assert(saved.locked and not handle:IsShown() and hasHint(ns.locale().lockedHint))
lockButton().scripts.OnClick(lockButton())
assert(not saved.locked and handle:IsShown())
local moving=false
function anchor:StartMoving() assert(not world.combat); moving=true end
function anchor:StopMovingOrSizing() assert(not world.combat); moving=false end
anchor.cx,anchor.cy=415,340
UIParent.cx,UIParent.cy=500,400
handle.scripts.OnDragStart(handle)
assert(moving)
anchor.protected=true
world.combat,world.auraLocked=true,true
client.fire("PLAYER_REGEN_DISABLED")
handle.scripts.OnDragStop(handle)
click("RightButton")
assert(saved.locked and lockButton().text==ns.locale().unlockPanel and handle:IsShown())
click("LeftButton")
SlashCmdList.FOREVERCONSUMABLECOMPANION()
assert(world.openCount==2 and messages[#messages]==ns.locale().settingsAfterCombat)
world.combat=false
client.fire("PLAYER_REGEN_ENABLED")
client.drain()
assert(world.openCount==3 and not handle:IsShown() and not moving and saved.x==15 and saved.y==20)
client.fire("PLAYER_REGEN_ENABLED")
client.drain()
assert(world.openCount==3)

Minimap:SetScale(.75)
Minimap:SetSize(200,160)
local function cursor(dx,dy)
    world.cursorX=(Minimap.cx+dx)*Minimap.scale
    world.cursorY=(Minimap.cy+dy)*Minimap.scale
end
cursor(100,0)
button.scripts.OnMouseDown(button,"LeftButton")
button.scripts.OnDragStart(button)
button.scripts.OnUpdate(button)
assert(saved.minimap.minimapPos==0 and button.point[4]==105)
cursor(0,80)
button.scripts.OnUpdate(button)
assert(saved.minimap.minimapPos==90 and math.abs(button.point[5]-85)<.001)
world.cursorX=SECRET
button.scripts.OnUpdate(button)
assert(saved.minimap.minimapPos==90)
cursor(-80,80)
button.scripts.OnUpdate(button)
button.mouseOver=true
button.scripts.OnDragStop(button)
button.scripts.OnClick(button,"LeftButton")
assert(saved.minimap.minimapPos==135 and not button.scripts.OnUpdate and world.openCount==3)
local collector=CreateFrame("Frame")
button:SetParent(collector)
button:SetPoint("CENTER",collector,"CENTER",12,14)
local collectedPoint=button.point
click("LeftButton")
click("RightButton")
click("RightButton")
client.fire("PLAYER_REGEN_ENABLED")
client.drain()
assert(world.openCount==4 and saved.locked and button.point==collectedPoint and button:GetParent()==collector)
button.scripts.OnEnter(button)
button.protected,world.combat=true,true
toggle("showMinimap",false)
assert(button:IsShown() and saved.minimap.hide==true)
world.combat=false
client.fire("PLAYER_REGEN_ENABLED")
client.drain()
assert(not button:IsShown() and not GameTooltip:IsOwned(button))
toggle("showMinimap",true)
assert(button:IsShown() and button.point==collectedPoint)
toggle("showMinimap",false)
SlashCmdList.FOREVERCONSUMABLECOMPANION("hide")
client.drain()
assert(not ns.panelShown)
assert(not option("hideActiveBuffs"):GetChecked())
toggle("hideActiveBuffs",true)
toggle("showLastFiveMinutes",true)
assert(saved.hideInCombat==false and not option("hideInCombat"):GetChecked())
toggle("hideInCombat",true)
assert(not option("hideOutsideRaid"):GetChecked())
toggle("hideOutsideRaid",true)
ns,client,button=boot(saved)
assert(saved.hideOutsideRaid and option("hideOutsideRaid"):GetChecked())
assert(saved.hideInCombat and option("hideInCombat"):GetChecked())
assert(saved.hideActiveBuffs and option("hideActiveBuffs"):GetChecked())
assert(saved.showLastFiveMinutes and option("showLastFiveMinutes"):GetChecked())
toggle("hideActiveBuffs",false)
assert(not option("showLastFiveMinutes"):IsShown())
toggle("hideActiveBuffs",true)
assert(option("showLastFiveMinutes"):IsShown() and option("showLastFiveMinutes"):GetChecked())
assert(not saved.showPanel and not ns.panelShown)
SlashCmdList.FOREVERCONSUMABLECOMPANION("toggle")
client.drain()
assert(saved.showPanel and ns.panelShown)
assert(not button:IsShown() and saved.minimap.minimapPos==135 and saved.locked and saved.extra=="keep")
SlashCmdList.FOREVERCONSUMABLECOMPANION()
toggle("showMinimap",true)
assert(button:IsShown() and math.abs(button.point[5]-95/math.sqrt(2))<.001)
world.combat=true
client.fire("PLAYER_REGEN_DISABLED")
client.drain()
assert(not ns.panelShown and saved.showPanel and button:IsShown())
world.combat=false
client.fire("PLAYER_REGEN_ENABLED")
client.drain()
assert(ns.panelShown and saved.locked)
ns,client,button=boot({minimapAngle=73,showMinimap=false})
assert(saved.minimap.minimapPos==135 and ns.config.minimap.minimapPos==73 and not button:IsShown())
assert(ns.config.locked==false and panelAnchor().children[1]:IsShown())
ns=boot({showMinimap="broken",minimapAngle=999})
assert(ns.config.showMinimap==true and ns.config.minimapAngle==225)
print=output
assert(loadfile("tests/quick_menu.lua"))(boot)
assert(loadfile("tests/fit_columns.lua"))(boot)
print("PASS minimap migration, reload, bilingual clicks, lock synchronization, combat deferral and scaled dragging")
