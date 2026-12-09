world = {class="PRIEST", tree=11608, level=60, power=0, shadow=true, map=2482, raid=40,
    bag={}, unavailable={}, required={}, slots={[16]=4,[17]=7}, roster={}, buffs={}, enchant={}, auras={}, itemSpells={}}
opts = {roleMode=1, regionalMode=1, crossWeaponOptions=false}
metrics = {}
function reset() metrics = {refresh=0, broadcasts=0, talents=0, items=0, raidUnits=0, raidPass=0,
    attributes=0, stateChanges=0, counts=0, info=0, requests=0, tsu=0} end
reset()
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
SECRET=setmetatable({}, {__concat=error,__lt=error,__le=error,__tostring=error})
function issecretvalue(v) return rawequal(v,SECRET) end
function issecrettable(v) return rawequal(v,SECRET) end
function InCombatLockdown() return world.combat end
function GetLocale() return world.locale or "zhCN" end
C_Spell={GetSpellName=function(id)
    if id==19705 or id==1248421 then
        return ({zhCN="进食充分",frFR="Bien nourri"})[GetLocale()] or "Well Fed"
    end
end}
function GetTime() return world.now end
world.now=40000
function UnitClass(unit)
    if unit=="player" then return world.class,world.class end
    metrics.raidUnits=metrics.raidUnits+1
    local i=tonumber(unit:match("%d+")); return "",world.roster[i] or "PRIEST"
end
function UnitLevel() return world.level end
function UnitPowerType() return world.power end
function IsInRaid() return world.raid>0 end
function IsInGroup() return (world.party or 0)>0 end
function GetNumGroupMembers() metrics.raidPass=metrics.raidPass+1; return world.raid end
function GetNumSubgroupMembers() metrics.raidPass=metrics.raidPass+1; return world.party end
function GetInventoryItemLink(_,slot) if world.slots[slot] ~= nil and world.waitSlot~=slot then return "slot"..slot end end
function GetInventoryItemID(_,slot) metrics.items=metrics.items+1;if world.slots[slot] ~= nil then return 90000+slot end end
function GetRealZoneText() return world.zone or "" end
function GetZoneText() return "" end
function debugprofilestop() return (os and os.clock and os.clock() or 0)*1000 end
C_Map={GetBestMapForUnit=function()return world.map end, GetMapInfo=function()return {parentMapID=world.parentMap or 0} end}
C_Secrets={ShouldAurasBeSecret=function()return world.auraLocked==true or (world.combat==true and world.readableCombat~=true) end}
C_UnitAuras={GetAuraDataByIndex=function(_,i) assert(not world.auraLocked);return world.auras[i] end, GetPlayerAuraBySpellID=function(id)
    if id==15473 and world.shadow then return world.shadow==SECRET and SECRET or {spellId=id,auraInstanceID=77} end
end}
C_EventUtils={IsEventValid=function() return true end}
local function talent() metrics.talents=metrics.talents+1 end
C_ClassTalents={GetActiveConfigID=function()talent();return world.configID or 1 end}
C_Traits={
    GetConfigInfo=function()talent();return {treeIDs={1}} end,
    GetGroupDisplayInfoByTreeID=function()talent();return {{groupID=world.tree},{groupID=world.tie}} end,
    GetGroupCurrencyInfo=function()talent();return {{traitNodeGroupID=world.tree,currencyInfos={{spent=51}}},
        {traitNodeGroupID=world.tie,currencyInfos={{spent=51}}}} end
}
local function item(k) metrics.items=metrics.items+1; if k then metrics[k]=metrics[k]+1 end end
C_Item={
    GetItemSpell=function(id)item();return "使用",world.itemSpells[id] end,
    GetItemCount=function(id,bank,useCharges,reagent,account)
        assert(not bank and not reagent and not account)
        item("counts")
        if useCharges and world.restrictedChargeID==id then return SECRET end
        if useCharges and world.noChargeID==id then return nil end
        local bottles=world.charges and world.charges[id]
        if bottles then
            if not useCharges then return #bottles end
            local total=0
            for _,remaining in ipairs(bottles) do total=total+remaining end
            return total
        end
        return world.bag[id] or 0
    end,
    GetItemInfo=function(id) item("info");if not world.unavailable[id] then return (GetLocale()=="zhCN" and "物品" or "Item ")..id,"link",1,1,world.required[id] or 1 end end,
    GetItemIconByID=function(id)item();return id+100000 end,
    RequestLoadItemDataByID=function(id)item("requests") end,
    GetItemInfoInstant=function(link)item();local slot=tonumber(link:match("%d+"))
        return 1,nil,nil,nil,nil,world.shield and slot==17 and 4 or 2,world.slots[slot] end
}

function IsShiftKeyDown() return world.shift==true end
