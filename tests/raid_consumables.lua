local ns,client=...
local rows=ns.engine.rows
local function send(event,...)
    client.fire(event,...)
    client.drain()
end
local function profile(class,tree,power,bag,mode)
    world.class,world.tree,world.power=class,tree,power
    world.bag,world.charges,world.auras,world.enchant=bag,{}, {},{}
    world.combat,world.auraLocked,world.shadow=false,false,false
    world.level=60
    ns.config.roleMode=mode or 1
    ns.config.showMissing=true
    send("PLAYER_ENTERING_WORLD")
end
local function aura(id,instance)
    return {spellId=id,name="Aura "..id,icon=1,auraInstanceID=instance,
            duration=900,expirationTime=GetTime()+75,timeMod=1}
end
for _,mode in ipairs({1,6}) do
    profile("HUNTER",11370,0,{[12820]=1,[13511]=1,[20747]=1},mode)
    assert(rows[6].first==13511 and rows[30].first==20747)
    assert(rows[4].first==nil and rows[20].recommended and rows[22].recommended)
    world.bag[12460]=1
    world.auras={aura(17038,1)}
    send("PLAYER_ENTERING_WORLD")
    assert(not rows[4].effect and ns.engine.gains(12460)[53].delta==40)
    assert(not ns.engine.gains(12820)[4])
end
for _,mode in ipairs({1,4}) do
    profile("DRUID",11347,3,{[13511]=1,[250341]=1,[12217]=1,[247755]=1,[21151]=1},mode)
    assert(rows[6].first==13511 and rows[25].first==250341)
    assert(rows[49].first==247755 and rows[50].first==21151 and rows[51].first==12217)
    world.bag={}
    world.auras={aura(1245249,1),aura(25804,2),aura(15852,3),aura(19705,4)}
    send("PLAYER_ENTERING_WORLD")
    for _,index in ipairs({49,50,51}) do
        assert(rows[index].effect and rows[index].effect.expires==GetTime()+75 and not rows[index].missing)
        assert(ns.locale()[rows[index].cfg.label])
        if states then
            local s=states[index][""]
            assert(s.show and s.hasTimer and s.alertAt==s.expirationTime-ns.config.expiryWarning)
        end
    end
    assert(rows[5].effect and rows[5].effect.spell==19705)
    if not states then assert(client.alarm().time==GetTime()+75-ns.config.expiryWarning) end
    ns.config.hideActiveBuffs=true
    change();client.drain()
    for _,index in ipairs({5,49,50,51}) do
        local row=rows[index]
        assert(row.show and row.effect and not row.panelVisible)
        assert(not row.button:IsShown() and not row.button.mouseEnabled)
        if states then assert(not states[index][""].show) else assert(not row.button.parent:IsShown()) end
    end
    assert(rows[6].missing and rows[6].panelVisible)
    world.auras={}
    world.bag={[21151]=1}
    send("UNIT_AURA","player",{isFullUpdate=true})
    assert(not rows[50].effect and rows[50].panelVisible and rows[50].button:IsShown())
    assert(not client.alarm())
    ns.config.hideActiveBuffs=false
    change();client.drain()
    world.auras={aura(22790,1)}
    world.bag={[21151]=1}
    send("PLAYER_ENTERING_WORLD")
    assert(rows[50].show and rows[50].effect.spell==22790 and not rows[50].first)
    assert(not rows[50].button:GetAttribute("item1") and not rows[50].recommended)
    world.auras={}
    world.bag[18284]=1
    send("PLAYER_ENTERING_WORLD")
    assert(rows[50].first==21151 and rows[50].second==18284)
end
for _,mode in ipairs({1,2}) do
    profile("PRIEST",11615,0,{[21151]=1,[18284]=2},mode)
    local drink=rows[50]
    assert(drink.first==18284 and drink.second==21151 and drink.stacks==2)
    assert(drink.button:GetAttribute("item1")=="item:18284" and drink.button:GetAttribute("item2")=="item:21151")
    local spirit=rows[27].recommended
    assert(spirit and ns.data.itemAura[spirit])
    world.auras={aura(22790,1),aura(19705,2),aura(ns.data.itemAura[spirit],3)}
    send("UNIT_AURA","player",{isFullUpdate=true})
    assert(drink.effectItem==18284 and drink.effect.expires==GetTime()+75 and drink.first==18284)
    assert(not drink.second and not drink.button:GetAttribute("item2"))
    assert(rows[28].effect.spell==19705 and rows[27].effect.spell==ns.data.itemAura[spirit])
    if states then assert(states[50][""].hasTimer and states[50][""].show) end
    world.bag[18284]=nil
    send("BAG_UPDATE_DELAYED")
    assert(drink.effect and not drink.first and not drink.missing and not drink.recommended)
    world.auras[3]=aura(1250979,3)
    send("UNIT_AURA","player",{isFullUpdate=true})
    assert(drink.effectItem==18284 and rows[27].effect.spell==1250979)
    assert(not drink.button:GetAttribute("item1") and not drink.button:GetAttribute("item2"))
    ns.config.hideActiveBuffs=true
    change();client.drain()
    assert(not drink.panelVisible and not drink.button:IsShown())
    world.auras={}
    send("UNIT_AURA","player",{isFullUpdate=true})
    assert(drink.panelVisible and drink.first==21151)
    ns.config.hideActiveBuffs=false
    change();client.drain()
    world.bag={[18284]=2}
    world.auras={aura(25804,1)}
    send("PLAYER_ENTERING_WORLD")
    assert(drink.effectItem==21151 and not drink.first and not drink.second)
    world.bag={[18269]=3}
    world.auras={}
    send("PLAYER_ENTERING_WORLD")
    assert(drink.first==18269 and drink.stacks==3)
    world.auras={aura(22789,1)}
    world.bag={[18269]=2,[21151]=1,[18284]=1}
    send("PLAYER_ENTERING_WORLD")
    assert(drink.effectItem==18269 and drink.first==18269 and not drink.second)
    world.bag={[18284]=2}
    send("BAG_UPDATE_DELAYED")
    assert(drink.effectItem==18269 and not drink.first and not drink.missing)
    for _,id in ipairs({20875,25037,25722}) do
        world.auras={aura(id,1)}
        send("UNIT_AURA","player",{isFullUpdate=true})
        assert(not drink.show)
    end
    world.auras={}
    send("UNIT_AURA","player",{isFullUpdate=true})
    assert(drink.first==18284 and rows[27].recommended==spirit)
end
profile("PALADIN",11541,0,{[250329]=1,[250335]=1,[13445]=1,[3824]=1})
assert(rows[20].first==250329 and not rows[21].first and rows[52].first==3824)
world.auras={aura(1250920,1)}
world.bag={}
send("PLAYER_ENTERING_WORLD")
assert((rows[20].effect~=nil)~=(rows[21].effect~=nil))
world.enchant[0]={{hasEnchant=true,enchantType=Enum.ItemEnchantType.Temporary,timeLeft=90000,enchantID=25},
                  {hasEnchant=true,enchantType=Enum.ItemEnchantType.Imbue,timeLeft=60000,enchantID=22}}
send("WEAPON_ENCHANT_CHANGED")
assert(rows[52].show and rows[52].activeCoat.id==25 and not ns.matchingCoating(rows[32]))
assert(ns.rowCoating(rows[47].cfg).id==22)
world.enchant[0][1].enchantID=2627
send("WEAPON_ENCHANT_CHANGED")
assert(not ns.matchingCoating(rows[52]) and ns.matchingCoating(rows[32]).id==2627)
world.enchant[0]={}
profile("MAGE",11594,0,{[277500]=1,[20750]=1})
world.slots[16]=4
send("PLAYER_EQUIPMENT_CHANGED",16)
assert(not rows[47].first)
world.slots[16]=10
send("PLAYER_EQUIPMENT_CHANGED",16)
assert(rows[47].first==277500 and rows[32].first==20750)
world.combat,world.auraLocked=true,true
world.enchant[0]=SECRET
send("PLAYER_REGEN_DISABLED")
assert(ns.engine.partial() and ns.matchingCoating(rows[52]).unknown and not rows[50].missing)
world.combat,world.auraLocked=false,false
send("PLAYER_REGEN_ENABLED")
print("PASS raid provisions, manual/auto profiles, compound coverage, stockless timers, ranged AP and coating identity")
