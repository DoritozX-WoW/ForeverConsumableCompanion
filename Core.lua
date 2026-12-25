local addon, ns = ...
ns.defaultRestockCap=50*10000 -- prices and limits are stored in copper
ns.maxRestockCap=999999999999
local defaults = {
    roleMode=1, regionalMode=1, crossWeaponOptions=false, showMissing=true,
    showDefensive=true, showSpecial=true, showCombat=false, coatingClickMode=1, expiryWarning=60,
    showArthas=false, performanceDebug=false, taintDiagnostics=false,
    language=1, x=0, y=0, scale=1, locked=false, showQuickMenu=true, showEffectText=true, showCategories=false, iconSpacing=6,
    showPanel=true, hideOutsideRaid=false, hideInCombat=false, hideCombatBarInCombat=false, hideActiveBuffs=false, showLastFiveMinutes=false,
    layoutMode=1, maxColumns=8, maxRows=2, separateWeapons=true,
    showMinimap=true, minimapAngle=225, skipRestockConfirm=false,restockCapCopper=ns.defaultRestockCap,
}
ns.config = defaults
function ns.locale()
    local choice = ns.config.language
    if choice == 2 or (choice == 1 and GetLocale() == "zhCN") then return ns.zhCN end
    return ns.enUS
end

local listener = CreateFrame("Frame")
local diagnostics = {ADDON_ACTION_BLOCKED=true, ADDON_ACTION_FORBIDDEN=true, REPLACE_ENCHANT=true}
local log = {}
function ns.diagnostic(message)
    if not ns.config.taintDiagnostics then return end
    if #log >= 24 then table.remove(log, 1) end
    local line = ("%.3f %s"):format(GetTime(), message)
    log[#log+1] = line
    print(ns.locale().diag:format(line))
end

local queued
local function refresh()
    queued = false
    ns.engine.update(ns.adapter)
    ns.refreshRestockProfile()
    ns.adapter.present()
end
function ns.queue()
    if queued then return end
    queued = true
    if ns.config.performanceDebug then
        ns.engine.stats.broadcasts = ns.engine.stats.broadcasts + 1
    end
    C_Timer.After(0, refresh)
end

function ns.configure()
    for event in pairs(diagnostics) do
        if ns.config.taintDiagnostics then listener:RegisterEvent(event)
        else listener:UnregisterEvent(event) end
    end
    ns.engine.dirty.config = true
    ns.position()
    ns.queue()
end

ns.adapter = {
    settings=function() return ns.config end,
    locale=ns.locale,
    diagnostic=ns.diagnostic,
    present=function() ns.render() end,
}

local function initialize()
    local limits = {layoutMode={1,2}, maxColumns={1,30}, maxRows={1,30}, roleMode={1,7}, regionalMode={1,3}, coatingClickMode={1,3},
        expiryWarning={0,600}, language={1,3}, scale={0.5,2}, iconSpacing={0,24}, minimapAngle={0,359},
        restockCapCopper={0,ns.maxRestockCap}}
    if type(ForeverConsumableCompanionDB) ~= "table" then ForeverConsumableCompanionDB = {} end
    ns.config = ForeverConsumableCompanionDB
    ns.migrateCombat(ns.config)
    for key, default in pairs(defaults) do
        local value, range = ns.config[key], limits[key]
        if type(value) ~= type(default) or (range and (value < range[1] or value > range[2]
            or (key ~= "scale" and value ~= math.floor(value)))) then
            ns.config[key] = default
        end
    end
    ns.createUI()
    if C_EventUtils.IsEventValid("BAG_UPDATE_COOLDOWN") then listener:RegisterEvent("BAG_UPDATE_COOLDOWN") end
    ns.createSettings()
    ns.createMinimap()
    ns.registerPreview(ns.queue)
    if C_EventUtils.IsEventValid("ITEM_DATA_LOAD_RESULT") then listener:RegisterEvent("ITEM_DATA_LOAD_RESULT") end
    for event in pairs(ns.engine.routing) do
        if C_EventUtils.IsEventValid(event) then
            if event == "UNIT_AURA" or event == "UNIT_DISPLAYPOWER" then
                listener:RegisterUnitEvent(event, "player")
            else listener:RegisterEvent(event) end
        end
    end
    ns.configure()
end

listener:RegisterEvent("ADDON_LOADED")
listener:SetScript("OnEvent", function(_, event, arg, detail)
    if event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
        ns.tooltipItemLoaded(event,arg,detail)
        if event == "ITEM_DATA_LOAD_RESULT" then return end
    end
    if event == "BAG_UPDATE_COOLDOWN" then ns.refreshCombatCooldowns(); return end
    if event == "ADDON_LOADED" then
        if arg == addon then
            listener:UnregisterEvent(event)
            initialize()
        end
    elseif diagnostics[event] then
        local L, scalar = ns.locale(), ns.engine.scalar
        ns.diagnostic(event == "REPLACE_ENCHANT" and L.replace or
            L.blocked:format(event, scalar(arg,"string") or L.unknown, scalar(detail,"string") or L.unknown))
    elseif ns.engine.collect(event, arg, detail) then
        if event=="GROUP_ROSTER_UPDATE" then ns.refreshSettings() end
        if event == "PLAYER_REGEN_ENABLED" and not InCombatLockdown() then
            ns.resumeSettings()
            ns.refreshMinimap()
            for _,row in ipairs(ns.engine.rows) do
                if row.button and not row.button.fixedCombat then
                    row.button:EnableMouse(false)
                    row.button.awaitingBind=true
                end
            end
        end
        ns.queue()
    end
end)
