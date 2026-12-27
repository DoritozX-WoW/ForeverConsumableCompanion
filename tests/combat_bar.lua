local ns,client=...
local rows=ns.engine.rows
local function config()
    change()
    client.drain()
end
local function combat(active)
    world.combat=active
    send(active and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end
local function shown(i)
    if states then return not not (states[i][""] and states[i][""].show) end
    return not not rows[i].visible
end

world.class,world.tree,world.shadow="PRIEST",11608,false
world.required[9421],world.required[19013],world.required[5512]=48,48,10
world.bag={[18269]=1,[13446]=2,[13444]=3,[10646]=1,[15993]=2,[4390]=1,[260817]=1,[18641]=2,
    [9421]=1,[19013]=1,[5512]=1}
ns.config.showMissing=false
ns.config.showCombat=false
config()
send("PLAYER_ENTERING_WORLD")
assert(shown(50) and not shown(53) and not shown(61))
ns.config.showCombat=true
config()
local grenade=rows[54]
local b=grenade.button
local stone=rows[61]
assert(shown(12) and rows[12].first==13446 and shown(61))
assert(stone.first==19013 and stone.second==9421 and stone.stacks==1)
assert(stone.button:GetAttribute("item1")=="item:19013" and stone.button:GetAttribute("item2")=="item:9421")
assert(stone.button.template==b.template)
assert(b:GetAttribute("item1")=="item:15993" and b:GetAttribute("item2")=="item:4390")
assert(rows[53].first==10646 and rows[56].first==18641 and rows[58].first==260817)
assert(not shown(55) and not shown(57) and not shown(59))
assert(rows[50].panelY>grenade.panelY)
assert(b.template==(states and "InsecureActionButtonTemplate" or "SecureActionButtonTemplate"))
for _,upper in ipairs({true,false}) do
    for _,lower in ipairs({true,false}) do
        ns.config.hideInCombat,ns.config.hideCombatBarInCombat=upper,lower
        config()
        combat(true)
        assert(shown(50)==not upper and shown(54)==not lower and shown(61)==not lower)
        if not states then
            assert(b.parent.parent:IsShown()==not lower)
            assert(rows[50].button.parent.parent:IsShown()==not upper)
        end
        combat(false)
        assert(shown(50) and shown(54))
    end
end
if not states then
    local frame=b.parent
    local cd=frame.cooldown
    local upper=rows[50].button.parent.parent
    local lower=frame.parent
    local handle=upper.children[1]
    function upper:StartMoving() self.dragged=true end
    function upper:StopMovingOrSizing() self.dragged=false end
    UIParent.cx,UIParent.cy=400,320
    upper.cx,upper.cy=355,345
    handle.scripts.OnDragStart()
    assert(upper.dragged)
    upper.scripts.OnUpdate()
    assert(lower.point[4]==-45 and lower.point[5]==25)
    handle.scripts.OnDragStop()
    assert(not upper.dragged and not upper.scripts.OnUpdate)
    assert(lower.point[4]==ns.config.x and lower.point[5]==ns.config.y)
    local point=frame.point
    local count=frame.children[2].strings[1]
    combat(true)
    handle.scripts.OnDragStart()
    assert(not upper.dragged)
    C_Item.GetItemCooldown=function(id)
        if id==15993 then return GetTime(),60,true end
        if id==19013 then return GetTime(),120,true end
    end
    send("BAG_UPDATE_COOLDOWN")
    assert(cd.duration==60 and stone.button.parent.cooldown.duration==120)
    C_Item.GetItemCooldown=function() return SECRET,SECRET,SECRET end
    send("BAG_UPDATE_COOLDOWN")
    assert(not cd.duration)
    world.bag[15993]=0
    world.bag[19013]=0
    world.bag[16005]=1
    send("BAG_UPDATE_DELAYED")
    assert(grenade.first==4390 and not shown(55))
    assert(stone.button:GetAttribute("item1")=="item:19013" and stone.button:GetAttribute("item2")=="item:9421")
    assert(b:GetAttribute("item1")=="item:15993" and b.ownerRow.first==15993)
    assert(b:GetAttribute("item2")=="item:4390" and frame.point==point and count.text=="0")
    b.scripts.OnEnter(b)
    assert(table.concat(client.lines()," "):find("15993"))
    b.scripts.OnLeave(b)
    combat(false)
    assert(stone.first==9421 and stone.button:GetAttribute("item1")=="item:9421")
    assert(shown(55) and rows[55].first==16005)
    assert(b:GetAttribute("item1")=="item:4390" and not b:GetAttribute("item2"))
    assert(count.text=="1")
end
ns.config.showMissing=true
world.bag={}
config()
send("PLAYER_ENTERING_WORLD")
for i=53,61 do assert(not shown(i) and not rows[i].recommended) end
assert(#stone.list==15)
for _,id in ipairs(stone.list) do
    world.bag={[id]=1}
    send("BAG_UPDATE_DELAYED")
    assert(shown(61) and stone.first==id and not stone.second and not stone.recommended,id)
    assert(stone.button:GetAttribute("item1")=="item:"..id)
end
world.bag={}
send("BAG_UPDATE_DELAYED")
assert(not shown(61) and not stone.recommended)
print("PASS 15 carried Healthstones, separate potion slot, rank selection and depletion")
local seen={}
for i=53,60 do
    for _,id in ipairs(rows[i].list) do
        assert(not seen[id])
        seen[id]=true
        world.bag={[id]=1}
        send("BAG_UPDATE_DELAYED")
        assert(shown(i) and rows[i].first==id and rows[i].button:GetAttribute("item1")=="item:"..id,id)
    end
end
local n=0
for _ in pairs(seen) do n=n+1 end
assert(n==34)
print("PASS attached combat rows, visibility combinations, item bindings and 34 carried explosives")
local purging=rows[62]
world.required[250954]=40
world.bag={[250954]=1,[13446]=1,[13444]=1}
send("PLAYER_ENTERING_WORLD")
assert(not shown(62) and not purging.recommended)
world.tree=11622
send("PLAYER_ENTERING_WORLD")
assert(shown(62) and purging.first==250954 and purging.category=="showCombat")
assert(purging.button:GetAttribute("item1")=="item:250954")
assert(rows[12].first==13446 and rows[29].first==13444)
world.auras={{spellId=1252558,name="Potion of Elemental Purging",icon=1,auraInstanceID=88,
    duration=300,expirationTime=GetTime()+270,timeMod=1}}
send("UNIT_AURA","player")
assert(purging.effect and purging.effect.expires==GetTime()+270)
world.auras={}
send("UNIT_AURA","player")
assert(not purging.effect)
ns.config.showCombat=false
config()
assert(not shown(62))
ns.config.showCombat=true
config()
world.level=39
send("PLAYER_ENTERING_WORLD")
assert(not shown(62) and not purging.recommended)
world.tree=11608
print("PASS caster-only Elemental Purging potion, separate binding, level gate and aura timer")
world.level=30
world.bag={[9421]=1,[19013]=1,[5512]=1}
send("PLAYER_ENTERING_WORLD")
assert(shown(61) and stone.first==5512 and not stone.second)
world.bag[5512]=0
send("BAG_UPDATE_DELAYED")
assert(not shown(61) and not stone.recommended)
