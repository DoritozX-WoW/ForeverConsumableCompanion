local ns,client=...
local function send(event,...)
    client.fire(event,...)
    client.drain()
end
world.combat,world.auraLocked,world.shadow=false,false,false
world.bag,world.charges,world.auras={},{},{}
world.class,world.tree="MAGE",11594
world.slots[16]=10
ns.config.roleMode=1
ns.config.showMissing=true
ns.config.showCombat=true
ns.config.regionalMode=3
world.bag[277500],world.bag[20750],world.bag[274274]=1,1,5
send("PLAYER_ENTERING_WORLD")
local rows=ns.engine.rows
assert(rows[47].show and rows[47].first==277500)
assert(rows[32].show and rows[32].first==20750)
for _,r in ipairs(rows) do assert(r.first~=274274 and r.recommended~=274274) end
ns.config.regionalMode=2
ns.configure()
client.drain()
assert(rows[6].show and rows[6].first==274274)
world.tree=11601
world.bag[277501]=1
send("ACTIVE_TALENT_GROUP_CHANGED")
assert(rows[47].first==277501)
world.auras={{spellId=1249520,name="Localized food",auraInstanceID=11,duration=900,expirationTime=40899}}
send("UNIT_AURA","player",{isFullUpdate=true})
assert(rows[39].effect and not rows[39].missing)
world.enchant[0]={{hasEnchant=true,enchantType=Enum.ItemEnchantType.Temporary,timeLeft=90000,enchantID=21},
    {hasEnchant=true,enchantType=Enum.ItemEnchantType.Imbue,timeLeft=60000,enchantID=22}}
world.enchant[1]={{hasEnchant=true,enchantType=Enum.ItemEnchantType.Temporary,timeLeft=85000,enchantID=23}}
send("WEAPON_ENCHANT_CHANGED")
assert(ns.rowCoating(rows[32].cfg).id==21 and ns.rowCoating(rows[47].cfg).id==22)
assert(ns.rowCoating(rows[33].cfg).id==23 and not ns.rowCoating(rows[48].cfg))
world.auras={{spellId=11390,name="Alternative elixir",auraInstanceID=13,duration=3600,expirationTime=43500}}
assert(ns.data.itemAura[9155]==11390)
send("UNIT_AURA","player",{isFullUpdate=true})
assert(rows[35].effect and not rows[35].missing)
world.combat,world.auraLocked=true,true
send("UNIT_AURA","player")
assert(ns.engine.partial() and not rows[35].missing)
world.combat,world.auraLocked=false,false
world.class,world.tree,world.auras="PRIEST",11622,{}
world.bag[20520],world.bag[12662]=2,1
send("PLAYER_ENTERING_WORLD")
assert(rows[45].first==12662 and rows[45].second==20520 and rows[29].show)
ns.config.roleMode=2
ns.configure()
client.drain()
assert(ns.config.roleMode==2 and rows[45].rules==nil)
print("PASS talent switch, phase quarantine, alternative aura IDs, runes, independent coating layers and manual role")
