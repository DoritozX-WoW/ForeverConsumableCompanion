local _, ns = ...
local iconSize, labelHeight, labelGap = 40, 16, 2
local anchor, handle, grip, anchorHeight
local views, order = {}, {}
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

local function stopMoving()
    if not moving then return end
    if InCombatLockdown() and anchor:IsProtected() then stopPending=true; return end
    anchor:StopMovingOrSizing()
    moving,stopPending=false,false
    local x,y = anchor:GetCenter()
    local px,py = UIParent:GetCenter()
    local ratio = UIParent:GetEffectiveScale()/anchor:GetEffectiveScale()
    ns.config.x, ns.config.y = x-px*ratio,y-py*ratio
end

function ns.applyLock()
    if ns.config.locked then stopMoving() end
    if InCombatLockdown() and (anchor:IsProtected() or handle:IsProtected()) then
        lockPending=true
        return
    end
    lockPending=false
    handle:SetShown(not ns.config.locked)
end

function ns.position()
    if InCombatLockdown() and anchor:IsProtected() then positionPending=true; return end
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
        if ns.config.locked or (InCombatLockdown() and anchor:IsProtected()) then return end
        anchor:StartMoving()
        moving=true
    end)
    handle:SetScript("OnDragStop",function()
        stopMoving()
        ns.position()
    end)
    for i,row in ipairs(ns.engine.rows) do
        views[i] = createIcon(row)
        order[i] = row
    end
    table.sort(order,function(a,b) return (a.cfg.order or 100+a.cfg.index) < (b.cfg.order or 100+b.cfg.index) end)
end

local function updateIcon(view,row,L,now)
    local cfg, effect = row.cfg,row.effect
    local coat = cfg.slot and ns.engine.coatings[cfg.slot]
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
    view.category:SetShown(ns.config.showCategories)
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
    local now,L,nextTime=GetTime(),ns.locale(),nil
    local inCombat=InCombatLockdown()
    if stopPending and not inCombat then stopMoving() end
    if lockPending and not inCombat then ns.applyLock() end
    if positionPending and not inCombat then ns.position() end
    local lengths={0,0}
    for _,row in ipairs(order) do
        local coat=row.cfg.slot and ns.engine.coatings[row.cfg.slot]
        row.visible=row.show and (row.cfg.mode~="buff" or (coat and (coat.active or coat.unknown)))
        if row.visible then
            local line=row.cfg.slot and 2 or 1
            lengths[line]=lengths[line]+1
        end
    end
    local gap=ns.config.iconSpacing
    local labelSpace=ns.config.showCategories and (labelGap+labelHeight) or 0
    local rowHeight=iconSize+labelSpace
    local twoRows=lengths[1]>0 and lengths[2]>0
    local height=twoRows and (2*rowHeight+gap) or rowHeight
    if anchorHeight~=height and not (inCombat and anchor:IsProtected()) then
        anchor:SetHeight(height)
        anchorHeight=height
    end
    local used={0,0}
    for _,row in ipairs(order) do
        local v=views[row.cfg.index]
        local canLayout=not inCombat or not v.frame:IsProtected()
        ns.bind(row,v.frame)
        if row.visible then
            local line=row.cfg.slot and 2 or 1
            local x=(used[line]-(lengths[line]-1)/2)*(iconSize+gap)
            -- Offset the icon center from the center of the row including its caption.
            local y=labelSpace/2
            if twoRows then y=y+(line==1 and 1 or -1)*(rowHeight+gap)/2 end
            used[line]=used[line]+1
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
    ns.refreshTooltip()
    if nextTime~=deadline then
        if timer then timer:Cancel() end
        timer,deadline=nil,nextTime
        if nextTime then timer=C_Timer.NewTimer(math.max(.01,nextTime-now),wake) end
    end
end
