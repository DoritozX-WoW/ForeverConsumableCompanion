local name, ns = ...
local icon = LibStub("LibDBIcon-1.0")
local button, tooltipOwner, appliedHide, dragged

local function tooltip(owner)
    tooltipOwner = owner
    local L = ns.locale()
    GameTooltip:SetOwner(owner,"ANCHOR_LEFT")
    GameTooltip:SetText(ns.productName)
    GameTooltip:AddLine(ns.config.locked and L.iconsLocked or L.iconsUnlocked)
    GameTooltip:AddLine(L.minimapOpen)
    GameTooltip:AddLine(L.minimapLock)
    if owner == button and button:GetParent() == Minimap then GameTooltip:AddLine(L.minimapDrag) end
    GameTooltip:AddLine(L.minimapPanel)
    GameTooltip:Show()
end

local function leave(owner)
    if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
    if tooltipOwner == owner then tooltipOwner = nil end
end

function ns.refreshMinimapTooltip()
    if tooltipOwner and GameTooltip:IsOwned(tooltipOwner) then tooltip(tooltipOwner) end
end

local function click(owner, mouse)
    if dragged and owner == button then dragged = false; return end
    if mouse=="LeftButton" and IsShiftKeyDown() then ns.setPanelShown(not ns.config.showPanel)
    elseif mouse == "LeftButton" then ns.openSettings()
    elseif mouse == "RightButton" then
        ns.setLocked(not ns.config.locked)
        local L = ns.locale()
        print(ns.config.locked and L.iconsLocked or L.iconsUnlocked)
    end
end

function ns.refreshMinimap()
    local hide = not ns.config.showMinimap
    ns.config.minimap.hide = hide
    if hide == appliedHide or (InCombatLockdown() and button:IsProtected()) then return end
    -- LibDBIcon:Show also reanchors. A collector owns the button's current location.
    if hide then button:Hide() else button:Show() end
    appliedHide = hide
end

function ns.createMinimap()
    local cfg = ns.config
    if type(cfg.minimap) ~= "table" then cfg.minimap = {} end
    local angle = cfg.minimap.minimapPos
    if type(angle) ~= "number" or not (angle >= 0 and angle < 360) then
        cfg.minimap.minimapPos = cfg.minimapAngle
    end
    cfg.minimap.hide = not cfg.showMinimap
    local broker = LibStub("LibDataBroker-1.1"):NewDataObject(name, {
        type="launcher", label=ns.productName, icon="Interface\\Icons\\INV_Potion_51",
        OnClick=click, OnEnter=tooltip, OnLeave=leave,
    })
    icon:Register(name,broker,cfg.minimap)
    button = icon:GetMinimapButton(name)
    appliedHide = cfg.minimap.hide
    button:HookScript("OnHide",leave)
    if button:GetParent() ~= Minimap then return end
    button:HookScript("OnMouseDown",function() dragged=false end)
    button:HookScript("OnDragStart",function(self)
        if self:GetParent() ~= Minimap then return end
        local move = self:GetScript("OnUpdate")
        if not move then return end
        dragged = true
        -- Delegate normal dragging to the library; its arithmetic requires readable coordinates.
        self:SetScript("OnUpdate",function(frame,elapsed)
            if frame:GetParent() ~= Minimap or (InCombatLockdown() and frame:IsProtected()) then return end
            local x,y = Minimap:GetCenter()
            local px,py = GetCursorPosition()
            if issecretvalue(x) or issecretvalue(y) or issecretvalue(px) or issecretvalue(py) then return end
            if x and y and px and py then move(frame,elapsed) end
        end)
    end)
end
