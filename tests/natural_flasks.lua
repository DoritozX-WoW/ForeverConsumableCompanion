local ns,client=...
local row=ns.engine.rows[6]
local frames={}
for _,frame in ipairs(client.frames) do
    if frame.ownerRow and frame.cooldown then frames[frame.ownerRow.cfg.index]=frame end
end
local function visible(count)
    local n=0
    for i=6,10 do
        local shown
        if states then shown=states[i][""] and states[i][""].show
        else shown=frames[i]:IsShown() and frames[i].parent:IsShown() end
        if shown then assert(i==6); n=n+1 end
    end
    assert(n==count)
end
local function config()
    change()
    client.drain()
end
world.level,world.map,world.power,world.shadow=60,1,0,false
world.combat,world.auraLocked=false,false
world.bag,world.enchant,world.auras={},{},{}
ns.config.showMissing,ns.config.regionalMode,ns.config.roleMode=true,1,1
world.class,world.tree="HUNTER",11371
assert(ns.config.hideActiveBuffs==false)
config()
send("PLAYER_ENTERING_WORLD")
visible(1)
assert(row.missing and row.recommended==274274 and not row.button:GetAttribute("item1"))
world.bag={[274274]=2}
send("BAG_UPDATE_DELAYED")
visible(1)
assert(row.recommended==274274 and row.packed and row.stacks==2 and not row.missing and not row.first)
assert(not row.button:GetAttribute("item1"))
world.bag={[13511]=1,[274274]=1}
send("BAG_UPDATE_DELAYED")
assert(row.first==13511 and not row.inFlaskRegion)
local instance=2981
GetInstanceInfo=function() return nil,"raid",nil,nil,nil,nil,nil,instance end
send("ZONE_CHANGED_NEW_AREA")
assert(row.first==274274 and row.inFlaskRegion)
instance=3052
send("ZONE_CHANGED_NEW_AREA")
assert(row.first==274274)
world.map,instance=2482,249
send("ZONE_CHANGED_NEW_AREA")
assert(row.first==13511 and not row.inFlaskRegion)
GetInstanceInfo=nil
world.bag={}
for _,spell in ipairs({17626,1293740,1293741,1293742,1293743}) do
    world.auras={{auraInstanceID=32,spellId=spell,name="Active flask",duration=7200,expirationTime=GetTime()+180,timeMod=1}}
    send("PLAYER_ENTERING_WORLD")
    visible(1)
    assert(row.effect.spell==spell and row.effect.duration==7200 and row.effect.expires==GetTime()+180 and not row.missing)
    world.map=1
    send("ZONE_CHANGED_NEW_AREA")
    assert(row.effect.spell==spell and not row.inFlaskRegion)
end
-- Hidden flasks retain their effect and expire even without a removal event.
ns.config.hideActiveBuffs=true
config()
visible(0)
assert(row.show and row.effect.spell==1293743 and not row.button:IsShown() and not row.button.mouseEnabled)
assert(client.alarm().time==GetTime()+180)
ns.config.hideActiveBuffs=false
config()
visible(1)
assert(row.button:IsShown() and row.button.mouseEnabled)
ns.config.hideActiveBuffs=true
config()
visible(0)
world.auras={}
client.advance()
visible(1)
assert(not row.effect and row.missing and row.button:IsShown() and not client.alarm())
ns.config.hideActiveBuffs=false
config()
world.auras={}
world.class,world.tree,world.map="MAGE",11594,2482
world.bag={[274273]=2,[274274]=1}
local hit=15.5
local oldLevel=UnitLevel
UnitLevel=function(unit) if unit=="target" then return -1 end return oldLevel(unit) end
UnitCanAttack=function() return true end
UnitIsPlayer=function() return false end
GetCombatRatingBonus=function() assert(not world.combat);return hit end
CR_HIT_SPELL,CR_HIT_RANGED,CR_HIT_MELEE=8,7,6
GetSpellHitModifier=function() return 0 end
send("PLAYER_ENTERING_WORLD")
assert(row.first==274273 and row.hitGain==1.5)
hit=17
send("COMBAT_RATING_UPDATE")
assert(row.first==274274 and row.hitGain==0)
world.bag[13512]=1
send("BAG_UPDATE_DELAYED")
assert(row.first==13512)
hit=SECRET
send("PLAYER_TARGET_CHANGED")
assert(row.hitGain==nil)
world.combat,world.auraLocked=true,true
send("PLAYER_REGEN_DISABLED")
assert(row.hitGain==nil and ns.engine.partial() and not row.missing)
world.combat,world.auraLocked=false,false
send("PLAYER_REGEN_ENABLED")
world.class,world.tree,world.slots="ROGUE",11573,{[16]=7,[17]=7}
GetHitModifier,GetOffhandHitModifier,GetRangedHitModifier=function()return 0 end,function()return 0 end,function()return 0 end
C_SkillInfo={GetSkillLineInfoByID=function() return {rank=300,modifier=0} end}
local instant=C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant=function(item)
    if type(item)=="number" then return item,nil,nil,nil,nil,2,world.slots[item-90000] end
    return instant(item)
end
hit=8
send("PLAYER_ENTERING_WORLD")
assert(row.hitGain==2)
world.slots[17]=nil
send("PLAYER_EQUIPMENT_CHANGED",17)
assert(row.hitGain==0)
world.class,world.tree,world.slots="HUNTER",11372,{[18]=2}
hit=7
send("PLAYER_ENTERING_WORLD")
assert(row.hitGain==1)
ns.config.roleMode=2
config()
world.bag={}
send("BAG_UPDATE_DELAYED")
assert(row.recommended==13511)
ns.config.regionalMode=3
ns.config.showMissing=false
config()
visible(0)
world.auras={{auraInstanceID=42,spellId=1293741,name="Active flask",duration=7200,expirationTime=GetTime()+60,timeMod=1}}
send("UNIT_AURA","player",{isFullUpdate=true})
visible(1)
assert(row.effect.spell==1293741)
print("PASS flask shopping, raid transitions, stockless timers, ordinary alternatives, physical/spell caps, manual role and restricted reads")
