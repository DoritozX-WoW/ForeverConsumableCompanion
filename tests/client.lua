dofile("tests/mock.lua")
LibStub, LibDBIconTooltip, LibDBIcon10_ForeverConsumableCompanion = nil, nil, nil
strmatch = string.match
securecallfunction = function(fn,...) return fn(...) end

local frames, callbacks, alarms, lines = {}, {}, {}, {}
function RegisterStateDriver(frame,key,rule)
    assert(not world.combat and key=="visibility")
    assert(rule=="[combat] hide; show" or rule=="[nocombat] show; [group:raid] show; hide")
    frame.driver=rule
end
function UnregisterStateDriver(frame,key)
    assert(not world.combat and key=="visibility")
    frame.driver=nil
end
local function widget(parent)
    local w={parent=parent, scripts={}, events={}, attributes={}, level=2, shown=true, children={}, strings={}}
    for name in ("SetSize SetWidth SetAllPoints SetDrawEdge SetHideCountdownNumbers SetVertexColor SetAtlas SetBlendMode SetMovable SetColorTexture SetFrameStrata SetIgnoreParentAlpha RegisterForDrag SetScrollChild SetMinMaxValues SetValueStep SetObeyStepOnDrag SetChecked SetScale SetTextColor RegisterForClicks SetClipsChildren SetJustifyH"):gmatch("%S+") do
        w[name]=function() end
    end
    function w:EnableMouse(enabled) self.mouseEnabled=enabled end
    function w:SetClampedToScreen(enabled) self.clamped=enabled end
    function w:SetClampRectInsets(...) self.insets={...} end
    function w:SetWidth(width) self.width=width end
    function w:GetWidth() return self.width end
    function w:GetHeight() return self.height end
    function w:GetScript(name) return self.scripts[name] end
    function w:SetParent(owner) self.parent=owner end
    function w:GetName() return self.name end
    function w:GetVertexColor() return 1,1,1 end
    function w:CreateAnimationGroup() return widget(self) end
    function w:CreateAnimation() return widget(self) end
    for name in ("SetBackdrop SetBackdropColor SetFrameStrata SetFixedFrameStrata SetFixedFrameLevel SetTexCoord SetOrder SetDuration SetFromAlpha SetToAlpha SetStartDelay SetToFinalAlpha LockHighlight UnlockHighlight"):gmatch("%S+") do
        w[name]=function() end
    end
    function w:GetCenter() return self.cx,self.cy end
    function w:GetEffectiveScale() return self.scale or 1 end
    function w:SetHighlightTexture(id) self.highlight=id end
    function w:RegisterForClicks(...) self.clicks={...} end
    function w:RegisterForDrag(mouse) self.dragButton=mouse end
    function w:SetHeight(height) self.height=height end
    function w:SetSize(width,height) self.width,self.height=width,height end
    function w:SetScale(scale) self.scale=scale end
    function w:SetMaxLines(n) self.maxLines=n end
    function w:SetWordWrap(v) self.wrap=v end
    function w:GetStringWidth() return #(self.text or "")*5 end
    function w:GetStringHeight()
        local _,breaks=self.text:gsub("\n","")
        return (breaks+1)*16
    end
    function w:SetChecked(v) self.checked=v end
    function w:GetChecked() return self.checked end
    function w:HookScript(name,fn)
        local previous=self.scripts[name]
        self.scripts[name]=function(...)
            if previous then previous(...) end
            fn(...)
        end
    end
    function w:SetPoint(...) assert(not (self.protected and world.combat)); self.point={...} end
    function w:ClearAllPoints() self.point=nil end
    function w:SetShown(v)
        assert(not (self.protected and world.combat))
        if self.shown==v then return end
        self.shown=v
        local fn=self.scripts[v and "OnShow" or "OnHide"]
        if fn then fn(self) end
    end
    function w:IsShown() return self.shown end
    function w:IsMouseOver() return self.mouseOver==true end
    function w:Show() self:SetShown(true) end
    function w:Hide() self:SetShown(false) end
    function w:SetScript(name,fn) self.scripts[name]=fn end
    function w:GetParent() return self.parent end
    function w:GetFrameLevel() return self.level end
    function w:SetFrameLevel(n) self.level=n end
    function w:RegisterEvent(name) self.events[name]=true end
    function w:RegisterUnitEvent(name,unit) self.events[name]=unit end
    function w:UnregisterEvent(name) self.events[name]=nil end
    function w:IsProtected() return self.protected==true end
    function w:SetAttribute(k,v)
        assert(not world.combat or v==nil)
        self.attributes[k]=v
    end
    function w:GetAttribute(k) return self.attributes[k] end
    function w:CreateTexture() return widget(self) end
    function w:CreateFontString(_,layer,font)
        local child=widget(self)
        child.layer,child.font,child.kind=layer,font,"FontString"
        self.strings[#self.strings+1]=child
        return child
    end
    function w:GetRegions() return unpack(self.strings) end
    function w:IsObjectType(kind) return self.kind==kind end
    function w:SetText(t) self.text=t end
    function w:SetEnabled(v) self.enabled=v end
    function w:SetAutoFocus(v) self.autoFocus=v end
    function w:SetNumeric(v) self.numeric=v end
    function w:SetMaxLetters(v) self.maxLetters=v end
    function w:GetText() return self.text or "" end
    function w:GetNumber() return tonumber(self.text) or 0 end
    function w:ClearFocus() self.focused=false end
    function w:HasFocus() return self.focused end
    function w:EnableMouseWheel(v) self.wheel=v end
    function w:SetValue(v)
        if self.value==v then return end
        self.value=v
        if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end
    end
    function w:SetAlpha(v) self.alpha=v end
    function w:SetTexture(id) self.texture=id end
    function w:SetDesaturated(v) self.gray=v end
    function w:SetCooldown(start,duration) self.start,self.duration=start,duration end
    function w:Clear() self.start,self.duration=nil,nil end
    return w
end
UIParent=widget()
Minimap=widget(UIParent)
Minimap:SetSize(180,180)
Minimap.cx,Minimap.cy=500,400
function GetCursorPosition() return world.cursorX,world.cursorY end
function CreateFrame(kind,name,parent,template)
    local f=widget(parent)
    if name then assert(not _G[name]); _G[name]=f end
    if parent then parent.children[#parent.children+1]=f end
    f.kind,f.template,f.name=kind,template,name
    if template=="OptionsSliderTemplate" then
        f.Low=f:CreateFontString(nil,"ARTWORK","GameFontHighlightSmall")
        f.High=f:CreateFontString(nil,"ARTWORK","GameFontHighlightSmall")
        f.Low:SetText("Low")
        f.High:SetText("High")
    end
    if template=="SecureActionButtonTemplate" then
        assert(not world.combat)
        f.protected,parent.protected=true,true
    end
    frames[#frames+1]=f
    if kind=="Cooldown" then parent.cooldown=f end
    return f
end
SlashCmdList={}
Settings={
    RegisterCanvasLayoutCategory=function(panel) world.panel=panel; return {GetID=function()return 9 end} end,
    RegisterAddOnCategory=function()end,
    OpenToCategory=function(id)
        assert(not world.combat)
        world.opened=id
        world.openCount=(world.openCount or 0)+1
    end,
}
C_Timer={
    After=function(seconds,fn) assert(seconds==0);callbacks[#callbacks+1]=fn end,
    NewTimer=function(seconds,fn)
        local t={time=world.now+seconds, fn=fn, Cancel=function(self) self.cancelled=true end}
        alarms[#alarms+1]=t
        return t
    end,
}
Enum={WeaponSlot={MainHand=0,OffHand=1},ItemEnchantType={Temporary=2,Imbue=3}}
function C_Item.GetWeaponEnchantInfo(slot) return world.enchant[slot] or {} end
function GetInventoryItemTexture(_,slot) return slot end
GameTooltip = {queries=0, repaints=0, colors={}}
function GameTooltip:SetOwner(owner) self.owner=owner end
function GameTooltip:IsOwned(owner) return self.owner==owner end
function GameTooltip:ClearHandlerInfo() self.nativeInfo={} end
function GameTooltip:ClearLines() lines={}; self.colors={}; self.repaints=self.repaints+1 end
function GameTooltip:SetText(text) self:ClearLines(); self:AddLine(text) end
function GameTooltip:AddLine(text,r,g,b)
    lines[#lines+1]=text
    self.colors[#lines]={r,g,b}
end
function GameTooltip:Show() end
function GameTooltip:Hide() self.owner=nil; self:ClearHandlerInfo() end
function C_Item.GetItemQualityColor(quality) assert(quality==1); return .4,.7,1 end
function GameTooltip:ProcessInfo(info)
    assert(info.getterName=="GetItemByID" and info.append)
    self.queries=self.queries+1
    local id=info.getterArgs[1]
    if world.tooltipUnavailable==id then return false end
    self.nativeInfo[#self.nativeInfo+1]=info
    self:AddLine("Native name "..id,.4,.7,1)
    self:AddLine("Native effect, stats, duration and restrictions "..id)
    return true
end
local function fire(event,...)
    for _,f in ipairs(frames) do
        if f.driver then
            f.shown=not world.combat or (f.driver~="[combat] hide; show" and IsInRaid())
        end
        if f.events[event]==true or (f.events[event] and f.events[event]==(...)) then
            if f.scripts.OnEvent then f.scripts.OnEvent(f,event,...) end
        end
    end
end
local function drain()
    while #callbacks>0 do table.remove(callbacks,1)() end
end
local function alarm()
    local nextAlarm
    for _,t in ipairs(alarms) do
        if not t.cancelled and not t.fired then
            assert(not nextAlarm,"重复的到期计时器")
            nextAlarm=t
        end
    end
    return nextAlarm
end
local function advance()
    local t=assert(alarm())
    world.now,t.fired=t.time,true
    t.fn()
    drain()
end

return {frames=frames, fire=fire, drain=drain, alarm=alarm, advance=advance, callbacks=callbacks, lines=function()return lines end}
