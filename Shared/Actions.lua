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
local hoveredButton, shownLines
local requests = {}
local drawTooltip

-- Blizzard calls this when either item's native tooltip data changes.
local function rebuildTooltip()
    if hoveredButton and GameTooltip:IsOwned(hoveredButton) and shownLines then
        drawTooltip()
    end
    return true
end

local function drawItem(entry)
    local id = entry[1]
    local info = {getterName="GetItemByID", getterArgs={id}, append=true, rebuildPreCall=rebuildTooltip}
    if GameTooltip:ProcessInfo(info) then
        requests[id] = nil
        return
    end

    local r,g,b = 1,1,1
    if entry[3] then r,g,b = C_Item.GetItemQualityColor(entry[3]) end
    GameTooltip:AddLine(entry[2],r,g,b)
    GameTooltip:AddLine(ns.locale().itemDetailsPending,.75,.75,.75,true)
    if not requests[id] then
        requests[id] = {}
        C_Item.RequestLoadItemDataByID(id)
    end
end

drawTooltip = function()
    GameTooltip:ClearHandlerInfo()
    GameTooltip:ClearLines()
    for _,entry in ipairs(shownLines) do
        if type(entry[1]) == "number" then drawItem(entry)
        else GameTooltip:AddLine(unpack(entry)) end
    end
    GameTooltip:Show()
end

-- Only a request made for this hover can cause an asynchronous redraw.
function ns.tooltipItemLoaded(event, id, success)
    if not hoveredButton then return end
    local request = requests[core.scalar(id,"number")]
    if not request or request[event] or core.scalar(success,"boolean") ~= true then return end
    request[event] = true
    if not GameTooltip:IsOwned(hoveredButton) then return end
    for _,entry in ipairs(shownLines or {}) do
        if entry[1] == id then drawTooltip(); return end
    end
end

local function sameLines(before, after)
    if not before or #before ~= #after then return false end
    for i,entry in ipairs(after) do
        local previous = before[i]
        if #entry ~= #previous then return false end
        for j,value in ipairs(entry) do
            if previous[j] ~= value then return false end
        end
    end
    return true
end
local function boundAttribute(button,key,expected)
    local value=button:GetAttribute(key)
    return readable(value) and value==expected
end

local function gainHint(line,candidate,effect)
    local L = ns.locale()
    if recommendationStats[candidate] and not (effect and itemAura[candidate]==effect.spell) then
        if core.partial() then
            line(L.partialGain,.85,.75,.45,true)
        end
        if supplemental[candidate] then
            line(L.estimatedOverlap,.8,.8,.8,true)
        end
        for stat,gain in pairs(core.gains(candidate,effect)) do
            local unit=stat==critStat and "%" or ""
            local label=L[statNames[stat]]
            if gain.delta>0 and gain.previous>0 then
                line(L.upgrade:format(label,gain.delta,unit,gain.previous,gain.amount),.6,1,.65,true)
            elseif gain.previous>0 then
                line(L.covered:format(label),.75,.75,.75,true)
            else
                line(L.gain:format(label,gain.amount,unit),.8,.9,.8,true)
            end
        end
    end
end

local function tooltip(button)
    local L, options = ns.locale(), ns.config
    local class, tree, role = core.preset()
    local row = button.ownerRow
    if ns.panelShown==false or not row or not row.show or row.panelVisible==false then return end
    local cfg = row.cfg
    if hoveredButton ~= button or not GameTooltip:IsOwned(button) then
        hoveredButton, shownLines = button, nil
        wipe(requests)
        GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
    end
    local entries = {}
    local function line(...) entries[#entries+1] = {...} end
    local function item(id)
        local data = metadata[id]
        if data then line(id,data.name,data.quality) end
    end
    if row.recommended and not row.first and not row.effect then
        item(row.recommended)
        if row.packed then line(L.itemStock:format(counts[row.recommended]),1,1,1,true) end
        if row.missing then line(L.zeroStock,1,.15,.15,true) end
    end
    if ns.preview then line(ns.previewTitle(),1,.75,.2,true) end
    line(L[cfg.label],1,.82,0)
    line(L["class_"..row.category],.65,.85,1)
    if row.missing then line(L.preferred:format(row.name),.8,.85,1,true) end
    local reason = row.reason or (row.missing and L.purchaseReason) or (row.first and L.stockReason)
    if reason then line(reason,.8,.85,1,true) end
    local function flaskHint(id)
        if cfg.index~=6 or not id then return end
        local hint=L["flask"..id]
        if hint then line(hint,.65,.85,1,true) end
        if id==274273 and row.inFlaskRegion and row.hitGain then
            line(L.flaskHitGain:format(row.hitGain),.65,.85,1,true)
        end
    end
    if cfg.index==6 then
        line(row.inFlaskRegion and L.flaskInside or L.flaskOutside,.85,.75,.45,true)
    end
    local function evidence(id)
        flaskHint(id)
        if row.rules and id then
            local measured=row.list==row.rules.measured and row.rules.gains
            local tier=measured and row.rules.best==id and "BiS" or row.rules.tiers[id] or "Alternative"
            line(L["tier"..tier],.65,.85,1,true)
            if measured and measured[id] then
                line(("%s %+.1f%% (%s)"):format(row.rules.metric,measured[id],row.rules.context),.65,.85,1,true)
            end
        end
    end
    if not row.first then evidence(row.recommended) end
    if core.taintLog and row.effect then
        local e=row.effect
        line(L.clockHint:format(
            L[cfg.label],row.key,tostring(e.spell),tostring(e.clockSource or L.pendingSample),
            e.expires and ("%.1f"):format(e.expires-GetTime()) or L.unknown),.8,.85,1,true)
    end
    if cfg.slot then
        local coat = ns.matchingCoating(row)
        local hand = cfg.slot == 16 and L.main or L.off
        line(hand, .6, .8, 1)
        if coat and coat.active then
            line(L.currentBuff:format(coat.id and L.enchantID:format(coat.id) or L[cfg.label]), .8,.85,1,true)
        elseif coat and coat.unknown then
            line(L.buffUnknown,1,.72,.18,true)
        end
    end
    if cfg.note then line(L[cfg.note],1,.8,.2,true) end
    if row.effect then
        line(L.currentBuff:format(row.name),.8,.85,1,true)
        if cfg.index==6 and row.effect.spell>=1293740 and row.effect.spell<=1293743 then
            local active=274273+(row.effect.spell-1293740)
            if active~=row.first and active~=row.second and active~=row.recommended then flaskHint(active) end
        end
        if cfg.index==6 and row.effect.expires then
            line(L.flaskRemaining:format(math.max(0,math.ceil(row.effect.expires-GetTime()))),.8,.85,1,true)
        end
        if row.effect.timeUnknown then
            line(L.timeUnknown,1,.72,.18,true)
        end
    elseif (core.partial()) and (cfg.kind=="food" or cfg.kind=="long" or cfg.kind=="special" or cfg.kind=="flask" or cfg.tracksEffect) then
        line(L.buffUnknown,1,.72,.18,true)
    end
    line(L.preset:format(L[class] or L.unassigned,L["tree"..tostring(tree)] or L.unassigned,L["role_"..tostring(role)] or L.unassigned),.6,.8,1,true)
    local manual=cfg.slot and options.coatingClickMode==3
    local anyBound=false
    if manual and metadata[row.first] then line(L.manualItem:format(metadata[row.first].name),1,.8,.2,true) end
    for key=1,2 do
        local id=row.first
        if key==2 then id=row.second end
        if id and metadata[id] then
            if key == 1 or id ~= row.first then
                line(key==1 and L.leftCandidate or L.rightCandidate,.6,.8,1)
                item(id)
                evidence(id)
            end
            local multi, uses = core.chargeStock(id)
            if multi then
                local hint = uses and L.chargeStock:format(metadata[id].name,counts[id],uses)
                    or L.chargeFallback:format(metadata[id].name,counts[id] or L.unknown)
                line(hint,1,1,1,true)
            else
                line(L.itemStock:format(counts[id] or L.unknown),1,1,1,true)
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
                line(L.bound:format(label,use,metadata[id].name,counts[id] or L.unknown),1,1,1,true)
            else
                line(L.unbound:format(label,metadata[id].name),1,.72,.18,true)
            end
        end
        if id then gainHint(line,id,row.effect) end
    end
    if row.missing then gainHint(line,row.recommended) end
    local function acquisition(id)
        local method=ns.recommendations.acquisition[id]
        local hint=L["source"..id] or L["acquire_"..(method or "unconfirmed")]
        if ns.recommendations.auctionAlso[id] then return hint.." "..L.acquire_trade end
        return hint
    end
    if cfg.index==6 and row.first then line(L.obtain:format(acquisition(row.first)),.9,.8,.4,true) end
    core.eachAlternative(row,function(id,name,count)
        line(L.otherCandidate:format(name,count),.75,.8,.85,true)
        flaskHint(id)
        if count==0 then line(acquisition(id),.85,.75,.45,true) end
    end)
    local function show()
        if sameLines(shownLines,entries) then return end
        shownLines = entries
        drawTooltip()
    end
    if cfg.mode=="buff" then show(); return end
    local source=supplemental[row.first or row.recommended]
    if row.missing then
        line(L.out:format(row.name),1,.25,.2,true)
        line(L.obtain:format(acquisition(row.recommended)),.9,.8,.4,true)
    elseif not row.first and not row.second and not row.reason then
        line(L.noAction,1,.5,.2,true)
    end
    if source then
        if cfg.exclusive=="blasted" then
            line(L.blastedSlot,.9,.8,.4,true)
        elseif row.first==12451 or row.recommended==12451 then
            line(L.strengthSlot,.9,.8,.4,true)
        elseif row.first==12460 or row.recommended==12460 then
            line(L.apSlot,.9,.8,.4,true)
        else
            line(L.unverifiedStack,.9,.8,.4,true)
        end
        if row.first==8410 or row.recommended==8410 then
            line(L.roidsNote,.9,.8,.4,true)
        end
        if class=="HUNTER" and (row.first==12460 or row.recommended==12460) then
            line(L.mightNote,.9,.8,.4,true)
        end
    end
    if InCombatLockdown() then line(button.fixedCombat and L.combatFixed or L.combat,1,.7,.2,true) end
    if cfg.slot then
        local hand = cfg.slot == 16 and L.main or L.off
        local mode = options.coatingClickMode
        if mode == 3 then
            line(L.manualCoat:format(hand),1,.8,.2,true)
        elseif mode == 2 and anyBound then
            line(L.pickWeapon:format(hand),1,.8,.2,true)
        elseif mode==1 and anyBound then
            line(L.coatHand:format(hand),.8,.8,.8,true)
        end
    end
    show()
end

local function leaveTooltip(button)
    if hoveredButton~=button then return end
    hoveredButton,shownLines=nil,nil
    wipe(requests)
    if not GameTooltip.IsOwned or GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end

function ns.refreshTooltip()
    local b=hoveredButton
    if not b then return end
    if ns.panelShown==false or not b.ownerRow or not b.ownerRow.show or b.ownerRow.panelVisible==false or (GameTooltip.IsOwned and not GameTooltip:IsOwned(b)) then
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

-- A binding by item ID lets the client choose a different bottle on every use.
-- Both hands share one choice per oil. Resolve it only on an actual click.
local oilBottles = {}

local function bottleGUID(bag,slot)
    if ItemLocation and ItemLocation.CreateFromBagAndSlot and C_Item.GetItemGUID then
        local location = ItemLocation:CreateFromBagAndSlot(bag,slot)
        local ok,guid = pcall(C_Item.GetItemGUID,location)
        if ok then return core.scalar(guid,"string") end
    end
end

local function bottleCharges(bag,slot)
    if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then return end
    local ok,tip = pcall(C_TooltipInfo.GetBagItem,bag,slot)
    local lines = ok and core.record(tip) and core.record(tip.lines)
    if not lines then return end
    for _,line in ipairs(lines) do
        local text = core.record(line) and core.scalar(line.leftText,"string")
        if text then
            text = text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("%s","")
            local n = text:match("^(%d+)次使用机会$") or text:match("^(%d+)次$")
                or text:match("^剩余(%d+)次$") or text:match("^(%d+)[Cc]harges?$")
            if not n and ITEM_SPELL_CHARGES then
                local digits = text:match("%d+")
                if digits and text == ITEM_SPELL_CHARGES:gsub("%s",""):gsub("%%d",digits) then n = digits end
            end
            if n then return tonumber(n) end
        end
    end
end

local function chooseBottle(id)
    local previous = oilBottles[id]
    local candidates = {}
    for bag=0,NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
        local size = core.scalar(C_Container.GetContainerNumSlots(bag),"number") or 0
        for slot=1,size do
            if core.scalar(C_Container.GetContainerItemID(bag,slot),"number") == id then
                local guid = bottleGUID(bag,slot)
                local bottle = {bag=bag,slot=slot,guid=guid}
                if previous and ((guid and guid == previous.guid)
                    or (not (guid and previous.guid) and bag == previous.bag and slot == previous.slot)) then
                    return bottle
                end
                candidates[#candidates+1] = bottle
            end
        end
    end
    if #candidates < 2 then return candidates[1] end
    local best,lowest = candidates[1],math.huge
    for _,bottle in ipairs(candidates) do
        local charges = bottleCharges(bottle.bag,bottle.slot)
        if charges and charges < lowest then best,lowest = bottle,charges end
    end
    return best
end

local function beforeCoating(button,mouse)
    if InCombatLockdown() or ns.preview or ns.previewDisarmed then return end
    local key = mouse == "LeftButton" and 1 or mouse == "RightButton" and 2
    if not key or not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemID) then return end
    local row = button.ownerRow
    local id = row.first
    if key == 2 then id = row.second end
    local attr = "item"..key
    if not D.multiUse[id] or not boundAttribute(button,attr,"item:"..id) then return end
    local ok,bottle = pcall(chooseBottle,id)
    if not ok then return end
    oilBottles[id] = bottle
    if bottle then
        -- SecureCmdItemParse accepts "bag slot". Leave the target hand alone.
        button:SetAttribute(attr,bottle.bag.." "..bottle.slot)
        button.bottleAttr = attr
    end
end

local function afterCoating(button)
    -- Never leave a bag location armed after the click: sorting may reuse it.
    local attr = button.bottleAttr
    if attr then
        button:SetAttribute(attr,button.values[attr])
        button.bottleAttr = nil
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

-- Disarm existing buttons synchronously before any simulated result can be displayed.
function ns.disarmPreview()
    ns.previewDisarmed=true
    for _,row in ipairs(core.rows) do
        if row.button then
            applyAction(row.button,1,nil,nil,false)
            applyAction(row.button,2,nil,nil,false)
        end
    end
end

function ns.bind(row, region)
    local options = ns.config
    if row.cfg.mode == "buff" then return end
    local b=row.button
    local secure=ns.secureCombat and row.cfg.combat
    if secure and InCombatLockdown() then return end
    local hidden=ns.panelShown==false or (row.show and row.panelVisible==false)
    local shown=not hidden and row.show
    if not shown and not b then return end
    if not region then return end
    local slot=row.cfg.slot
    local manual=ns.previewDisarmed or (slot and options.coatingClickMode==3)
    local first=not manual and row.first or nil
    local second=not manual and row.second or nil
    local target=options.coatingClickMode==1 and slot or nil
    local combat=InCombatLockdown()
    if hidden then
        if b and not (combat and (region:IsProtected() or b:IsProtected())) then
            if not b.panelHidden then b:EnableMouse(false); b:Hide(); b.panelHidden=true end
            -- Never leave a hidden quick slot armed.
            if secure then first,second=nil,nil end
            applyAction(b,1,first,target,combat)
            applyAction(b,2,second,target,combat)
        end
        return
    end
    if b and b.panelHidden and not (combat and (region:IsProtected() or b:IsProtected())) then
        b.panelHidden=nil
        b:EnableMouse(true)
        b:SetShown(shown==true)
    end
    if combat then
        if b and not b:IsProtected() and not region:IsProtected() then
            applyAction(b,1,first,target,true)
            applyAction(b,2,second,target,true)
        end
        return
    end
    if not secure and region:IsProtected() then return end
    if not b then
        b = CreateFrame("Button", nil, region, secure and "SecureActionButtonTemplate" or "InsecureActionButtonTemplate")
        b.fixedCombat=secure
        b.values = {}
        b:SetAttribute("useOnKeyDown",false)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:EnableMouse(true)
        b:SetAllPoints(region)
        b.ownerRow, row.button = row, b
        b:SetScript("OnEnter", tooltip)
        b:SetScript("OnLeave", leaveTooltip)
        if slot and not secure then
            b:SetScript("PreClick", beforeCoating)
            b:SetScript("PostClick", afterCoating)
        end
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
    if shown ~= b:IsShown() then
        if shown then b:Show() else b:Hide() end
    end
end
ns.tooltip, ns.leaveTooltip = tooltip, leaveTooltip
