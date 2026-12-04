local ns,client,oil=...
local id=20748
assert(oil.first==id)
local iconText=oil.button.parent.children[2].strings[1]
world.charges={[id]={3,5},[20747]={4}}
local function refresh(event)
    client.fire(event,id)
    client.drain()
end
local function check(quantity,total)
    local number=total or quantity
    assert(oil.stacks==number and iconText.text==tostring(number))
    local text=total and ns.locale().chargeStock:format(ns.engine.metadata[id].name,quantity,total)
        or ns.locale().chargeFallback:format(ns.engine.metadata[id].name,quantity)
    assert(table.concat(client.lines(),"\n"):find(text,1,true))
end
refresh("BAG_UPDATE_DELAYED")
oil.button.scripts.OnEnter(oil.button)
check(2,8)
world.charges[id][1]=2
refresh("ITEM_COUNT_CHANGED")
check(2,7)
world.charges[id]={1,1}
refresh("WEAPON_ENCHANT_CHANGED")
check(2,2)
world.noChargeID=id
refresh("BAG_UPDATE_DELAYED")
check(2,nil)
world.noChargeID=nil
world.combat,world.restrictedChargeID=true,id
refresh("BAG_UPDATE_DELAYED")
check(2,nil)
world.combat,world.restrictedChargeID=false,nil
world.charges[id]={4}
refresh("PLAYER_REGEN_ENABLED")
check(1,4)
world.charges[id]={}
refresh("BAG_UPDATE_DELAYED")
assert(oil.first==20747 and oil.stacks==4)
world.charges=nil
refresh("BAG_UPDATE_DELAYED")
print("PASS bag-only charge totals, tooltip updates, last charges, restricted reads and fallback item selection")
