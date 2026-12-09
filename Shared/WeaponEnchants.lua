local _, ns = ...
local scalar, record = ns.engine.scalar, ns.engine.record

local function coating(entry,slot,previous)
    local result = {active=true, id=scalar(entry.enchantID,"number"),
        icon=scalar(entry.enchantIconID,"number") or scalar(GetInventoryItemTexture("player",slot),"number")}
    local ms = scalar(entry.timeLeft,"number")
    if ms and ms>0 then
        result.expires=GetTime()+ms/1000
        result.start=previous and previous.id==result.id and previous.expires
            and math.abs(previous.expires-result.expires)<1 and previous.start or GetTime()
        result.duration=result.expires-result.start
    else
        result.unknown=ms==nil
    end
    return result
end

function ns.readCoating(slot, previous)
    local types,slots=Enum.ItemEnchantType,Enum.WeaponSlot
    if not (types and slots and C_Item.GetWeaponEnchantInfo) then return {unknown=true} end
    local entries=record(C_Item.GetWeaponEnchantInfo(slot==16 and slots.MainHand or slots.OffHand))
    if not entries then return {unknown=true} end
    local layers={}
    for _,entry in ipairs(entries) do
        if not record(entry) then return {unknown=true} end
        local active=scalar(entry.hasEnchant,"boolean")
        local kind=scalar(entry.enchantType,"number")
        if active==nil or not kind then return {unknown=true} end
        if active and (kind==types.Temporary or kind==types.Imbue) then
            layers[kind]=coating(entry,slot,previous and previous.layers and previous.layers[kind])
        end
    end
    -- Keep the preferred enchant layer on status-only icons.
    local primary=layers[types.Imbue] or layers[types.Temporary] or {}
    return {layers=layers,active=primary.active,id=primary.id,icon=primary.icon,
        start=primary.start,duration=primary.duration,expires=primary.expires,unknown=primary.unknown}
end

function ns.rowCoating(cfg)
    local hand=cfg.slot and ns.engine.coatings[cfg.slot]
    if not hand or not hand.layers or cfg.mode=="buff" then return hand end
    local types=Enum.ItemEnchantType
    return hand.layers[cfg.imbue and types.Imbue or types.Temporary]
end

-- Match the actual temporary enchant; a different oil on the same hand is not this buff.
function ns.matchingCoating(row)
    local coat=ns.rowCoating(row.cfg)
    if not coat or row.cfg.mode=="buff" or row.cfg.imbue then return coat end
    if not coat.active then return coat.unknown and coat or nil end
    if not coat.id then return {unknown=true} end
    for _,item in ipairs(row.list or {}) do
        if ns.recommendations.enchants[item]==coat.id then return coat,item end
    end
end
