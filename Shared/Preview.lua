local _,ns=...
local classes={"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
local trees={
    WARRIOR={11650,11657,11670}, PALADIN={11486,11541,11559}, HUNTER={11372,11371,11370},
    ROGUE={11580,11573,11572}, PRIEST={11608,11615,11622}, SHAMAN={11326,11363,11362},
    MAGE={11582,11594,11601}, WARLOCK={11629,11636,11637}, DRUID={11328,11347,11347,11340},
}
local gear={{[16]=10},{[16]=7,[17]=7},{[16]=7},{}}
local enchantItems={false,3824,20750,12404,8928,18262}
local fields={"class","spec","bag","buff","weapon","main","off"}
local labels={"previewClass","previewSpec","previewBag","previewBuff","previewWeapon","previewMain","previewOff"}
local enchantLabels={"previewNone","previewShadow","previewWizard","previewStone","previewPoison","elemental"}
local choices={class=classes,bag={"previewEmpty","previewFull"},buff={"previewNone","previewActive","previewExpiring"},
    weapon={"previewTwo","previewDual","previewSingle","previewNoWeapon"},main=enchantLabels,off=enchantLabels}

local function choiceLabels(key,s)
    if key~="spec" then return choices[key] end
    local result={}
    for i,tree in ipairs(trees[classes[s.class]]) do
        result[i]=tree==11347 and (i==2 and "previewCat" or "previewBear") or "tree"..tree
    end
    return result
end

-- These are input fixtures. The same engine evaluates stock, coverage and priorities in both modes.
local function sample(s)
    local class=classes[s.class]
    local p={class=class,tree=trees[class][s.spec],weapons=gear[s.weapon],
        buffEnd=s.ends,enchantEnd=s.enchantEnd,
        power=class=="DRUID" and (s.spec==2 and 3 or s.spec==3 and 1) or 0,
        options=setmetatable({roleMode=1,showMissing=true},{__index=ns.config})}
    p.stock=s.bag==1 and 0 or 2
    function p:itemCount(id,uses)
        if self.stock==0 then return 0 end
        return uses and ns.data.multiUse[id] and 8 or 2
    end
    local spells={17626,3593,19705}
    function p.auraAt(_,index)
        if s.buff==1 or GetTime()>=s.ends or not spells[index] then return end
        return {spellId=spells[index],auraInstanceID=index,duration=1800,expirationTime=s.ends,timeMod=1}
    end
    function p:enchantEntries(slot)
        local index=slot==16 and s.main or s.off
        local item=enchantItems[index]
        local left=s.enchantEnd-GetTime()
        if not self.weapons[slot] or not item or left<=0 then return {} end
        return {{hasEnchant=true,enchantID=ns.recommendations.enchants[item],timeLeft=left*1000,
            enchantType=index==5 and Enum.ItemEnchantType.Imbue or Enum.ItemEnchantType.Temporary,
            enchantIconID=C_Item.GetItemIconByID(item) or 134400}}
    end
    return p
end

-- The named FCC frame links installed hosts without writing to Blizzard APIs or saved variables.
local controller
local function host()
    return controller.addon or next(controller.hosts)
end
local function uiLocale()
    local owner=host()
    return owner and owner.locale() or ns.locale()
end
function ns.previewTitle()
    local s=controller.state
    local L=ns.locale()
    return L.previewTitle:format(L[classes[s.class]],L[choiceLabels("spec",s)[s.spec]])
end

local function refreshControls()
    local panel,s=controller.panel,controller.state
    if not panel or not s then return end
    local L=uiLocale()
    panel.language=L
    panel.title:SetText(host().previewTitle())
    panel.hint:SetText(L.previewHint)
    panel.close:SetText(L.previewEnd)
    for i,key in ipairs(fields) do
        panel.labels[i]:SetText(L[labels[i]])
        panel.buttons[i]:SetText(L[choiceLabels(key,s)[s[key]]].."  ▾")
    end
end
function ns.refreshPreviewLanguage()
    if controller and controller.state and controller.panel and controller.panel.language~=uiLocale() then
        controller.panel.menu:Hide()
        refreshControls()
    end
end
local function apply(owner)
    owner.preview=controller.state and owner.previewSample(controller.state) or nil
    owner.engine.resetInputs()
    controller.hosts[owner]()
end
local function distribute()
    for owner in pairs(controller.hosts) do apply(owner) end
    refreshControls()
end
local function clock()
    if controller.timer then controller.timer:Cancel(); controller.timer=nil end
    local s=controller.state
    if not s then return end
    local now=GetTime()
    local due=s.buff~=1 and s.ends>now and s.ends or nil
    if (s.main~=1 or s.off~=1) and s.enchantEnd>now then due=math.min(due or s.enchantEnd,s.enchantEnd) end
    if due then
        controller.timer=C_Timer.NewTimer(due-now,function()
            if controller.state~=s then return end
            controller.timer=nil
            for owner,queue in pairs(controller.hosts) do
                owner.engine.dirty.effects,owner.engine.dirty.enchant=true,true
                queue()
            end
            clock()
        end)
    end
end
function ns.selectPreview(key,index)
    local s=controller.state
    if not s then return end
    if InCombatLockdown() then print(uiLocale().previewCombat); return end
    local items=choiceLabels(key,s)
    if not items or not items[index] or s[key]==index then return end
    s[key]=index
    if key=="class" then s.spec=1 end
    if key=="buff" then s.ends=GetTime()+(index==3 and 10 or 1800) end
    if key=="weapon" or key=="main" or key=="off" then s.enchantEnd=GetTime()+1800 end
    distribute()
    clock()
end

local function button(parent,w,h)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetSize(w,h)
    return b
end
local function createPanel()
    local p=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    p:SetSize(356,314)
    p:SetPoint("RIGHT",UIParent,"RIGHT",-24,0)
    p:SetFrameStrata("DIALOG")
    p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    p:SetBackdropColor(.06,.06,.06,.96)
    p:EnableMouse(true)
    local function label(font,x,y)
        local text=p:CreateFontString(nil,"OVERLAY",font)
        text:SetPoint("TOPLEFT",p,"TOPLEFT",x,y)
        return text
    end
    p.title=label("GameFontNormalLarge",12,-14)
    p.hint=label("GameFontHighlightSmall",12,-40)
    p.buttons,p.labels={},{}
    local menu=CreateFrame("Frame",nil,p)
    menu:SetFrameLevel(p:GetFrameLevel()+20)
    menu:Hide()
    p.menu=menu
    local options={}
    for i=1,#classes do
        local entry=button(menu,201,24)
        entry:SetPoint("TOPLEFT",menu,"TOPLEFT",0,-(i-1)*24)
        entry:SetScript("OnClick",function()
            menu:Hide()
            ns.selectPreview(menu.field,i)
        end)
        options[i]=entry
    end
    for i,key in ipairs(fields) do
        local y=-62-(i-1)*29
        p.labels[i]=label("GameFontNormal",12,y-6)
        local b=button(p,201,24)
        p.buttons[i]=b
        b:SetPoint("TOPRIGHT",p,"TOPRIGHT",-12,y)
        b:SetScript("OnClick",function()
            if menu:IsShown() and menu.field==key then menu:Hide(); return end
            local items=choiceLabels(key,controller.state)
            menu.field=key
            menu:ClearAllPoints()
            menu:SetSize(201,24*#items)
            menu:SetPoint("TOPLEFT",b,"BOTTOMLEFT",0,0)
            for j,entry in ipairs(options) do
                entry:SetShown(items[j]~=nil)
                if items[j] then entry:SetText(uiLocale()[items[j]]) end
            end
            menu:Show()
        end)
    end
    p.close=button(p,180,26)
    p.close:SetPoint("BOTTOM",p,"BOTTOM",0,12)
    p.close:SetScript("OnClick",function() ns.closePreview() end)
    return p
end

function ns.openPreview()
    if InCombatLockdown() then print(uiLocale().previewCombat); return end
    if not controller.state then
        for owner in pairs(controller.hosts) do owner.disarmPreview() end
        controller.state={class=1,spec=1,bag=2,buff=1,weapon=1,main=1,off=1,ends=0,enchantEnd=0}
        distribute()
    end
    controller.panel=controller.panel or createPanel()
    refreshControls()
    controller.panel:Show()
end
function ns.closePreview()
    if not controller.state then return end
    if InCombatLockdown() then
        controller.pendingExit=true
        print(uiLocale().previewPending)
        return
    end
    controller.state,controller.pendingExit=nil,nil
    clock()
    controller.panel.menu:Hide()
    controller.panel:Hide()
    distribute()
end
ns.previewSample=sample

function ns.registerPreview(queue,isWA)
    controller=_G.FCCDeveloperPreviewController or CreateFrame("Frame","FCCDeveloperPreviewController")
    controller.hosts=controller.hosts or {}
    controller.hosts[ns]=queue
    if not isWA then controller.addon=ns end
    if controller.state then
        ns.disarmPreview()
        apply(ns)
    end
    controller:RegisterEvent("PLAYER_REGEN_ENABLED")
    controller:SetScript("OnEvent",function()
        if controller.pendingExit and not InCombatLockdown() then ns.closePreview() end
    end)
    if isWA and not controller.launcher then
        -- Standalone auras cannot register slash commands in the ForeverAuras sandbox.
        local page=CreateFrame("Frame")
        local b=button(page,240,26)
        b:SetPoint("TOPLEFT",page,"TOPLEFT",16,-16)
        page:SetScript("OnShow",function() b:SetText(uiLocale().preview) end)
        b:SetScript("OnClick",function()
            local owner=host()
            if owner then owner.openPreview() end
        end)
        local category=Settings.RegisterCanvasLayoutCategory(page,"FCC · "..ns.locale().preview)
        Settings.RegisterAddOnCategory(category)
        controller.launcher=page
    end
end
function ns.unregisterPreview()
    controller.hosts[ns]=nil
    if controller.addon==ns then controller.addon=nil end
    if not next(controller.hosts) then
        controller.state,controller.pendingExit=nil,nil
        clock()
        if controller.panel then controller.panel:Hide(); controller.panel.menu:Hide() end
        controller:UnregisterAllEvents()
    end
end
