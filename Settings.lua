local _, ns = ...
local fields = {
    {"showPanel"}, {"hideOutsideRaid"}, {"showQuickMenu"}, {"showEffectText"}, {"freeSort"}, {"showCombat"}, {"hideInCombat"}, {"hideCombatBarInCombat"}, {"hideActiveBuffs"},
    {"showLastFiveMinutes",parent="hideActiveBuffs"},
    {"roleMode",7}, {"regionalMode",3}, {"crossWeaponOptions"}, {"showMissing"},
    {"showDefensive"}, {"showSpecial"}, {"coatingClickMode",3}, {"expiryWarning",0,600,1},
    {"showArthas"}, {"skipRestockConfirm"}, {"performanceDebug"}, {"taintDiagnostics"},
    {"showMinimap"}, {"layoutMode",2}, {"maxColumns",1,30,1,mode=1}, {"maxRows",1,30,1,mode=2},
    {"scale",0.5,2,0.05}, {"iconSpacing",0,24,1}, {"separateWeapons"}, {"showCategories"}, {"language",3},
}

local author = "孙学光影兼修 蓝皮薄肌黄毛"
local extra = {
    option_skipRestockConfirm={"拍卖行补货时跳过确认弹窗  |cffff5353高风险！点击购买即扣款|r",
        "Skip restock confirmation  |cffff5353Risk! Buy spends gold immediately.|r"},
    restockWarning={"|cffff5353警告！快速购买时点击「购买」即付款，成交后无法撤销。|r\n锁价与预估一致时跳过确认弹窗。价格变化时仍需确认。每项都要手动点击，确定开启吗？",
        "|cffff5353Warning! Buy spends gold immediately. Sales are final.|r\nSkip the confirmation dialog when prices match. Price changes still require confirmation. Each purchase requires a click. Enable quick buy?"},
    restockAccept={"我了解风险，开启","Enable at my risk"},
    restockDecline={"保留确认","Keep confirmation"},
    option_showQuickMenu={"显示顶部快捷菜单","Show the quick menu above the icons"},
    option_showEffectText={"在图标上方显示效果文字","Show effect text above icons"},
    option_freeSort={"自由排序（左键拖动换位，右键隐藏或恢复图标）","Edit icons (drag to swap, right-click to hide or restore)"},
    resetOrder={"恢复默认排序","Reset icon order"},
    menuFold={"折叠","Fold"}, menuExpand={"展开","Expand"},
    menuSort={"排序/局部隐藏","Sort/Hide"}, menuDone={"完成","Done"},
    menuHide={"隐藏","Hide"}, menuSettings={"设置","Settings"},
    menuLock={"锁定","Lock"}, menuUnlock={"解锁","Unlock"},
    menuDrag={"拖动","Drag"},
    menuFit={"优化","Fit"},
    fitColumns={"自动优化列数","Fit columns"},
    fitHint={"按当前可见图标选择占用面积最小的固定列数。保留排序、缩放和间距。",
        "Choose fixed columns for the smallest panel using visible icons. Keeps order, scale and spacing."},
    fitApplied={"FCC：共 %d 个图标，已设为每组最多 %d 列。","FCC: %d icons, up to %d columns per group."},
    fitEmpty={"FCC：当前没有可显示的图标，已保留原布局。","FCC: No visible icons. Layout unchanged."},
    fitCombat={"FCC：请脱离战斗后再优化列数。","FCC: Fit columns outside combat."},
    fitTooLarge={"FCC：当前面板超出屏幕，请先调小图标缩放或间距。","FCC: Reduce scale or spacing to fit the panel on screen."},
    menuRestore={"FCC：输入 /fcc show 或 Shift + 左键点击小地图药剂图标可恢复面板。",
        "FCC: Type /fcc show or Shift-left-click the minimap potion to restore the panel."},
    sortHint={"左键拖动换位，右键隐藏，再次右键恢复","Drag to swap. Right-click to hide or restore."},
    sortDetail={"红叉表示已隐藏，点击「完成」退出","Red X means hidden. Click Done to exit."},
    restoreHidden={"全部恢复","Unhide all"},
    sortHide={"右键隐藏此图标","Right-click to hide this icon"},
    sortShow={"已隐藏，右键恢复","Hidden. Right-click to restore"},
    sortSeparate={"FCC：战斗快捷栏单独排序，请在同一栏内交换。","FCC: Swap within the same bar. Combat shortcuts stay together."},
    sortCombat={"FCC：请在脱战后调整图标顺序。","FCC: Reorder icons outside combat."},
    option_showPanel={"显示消耗品面板","Show consumable panel"},
    option_hideOutsideRaid={"非团队时自动隐藏（单人和普通小队）","Hide outside raids (solo and normal parties)"},
    option_hideInCombat={"战斗中隐藏上方消耗品栏","Hide the main consumable rows in combat"},
    option_hideCombatBarInCombat={"战斗中隐藏下方战斗快捷栏","Hide the lower combat bar in combat"},
    option_hideActiveBuffs={"隐藏已生效的增益图标","Hide active buff icons"},
    option_showLastFiveMinutes={"剩余 5 分钟或更少时重新显示图标","Show icons again with 5 minutes or less remaining"},
    option_layoutMode={"网格排列方式","Grid layout"},
    layoutMode1={"固定列数","Fixed columns"},
    layoutMode2={"固定行数","Fixed rows"},
    option_maxColumns={"每组列数","Columns per group"},
    option_maxRows={"每组行数","Rows per group"},
    option_separateWeapons={"武器涂层在下方独立排列","Place weapon coatings in a separate grid below"},
    minimapPanel={"Shift + 左键：显示或隐藏面板","Shift-left-click to show or hide the panel"},
    option_showMinimap={"显示小地图药剂图标","Show minimap potion button"},
    iconsLocked={"FCC：图标组已锁定","FCC: Icon group locked"},
    iconsUnlocked={"FCC：图标组已解锁","FCC: Icon group unlocked"},
    minimapOpen={"左键：打开 FCC 设置","Left-click to open FCC settings"},
    minimapLock={"右键：锁定或解锁图标组","Right-click to lock or unlock the icon group"},
    minimapDrag={"按住左键拖动：沿小地图边缘移动","Left-drag to move around the minimap"},
    settingsAfterCombat={"FCC：脱离战斗后打开设置","FCC: Settings will open after combat"},
    productIntro={"魔兽世界无限服智能消耗品助手。自动识别当前天赋专精，根据属性收益、已有Buff及背包库存，动态推荐最适合当前专精的消耗品。",
        "Automatically recommends and tracks consumable buffs based on your active specialization in WoW Forever, with smart stat optimization, inventory tracking, and expiration alerts."},
    feedback={
        "欢迎在 CurseForge 或新手盒子的 FCC 页面留言，也可以在游戏内联系我。每条反馈我都会认真看，并及时更新插件。\n|cffffd100游戏内联系  "..author.."（PVP 部落 · EoF 公会）|r",
        "Leave a comment on FCC’s CurseForge or 新手盒子 (WCLBox) page, or message me in game. I read every comment and update FCC promptly.\n|cffffd100In game  "..author.." (PvP Horde · EoF)|r",
    },
    drag={"按住左键拖动这里","Drag here to move FCC"},
    unlockPanel={"解锁并移动面板","Unlock to move panel"},
    lockPanel={"锁定面板位置","Lock panel position"},
    lockedHint={"面板位置已锁定","Panel position locked"},
    dragHint={"已解锁，拖动图标组上方的文字即可移动","Unlocked. Drag the text above the icons to move."},
    raidHiddenHint={"非团队时已自动隐藏，加入团队后显示。","Hidden until you join a raid group."},
    hiddenHint={"勾选「显示消耗品面板」后即可拖动","Enable “Show consumable panel” to move it."},
    option_scale={"图标缩放","Icon scale"},
    option_showCategories={"在图标下方显示分类文字","Show category labels below icons"},
    option_iconSpacing={"图标间距（像素）","Icon spacing (pixels)"},
    resetPosition={"恢复默认位置","Reset position"},
    stats={"刷新 %d 次，合并调度 %d 次，推荐计算 %d 次，物品查询 %d 次，天赋查询 %d 次，计算耗时 %.2f 毫秒",
           "%d refreshes, %d scheduled updates, %d evaluations, %d item queries, %d talent queries, %.2f ms computing"},
    statsButton={"查看性能统计","Show performance counters"},
}
for key, pair in pairs(extra) do ns.zhCN[key], ns.enUS[key] = pair[1], pair[2] end

function ns.setupFitButton(b)
    b:SetScript("OnClick",ns.optimizeColumns)
    b:SetScript("OnEnter",function(self)
        local L=ns.locale()
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(L.fitColumns)
        GameTooltip:AddLine(L.fitHint,.8,.9,1,true)
        GameTooltip:Show()
    end)
    local function leave(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    b:SetScript("OnLeave",leave)
    b:SetScript("OnHide",leave)
end

local function button(parent, width, height)
    local b = CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetSize(width,height or 23)
    return b
end

ns.productName = "Forever Consumable Companion – Spec-Aware"
function ns.setLocked(locked)
    ns.config.locked=locked
    ns.applyLock()
    ns.refreshSettings()
    ns.refreshMinimapTooltip()
end

local function refreshVisibility()
    ns.engine.dirty.effects,ns.engine.dirty.enchant=true,true
    ns.queue()
    ns.refreshSettings()
end

function ns.setPanelShown(shown)
    if InCombatLockdown() and ns.config.showPanel~=shown and (ns.combatBarShown or (shown and ns.config.showCombat)) then
        print(ns.locale().panelDeferred)
    end
    if shown and ns.config.hideOutsideRaid and not IsInRaid() and not ns.sorting and not ns.preview then
        print("FCC: "..ns.locale().raidHiddenHint)
    end
    if shown then ns.expandPanel() else ns.stopSorting() end
    ns.config.showPanel=shown
    refreshVisibility()
end

function ns.createSettings()
    local panel = CreateFrame("Frame")
    panel:Hide()
    local scroll = CreateFrame("ScrollFrame",nil,panel,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",12,-60)
    scroll:SetPoint("BOTTOMRIGHT",-30,12)
    local body = CreateFrame("Frame",nil,scroll)
    body:SetWidth(550)
    scroll:SetScrollChild(body)
    local redraw = {}
    local y
    local refreshing = false
    local function refresh()
        refreshing = true
        for _, update in ipairs(redraw) do update() end
        refreshing = false
    end
    local function change(key,value)
        if key=="skipRestockConfirm" then
            if value then
                local L=ns.locale()
                StaticPopupDialogs.FCC_FAST_RESTOCK={
                    text=L.restockWarning,button1=L.restockAccept,button2=L.restockDecline,
                    timeout=0,hideOnEscape=true,
                    OnAccept=function() ns.config.skipRestockConfirm=true; refresh() end,
                }
                StaticPopup_Show("FCC_FAST_RESTOCK")
            else
                ns.config.skipRestockConfirm=false
            end
            refresh()
            return
        end
        if key=="showPanel" then ns.setPanelShown(value); return end
        if key=="freeSort" then ns.setSorting(value); return end
        if key=="showQuickMenu" and not value then ns.expandPanel() end
        if key=="separateWeapons" and value then ns.stopSorting() end
        ns.config[key]=value
        if key=="showCombat" then ns.config.combatSubset=nil end
        if key=="hideInCombat" or key=="hideOutsideRaid" then
            if key=="hideOutsideRaid" and InCombatLockdown() and ns.config.showCombat then
                print(ns.locale().panelDeferred)
            end
            refreshVisibility()
            return
        end
        if key=="showMinimap" then ns.refreshMinimap()
        elseif key=="showCategories" or key=="showQuickMenu" or key=="showEffectText" or key=="iconSpacing" or key=="layoutMode" or key=="maxColumns"
            or key=="maxRows" or key=="separateWeapons" or key=="hideActiveBuffs" or key=="showLastFiveMinutes" then ns.render()
        else ns.configure() end
        if key=="language" then ns.refreshMinimapTooltip() end
        refresh()
    end
    local function caption(parent)
        return parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    end
    -- Keep the position control in reach while scrolling through the options.
    local lockButton=button(panel,210,32)
    lockButton:SetPoint("TOPLEFT",12,-12)
    lockButton:SetScript("OnClick",function() ns.setLocked(not ns.config.locked) end)
    local hint=caption(panel)
    hint:SetPoint("LEFT",lockButton,"RIGHT",12,0)
    hint:SetWidth(290)
    hint:SetJustifyH("LEFT")
    hint:SetWordWrap(true)
    redraw[#redraw+1]=function()
        local L=ns.locale()
        lockButton:SetText(ns.config.locked and L.unlockPanel or L.lockPanel)
        local raidHidden=ns.config.showPanel and ns.config.hideOutsideRaid and not IsInRaid() and not ns.sorting and not ns.preview
        hint:SetText(raidHidden and L.raidHiddenHint or ns.config.locked and L.lockedHint
            or (ns.config.showPanel and L.dragHint or L.hiddenHint))
    end
    local intro=caption(body)
    intro:SetPoint("TOPLEFT",body,"TOPLEFT",0,0)
    intro:SetWidth(510)
    intro:SetJustifyH("LEFT")
    intro:SetWordWrap(true)
    local feedback=caption(body)
    feedback:SetPoint("TOPLEFT",intro,"BOTTOMLEFT",0,-10)
    feedback:SetWidth(510)
    feedback:SetJustifyH("LEFT")
    feedback:SetWordWrap(true)
    redraw[#redraw+1]=function()
        local L=ns.locale()
        intro:SetText(L.productIntro)
        feedback:SetText(L.feedback)
        y=-20
    end
    for _,field in ipairs(fields) do
        local key,parent = field[1],field.parent
        local title = caption(body)
        title:SetJustifyH("LEFT")
        title:SetWordWrap(true)
        title:SetWidth(field[2] and 510 or (parent and 458 or 482))
        local show,range
        if field[4] then
            local slider = CreateFrame("Slider",nil,body,"OptionsSliderTemplate")
            -- The template's Low/High labels extend below the slider's own bounds.
            -- Show the actual limits alongside the title instead.
            for _,region in ipairs({slider:GetRegions()}) do
                if region:IsObjectType("FontString") then region:Hide() end
            end
            slider:SetSize(310,20)
            local function formatValue(v)
                return key=="scale" and ("%.0f%%"):format(v*100) or tostring(v)
            end
            range="  |cff9da9b5"..formatValue(field[2]).."–"..formatValue(field[3]).."|r"
            slider:SetMinMaxValues(field[2],field[3])
            slider:SetValueStep(field[4])
            slider:SetObeyStepOnDrag(true)
            local value = caption(slider)
            value:SetPoint("LEFT",slider,"RIGHT",16,0)
            value:SetTextColor(1,.82,.35)
            slider:SetScript("OnValueChanged",function(_,v)
                if refreshing then return end
                v=math.floor(v/field[4]+.5)*field[4]
                if math.abs(ns.config[key]-v)>.00001 then change(key,v) end
            end)
            show=function(visible)
                slider:SetShown(visible)
                if not visible then return end
                title:SetPoint("TOPLEFT",feedback,"BOTTOMLEFT",0,y)
                y=y-title:GetStringHeight()-6
                slider:SetPoint("TOPLEFT",feedback,"BOTTOMLEFT",4,y)
                slider:SetValue(ns.config[key])
                value:SetText(formatValue(ns.config[key]))
                y=y-slider:GetHeight()-18
            end
        elseif field[2] then
            local selector = button(body,380,26)
            if key=="layoutMode" then
                local fit=button(body,120,26)
                fit:SetPoint("LEFT",selector,"RIGHT",10,0)
                ns.setupFitButton(fit)
                redraw[#redraw+1]=function() fit:SetText(ns.locale().fitColumns) end
            end
            selector:SetScript("OnClick",function() change(key,ns.config[key]%field[2]+1) end)
            show=function()
                title:SetPoint("TOPLEFT",feedback,"BOTTOMLEFT",0,y)
                y=y-title:GetStringHeight()-6
                selector:SetPoint("TOPLEFT",feedback,"BOTTOMLEFT",0,y)
                selector:SetText(ns.locale()[key..ns.config[key]])
                y=y-selector:GetHeight()-18
            end
        else
            local toggle = CreateFrame("CheckButton",nil,body,"UICheckButtonTemplate")
            toggle:SetSize(24,24)
            title:SetPoint("LEFT",toggle,"RIGHT",4,0)
            toggle:SetScript("OnClick",function(self) change(key,self:GetChecked()==true) end)
            show=function(visible)
                toggle:SetShown(visible)
                if key=="freeSort" then toggle:SetChecked(ns.sorting==true) else toggle:SetChecked(ns.config[key]) end
                if not visible then return end
                local height=math.max(toggle:GetHeight(),title:GetStringHeight())
                toggle:SetPoint("TOPLEFT",feedback,"BOTTOMLEFT",parent and 24 or 0,y-(height-toggle:GetHeight())/2)
                y=y-height-14
            end
        end
        redraw[#redraw+1]=function()
            local visible=(not parent or ns.config[parent]==true) and (not field.mode or ns.config.layoutMode==field.mode)
            title:SetText(ns.locale()["option_"..key]..(range or ""))
            title:SetShown(visible)
            show(visible)
        end
    end
    local reset = button(body,150,28)
    reset:SetScript("OnClick",function()
        ns.config.x,ns.config.y=0,0
        ns.position()
    end)
    local restore=button(body,150,28)
    restore:SetPoint("LEFT",reset,"RIGHT",12,0)
    restore:SetScript("OnClick",ns.resetOrder)
    local stats = button(body,182,28)
    stats:SetPoint("LEFT",restore,"RIGHT",12,0)
    stats:SetScript("OnClick",function()
        local s=ns.engine.stats
        print(ns.locale().stats:format(s.refresh,s.broadcasts,s.evaluations,s.items,s.talents,s.cpuMs))
    end)
    redraw[#redraw+1]=function()
        local footerY=y-10
        body:SetHeight(intro:GetStringHeight()+10+feedback:GetStringHeight()-footerY+reset:GetHeight()+24)
        reset:SetPoint("TOPLEFT",feedback,"BOTTOMLEFT",0,footerY)
        reset:SetText(ns.locale().resetPosition)
        restore:SetText(ns.locale().resetOrder)
        stats:SetText(ns.locale().statsButton)
    end
    -- Populate captions at creation and when the native canvas refreshes an already visible panel.
    panel.OnRefresh=refresh
    ns.refreshSettings=refresh
    panel:HookScript("OnShow",refresh)
    refresh()
    local category = Settings.RegisterCanvasLayoutCategory(panel, ns.productName)
    Settings.RegisterAddOnCategory(category)
    local pending
    function ns.openSettings()
        if InCombatLockdown() then
            if not pending then print(ns.locale().settingsAfterCombat) end
            pending=true
            return
        end
        pending=false
        Settings.OpenToCategory(category:GetID())
    end
    function ns.resumeSettings()
        if pending then ns.openSettings() end
    end
    SLASH_FOREVERCONSUMABLECOMPANION1="/fcc"
    SlashCmdList.FOREVERCONSUMABLECOMPANION=function(message)
        local cmd=(message or ""):match("^%s*(.-)%s*$"):lower()
        if cmd=="test" then ns.openPreview()
        elseif cmd=="test off" then ns.closePreview()
        elseif cmd=="toggle" then ns.setPanelShown(not ns.config.showPanel)
        elseif cmd=="hide" or cmd=="show" then ns.setPanelShown(cmd=="show")
        else ns.openSettings() end
    end
end
