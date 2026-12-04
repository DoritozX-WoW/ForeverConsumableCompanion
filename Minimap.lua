local _, ns = ...
local button
local dragged

local function place()
    if InCombatLockdown() and button:IsProtected() then return end
    local angle = math.rad(ns.config.minimapAngle)
    local x, y = math.cos(angle), math.sin(angle)
    if GetMinimapShape and GetMinimapShape()=="SQUARE" then
        local edge = math.max(math.abs(x), math.abs(y))
        x, y = x/edge, y/edge
    end
    button:SetPoint("CENTER", Minimap, "CENTER", x*Minimap:GetWidth()/2, y*Minimap:GetHeight()/2)
end

local function followCursor()
    local cx, cy = Minimap:GetCenter()
    local width, height = Minimap:GetWidth(), Minimap:GetHeight()
    local mx, my = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    if issecretvalue(cx) or issecretvalue(cy) or issecretvalue(mx) or issecretvalue(my) then return end
    if not cx or not cy or width<=0 or height<=0 then return end
    local x, y = (mx/scale-cx)/width, (my/scale-cy)/height
    if x==0 and y==0 then return end
    local angle = math.floor(math.deg(math.atan2(y,x))+0.5)%360
    if angle~=ns.config.minimapAngle then
        ns.config.minimapAngle=angle
        place()
    end
end

local function tooltip()
    local L=ns.locale()
    GameTooltip:SetOwner(button,"ANCHOR_LEFT")
    GameTooltip:SetText(ns.productName)
    GameTooltip:AddLine(ns.config.locked and L.iconsLocked or L.iconsUnlocked)
    GameTooltip:AddLine(L.minimapOpen)
    GameTooltip:AddLine(L.minimapLock)
    GameTooltip:AddLine(L.minimapDrag)
    GameTooltip:Show()
end

local function hideTooltip()
    if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end

function ns.refreshMinimapTooltip()
    if GameTooltip:IsOwned(button) then tooltip() end
end

function ns.refreshMinimap()
    if InCombatLockdown() and button:IsProtected() then return end
    place()
    button:SetShown(ns.config.showMinimap)
end

function ns.createMinimap()
    button=CreateFrame("Button",nil,Minimap)
    button:SetSize(32,32)
    button:SetFrameLevel(Minimap:GetFrameLevel()+8)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:RegisterForDrag("LeftButton")
    local icon=button:CreateTexture(nil,"ARTWORK")
    icon:SetSize(21,21)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\Icons\\INV_Potion_51")
    local border=button:CreateTexture(nil,"OVERLAY")
    border:SetSize(54,54)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:SetScript("OnEnter",tooltip)
    button:SetScript("OnLeave",hideTooltip)
    button:SetScript("OnMouseDown",function() dragged=false end)
    button:SetScript("OnClick",function(_,mouse)
        if dragged then return end
        if mouse=="LeftButton" then ns.openSettings()
        elseif mouse=="RightButton" then
            ns.setLocked(not ns.config.locked)
            local L=ns.locale()
            print(ns.config.locked and L.iconsLocked or L.iconsUnlocked)
        end
    end)
    button:SetScript("OnDragStart",function()
        dragged=true
        hideTooltip()
        followCursor()
        button:SetScript("OnUpdate",followCursor)
    end)
    button:SetScript("OnDragStop",function()
        followCursor()
        button:SetScript("OnUpdate",nil)
        if button:IsMouseOver() then tooltip() end
    end)
    button:SetScript("OnHide",function()
        button:SetScript("OnUpdate",nil)
        hideTooltip()
    end)
    Minimap:HookScript("OnSizeChanged",place)
    ns.refreshMinimap()
end
