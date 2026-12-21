local _, ns = ...
local iconSize, labelHeight, labelGap = 40, 16, 2
local anchor, handle, grip, grid, anchorWidth, anchorHeight
local views = {}
local menu,headerShift,foldPending
local topTextHeight=16
local upperText,lowerText
-- Use a sibling at the same screen coordinates. Parenting secure buttons to the
-- main grid would also protect the movable grid and its visibility in combat.
local bar,barTop,barDriver
local hideInCombat="[combat] hide; show"
-- Outside combat the layout handles visibility, including solo editing.
local raidInCombat="[nocombat] show; [group:raid] show; hide"
ns.secureCombat=true
local function alignBar()
    if not bar or InCombatLockdown() then return end
    local x,y=anchor:GetCenter()
    local px,py=UIParent:GetCenter()
    if x and px then
        local ratio=UIParent:GetEffectiveScale()/anchor:GetEffectiveScale()
        x,y=x-px*ratio,y-py*ratio
    else
        x,y=ns.config.x,ns.config.y
    end
    bar:SetScale(ns.config.scale)
    bar:ClearAllPoints()
    bar:SetPoint("CENTER",UIParent,"CENTER",x,y)
end
local timer, deadline, positionPending
local lockPending, moving, stopPending
local function label(parent, font, point, x, y)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint(point, parent, point, x, y)
    return text
end

local function createIcon(row)
    local frame = CreateFrame("Frame", nil, row.cfg.combat and bar or anchor)
    frame:SetSize(iconSize,iconSize)
    local icon = frame:CreateTexture(nil,"ARTWORK")
    icon:SetAllPoints()
    local cd = CreateFrame("Cooldown",nil,frame,"CooldownFrameTemplate")
    cd:SetAllPoints()
    cd:SetDrawEdge(false)
    cd:SetHideCountdownNumbers(false)
    cd:EnableMouse(false)
    local face = CreateFrame("Frame",nil,frame)
    face:SetAllPoints()
    face:SetFrameLevel(cd:GetFrameLevel()+2)
    local count = label(face,"NumberFontNormal","BOTTOMRIGHT",-1,1)
    local badge = label(face,"GameFontNormal","TOPRIGHT",-1,-1)
    badge:SetText("?")
    local category = face:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    category:SetPoint("TOP",frame,"BOTTOM",0,-labelGap)
    category:SetSize(iconSize,labelHeight)
    category:SetWordWrap(false)
    category:SetMaxLines(1)
    category:Hide()
    local caption=CreateFrame("Frame",nil,frame)
    caption:SetSize(iconSize,topTextHeight)
    caption:SetPoint("BOTTOM",frame,"TOP",0,0)
    caption:EnableMouse(false)
    caption:SetIgnoreParentAlpha(true)
    local effectLabel=label(caption,"GameFontNormalSmall","CENTER",0,0)
    effectLabel:SetTextColor(1,.83,.45)
    effectLabel:SetWordWrap(false)
    caption:Hide()
    local glow = face:CreateTexture(nil,"OVERLAY")
    glow:SetAtlas("bags-glow-white")
    glow:SetVertexColor(1,.68,.12)
    glow:SetPoint("TOPLEFT",-5,5)
    glow:SetPoint("BOTTOMRIGHT",5,-5)
    glow:Hide()
    frame.ownerRow = row
    frame:EnableMouse(true)
    frame:SetScript("OnEnter", ns.tooltip)
    frame:SetScript("OnLeave", ns.leaveTooltip)
    frame:Hide()
    return {frame=frame, icon=icon, cd=cd, badge=badge, count=count, category=category, caption=caption, effectLabel=effectLabel, glow=glow}
end

local function layoutBlocked()
    if not InCombatLockdown() then return false end
    if anchor:IsProtected() or handle:IsProtected() then return true end
    for _,row in ipairs(grid.order) do
        if not row.cfg.combat and (views[row.cfg.index].frame:IsProtected() or (row.button and row.button:IsProtected())) then return true end
    end
    return false
end

local function stopMoving()
    if not moving then return end
    if layoutBlocked() then stopPending=true; return end
    anchor:SetScript("OnUpdate",nil)
    anchor:StopMovingOrSizing()
    moving,stopPending=false,false
    local x,y = anchor:GetCenter()
    local px,py = UIParent:GetCenter()
    local ratio = UIParent:GetEffectiveScale()/anchor:GetEffectiveScale()
    ns.config.x, ns.config.y = x-px*ratio,y-py*ratio
end

function ns.applyLock()
    if ns.config.locked then stopMoving() end
    if layoutBlocked() then
        lockPending=true
        return
    end
    lockPending=false
    handle:SetShown(not ns.config.locked)
    menu:refresh(anchorWidth,headerShift)
end

function ns.expandPanel()
    ns.collapsed,foldPending=false,false
end

function ns.toggleFold()
    if InCombatLockdown() then
        foldPending=not foldPending
        if foldPending then print(ns.locale().panelDeferred) end
        return
    end
    ns.stopSorting()
    ns.collapsed=not ns.collapsed
    ns.render()
    ns.refreshSettings()
end

function ns.position()
    if layoutBlocked() then positionPending=true; return end
    positionPending=false
    local cfg = ns.config
    anchor:SetScale(cfg.scale)
    anchor:ClearAllPoints()
    anchor:SetPoint("CENTER",UIParent,"CENTER",cfg.x,cfg.y)
    alignBar()
    grip:SetText(ns.locale().drag)
    ns.applyLock()
end

function ns.createUI()
    anchor = CreateFrame("Frame",nil,UIParent)
    anchor:SetSize(120,90)
    bar=CreateFrame("Frame",nil,UIParent)
    bar:SetSize(1,1)
    anchor:SetMovable(true)
    anchor:SetClampedToScreen(true)
    handle = CreateFrame("Frame",nil,anchor)
    handle:SetSize(180,22)
    handle:SetPoint("BOTTOM",anchor,"TOP",0,2)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    grip = label(handle,"GameFontNormal","CENTER",0,0)
    handle:SetScript("OnDragStart",function()
        if ns.config.locked or (barTop and InCombatLockdown()) or layoutBlocked() then return end
        anchor:StartMoving()
        anchor:SetScript("OnUpdate",alignBar)
        moving=true
    end)
    handle:SetScript("OnDragStop",function()
        stopMoving()
        ns.position()
    end)
    menu=ns.createQuickMenu(anchor,handle,grip)
    for i,row in ipairs(ns.engine.rows) do
        views[i] = createIcon(row)
    end
    grid=ns.newPanelLayout(ns.engine.rows)
    ns.createSorter(anchor,grid,views)
end

local function updateIcon(view,row,L,now)
    local cfg, effect = row.cfg,row.effect
    local coat = ns.matchingCoating(row)
    local status = cfg.mode == "buff"
    local active = effect ~= nil or (coat and coat.active)
    local unknown = coat and coat.unknown or effect and effect.timeUnknown or not effect and ns.engine.partial()
        and (cfg.kind=="long" or cfg.kind=="food" or cfg.kind=="special" or cfg.kind=="flask" or cfg.tracksEffect)
    local clock = effect or coat
    local expires = clock and clock.expires
    local duration = clock and clock.duration
    local nextTime, glow
    if expires and duration and expires > now and duration > 0 then
        local warning = ns.config.expiryWarning
        glow = warning > 0 and now >= expires-warning
        nextTime = (warning > 0 and not glow) and expires-warning or expires
    else
        expires,duration=nil,nil
    end
    if view.expires ~= expires or view.duration ~= duration then
        if expires then view.cd:SetCooldown(expires-duration,duration) else view.cd:Clear() end
        view.expires,view.duration=expires,duration
    end
    local texture = status and coat and coat.icon or row.icon
    local alpha = active and not glow and .35 or 1
    local count = row.missing and "0" or (row.stacks and row.stacks>0 and tostring(row.stacks) or "")
    if view.texture~=texture then view.icon:SetTexture(texture); view.texture=texture end
    if view.alpha~=alpha then view.frame:SetAlpha(alpha); view.alpha=alpha end
    if view.missing~=row.missing then
        view.icon:SetDesaturated(row.missing==true)
        view.count:SetTextColor(1,row.missing and .2 or 1,row.missing and .2 or 1)
        view.missing=row.missing
    end
    if view.quantity~=count then view.count:SetText(count); view.quantity=count end
    if upperText then
        local text=ns.effectText(row,L)
        if view.text~=text then
            view.effectLabel:SetText(text)
            local width=view.effectLabel:GetStringWidth()
            view.caption:SetScale(width>iconSize and iconSize/width or 1)
            view.text=text
        end
    end
    view.caption:SetShown(upperText)
    if lowerText and view.language~=L then
        view.category:SetText(L[cfg.label])
        view.language=L
    end
    view.category:SetShown(lowerText)
    view.glow:SetShown(glow==true)
    view.badge:SetShown(unknown==true)
    return nextTime
end

-- Protected slots keep both click targets, icon and tooltip together until regen.
-- Cooldowns and counts are presentation data, never a reason to change bindings.
local function itemCooldown(v)
    local id=v.fixed and v.fixed.first
    if not id or v.fixed.effect or ns.preview or not C_Item.GetItemCooldown then return end
    local start,duration,enabled=C_Item.GetItemCooldown(id)
    local scalar=ns.engine.scalar
    start,duration=scalar(start,"number"),scalar(duration,"number")
    if scalar(enabled,"boolean")~=true or not start or not duration or duration<=0 then
        start,duration=nil,nil
    end
    if start~=v.itemStart or duration~=v.itemDuration then
        if start then v.cd:SetCooldown(start,duration) else v.cd:Clear() end
        v.itemStart,v.itemDuration=start,duration
    end
end

function ns.refreshCombatCooldowns()
    if not barTop then return end
    for _,v in ipairs(views) do if v.fixed then itemCooldown(v) end end
end

local function prepareSlot(row,v)
    -- The tooltip reads the same stable item pair even when the engine promotes a backup.
    local fixed=v.fixed or {}
    local old=fixed.first
    wipe(fixed)
    for k,value in pairs(row) do fixed[k]=value end
    v.fixed=fixed
    row.button.ownerRow=fixed
    v.frame.ownerRow=fixed
    if old~=row.first or row.effect then
        v.itemStart,v.itemDuration=nil,nil
        if not row.effect then v.cd:Clear() end
    end
    if not row.effect then itemCooldown(v) end
end

local function refreshLockedSlot(v)
    local fixed=v.fixed
    if not fixed or not fixed.first then return end
    local count=ns.engine.counts[fixed.first]
    if count==nil then count=ns.engine.scalar(C_Item.GetItemCount(fixed.first,false,false,false,false),"number") end
    local quantity=count and tostring(count) or "?"
    if quantity~=v.quantity then
        v.count:SetText(quantity)
        v.quantity=quantity
    end
    local empty=count==0
    v.icon:SetDesaturated(empty)
    v.count:SetTextColor(1,empty and .2 or 1,empty and .2 or 1)
    v.missing=empty
    itemCooldown(v)
end

local function wake()
    timer,deadline=nil,nil
    ns.engine.dirty.effects, ns.engine.dirty.enchant = true,true
    ns.queue()
end

local fitPending
function ns.optimizeColumns()
    if InCombatLockdown() then print(ns.locale().fitCombat); return end
    -- Run after any pending inventory, talent and category changes.
    fitPending=true
    ns.queue()
end

local function fitColumns(caption,L)
    local cfg=ns.config
    -- Measure with the real layout code, without moving live frames or counting
    -- the editor's hidden placeholders. Only a button press creates this grid.
    local rows={}
    for i,row in ipairs(grid.order) do
        local copy={}
        for k,v in pairs(row) do copy[k]=v end
        rows[i]=copy
    end
    local trial=ns.newPanelLayout(rows)
    trial.hideIcon=grid.hideIcon
    local options=setmetatable({layoutMode=1,showPanel=true,hideOutsideRaid=false},{__index=cfg})
    local headerWidth,headerHeight=menu.headerSize()
    local screenWidth=(UIParent:GetWidth() or math.huge)/cfg.scale
    local screenHeight=(UIParent:GetHeight() or math.huge)/cfg.scale
    local best,area,longSide,count
    for columns=1,30 do
        options.maxColumns=columns
        trial:update(options,caption)
        if columns==1 then
            count=0
            for _,row in ipairs(rows) do
                if row.panelVisible then count=count+1 end
            end
            if count==0 then print(L.fitEmpty); return end
        end
        local w=math.max(headerWidth,trial.width)
        local h=headerHeight+trial.height
        local a,side=w*h,math.max(w,h)
        if w<=screenWidth and h<=screenHeight and
            (not best or a<area or (a==area and side<longSide)) then
            best,area,longSide=columns,a,side
        end
        if columns>=count then break end
    end
    if not best then print(L.fitTooLarge); return end
    cfg.layoutMode,cfg.maxColumns=1,best
    ns.refreshSettings()
    print(L.fitApplied:format(count,best))
end

function ns.render()
    local now,L=GetTime(),ns.locale()
    local inCombat=InCombatLockdown()
    if inCombat and barTop and moving then stopMoving() end
    if stopPending and not inCombat then stopMoving() end
    if lockPending and not inCombat then ns.applyLock() end
    if positionPending and not inCombat then ns.position() end
    local blocked=layoutBlocked()
    if inCombat and ns.sorting then ns.stopSorting(); ns.refreshSettings() end
    if not inCombat and foldPending then
        ns.collapsed,foldPending=not ns.collapsed,false
    end
    if ns.preview or not ns.config.showQuickMenu then ns.expandPanel() end
    local folded=ns.collapsed
    local caption=(ns.config.showCategories and labelHeight+labelGap or 0)
        +(ns.config.showEffectText and topTextHeight or 0)
    if fitPending then
        fitPending=false
        if inCombat then print(L.fitCombat) else fitColumns(caption,L) end
    end
    grid.editing=ns.sorting
    grid:update(ns.config,caption,nil,blocked)
    if not grid.pending then
        upperText,lowerText=ns.config.showEffectText,ns.config.showCategories
    end
    local topOffset=upperText and topTextHeight or 0
    local nextTime=grid.filterDeadline
    local shift=0
    if not inCombat and not blocked then
        barTop=not folded and grid.combatTop or nil
        local rule
        if barTop then
            if ns.config.hideCombatBarInCombat then rule=hideInCombat
            elseif ns.config.hideOutsideRaid and not ns.preview then rule=raidInCombat end
        end
        if rule~=barDriver then
            if rule then RegisterStateDriver(bar,"visibility",rule)
            else UnregisterStateDriver(bar,"visibility"); bar:Show() end
            barDriver=rule
        end
    end
    local driverHidden=inCombat and (barDriver==hideInCombat or (barDriver==raidInCombat and not IsInRaid()))
    if inCombat and barTop and not driverHidden then
        -- Reflow changing ordinary rows upward, preserving the fixed lower edge.
        shift=barTop-(grid.combatTop or (-grid.height/2-ns.config.iconSpacing))
    end
    ns.combatBarShown=barTop~=nil and not driverHidden
    ns.panelShown=not folded and (grid.mainShown or ns.combatBarShown)
    if not blocked and not grid.mainShown and anchor:IsShown() then stopMoving(); anchor:Hide() end
    if not blocked and not folded and (anchorWidth~=grid.width or anchorHeight~=grid.height) then
        anchor:SetSize(math.max(1,grid.width),math.max(1,grid.height))
        anchorWidth,anchorHeight=grid.width,grid.height
    end
    if not blocked then
        headerShift=shift
        menu:refresh(anchorWidth,shift)
    end
    for _,row in ipairs(grid.order) do
        local v=views[row.cfg.index]
        if row.cfg.combat and inCombat then
            row.visible=v.fixed~=nil and not driverHidden
            if row.visible then refreshLockedSlot(v) end
        else
            local canLayout=not blocked
            row.visible=not folded and row.panelVisible
            ns.bind(row,v.frame)
            if row.visible then
                local x,y=row.panelX,row.panelY+shift-topOffset
                if canLayout and (v.x~=x or v.y~=y) then
                    v.frame:ClearAllPoints()
                    v.frame:SetPoint("CENTER",row.cfg.combat and bar or anchor,"CENTER",x,y)
                    v.x,v.y=x,y
                end
                local boundary=updateIcon(v,row,L,now)
                if row.cfg.combat then prepareSlot(row,v) end
                if boundary and (not nextTime or boundary<nextTime) then nextTime=boundary end
            end
            if row.cfg.combat and not row.visible then
                if v.fixed then v.fixed.show=false end
                v.fixed=nil
            end
            local shown=row.visible and true or false
            if canLayout and shown~=v.frame:IsShown() then v.frame:SetShown(shown) end
        end
    end
    if grid.mainShown and not anchor:IsShown() and not blocked then anchor:Show() end
    if not inCombat and barTop then alignBar() end
    ns.syncSorter(topOffset)
    ns.refreshTooltip()
    if ns.preview and (nextTime==ns.preview.buffEnd or nextTime==ns.preview.enchantEnd) then nextTime=nil end
    if nextTime~=deadline then
        if timer then timer:Cancel() end
        timer,deadline=nil,nextTime
        if nextTime then timer=C_Timer.NewTimer(math.max(.01,nextTime-now),wake) end
    end
end
