local ns,client,oil=...
local tip=GameTooltip
local function fire(event,...)
    client.fire(event,...)
    client.drain()
end
local function findLine(text)
    for i,value in ipairs(client.lines()) do
        if value==text then return i end
    end
end
local function native(id) return "Native effect, stats, duration and restrictions "..id end
local function hover(row) row.button.scripts.OnEnter(row.button) end
local function leave(row) row.button.scripts.OnLeave(row.button) end
local first,second=oil.first,oil.second
local L=ns.locale()
assert(first and second and first~=second)
hover(oil)
assert(findLine(native(first)) < findLine(native(second)))
assert(findLine(L.leftCandidate) < findLine(native(first)))
assert(findLine(L.rightCandidate) < findLine(native(second)))
assert(findLine(L.chargeStock:format(ns.engine.metadata[first].name,2,8)))
local original=table.concat(client.lines(),"\n")
local paints,queries=tip.repaints,tip.queries
ns.refreshTooltip()
fire("ITEM_DATA_LOAD_RESULT",999999,true)
assert(tip.repaints==paints and tip.queries==queries)
-- Simulate Blizzard rebuilding the primary and all appended tooltip data.
assert(tip.nativeInfo[1].rebuildPreCall(tip))
assert(original==table.concat(client.lines(),"\n"))
leave(oil)

world.tooltipUnavailable=second
local requests=metrics.requests
hover(oil)
assert(findLine(L.itemDetailsPending) and findLine(native(first)))
assert(metrics.requests==requests+1)
ns.refreshTooltip()
fire("ITEM_DATA_LOAD_RESULT",SECRET,true)
assert(metrics.requests==requests+1)
fire("ITEM_DATA_LOAD_RESULT",second,true)
assert(findLine(L.itemDetailsPending) and metrics.requests==requests+1)
world.tooltipUnavailable=nil
fire("GET_ITEM_INFO_RECEIVED",second,true)
assert(original==table.concat(client.lines(),"\n"))
queries=tip.queries
fire("ITEM_DATA_LOAD_RESULT",second,true)
assert(tip.queries==queries)
leave(oil)
world.tooltipUnavailable=first
hover(oil)
tip:SetOwner(UIParent)
tip:SetText("Other tooltip")
fire("ITEM_DATA_LOAD_RESULT",first,true)
ns.refreshTooltip()
assert(tip:IsOwned(UIParent) and client.lines()[1]=="Other tooltip")

world.tooltipUnavailable=nil
world.charges=nil
wipe(world.bag)
ns.config.showMissing=true
fire("BAG_UPDATE_DELAYED")
local missing
for _,row in ipairs(ns.engine.rows) do
    if row.show and row.missing and next(ns.engine.gains(row.recommended)) then
        missing=row
        if ns.data.supplemental[row.recommended] then break end
    end
end
assert(missing and not missing.first and not missing.second)
local id=missing.recommended
world.tooltipUnavailable=id
hover(missing)
assert(client.lines()[1]==ns.engine.metadata[id].name)
local zero=assert(findLine(L.zeroStock))
assert(tip.colors[1][1]==.4 and tip.colors[zero][1]==1 and tip.colors[zero][2]<.3)
assert(findLine(L.itemDetailsPending) and findLine(L.purchaseReason))
assert(not missing.button:GetAttribute("item1"))
local source=L["source"..id]
assert(findLine(L.obtain:format(source or L["acquire_"..(ns.recommendations.acquisition[id] or "unconfirmed")])))
world.tooltipUnavailable=nil
fire("ITEM_DATA_LOAD_RESULT",id,true)
assert(client.lines()[1]=="Native name "..id and tip.colors[1][1]==.4)
assert(findLine(native(id)) and findLine(L.zeroStock) and not findLine(L.itemDetailsPending))
local gains=ns.engine.gains(id)
for stat,g in pairs(gains) do
    local unit=stat==ns.data.critStat and "%" or ""
    local label=L[ns.data.statNames[stat]]
    if g.previous==0 then assert(findLine(L.gain:format(label,g.amount,unit))) end
end
world.combat,world.auraLocked=true,true
fire("UNIT_AURA","player")
assert(findLine(L.buffUnknown) and findLine(native(id)))
leave(missing)
queries=tip.queries
fire("ITEM_DATA_LOAD_RESULT",id,true)
assert(tip.queries==queries)
print("PASS native tooltip sections, stock, quality, async ownership, rebuild and restricted auras")
