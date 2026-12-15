local ns=...
local rows=ns.engine.rows
local function assertText(row,value)
    assert(tooltipText(row):find(value,1,true),value)
end
local L=ns.locale()
assert(rows[50].recommended==18284 and rows[50].missing and not rows[50].first)
assertText(50,L.alcoholNote)
assertText(50,L.obtain:format(L.acquire_kreeg))
assertText(50,L.acquire_fishing.." "..L.acquire_trade)
assert(not tooltipText(50):find(L.acquire_kreeg.." "..L.acquire_trade,1,true))
assertText(20,L.class_showDefensive)
assertText(20,L.acquire_trade)
assertText(20,L.otherCandidate:format(ns.engine.metadata[250335].name,0))
assertText(19,L.obtain:format(L.source8423))
assert(not tooltipText(19):find(L.obtain:format(L.acquire_trade),1,true))
assertText(27,L.class_core)
assert(rows[20].missing and rows[20].recommended==250329 and not rows[21].show)
assert(ns.engine.gains(250335)[20].previous==0)
world.bag[250329]=1
send("BAG_UPDATE_DELAYED")
assert(rows[20].first==250329 and not rows[20].missing)
assert(rows[20].button:GetAttribute("item1")=="item:250329")
world.bag[250329]=nil
world.auras={{spellId=1250920,name="Phalanx",auraInstanceID=74,duration=1800,expirationTime=GetTime()+55}}
send("BAG_UPDATE_DELAYED")
send("UNIT_AURA","player",{isFullUpdate=true})
assert(rows[20].effect and not rows[20].missing and not rows[20].first)
assert(not rows[20].button:GetAttribute("item1"))
switches(false,true,false,true)
assert(not rows[20].show and ns.engine.gains(250335)[20].previous==400)
world.auras={}
send("UNIT_AURA","player",{isFullUpdate=true})
assert(not rows[20].show and ns.engine.gains(250335)[20].previous==0)
switches(true,true,false,true)
assert(rows[20].recommended==250329 and rows[20].missing)
world.bag[250335]=1
send("BAG_UPDATE_DELAYED")
assert(rows[20].first==250335 and rows[21].recommended==13445)
switches(false,false,false,true)
assert(rows[27].recommended==11563 and rows[19].recommended==8423)
assert(not rows[20].button:GetAttribute("item1"))
world.bag[8424]=1
send("BAG_UPDATE_DELAYED")
assert(not rows[19].first and rows[19].recommended==8423)
switches(false,true,false,true)
assert(rows[19].first==8424 and rows[19].category=="showSpecial")
assert(not rows[51].show)
world.bag[12217]=1
send("BAG_UPDATE_DELAYED")
assert(rows[51].first==12217)
switches(true,false,false,true)
assert(not rows[51].show)
