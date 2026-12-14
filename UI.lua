local _, ns = ...
local iconSize, labelHeight, labelGap = 40, 16, 2
local anchor, handle, grip, grid, anchorWidth, anchorHeight
local views = {}
local timer, deadline, positionPending
local lockPending, moving, stopPending
local function label(parent, font, point, x, y)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint(point, parent, point, x, y)
    return text
end

local function createIcon(row)
    local frame = CreateFrame("Frame", nil, anchor)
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
    return {frame=frame, icon=icon, cd=cd, badge=badge, count=count, category=category, glow=glow}
end

local function layoutBlocked()
    if not InCombatLockdown() then return false end
    if anchor:IsProtected() or handle:IsProtected() then return true end
    for _,row in ipairs(grid.order) do
        if views[row.cfg.index].frame:IsProtected() or (row.button and row.button:IsProtected()) then return true end
    end
    return false
end

local function stopMoving()
    if not moving then return end
    if layoutBlocked() then stopPending=true; return end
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
end

function ns.position()
    if layoutBlocked() then positionPending=true; return end
    positionPending=false
    local cfg = ns.config
    anchor:SetScale(cfg.scale)
    anchor:ClearAllPoints()
    anchor:SetPoint("CENTER",UIParent,"CENTER",cfg.x,cfg.y)
    grip:SetText(ns.locale().drag)
    ns.applyLock()
end

function ns.createUI()
    anchor = CreateFrame("Frame",nil,UIParent)
    anchor:SetSize(120,90)
    anchor:SetMovable(true)
    anchor:SetClampedToScreen(true)
    handle = CreateFrame("Frame",nil,anchor)
    handle:SetSize(180,22)
    handle:SetPoint("BOTTOM",anchor,"TOP",0,2)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    grip = label(handle,"GameFontNormal","CENTER",0,0)
    handle:SetScript("OnDragStart",function()
        if ns.config.locked or layoutBlocked() then return end
        anchor:StartMoving()
        moving=true
    end)
    handle:SetScript("OnDragStop",function()
        stopMoving()
        ns.position()
    end)
    for i,row in ipairs(ns.engine.rows) do
        views[i] = createIcon(row)
    end
    grid=ns.newPanelLayout(ns.engine.rows)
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
    if ns.config.showCategories and view.language~=L then
        view.category:SetText(L[cfg.label])
        view.language=L
    end
    view.category:SetShown(grid.caption~=nil and grid.caption>0)
    view.glow:SetShown(glow==true)
    view.badge:SetShown(unknown==true)
    return nextTime
end

local function wake()
    timer,deadline=nil,nil
    ns.engine.dirty.effects, ns.engine.dirty.enchant = true,true
    ns.queue()
end

function ns.render()
    local now,L=GetTime(),ns.locale()
    local inCombat=InCombatLockdown()
    if stopPending and not inCombat then stopMoving() end
    if lockPending and not inCombat then ns.applyLock() end
    if positionPending and not inCombat then ns.position() end
    local blocked=layoutBlocked()
    local caption=ns.config.showCategories and labelHeight+labelGap or 0
    grid:update(ns.config,caption,nil,blocked)
    local nextTime=grid.hiddenExpiry
    ns.panelShown=grid.shown
    if not blocked and not grid.shown and anchor:IsShown() then stopMoving(); anchor:Hide() end
    if not blocked and (anchorWidth~=grid.width or anchorHeight~=grid.height) then
        anchor:SetSize(math.max(1,grid.width),math.max(1,grid.height))
        anchorWidth,anchorHeight=grid.width,grid.height
    end
    for _,row in ipairs(grid.order) do
        local v=views[row.cfg.index]
        local canLayout=not blocked
        row.visible=row.panelVisible
        ns.bind(row,v.frame)
        if row.visible then
            local x,y=row.panelX,row.panelY
            if canLayout and (v.x~=x or v.y~=y) then
                v.frame:ClearAllPoints()
                v.frame:SetPoint("CENTER",anchor,"CENTER",x,y)
                v.x,v.y=x,y
            end
            local boundary=updateIcon(v,row,L,now)
            if boundary and (not nextTime or boundary<nextTime) then nextTime=boundary end
        end
        local shown=row.visible and true or false
        if canLayout and shown~=v.frame:IsShown() then v.frame:SetShown(shown) end
    end
    if grid.shown and not anchor:IsShown() and not blocked then anchor:Show() end
    ns.refreshTooltip()
    if ns.preview and (nextTime==ns.preview.buffEnd or nextTime==ns.preview.enchantEnd) then nextTime=nil end
    if nextTime~=deadline then
        if timer then timer:Cancel() end
        timer,deadline=nil,nextTime
        if nextTime then timer=C_Timer.NewTimer(math.max(.01,nextTime-now),wake) end
    end
end
