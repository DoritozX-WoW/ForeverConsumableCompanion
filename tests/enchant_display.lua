local ns,client=...
local temporary,imbue=Enum.ItemEnchantType.Temporary,Enum.ItemEnchantType.Imbue
local function layer(kind,id,seconds)
    return {hasEnchant=true,enchantType=kind,enchantID=id,timeLeft=seconds*1000,enchantIconID=134400}
end
local function setup(class,tree,main,off,bag)
    world.class,world.tree,world.slots=class,tree,{[16]=main,[17]=off}
    world.bag,world.enchant,world.charges=bag or {},{},{}
    ns.config.showMissing=false
    change()
    send("PLAYER_ENTERING_WORLD")
end
local function apply(main,off)
    world.enchant={[0]=main,[1]=off}
    send("WEAPON_ENCHANT_CHANGED")
end
local frames={}
for _,f in ipairs(client.frames) do
    if f.ownerRow and f.cooldown then frames[f.ownerRow.cfg.index]=f end
end
-- Inspect the host output, including visible recommendation icons without a timer.
local function visible(expected)
    local count=0
    for i,r in ipairs(ns.engine.rows) do
        if r.cfg.slot then
            local shown,remaining
            if states then
                local s=states[i][""]
                shown=s and s.show
                if shown and s.hasTimer then remaining=s.expirationTime-GetTime() end
            else
                local frame=assert(frames[i])
                shown=frame:IsShown() and frame.parent:IsShown()
                local cd=frame.cooldown
                if shown and cd.duration then remaining=cd.start+cd.duration-GetTime() end
            end
            if shown then
                count=count+1
                assert(expected[i]~=nil and expected[i]==(remaining or false),"Unexpected weapon display: "..i)
            end
        end
    end
    local wanted=0
    for _ in pairs(expected) do wanted=wanted+1 end
    assert(count==wanted,"Visible weapon icon count: "..count..", expected "..wanted)
end

setup("PALADIN",11541,8,nil,{[3824]=2})
apply({layer(temporary,25,90)},{layer(temporary,25,60)})
visible({[52]=90})
ns.config.hideActiveBuffs=true
change();client.drain()
visible({})
assert(not ns.engine.rows[52].button:IsShown())
apply({layer(temporary,99999,45)})
visible({[52]=false}) -- Hide the active status, not an unrelated recommendation.
apply(SECRET)
visible({[43]=false,[52]=false})
apply({})
visible({[52]=false})
assert(ns.engine.rows[52].button:IsShown())
ns.config.hideActiveBuffs=false
change();client.drain()
apply({layer(temporary,25,90)},{layer(temporary,25,60)})
visible({[52]=90})
assert(ns.engine.rows[52].button:GetAttribute("item1")=="item:3824")
if states then assert(states[52][""].alertAt==GetTime()+30)
else assert(client.alarm().time==GetTime()+30) end
world.bag={}
send("BAG_UPDATE_DELAYED")
visible({[52]=90})
apply({layer(temporary,99999,45)})
visible({[43]=45})
apply({})
visible({})

setup("MAGE",11594,7,7,{[20750]=2})
world.charges[20750]={3,5}
apply({layer(temporary,2627,90)},{layer(temporary,2627,55)})
visible({[32]=90,[33]=55})
assert(ns.engine.rows[32].stacks==8 and ns.engine.rows[33].stacks==8)
world.slots[17]=nil
send("PLAYER_EQUIPMENT_CHANGED",17)
visible({[32]=90})
if states then
    local region=ns.regions[32]
    ns.regions[32]=nil
    ns.schedule();client.drain()
    visible({[43]=90})
    ns.regions[32]=region
    ns.schedule();client.drain()
    visible({[32]=90})
end

setup("WARRIOR",11657,7,4)
apply({layer(temporary,1643,80)},{layer(temporary,1703,70)})
visible({[13]=80,[16]=70})
setup("ROGUE",11573,7,7)
apply({layer(imbue,625,80)},{layer(imbue,625,70)})
visible({[36]=80,[37]=70})
apply({layer(imbue,625,80),layer(temporary,1643,40)},{layer(imbue,625,70)})
visible({[36]=80,[13]=40,[37]=70})

setup("MAGE",11594,10,nil,{[277500]=1,[20750]=2})
apply({layer(temporary,2627,90),layer(imbue,8716,40)})
visible({[32]=90,[47]=40})
-- The numeric ID alone cannot cover a different layer on the same weapon.
apply({layer(temporary,8716,90),layer(imbue,8716,40)})
visible({[32]=false,[43]=90,[47]=40})
apply({layer(temporary,2627,90),layer(imbue,2627,40)})
visible({[32]=90,[43]=40,[47]=false})
apply({layer(temporary,SECRET,50)})
visible({[32]=false,[43]=50,[47]=false})
apply(SECRET)
visible({[32]=false,[43]=false,[47]=false})
print("PASS visible weapon icons, exact timers, fallback, charges and independent hand/layer coverage")
