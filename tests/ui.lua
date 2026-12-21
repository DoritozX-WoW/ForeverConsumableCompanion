local ns,client=...
local body=world.panel.children[1].children[1]
local function stringsByText(parent,text)
    for _,s in ipairs(parent.strings) do
        if s.text==text or (s.text and s.text:match("^(.-)  |cff9da9b5")==text) then return s end
    end
    for _,w in ipairs(parent.children) do
        local found=stringsByText(w,text)
        if found then return found end
    end
end
local function controlByText(text)
    for _,w in ipairs(body.children) do if w.text==text then return w end end
    error(text)
end
local function assertLabels()
    local L=ns.locale()
    local intro=assert(stringsByText(body,L.productIntro))
    local feedback=assert(stringsByText(body,L.feedback))
    assert(feedback.wrap and feedback.point[2]==intro and feedback.point[3]=="BOTTOMLEFT")
    for _,term in ipairs({"CurseForge","新手盒子","蓝皮薄肌黄毛","EoF"}) do
        assert(feedback.text:find(term,1,true),term)
    end
    local panelToggle=stringsByText(body,L.option_showPanel).point[2]
    assert(panelToggle.point[2]==feedback and panelToggle.point[3]=="BOTTOMLEFT")
    for _,key in ipairs({"roleMode","regionalMode","crossWeaponOptions","showMissing","showDefensive","showSpecial",
        "showPanel","hideOutsideRaid","hideInCombat","hideCombatBarInCombat","hideActiveBuffs","showLastFiveMinutes","layoutMode","maxColumns","maxRows","separateWeapons","showCombat","coatingClickMode","expiryWarning","showArthas","performanceDebug",
        "taintDiagnostics","showMinimap","scale","showCategories","iconSpacing","language"}) do
        local title=assert(stringsByText(body,L["option_"..key]),key)
        assert(title.font=="GameFontHighlight" and title.layer=="OVERLAY")
    end
    for _,key in ipairs({"roleMode","regionalMode","coatingClickMode","language"}) do
        controlByText(L[key..ns.config[key]])
    end
    local fit=controlByText(L.fitColumns)
    local mode=controlByText(L["layoutMode"..ns.config.layoutMode])
    assert(fit.point[2]==mode and fit.point[4]>=10 and mode.width+fit.point[4]+fit.width<=510)
    controlByText(L.resetPosition)
    controlByText(L.statsButton)
end

assert(ns.config.hideOutsideRaid==false)
assert(ns.config.hideActiveBuffs==false and ns.config.hideInCombat==false)
local childLabel=stringsByText(body,ns.locale().option_showLastFiveMinutes)
local child=childLabel.point[2]
local nextField=stringsByText(body,ns.locale().option_roleMode)
local collapsedY,collapsedHeight=nextField.point[5],body.height
assert(ns.config.showLastFiveMinutes==false and not child:IsShown() and not childLabel:IsShown())
for _,key in ipairs({"showDefensive","showSpecial","showCombat","hideActiveBuffs","hideOutsideRaid","hideInCombat","hideCombatBarInCombat"}) do
    local label=stringsByText(body,ns.locale()["option_"..key])
    local toggle
    for _,child in ipairs(body.children) do
        if child.scripts.OnClick and label.point and label.point[2]==child then toggle=child; break end
    end
    assert(toggle,key)
    local before=ns.config[key]
    toggle:SetChecked(not before)
    toggle.scripts.OnClick(toggle)
    client.drain()
    assert(ns.config[key]==not before)
    if key=="hideActiveBuffs" then
        assert(child:IsShown() and childLabel:IsShown() and child.point[4]>toggle.point[4])
        local extra=collapsedY-nextField.point[5]
        assert(extra>=child.height+10 and body.height==collapsedHeight+extra)
        child:SetChecked(true)
        child.scripts.OnClick(child)
        assert(ns.config.showLastFiveMinutes and child:GetChecked())
        child:SetChecked(false)
        child.scripts.OnClick(child)
    end
    toggle:SetChecked(before)
    toggle.scripts.OnClick(toggle)
    client.drain()
end

assert(not child:IsShown() and not childLabel:IsShown() and nextField.point[5]==collapsedY and body.height==collapsedHeight)

-- A title and its slider share a row. Hidden modes must consume no vertical space.
local function checkRows()
    local L=ns.locale()
    local sliders={}
    for _,w in ipairs(body.children) do
        if w.kind=="Slider" then
            assert(not w.Low:IsShown() and not w.High:IsShown())
            sliders[#sliders+1]=w
        end
    end
    local expiry,columns,rows,scale,gap=unpack(sliders)
    assert(expiry:IsShown() and scale:IsShown() and gap:IsShown())
    local fixed=ns.config.layoutMode==1
    assert(columns:IsShown()==fixed and rows:IsShown()==not fixed)
    assert(stringsByText(body,L.option_maxColumns):IsShown()==fixed)
    assert(stringsByText(body,L.option_maxRows):IsShown()==not fixed)
    local layout=controlByText(L["layoutMode"..ns.config.layoutMode])
    local active=fixed and columns or rows
    local function clearance(above,below)
        local space=above.point[5]-above.height-below.point[5]
        assert(space>=12,"Crowded settings controls: "..space)
    end
    clearance(layout,stringsByText(body,fixed and L.option_maxColumns or L.option_maxRows))
    clearance(active,stringsByText(body,L.option_scale))
    clearance(scale,stringsByText(body,L.option_iconSpacing))
    clearance(gap,stringsByText(body,L.option_separateWeapons).point[2])
    clearance(controlByText(L["language"..ns.config.language]),controlByText(L.resetPosition))
    assert(stringsByText(body,L.option_scale).text:find("50%%–200%%"))
    assert(stringsByText(body,L.option_iconSpacing).text:find("0–24",1,true))
    return active,layout
end
local columns,mode=checkRows()
local initialHeight=body.height
columns:SetValue(5)
mode.scripts.OnClick(mode)
local rows=checkRows()
assert(rows~=columns and initialHeight==body.height)
rows:SetValue(9)
mode.scripts.OnClick(mode)
assert(checkRows()==columns and columns.value==5 and ns.config.maxRows==9)
columns:SetValue(8)
mode.scripts.OnClick(mode)
assert(checkRows()==rows and rows.value==9)
rows:SetValue(2)
mode.scripts.OnClick(mode)
client.drain()

-- Exercise initialization without OnShow and refresh an already visible canvas.
assertLabels()
local reset=controlByText(ns.locale().resetPosition)
reset:SetText("")
world.panel:OnRefresh()
assertLabels()
world.panel.scripts.OnShow(world.panel)
for _=1,3 do
    local selector=controlByText(ns.locale()["language"..ns.config.language])
    selector.scripts.OnClick(selector)
    assertLabels()
end
assert(ns.config.language==1 and ns.locale()==ns.zhCN)
world.locale="enUS"
world.panel:OnRefresh()
assertLabels()
checkRows()
assert(ns.locale()==ns.enUS)
world.locale="zhCN"
world.panel:OnRefresh()
client.drain()

local function checkLayout(gap, labels, scale)
    local lanes={{},{}}
    for _,row in ipairs(ns.engine.rows) do
        if row.visible and row.button then
            local frame=row.button.parent
            local text=frame.children[2].strings[3]
            assert(text:IsShown()==labels)
            if labels then
                assert(text.text==ns.locale()[row.cfg.label])
                assert(text.point[1]=="TOP" and text.point[3]=="BOTTOM" and text.point[5]<0)
                assert(text.width<=frame.width and text.maxLines==1 and text.wrap==false)
            end
            assert(frame.parent.scale==scale)
            local lane=lanes[row.cfg.slot and 2 or 1]
            lane[#lane+1]=frame
        end
    end
    for _,lane in ipairs(lanes) do
        assert(#lane>=2)
        table.sort(lane,function(a,b)return a.point[4]<b.point[4] end)
        assert(lane[1].point[4]+lane[#lane].point[4]==0)
        for i=2,#lane do assert(lane[i].point[4]-lane[i-1].point[4]==40+gap) end
    end
    local top,bottom=lanes[1][1],lanes[2][1]
    local text=top.children[2].strings[3]
    local extra=labels and text.height-text.point[5] or 0
    assert((top.point[5]-bottom.point[5]-40-extra)*scale>=gap*scale-.001)
    assert(math.abs(top.point[5]+bottom.point[5]-extra)<.001)
    top.scripts.OnEnter(top)
    assert(client.lines()[1]==ns.locale()[top.ownerRow.cfg.label])
end

assert(ns.config.showCategories==false and ns.config.iconSpacing==6)
assert(ns.config.showEffectText and ns.config.showQuickMenu)
local effectToggle=stringsByText(body,ns.locale().option_showEffectText).point[2]
assert(effectToggle:GetChecked())
effectToggle:SetChecked(false)
effectToggle.scripts.OnClick(effectToggle)
assert(ns.config.maxColumns==8 and ns.config.maxRows==2 and ns.config.layoutMode==1 and ns.config.separateWeapons)
ns.config.maxColumns=30
ns.render()
checkLayout(6,false,1.25)
local toggle=stringsByText(body,ns.locale().option_showCategories).point[2]
toggle:SetChecked(true)
toggle.scripts.OnClick(toggle)
client.drain()
checkLayout(6,true,1.25)
local slider
for _,w in ipairs(body.children) do if w.kind=="Slider" and w.value==6 then slider=w end end
assert(slider):SetValue(16)
client.drain()
ns.config.scale=2
ns.configure()
client.drain()
checkLayout(16,true,2)
local tracked
for _,r in ipairs(ns.engine.rows) do if r.visible and r.button then tracked=r;break end end
local frame=tracked.button.parent
local combatToggle=stringsByText(body,ns.locale().option_hideInCombat).point[2]
local function combat(active)
    world.combat=active
    client.fire(active and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    client.drain()
end
combat(true)
assert(ns.panelShown and frame.parent:IsShown())
combatToggle:SetChecked(true)
combatToggle.scripts.OnClick(combatToggle)
client.drain()
assert(ns.config.showPanel and not ns.panelShown and not frame.parent:IsShown())
assert(not tracked.button:IsShown() and not tracked.button.mouseEnabled)
combat(false)
assert(ns.panelShown and frame.parent:IsShown() and tracked.button:IsShown() and tracked.button.mouseEnabled)
combat(true)
assert(not ns.panelShown and ns.config.showPanel)
SlashCmdList.FOREVERCONSUMABLECOMPANION("hide")
combat(false)
assert(not ns.config.showPanel and not ns.panelShown)
SlashCmdList.FOREVERCONSUMABLECOMPANION("show")
combatToggle:SetChecked(false)
combatToggle.scripts.OnClick(combatToggle)
client.drain()
local left,right=tracked.button.attributes.item1,tracked.button.attributes.item2
frame.protected,world.combat=true,true
local oldPoint=frame.point
slider:SetValue(0)
client.drain()
assert(frame.point==oldPoint and tracked.button.attributes.item1==left and tracked.button.attributes.item2==right)
SlashCmdList.FOREVERCONSUMABLECOMPANION("hide")
client.drain()
assert(ns.panelShown and frame:IsShown() and not ns.config.showPanel)
world.combat,frame.protected=false,false
client.fire("PLAYER_REGEN_ENABLED")
client.drain()
assert(not ns.panelShown and not frame.parent:IsShown() and not tracked.button:IsShown() and tracked.button.panelHidden and not tracked.button.mouseEnabled)
world.bag={}
world.charges={}
client.fire("BAG_UPDATE_DELAYED")
client.drain()
assert(not tracked.first and not tracked.visible and not client.alarm())
for _,list in ipairs(ns.data.lists) do for _,id in ipairs(list) do world.bag[id]=3 end end
world.charges=nil
client.fire("BAG_UPDATE_DELAYED")
SlashCmdList.FOREVERCONSUMABLECOMPANION("show")
client.drain()
assert(ns.panelShown and frame.parent:IsShown() and not tracked.button.panelHidden and tracked.button.mouseEnabled)
checkLayout(0,true,2)
toggle:SetChecked(false)
toggle.scripts.OnClick(toggle)
client.drain()
checkLayout(0,false,2)
world.bag={}
client.fire("BAG_UPDATE_DELAYED")
client.drain()
local missing=0
for _,r in ipairs(ns.engine.rows) do
    if r.visible and r.missing then
        local f=r.button.parent
        assert(f.children[2].strings[1].text=="0" and not f.children[2].strings[3]:IsShown())
        missing=missing+1
    end
end
assert(missing>0)
for _,list in ipairs(ns.data.lists) do for _,id in ipairs(list) do world.bag[id]=3 end end
client.fire("BAG_UPDATE_DELAYED")
client.drain()
print("PASS settings initialization, bilingual refresh, migration, tooltips and scaled two-row layout")
