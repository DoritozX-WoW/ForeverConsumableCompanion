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
local function specName(L)
    local class,tree,role=ns.engine.preset()
    if tree==11347 then
        if L==ns.zhCN then return role=="tank" and "熊德" or "猫德" end
        return role=="tank" and "Bear" or "Cat"
    end
    local name=L["tree"..tostring(tree)]
    if not name then return L[class] or "" end
    if L==ns.zhCN then return name..(suffix[class] or "") end
    return name
end

function ns.createQuickMenu(anchor,handle,grip)
    local menu=CreateFrame("Frame",nil,anchor)
    fill(menu,"BACKGROUND",.025,.03,.055,.91)
    local title=menu:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    title:SetPoint("LEFT",menu,"LEFT",7,0)
    title:SetWordWrap(false)
    local fold=menuButton(menu,function() ns.toggleFold() end)
    local sort=menuButton(menu,function() ns.setSorting(not ns.sorting) end)
    local hide=menuButton(menu,function()
        ns.setPanelShown(false)
        print(ns.locale().menuRestore)
    end)
    local settings=menuButton(menu,function() ns.openSettings() end)
    local lock=menuButton(menu,function() ns.setLocked(not ns.config.locked) end)
    local controls={lock,settings,hide,sort,fold}
    handle:SetFrameLevel(menu:GetFrameLevel()+1)
    local previous={}
    function menu:refresh(width,shift)
        local L,cfg=ns.locale(),ns.config
        local spec=specName(L)
        if previous.width==width and previous.shift==shift and previous.language==L and previous.spec==spec
            and previous.locked==cfg.locked and previous.shown==cfg.showQuickMenu
            and previous.folded==ns.collapsed and previous.sorting==ns.sorting then return end
        previous.width,previous.shift,previous.language,previous.spec=width,shift,L,spec
        previous.locked,previous.shown=cfg.locked,cfg.showQuickMenu
        previous.folded,previous.sorting=ns.collapsed,ns.sorting
        local shown=cfg.showQuickMenu
        local step=L==ns.zhCN and 37 or 55
        local total=math.max(width or 0,step*#controls+(L==ns.zhCN and 142 or 166))
        self:SetShown(shown)
        grip:SetShown(not shown)
        local top=2+(shift or 0)
        handle:ClearAllPoints()
        if shown then
            self:SetSize(total,24)
            self:SetPoint("BOTTOM",anchor,"TOP",0,top)
            local left=total-step*#controls-4
            handle:SetSize(left,24)
            handle:SetPoint("LEFT",self,"LEFT",0,0)
            local drag=not cfg.locked and ("  |cff83cfc7"..L.menuDrag.."|r") or ""
            title:SetText("|cffffd77bFCC|r  |cffe4e9f1"..spec.."|r"..drag)
            title:SetWidth(left-8)
            for i,b in ipairs(controls) do
                b:SetSize(step-2,20)
                b:SetPoint("RIGHT",self,"RIGHT",-2-(i-1)*step,0)
            end
            fold.caption:SetText(ns.collapsed and L.menuExpand or L.menuFold)
            sort.caption:SetText(ns.sorting and L.menuDone or L.menuSort)
            sort.caption:SetTextColor(ns.sorting and 1 or .49,ns.sorting and .81 or .93,ns.sorting and .35 or .83)
            hide.caption:SetText(L.menuHide)
            settings.caption:SetText(L.menuSettings)
            lock.caption:SetText(cfg.locked and L.menuUnlock or L.menuLock)
        else
            handle:SetSize(180,22)
            handle:SetPoint("BOTTOM",anchor,"TOP",0,top)
        end
        local over=math.max(0,((shown and total or (cfg.locked and 0 or 180))-(width or 0))/2)
        anchor:SetClampRectInsets(-over,over,shown and 26 or (cfg.locked and 0 or 24),0)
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
        dragged=self
        local size=40*ns.config.scale
        ghost:SetSize(size,size)
        ghost.icon:SetTexture(views[self.row.cfg.index].texture)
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
    local function layerFor(row)
        -- A mouse-catching sibling above the item buttons prevents both left and
        -- right clicks while editing, without touching the secure bindings.
        local layer=CreateFrame("Frame",nil,anchor)
        layer.row=row
        layer:SetSize(40,40)
        layer:SetFrameLevel(anchor:GetFrameLevel()+80)
        layer:EnableMouse(true)
        layer:RegisterForDrag("LeftButton")
        layer:SetScript("OnDragStart",start)
        layer:SetScript("OnDragStop",drop)
        layer:SetScript("OnHide",function(self) if self==dragged then cancel() end end)
        local shade=fill(layer,"OVERLAY",.14,.88,.75,.16)
        layer:SetScript("OnEnter",function() shade:SetColorTexture(.95,.77,.29,.4) end)
        layer:SetScript("OnLeave",function() shade:SetColorTexture(.14,.88,.75,.16) end)
        local mark=layer:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        mark:SetPoint("TOPLEFT",2,-1)
        mark:SetText("=")
        return layer
    end
    function ns.syncSorter()
        if not ns.sorting then return end
        for _,row in ipairs(grid.order) do
            local v=views[row.cfg.index]
            if row.visible then
                v.sortLayer=v.sortLayer or layerFor(row)
                v.sortLayer:SetPoint("CENTER",anchor,"CENTER",v.x,v.y)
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
            print(ns.locale().sortHint)
        else ns.stopSorting() end
        ns.render()
        ns.refreshSettings()
    end
    function ns.resetOrder()
        if InCombatLockdown() then print(ns.locale().sortCombat); return end
        cancel()
        ns.config.iconOrder=nil
        restore(nil)
        ns.render()
    end
end
