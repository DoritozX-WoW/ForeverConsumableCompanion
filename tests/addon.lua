local client=dofile("tests/client.lua")
local fire, drain, alarm, advance = client.fire, client.drain, client.alarm, client.advance
local ns = {}
local function row(label,slot)
    for _,r in ipairs(ns.engine.rows) do
        if r.cfg.label==label and r.cfg.slot==slot then return r end
    end
    error(label)
end
local toc=assert(io.open("ForeverConsumableCompanion.toc","r"))
for path in toc:lines() do
    path=path:gsub("%s+$","")
    if path:match("%.lua$") then assert(loadfile(path))("ForeverConsumableCompanion",ns) end
end
toc:close()
local ids={}
for _,list in ipairs(ns.data.lists) do
    for _,id in ipairs(list) do ids[id]=true;world.bag[id]=3 end
end
local function count(t) local n=0;for _ in pairs(t) do n=n+1 end;return n end
local original={}
for index=1,84 do for _,item in ipairs(ns.data.lists[index]) do original[item]=true end end
assert(count(original)==205 and count(ids)==265 and count(ns.data.profileIDs)==28)
local oldConfig={scale=1.25, x=17, y=-8, customValue="keep"}
ForeverConsumableCompanionDB=oldConfig
world.shadow=false
fire("ADDON_LOADED","ForeverConsumableCompanion")
fire("PLAYER_ENTERING_WORLD")
assert(#client.callbacks==1)
drain()
SlashCmdList.FOREVERCONSUMABLECOMPANION()
assert(world.opened==9)
assert(ns.config==oldConfig and ns.config.customValue=="keep" and ns.config.x==17 and ns.config.y==-8)
assert(loadfile("tests/grid.lua"))(ns)
assert(loadfile("tests/ui.lua"))(ns,client)
local oil=row("manaOil",16)
assert(loadfile("tests/charges.lua"))(ns,client,oil)
assert(oil.first==20748 and oil.button.template=="InsecureActionButtonTemplate")
assert(oil.button.attributes.item2=="item:20747" and oil.button.attributes["target-slot2"]==16)
oil.button.scripts.OnEnter(oil.button)
assert(table.concat(client.lines()," "):find("20747"))
world.combat=true
fire("PLAYER_REGEN_DISABLED")
world.bag[20747]=0
fire("BAG_UPDATE_DELAYED")
drain()
assert(oil.button.attributes.item1=="item:20748" and oil.button.attributes.item2==nil)
world.combat=false
fire("PLAYER_REGEN_ENABLED")
drain()
assert(oil.button.attributes.item2=="item:20745")
ns.config.coatingClickMode=2;ns.configure();drain()
assert(oil.button.attributes["target-slot1"]==nil and oil.button.attributes.item1)
ns.config.coatingClickMode=3;ns.configure();drain()
assert(oil.button.attributes.item1==nil)
ns.config.language=3;ns.configure();drain()
assert(ns.locale().main=="main hand (16)")
world.enchant[0]={{hasEnchant=true,enchantType=2,timeLeft=90000,enchantID=11,enchantIconID=12}}
fire("WEAPON_ENCHANT_CHANGED");drain()
assert(ns.engine.coatings[16].expires==40090 and ns.engine.coatings[17].active==nil)
world.enchant[0]=SECRET
fire("WEAPON_ENCHANT_CHANGED");drain()
assert(ns.engine.coatings[16].unknown and not ns.engine.coatings[16].expires)
world.enchant[0]=nil
fire("WEAPON_ENCHANT_CHANGED");drain()

world.tree,world.shadow=11622,true
fire("ACTIVE_TALENT_GROUP_CHANGED");drain()
world.auras={{spellId=11474,name="Shadow Power",icon=4,auraInstanceID=19,
    duration=1800,expirationTime=41860,timeMod=2}}
local nativeEnd=40065
C_UnitAuras.GetAuraDuration=function()
    return {HasSecretValues=function()return false end,GetEndTime=function()return nativeEnd end,
            GetTotalDuration=function()return 1800 end}
end
fire("UNIT_AURA","player",{isFullUpdate=true});drain()
local shadow
for _,r in ipairs(ns.engine.rows) do if r.visible and r.effect and r.effect.spell==11474 then shadow=r end end
assert(shadow and shadow.button)
local cd=shadow.button.parent.cooldown
assert(cd.duration==1800 and cd.start+cd.duration==40065)
assert(alarm().time==40005)
advance()
assert(alarm().time==40065 and shadow.button.parent.alpha==1)
world.auras={}
advance()
assert(not alarm() and cd.duration==nil)
world.auras={{spellId=11474,name="Shadow Power",icon=4,auraInstanceID=19,duration=1800,expirationTime=41860,timeMod=2}}
C_UnitAuras.GetAuraDuration=function()return {GetEndTime=error,GetTotalDuration=error,HasSecretValues=function()return true end}end
fire("UNIT_AURA","player");drain()
assert(shadow.effect.timeUnknown and not shadow.effect.expires and not alarm())
world.auraLocked=true;fire("UNIT_AURA","player");drain()
assert(not shadow.effect and ns.engine.partial())
world.auraLocked=false;world.auras={}
world.class,world.tree,world.power="DRUID",11347,3
fire("PLAYER_ENTERING_WORLD");drain()
assert(select(3,ns.engine.preset())=="melee")
world.power=1;fire("UNIT_DISPLAYPOWER","player");drain()
assert(select(3,ns.engine.preset())=="tank")
world.class,world.tree,world.shadow="PRIEST",11608,false
fire("PLAYER_ENTERING_WORLD");drain()
world.shadow=true;fire("UNIT_AURA","player",{addedAuras={{spellId=15473,auraInstanceID=77}}});drain()
assert(select(3,ns.engine.preset())=="caster")
print("PASS native TOC, catalogue, settings, coalescing, combat bindings, coatings, forms, restricted aura data and real-time cooldown boundaries")
assert(loadfile("tests/recommendations.lua"))(ns,client)
assert(loadfile("tests/restock.lua"))(ns,client)
