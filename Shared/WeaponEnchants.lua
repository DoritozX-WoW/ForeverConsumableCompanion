local _, ns = ...
local scalar, record = ns.engine.scalar, ns.engine.record

function ns.readCoating(slot, previous)
    local types, slots = Enum.ItemEnchantType, Enum.WeaponSlot
    if not (types and slots and C_Item.GetWeaponEnchantInfo) then return {unknown=true} end
    local entries = record(C_Item.GetWeaponEnchantInfo(slot == 16 and slots.MainHand or slots.OffHand))
    if not entries then return {unknown=true} end
    local chosen
    for _, entry in ipairs(entries) do
        if not record(entry) then return {unknown=true} end
        local active = scalar(entry.hasEnchant, "boolean")
        local kind = scalar(entry.enchantType, "number")
        if active == nil or not kind then return {unknown=true} end
        if active and (kind == types.Temporary or kind == types.Imbue) then
            if not chosen or kind == types.Imbue then chosen = entry end
        end
    end
    if not chosen then return {} end
    local result = {active=true, id=scalar(chosen.enchantID,"number"),
        icon=scalar(chosen.enchantIconID,"number") or scalar(GetInventoryItemTexture("player",slot),"number")}
    local ms = scalar(chosen.timeLeft,"number")
    if ms and ms > 0 then
        result.expires = GetTime() + ms / 1000
        -- The API reports remaining milliseconds. Reuse the first observed start time for the same coating.
        result.start = previous and previous.id == result.id and previous.expires
            and math.abs(previous.expires-result.expires) < 1 and previous.start or GetTime()
        result.duration = result.expires - result.start
    else
        result.unknown = ms == nil
    end
    return result
end
