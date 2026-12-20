-- Each root owns one engine. Child icons adapt state and handle clicks.
local function mount(env, index, root, factory)
    local name = "FCCSharedWA_" .. root.uid:gsub(".",function(c) return ("%02x"):format(string.byte(c)) end)
    local frame = _G[name] or CreateFrame("Frame",name)
    local ns = frame.instance
    if not ns or ns.factory ~= factory then
        if ns then ns.stop() end
        ns = {factory=factory, regions={}, ids={}, root=root.id, config={}}
        frame.instance=ns
        function ns.locale()
            local language=ns.config.language
            if language==2 or (language~=3 and GetLocale()=="zhCN") then return ns.zhCN end
            return ns.enUS
        end
        function ns.diagnostic(message)
            if ns.config.taintDiagnostics then print(ns.locale().diag:format(message)) end
        end
        local grid,expiryTimer,deadline
        local function refreshExpired()
            expiryTimer,deadline=nil,nil
            ns.engine.dirty.effects,ns.engine.dirty.enchant=true,true
            ns.schedule()
        end
        ns.adapter={
            settings=function() return ns.config end,
            locale=ns.locale,
            diagnostic=ns.diagnostic,
            present=function()
                local blocked=false
                if InCombatLockdown() then
                    for i,region in pairs(ns.regions) do
                        local button=ns.engine.rows[i].button
                        if region:IsProtected() or (button and button:IsProtected()) then blocked=true; break end
                    end
                end
                grid:update(ns.config,0,ns.regions,blocked)
                -- Refresh hidden icons at the five-minute boundary even without an aura event.
                if grid.filterDeadline~=deadline then
                    if expiryTimer then expiryTimer:Cancel() end
                    expiryTimer,deadline=nil,grid.filterDeadline
                    if deadline then expiryTimer=C_Timer.NewTimer(math.max(.01,deadline-GetTime()),refreshExpired) end
                end
                ns.panelShown=grid.shown
                for i,region in pairs(ns.regions) do ns.bind(ns.engine.rows[i],region) end
                ns.refreshTooltip()
                WeakAuras.ScanEvents("FCC_SHARED_UPDATED",ns)
            end,
        }
        install(ns)
        grid=ns.newPanelLayout(ns.engine.rows)
        local diagnostics={ADDON_ACTION_BLOCKED=true,ADDON_ACTION_FORBIDDEN=true,REPLACE_ENCHANT=true}
        local queued
        local observed={}
        function ns.schedule()
            if queued then return end
            queued=true
            C_Timer.After(0,function()
                queued=false
                if frame.instance~=ns or not next(ns.regions) then return end
                local data=WeakAuras.GetData(ns.root)
                if not data then ns.stop(); return end
                -- Keep legacy root settings; the options editor writes to the control leaf.
                local config=data.config or {}
                for key,value in pairs(config) do ns.config[key]=value end
                if ns.controlEnv then
                    for key,value in pairs(ns.controlEnv.config or {}) do ns.config[key]=value end
                    local env=ns.controlEnv
                    local saved=env.saved
                    local master=ns.config.showCombat
                    if not (saved and saved.fccCombat) and
                        (config.showBurst or config.showEmergency) then
                        saved=saved or {}
                        env.saved=saved
                        local old={showBurst=config.showBurst,showEmergency=config.showEmergency}
                        ns.migrateCombat(old)
                        saved.fccCombat={button=master, inherited=true, subset=old.combatSubset}
                    end
                    local legacy=saved and saved.fccCombat
                    if legacy and legacy.button~=master then
                        legacy.inherited=false
                        legacy.button=master
                    end
                    ns.config.combatSubset=nil
                    if legacy and legacy.inherited then
                        ns.config.showCombat=true
                        ns.config.combatSubset=legacy.subset
                    end
                end
                if ns.panelShown==false and ns.shouldShowPanel(ns.config) then
                    ns.engine.dirty.effects,ns.engine.dirty.enchant=true,true
                end
                for key,value in pairs(ns.config) do
                    if observed[key]~=value then ns.engine.dirty.config=true; observed[key]=value end
                end
                if ns.engine.dirty.config then
                    for event in pairs(diagnostics) do
                        if ns.config.taintDiagnostics then frame:RegisterEvent(event) else frame:UnregisterEvent(event) end
                    end
                end
                ns.engine.update(ns.adapter)
                ns.adapter.present()
            end)
        end
        ns.registerPreview(ns.schedule,true)
        local function detach(i)
            if i==1 then ns.controlEnv=nil end
            local region=ns.regions[i]
            ns.regions[i],ns.ids[i]=nil,nil
            local row=ns.engine.rows[i]
            if row.button then
                row.show=false
                row.first,row.second=nil,nil
                ns.bind(row,region)
                ns.leaveTooltip(row.button)
            end
        end
        function ns.stop()
            if frame.instance~=ns then return end
            if expiryTimer then expiryTimer:Cancel() end
            for i in pairs(ns.regions) do detach(i) end
            ns.unregisterPreview()
            frame:UnregisterAllEvents()
            frame:SetScript("OnEvent",nil)
            frame.instance=nil
        end
        function ns.detach(i)
            detach(i)
            if not next(ns.regions) then ns.stop() end
        end
        frame:SetScript("OnEvent",function(_,event,arg,detail)
            if event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
                ns.tooltipItemLoaded(event,arg,detail)
                if event == "ITEM_DATA_LOAD_RESULT" then return end
            end
            if not WeakAuras.IsAuraLoaded(ns.root) then
                for i,id in pairs(ns.ids) do
                    if not WeakAuras.IsAuraLoaded(id) then detach(i) end
                end
                if not next(ns.regions) then ns.stop(); return end
            end
            if diagnostics[event] then
                local L=ns.locale()
                ns.diagnostic(event=="REPLACE_ENCHANT" and L.replace or L.blocked:format(event,
                    ns.engine.scalar(arg,"string") or L.unknown, ns.engine.scalar(detail,"string") or L.unknown))
            elseif ns.engine.collect(event,arg,detail) then ns.schedule() end
        end)
        if C_EventUtils.IsEventValid("ITEM_DATA_LOAD_RESULT") then frame:RegisterEvent("ITEM_DATA_LOAD_RESULT") end
        for event in pairs(ns.engine.routing) do
            if C_EventUtils.IsEventValid(event) then
                if event=="UNIT_AURA" or event=="UNIT_DISPLAYPOWER" then frame:RegisterUnitEvent(event,"player")
                else frame:RegisterEvent(event) end
            end
        end
    end
    if index==1 then ns.controlEnv=env end
    ns.regions[index],ns.ids[index]=env.region,env.id
    env.fcc,env.fccIndex=ns,index
    ns.engine.dirty.config=true
    ns.schedule()
end
return mount
