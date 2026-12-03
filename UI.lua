local _, ns = ...
local anchor, handle, grip
local views, order = {}, {}
local timer, deadline
local function label(parent, font, point, x, y)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint(point, parent, point, x, y)
    return text
end

local function createIcon(row)
    local frame = CreateFrame("Frame", nil, anchor)
    frame:SetSize(40,40)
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
    local category = label(face,"GameFontNormalSmall","BOTTOM",0,1)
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

function ns.position()
    local cfg = ns.config
    anchor:SetScale(cfg.scale)
    anchor:ClearAllPoints()
    anchor:SetPoint("CENTER",UIParent,"CENTER",cfg.x,cfg.y)
    grip:SetText(ns.locale().drag)
    handle:SetShown(not cfg.locked)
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
    handle:SetScript("OnDragStart",function() if not ns.config.locked then anchor:StartMoving() end end)
    handle:SetScript("OnDragStop",function()
        anchor:StopMovingOrSizing()
        local x,y = anchor:GetCenter()
        local px,py = UIParent:GetCenter()
        local ratio = UIParent:GetEffectiveScale()/anchor:GetEffectiveScale()
        ns.config.x, ns.config.y = x-px*ratio,y-py*ratio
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
    if view.language~=L then view.category:SetText(L[cfg.label]); view.language=L end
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
    local lengths={0,0}
    for _,row in ipairs(order) do
        local coat=row.cfg.slot and ns.engine.coatings[row.cfg.slot]
        row.visible=row.show and (row.cfg.mode~="buff" or (coat and (coat.active or coat.unknown)))
        if row.visible then
            local line=row.cfg.slot and 2 or 1
            lengths[line]=lengths[line]+1
        end
    end
    local used={0,0}
    for _,row in ipairs(order) do
        local v=views[row.cfg.index]
        ns.bind(row,v.frame)
        if row.visible then
            local line=row.cfg.slot and 2 or 1
            local x=(used[line]-(lengths[line]-1)/2)*42
            used[line]=used[line]+1
            if v.x~=x then
                v.frame:ClearAllPoints()
                v.frame:SetPoint("CENTER",anchor,"CENTER",x,line==1 and 23 or -23)
                v.x=x
            end
            local boundary=updateIcon(v,row,L,now)
            if boundary and (not nextTime or boundary<nextTime) then nextTime=boundary end
        end
        local shown=row.visible and true or false
        if shown~=v.frame:IsShown() then v.frame:SetShown(shown) end
    end
    ns.refreshTooltip()
    if nextTime~=deadline then
        if timer then timer:Cancel() end
        timer,deadline=nil,nextTime
        if nextTime then timer=C_Timer.NewTimer(math.max(.01,nextTime-now),wake) end
    end
end
