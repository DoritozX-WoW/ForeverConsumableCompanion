local _,ns=...

-- Show an item's primary listed effect, not a calculated gain after overlap.
local stats={
    [1]={"%暴","%Crit"},[2]={"力","Str"},[3]={"敏","Agi"},[4]={"攻强","AP"},
    [20]={"血","HP"},[21]={"甲","Arm"},[22]={"回血","HP5"},[24]={"治疗","Heal"},
    [25]={"回蓝","MP5"},[26]={"智","Int"},[27]={"精","Spi"},[34]={"神伤","Holy"},
    [35]={"法伤","SP"},[38]={"暗伤","Shad"},[40]={"自然","Nat"},[41]={"火伤","Fire"},
    [42]={"冰伤","Frost"},[45]={"耐","Sta"},[50]={"耐","Sta"},[53]={"远攻","RAP"},
}
local fixed={
    [13510]={"1200血","1200HP"},[13511]={"2000蓝","2000MP"},
    [13512]={"150法伤","150SP"},[13513]={"25抗","25Res"},
    [18284]={"25精","25Spi"},
}
local regional={{"2%命中","2%Hit"},{"2%暴击","2%Crit"},{"减躲招","Avoid"},{"2%急速","2%Haste"}}
local short={
    crit={"暴击","Crit"},blasted={"诅咒地","Blasted"},flask={"合剂","Flask"},
    foodPhysical={"食物","Food"},foodCaster={"食物","Food"},foodHeal={"食物","Food"},
    healthPotion={"红药","HP pot"},manaPotion={"蓝药","MP pot"},burst={"爆发","Burst"},
    manaRune={"符文","Rune"},defensePotion={"防御","Def"},sharpen={"磨刀石","Sharp"},
    weight={"平衡石","Weight"},elemental={"元素石","Elem"},manaOil={"法力油","MP oil"},
    wizardOil={"巫师油","SP oil"},shadowOil={"暗影油","Shad oil"},enchant={"附魔","Coat"},
    weaponImbue={"灌注","Imbue"},minorForce={"威力","Force"},dragonChili={"红椒","Chili"},
    arthas={"礼物","Arthas"},alcohol={"酒类","Drink"},poison={"毒药","Poison"},
}
function ns.effectText(row,L)
    local lang=L==ns.zhCN and 1 or 2
    local id=row.coatItem or (row.effect and row.effectItem)
    if not id and not row.effect and not row.activeCoat then id=row.first or row.recommended end
    if fixed[id] then return fixed[id][lang] end
    if id and id>=274273 and id<=274276 then
        if row.inFlaskRegion then return regional[id-274272][lang] end
        return lang==1 and "30耐" or "30Sta"
    end
    local amounts=ns.data.recommendationStats[id]
    local index=row.cfg.index
    if amounts then
        if index==4 and amounts[53] and select(3,ns.engine.preset())=="ranged" then index=53 end
        if index==1 or not amounts[index] then
            -- Prefer the distinguishing stat of a crit elixir. Never rely on table iteration order.
            for _,stat in ipairs({2,3,26,27,4,45,1}) do
                if amounts[stat] then index=stat; break end
            end
        end
        if amounts[index] and stats[index] then return amounts[index]..stats[index][lang] end
    end
    local key=row.cfg.label
    return short[key] and short[key][lang] or L[key]
end

local function fill(frame,layer,r,g,b,a)
    local tex=frame:CreateTexture(nil,layer)
    tex:SetAllPoints()
    tex:SetColorTexture(r,g,b,a)
    return tex
end

local function menuButton(menu,click)
    local b=CreateFrame("Button",nil,menu)
    fill(b,"BACKGROUND",.11,.20,.23,.95)
    local center=b:CreateTexture(nil,"ARTWORK")
    center:SetPoint("TOPLEFT",1,-1)
    center:SetPoint("BOTTOMRIGHT",-1,1)
    center:SetColorTexture(.025,.045,.065,.96)
    fill(b,"HIGHLIGHT",.23,.86,.78,.24)
    local text=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    text:SetPoint("CENTER")
    text:SetTextColor(.49,.93,.83)
    b.caption=text
    b:SetScript("OnClick",click)
    return b
end

local suffix={PALADIN="骑",PRIEST="牧",HUNTER="猎",SHAMAN="萨",MAGE="法",
    WARLOCK="术",ROGUE="贼",WARRIOR="战",DRUID="德"}
local function specName(L,auto)
    local class,tree,role=ns.engine.preset()
    if auto then class,tree,role=ns.engine.shoppingPreset(1) end
    if tree==11347 then
        if L==ns.zhCN then return role=="tank" and "熊德" or "猫德" end
        return role=="tank" and "Bear" or "Cat"
    end
    local name=L["tree"..tostring(tree)]
    if not name then return L[class] or "" end
    if L==ns.zhCN then return name..(suffix[class] or "") end
    return name
end

ns.specName=specName

function ns.createQuickMenu(anchor,handle,grip)
    local menu=CreateFrame("Frame",nil,anchor)
    menu:SetClampedToScreen(true)
    fill(menu,"BACKGROUND",.025,.03,.055,.91)
    local title=menu:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    title:SetPoint("LEFT",menu,"TOPLEFT",7,-12)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    local fold=menuButton(menu,function() ns.toggleFold() end)
    local sort=menuButton(menu,function() ns.setSorting(not ns.sorting) end)
    local hide=menuButton(menu,function()
        ns.setPanelShown(false)
        print(ns.locale().menuRestore)
    end)
    local settings=menuButton(menu,function() ns.openSettings() end)
    local lock=menuButton(menu,function() ns.setLocked(not ns.config.locked) end)
    local fit=menuButton(menu)
    ns.setupFitButton(fit)
    local function place(button,x,y,width)
        button:SetSize(width,20)
        button:SetPoint("TOPLEFT",menu,"TOPLEFT",x,y)
    end
    -- Keep the instructions and exit control accessible even with the menu disabled.
    local guide=CreateFrame("Frame",nil,anchor)
    guide:SetClampedToScreen(true)
    fill(guide,"BACKGROUND",.025,.03,.055,.96)
    local hint=guide:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    hint:SetPoint("TOPLEFT",9,-6)
    local detail=guide:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    detail:SetPoint("BOTTOMLEFT",9,6)
    detail:SetTextColor(.8,.85,.9)
    local restore=menuButton(guide,function() ns.restoreHidden() end)
    local done=menuButton(guide,function() ns.setSorting(false) end)
    guide:Hide()
    handle:SetFrameLevel(menu:GetFrameLevel()+1)
    -- Normal header footprint, excluding the temporary sorting guide.
    local sortLocale,sortStep
    function menu.headerSize()
        local L=ns.locale()
        local cn=L==ns.zhCN
        local step=cn and 37 or 55
        -- Reserve the full label width even while editing so Done stays under the cursor.
        if sortLocale~=L then
            sort.caption:SetText(L.menuSort)
            sortStep=math.max(step,math.ceil(sort.caption:GetStringWidth())+14)
            sort.caption:SetText(ns.sorting and L.menuDone or L.menuSort)
            sortLocale=L
        end
        if not ns.config.showQuickMenu then
            if ns.config.locked then return 0,0,step end
            return 180,24,step
        end
        local topWidth=(cn and 142 or 166)+2*step
        local bottomWidth=sortStep+3*step+2
        return math.max(topWidth,bottomWidth),48,step
    end
    local previous={}
    function menu:refresh(shift)
        local L,cfg=ns.locale(),ns.config
        local spec=specName(L)
        if previous.shift==shift and previous.language==L and previous.spec==spec
            and previous.locked==cfg.locked and previous.shown==cfg.showQuickMenu
            and previous.folded==ns.collapsed and previous.sorting==ns.sorting then return end
        previous.shift,previous.language,previous.spec=shift,L,spec
        previous.locked,previous.shown=cfg.locked,cfg.showQuickMenu
        previous.folded,previous.sorting=ns.collapsed,ns.sorting
        local shown=cfg.showQuickMenu
        local headerWidth,inset,step=self.headerSize()
        self:SetShown(shown)
        grip:SetShown(not shown)
        local top=2+(shift or 0)
        handle:ClearAllPoints()
        handle:SetClampedToScreen(not shown)
        if shown then
            self:SetSize(headerWidth,inset-2)
            self:SetPoint("BOTTOM",anchor,"TOP",0,top)
            local left=headerWidth-2*step
            handle:SetSize(left-2,22)
            handle:SetPoint("TOPLEFT",self,"TOPLEFT",0,0)
            local drag=not cfg.locked and ("  |cff83cfc7"..L.menuDrag.."|r") or ""
            title:SetText("|cffffd77bFCC|r  |cffe4e9f1"..spec.."|r"..drag)
            title:SetWidth(left-10)
            place(fold,left,-2,step-2)
            place(lock,left+step,-2,step-2)
            place(sort,2,-24,headerWidth-3*step-4)
            place(fit,headerWidth-3*step,-24,step-2)
            place(hide,headerWidth-2*step,-24,step-2)
            place(settings,headerWidth-step,-24,step-2)
            fold.caption:SetText(ns.collapsed and L.menuExpand or L.menuFold)
            sort.caption:SetText(ns.sorting and L.menuDone or L.menuSort)
            sort.caption:SetTextColor(ns.sorting and 1 or .49,ns.sorting and .81 or .93,ns.sorting and .35 or .83)
            fit.caption:SetText(L.menuFit)
            hide.caption:SetText(L.menuHide)
            settings.caption:SetText(L.menuSettings)
            lock.caption:SetText(cfg.locked and L.menuUnlock or L.menuLock)
        else
            handle:SetSize(180,22)
            handle:SetPoint("BOTTOM",anchor,"TOP",0,top)
        end
        guide:SetShown(ns.sorting==true)
        if ns.sorting then
            hint:SetText(L.sortHint)
            detail:SetText(L.sortDetail)
            restore.caption:SetText(L.restoreHidden)
            done.caption:SetText(L.menuDone)
            done:SetShown(not shown)
            done:SetSize(step,24)
            done:SetPoint("RIGHT",guide,"RIGHT",-5,0)
            local extra=shown and 0 or step+4
            restore:SetSize(76,24)
            restore:SetPoint("RIGHT",guide,"RIGHT",-5-extra,0)
            headerWidth=math.max(headerWidth,math.max(hint:GetStringWidth(),detail:GetStringWidth())+100+extra)
            guide:SetSize(headerWidth,44)
            guide:SetPoint("BOTTOM",anchor,"TOP",0,inset+2)
            inset=inset+46
        end
        -- Only the icon grid limits horizontal dragging. Wider headers slide
        -- inward independently when the grid reaches either screen edge.
        anchor:SetClampRectInsets(0,0,inset,0)
    end
    return menu
end

-- Only presentation order changes. Profile selection and the hand each item targets
-- continue to use the original row IDs, including when some icons disappear.
function ns.createSorter(anchor,grid,views)
    local default={}
    for i,row in ipairs(grid.order) do default[i]=row end
    local function restore(order)
        local used={}
        wipe(grid.order)
        local function add(row)
            if row and not used[row] then
                grid.order[#grid.order+1]=row
                used[row]=true
            end
        end
        if type(order)=="table" then
            for _,id in ipairs(order) do add(ns.engine.rows[id]) end
        end
        for _,row in ipairs(default) do add(row) end
    end
    restore(ns.config.iconOrder)

    -- A slot can rotate through many items. Follow the icon actually displayed,
    -- including an active effect after the last dose, rather than its next binding.
    local function iconKey(row)
        if row.cfg.mode=="buff" then
            local coat=row.nextCoat
            return "enchant:"..row.cfg.slot..":"..tostring(coat and coat.id)
        end
        if row.effect then
            return row.effectItem or ("spell:"..tostring(row.effect.spell or row.cfg.index))
        end
        local id=row.coatItem or row.first or row.recommended
        if id and row.cfg.slot then return row.cfg.slot..":"..id end
        return id
    end
    local hidden=ns.config.hiddenIcons
    if type(hidden)~="table" then hidden={} end
    ns.config.hiddenIcons=hidden
    function grid.hideIcon(row)
        return hidden[iconKey(row)]==true
    end

    local dragged,ghost
    local function cancel()
        dragged=nil
        if ghost then ghost:Hide(); ghost:SetScript("OnUpdate",nil) end
    end
    local function follow()
        local x,y=GetCursorPosition()
        if not ns.engine.scalar(x,"number") or not ns.engine.scalar(y,"number") then return end
        local scale=UIParent:GetEffectiveScale()
        ghost:ClearAllPoints()
        ghost:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x/scale,y/scale)
    end
    local function start(self)
        if not ns.sorting or InCombatLockdown() then return end
        if not ghost then
            ghost=CreateFrame("Frame",nil,UIParent)
            ghost:SetFrameStrata("TOOLTIP")
            ghost:EnableMouse(false)
            ghost.icon=ghost:CreateTexture(nil,"ARTWORK")
            ghost.icon:SetAllPoints()
            ghost:SetAlpha(.8)
        end
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        dragged=self
        local size=40*ns.config.scale
        ghost:SetSize(size,size)
        ghost.icon:SetTexture(self.texture)
        follow()
        ghost:SetScript("OnUpdate",follow)
        ghost:Show()
    end
    local function drop(self)
        if self~=dragged then return end
        cancel()
        if not ns.sorting or not self:IsShown() or InCombatLockdown() then return end
        local from,to
        for i,row in ipairs(grid.order) do
            local layer=views[row.cfg.index].sortLayer
            if row==self.row then from=i
            elseif layer and layer:IsShown() and layer:IsMouseOver() then to=i end
        end
        local order=grid.order
        if not from or not to then return end
        if order[from].cfg.combat~=order[to].cfg.combat then
            print(ns.locale().sortSeparate)
            return
        end
        order[from],order[to]=order[to],order[from]
        local saved={}
        for i,row in ipairs(order) do saved[i]=row.cfg.index end
        ns.config.iconOrder=saved
        ns.render()
    end
    local function toggleHidden(self,button)
        if button~="RightButton" or not ns.sorting or dragged or InCombatLockdown() or not self:IsShown() then return end
        local key=self.key
        if not key then return end
        hidden[key]=not hidden[key] or nil
        ns.render()
    end
    local function layerFor(row)
        -- Never pass editing gestures through to the item action underneath.
        local layer=CreateFrame("Button",nil,anchor)
        layer.row=row
        layer:SetSize(40,40)
        layer:SetFrameLevel(anchor:GetFrameLevel()+80)
        layer:EnableMouse(true)
        layer:RegisterForDrag("LeftButton")
        layer:RegisterForClicks("RightButtonUp")
        layer:SetScript("OnClick",toggleHidden)
        layer:SetScript("OnDragStart",start)
        layer:SetScript("OnDragStop",drop)
        local function describe(self)
            if dragged then return end
            local L=ns.locale()
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(row.name or L[row.cfg.label])
            GameTooltip:AddLine(row.panelPlaceholder and L.sortShow or L.sortHide,.6,1,.85)
            GameTooltip:Show()
        end
        local function leave(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end
        layer:SetScript("OnEnter",describe)
        layer:SetScript("OnLeave",leave)
        layer:SetScript("OnHide",function(self)
            if self==dragged then cancel() end
            leave(self)
        end)
        local placeholder=layer:CreateTexture(nil,"ARTWORK")
        placeholder:SetAllPoints()
        placeholder:SetDesaturated(true)
        local shade=fill(layer,"OVERLAY",.14,.88,.75,.16)
        fill(layer,"HIGHLIGHT",.95,.77,.29,.22)
        local mark=layer:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        mark:SetPoint("CENTER")
        mark:SetText("|cffff5656X|r")
        function layer:refresh(v)
            self.key=iconKey(row)
            local masked=row.panelPlaceholder
            self.texture=masked and (row.panelCoat and row.panelCoat.icon or row.icon) or v.texture
            if masked then
                placeholder:SetTexture(self.texture)
                shade:SetColorTexture(.09,.01,.01,.58)
            else
                shade:SetColorTexture(.14,.88,.75,.16)
            end
            placeholder:SetShown(masked)
            mark:SetShown(masked)
            if GameTooltip:IsOwned(self) then describe(self) end
        end
        return layer
    end
    function ns.syncSorter(topOffset)
        if not ns.sorting then return end
        for _,row in ipairs(grid.order) do
            local v=views[row.cfg.index]
            if row.visible or row.panelPlaceholder then
                v.sortLayer=v.sortLayer or layerFor(row)
                v.sortLayer:refresh(v)
                v.sortLayer:SetPoint("CENTER",anchor,"CENTER",row.panelX,row.panelY-topOffset)
                v.sortLayer:Show()
            elseif v.sortLayer then v.sortLayer:Hide() end
        end
    end
    function ns.stopSorting()
        if not ns.sorting then return end
        ns.sorting=false
        cancel()
        for _,v in ipairs(views) do if v.sortLayer then v.sortLayer:Hide() end end
    end
    function ns.setSorting(on)
        if on and InCombatLockdown() then
            print(ns.locale().sortCombat)
        elseif on then
            ns.expandPanel()
            ns.config.separateWeapons=false
            ns.config.showPanel=true
            ns.sorting=true
            print("FCC: "..ns.locale().sortHint)
        else ns.stopSorting() end
        ns.render()
        ns.refreshSettings()
    end
    function ns.restoreHidden()
        if not ns.sorting or InCombatLockdown() then return end
        cancel()
        wipe(hidden)
        ns.render()
    end
    function ns.resetOrder()
        if InCombatLockdown() then print(ns.locale().sortCombat); return end
        cancel()
        ns.config.iconOrder=nil
        restore(nil)
        ns.render()
    end
end
