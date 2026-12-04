local _, ns = ...
local core, D = ns.engine, ns.data
local metadata, counts, readable = core.metadata, core.counts, core.readable
local recommendationStats, supplemental = D.recommendationStats, D.supplemental
local statNames, critStat, itemAura, selfTarget = D.statNames, D.critStat, D.itemAura, D.selfTarget
local function diagnosticMouse(button, key)
    if not readable(key) then return end
    local row, L = button.ownerRow, ns.locale()
    local id = row.first
    if key == "RightButton" then id = row.second end
    ns.diagnostic(L.mouse:format(L[row.cfg.label], key, tostring(id), tostring(row.cfg.slot)))
end
local hoveredButton
local function boundAttribute(button,key,expected)
    local value=button:GetAttribute(key)
    return readable(value) and value==expected
end

local function gainHint(candidate,effect)
    local L = ns.locale()
    if recommendationStats[candidate] and not (effect and itemAura[candidate]==effect.spell) then
        if core.partial() then
            GameTooltip:AddLine(L.partialGain,.85,.75,.45,true)
        end
        if supplemental[candidate] then
            GameTooltip:AddLine(L.estimatedOverlap,.8,.8,.8,true)
        end
        for stat,gain in pairs(core.gains(candidate,effect)) do
            local unit=stat==critStat and "%" or ""
            local label=L[statNames[stat]]
            if gain.delta>0 and gain.previous>0 then
                GameTooltip:AddLine(L.upgrade:format(label,gain.delta,unit,gain.previous,gain.amount),.6,1,.65,true)
            elseif gain.previous>0 then
                GameTooltip:AddLine(L.covered:format(label),.75,.75,.75,true)
            else
                GameTooltip:AddLine(L.gain:format(label,gain.amount,unit),.8,.9,.8,true)
            end
        end
    end
end

local function tooltip(button)
    local L, options = ns.locale(), ns.config
    local class, tree, role = core.preset()
    local row = button.ownerRow
    if not row or not row.show then return end
    hoveredButton=button
    local cfg = row.cfg
    GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
    GameTooltip:SetText(L[cfg.label])
    if core.taintLog and row.effect then
        local e=row.effect
        GameTooltip:AddLine(L.clockHint:format(
            L[cfg.label],row.key,tostring(e.spell),tostring(e.clockSource or L.pendingSample),
            e.expires and ("%.1f"):format(e.expires-GetTime()) or L.unknown),.8,.85,1,true)
    end
    if cfg.slot then
        local coat = core.coatings[cfg.slot]
        local hand = cfg.slot == 16 and L.main or L.off
        GameTooltip:AddLine(hand, .6, .8, 1)
        if coat and coat.active then
            GameTooltip:AddLine(L.currentBuff:format(coat.id and L.enchantID:format(coat.id) or L[cfg.label]), .8,.85,1,true)
        elseif coat and coat.unknown then
            GameTooltip:AddLine(L.buffUnknown,1,.72,.18,true)
        end
    end
    if cfg.note then GameTooltip:AddLine(L[cfg.note],1,.8,.2,true) end
    if row.effect then
        GameTooltip:AddLine(L.currentBuff:format(row.name),.8,.85,1,true)
        if row.effect.timeUnknown then
            GameTooltip:AddLine(L.timeUnknown,1,.72,.18,true)
        end
    elseif (core.partial()) and (cfg.kind=="food" or cfg.kind=="long" or cfg.kind=="special" or cfg.kind=="flask" or cfg.tracksEffect) then
        GameTooltip:AddLine(L.buffUnknown,1,.72,.18,true)
    end
    GameTooltip:AddLine(L.preset:format(L[class] or L.unassigned,L["tree"..tostring(tree)] or L.unassigned,L["role_"..tostring(role)] or L.unassigned),.6,.8,1,true)
    local manual=cfg.slot and options.coatingClickMode==3
    local anyBound=false
    if manual and metadata[row.first] then GameTooltip:AddLine(L.manualItem:format(metadata[row.first].name),1,.8,.2,true) end
    for key=1,2 do
        local id=row.first
        if key==2 then id=row.second end
        if id and metadata[id] then
            local multi, uses = core.chargeStock(id)
            if multi then
                local hint = uses and L.chargeStock:format(metadata[id].name,counts[id],uses)
                    or L.chargeFallback:format(metadata[id].name,counts[id] or L.unknown)
                GameTooltip:AddLine(hint,1,1,1,true)
            end
        end
        if id and metadata[id] and not manual then
            local label=key==1 and L.left or L.right
            local bound=not button.awaitingBind and boundAttribute(button,"type"..key,"item") and boundAttribute(button,"item"..key,"item:"..id)
                and boundAttribute(button,"target-slot"..key,options.coatingClickMode==1 and cfg.slot or nil)
                and boundAttribute(button,"unit"..key,selfTarget[id] and "player" or nil)
            if bound then
                anyBound=true
                local use=row.effect and itemAura[id] and itemAura[id]==row.effect.spell and L.refresh or L.use
                GameTooltip:AddLine(L.bound:format(label,use,metadata[id].name,counts[id] or L.unknown),1,1,1,true)
            else
                GameTooltip:AddLine(L.unbound:format(label,metadata[id].name),1,.72,.18,true)
            end
            gainHint(id,row.effect)
        end
    end
    if row.missing then gainHint(row.recommended) end
    if cfg.mode=="buff" then GameTooltip:Show(); return end
    local source=supplemental[row.first or row.recommended]
    if row.missing then
        if source then
            GameTooltip:AddLine(L.out:format(row.name),1,.25,.2,true)
            GameTooltip:AddLine(L.obtain:format(L["source"..(row.first or row.recommended)]),.9,.8,.4,true)
        else
            GameTooltip:AddLine(L.buy:format(row.name),1,.25,.2,true)
        end
    elseif not row.first and not row.second then
        GameTooltip:AddLine(row.effect and row.effect.external and row.reason or L.noAction,1,.5,.2,true)
    end
    if source then
        if cfg.exclusive=="blasted" then
            GameTooltip:AddLine(L.blastedSlot,.9,.8,.4,true)
        elseif row.first==12451 or row.recommended==12451 then
            GameTooltip:AddLine(L.strengthSlot,.9,.8,.4,true)
        elseif row.first==12460 or row.recommended==12460 then
            GameTooltip:AddLine(L.apSlot,.9,.8,.4,true)
        else
            GameTooltip:AddLine(L.unverifiedStack,.9,.8,.4,true)
        end
        if row.first==8410 or row.recommended==8410 then
            GameTooltip:AddLine(L.roidsNote,.9,.8,.4,true)
        end
        if class=="HUNTER" and (row.first==12460 or row.recommended==12460) then
            GameTooltip:AddLine(L.mightNote,.9,.8,.4,true)
        end
    end
    if InCombatLockdown() then GameTooltip:AddLine(L.combat,1,.7,.2,true) end
    if cfg.slot then
        local hand = cfg.slot == 16 and L.main or L.off
        local mode = options.coatingClickMode
        if mode == 3 then
            GameTooltip:AddLine(L.manualCoat:format(hand),1,.8,.2,true)
        elseif mode == 2 and anyBound then
            GameTooltip:AddLine(L.pickWeapon:format(hand),1,.8,.2,true)
        elseif mode==1 and anyBound then
            GameTooltip:AddLine(L.coatHand:format(hand),.8,.8,.8,true)
        end
    end
    GameTooltip:Show()
end

local function leaveTooltip(button)
    if hoveredButton~=button then return end
    hoveredButton=nil
    if not GameTooltip.IsOwned or GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end

function ns.refreshTooltip()
    local b=hoveredButton
    if not b then return end
    if not b.ownerRow or not b.ownerRow.show or (GameTooltip.IsOwned and not GameTooltip:IsOwned(b)) then
        leaveTooltip(b)
    else
        tooltip(b)
    end
end

local function attribute(b, key, value)
    if b.values[key] ~= value then
        b:SetAttribute(key, value)
        b.values[key] = value
    end
end

local function applyAction(button,key,id,target,combat)
    local item=id and ("item:"..id)
    local unit=id and selfTarget[id] and "player" or nil
    local kind=id and "item"
    local slot=id and target
    if combat then
        local current=button.values
        if current["type"..key]==kind and current["item"..key]==item
            and current["target-slot"..key]==slot and current["unit"..key]==unit then return end
        -- Clear only mismatched bindings during combat. Apply new bindings after combat.
        kind,item,slot,unit=nil,nil,nil,nil
    end
    attribute(button,"type"..key,kind)
    attribute(button,"item"..key,item)
    attribute(button,"target-slot"..key,slot)
    attribute(button,"unit"..key,unit)
end

function ns.bind(row, region)
    local options = ns.config
    if row.cfg.mode == "buff" then return end
    local b=row.button
    if not row.show and not b then return end
    if not region then return end
    local slot=row.cfg.slot
    local manual=slot and options.coatingClickMode==3
    local first=not manual and row.first or nil
    local second=not manual and row.second or nil
    local target=options.coatingClickMode==1 and slot or nil
    if InCombatLockdown() then
        if b and not b:IsProtected() and not region:IsProtected() then
            applyAction(b,1,first,target,true)
            applyAction(b,2,second,target,true)
        end
        return
    end
    if region:IsProtected() then return end
    if not b then
        b = CreateFrame("Button", nil, region, "InsecureActionButtonTemplate")
        b.values = {}
        b:SetAttribute("useOnKeyDown",false)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:EnableMouse(true)
        b:SetAllPoints(region)
        b.ownerRow, row.button = row, b
        b:SetScript("OnEnter", tooltip)
        b:SetScript("OnLeave", leaveTooltip)
    end
    local diagnostic = core.taintLog == true
    if b.diagEnabled ~= diagnostic then
        b:SetScript("OnMouseDown", diagnostic and diagnosticMouse or nil)
        b.diagEnabled = diagnostic
    end
    if b:GetParent() ~= region then
        b:SetParent(region)
        b:ClearAllPoints()
        b:SetAllPoints(region)
    end
    local frameLevel = region:GetFrameLevel()+30
    if b:GetFrameLevel() ~= frameLevel then b:SetFrameLevel(frameLevel) end
    applyAction(b,1,first,target,false)
    applyAction(b,2,second,target,false)
    if b.awaitingBind then b:EnableMouse(true); b.awaitingBind=nil end
    if row.show ~= b:IsShown() then
        if row.show then b:Show() else b:Hide() end
    end
end
ns.tooltip, ns.leaveTooltip = tooltip, leaveTooltip
