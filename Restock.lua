-- Addon only. Never invoke a payment from an event, timer or queue advance.
local _,ns=...
local R={}
R.__index=R
ns.restock=R
local scalar,record=ns.engine.scalar,ns.engine.record
local active,hooked
local function number(v) return scalar(v,"number") end

local function hidden(id)
    local icons=ns.config.hiddenIcons or {}
    local enchant=ns.recommendations.enchants[id]
    local spell=ns.data.itemAura[id]
    return icons[id] or icons["16:"..id] or icons["17:"..id]
        or (spell and icons["spell:"..spell])
        or (enchant and (icons["enchant:16:"..enchant] or icons["enchant:17:"..enchant]))
end

local function fillDefault(row)
    if row.manual or not row.stack then return end
    row.qty=not row.hidden and row.have>0 and math.max(0,row.stack-row.have-row.paid) or 0
end

local function loadItem(row)
    local name,_,_,_,_,_,_,stack,_,texture=C_Item.GetItemInfo(row.id)
    name,stack=scalar(name,"string"),number(stack)
    if not name or not stack or stack<1 then return end
    row.name,row.stack,row.texture=name,stack,number(texture)
    fillDefault(row)
    return true
end

function R:scan()
    local free=0
    for _,r in pairs(self.byID) do r.have,r.partial,r.open=0,0,0 end
    for bag=0,NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
        local slots=number(C_Container.GetContainerNumSlots(bag))
        if not slots then return false end
        if slots>0 then
            local space,family=C_Container.GetContainerNumFreeSlots(bag)
            if not number(space) or not number(family) then return false end
            if family==0 then free=free+space end
            for slot=1,slots do
                local info=C_Container.GetContainerItemInfo(bag,slot)
                if not ns.engine.readable(info) then return false end
                if info then
                    local id=record(info) and number(info.itemID)
                    local n=id and number(info.stackCount)
                    if not n then return false end
                    local r=self.byID[id]
                    if r then
                        r.have=r.have+n
                        if scalar(info.isLocked,"boolean")==false then
                            r.partial,r.open=r.partial+n,r.open+1
                        end
                    end
                end
            end
        end
    end
    self.free=free
    return true
end

function R.new(redraw)
    local self=setmetatable({byID={},redraw=redraw,phase="edit",spent=0,bought=0},R)
    self:selectProfile(1)
    return self
end

function R:selectProfile(mode)
    if self.phase~="edit" then return end
    local data=ns.recommendations
    self.mode,self.message,self.rows=mode,nil,{}
    self.class,self.tree,self.role=ns.engine.shoppingPreset(mode)
    for _,r in pairs(self.byID) do r.selected=false end
    ns.engine.eachProfileItem(mode,function(id)
        local row=self.byID[id]
        if not row and (data.acquisition[id]=="trade" or data.auctionAlso[id]) then
            row={id=id,paid=0,hidden=hidden(id)}
            if row.hidden then row.qty=0 end
            self.byID[id]=row
        end
        if row and not row.selected then
            row.selected=true
            self.rows[#self.rows+1]=row
        end
    end)
    self.valid=self:scan()
    for _,r in ipairs(self.rows) do
        if not loadItem(r) and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(r.id) end
    end
    table.sort(self.rows,function(a,b)
        if (a.have>0)~=(b.have>0) then return a.have>0 end
        if (not a.name)~=(not b.name) then return not b.name end
        return (a.name or tostring(a.id))<(b.name or tostring(b.id))
    end)
end

-- Reserve space for items mailed in this session as well as all outstanding lines.
function R:capacity()
    if not self.valid then return nil,"bagError" end
    local needed,count=0,0
    for _,r in pairs(self.byID) do
        local qty=r.selected and r.qty or 0
        if r.selected and not r.stack and (r.have>0 or qty>0) and r.qty~=0 then return nil,"loading" end
        if qty>0 then count=count+1 end
        if qty+r.paid>0 then
            local room=math.max(0,r.stack*r.open-r.partial)
            needed=needed+math.ceil(math.max(0,qty+r.paid-room)/r.stack)
        end
    end
    return needed,needed>self.free and "full" or nil,count
end

local function remaining()
    local api=C_AuctionHouse.GetQuoteDurationRemaining
    if not api then return nil end
    local ok,value=pcall(api)
    return ok and number(value) or 0
end

function R:release()
    if self.owned then
        self.owned=false
        pcall(C_AuctionHouse.CancelCommoditiesPurchase)
    end
end

function R:set(phase,message)
    self.phase,self.message=phase,message
    self.redraw(self)
end

function R:stop(reason)
    if self.phase=="paying" then reason="uncertain" end
    self:release()
    if active==self then active=nil end
    self.current=nil
    self:set(reason=="uncertain" and "halt" or "edit",reason)
end

function R:fail(reason)
    self:release()
    self:set("retry",reason)
end

-- Prices are global to the auction house and contain no item ID. Relinquish
-- ownership on any competing action, without cancelling another buyer's quote.
local function watch()
    if hooked then return end
    for _,name in ipairs({"StartCommoditiesPurchase","CancelCommoditiesPurchase","ConfirmCommoditiesPurchase"}) do
        hooksecurefunc(C_AuctionHouse,name,function()
            local s=active
            if s and not s.calling and (s.owned or s.phase=="paying") then
                s.owned=false
                s:stop("conflict")
            end
        end)
    end
    hooked=true
end

function R:quote()
    if self.phase~="retry" and self.phase~="edit" then return end
    if InCombatLockdown() then return self:stop("stopped") end
    local r=self.queue[self.index]
    if not r then return self:stop("done") end
    self.current=r
    if (remaining() or 0)>0 then return self:set("retry","conflict") end
    self.valid=self:scan()
    local _,err=self:capacity()
    if err then return self:stop(err) end
    active=self
    self.owned=true
    self.deadline=GetTime()+10
    self:set("waiting","waiting")
    self.calling=true
    local ok=pcall(C_AuctionHouse.StartCommoditiesPurchase,r.id,r.qty)
    self.calling=false
    if not ok then self:fail("unavailable") end
end

function R:begin()
    if self.phase~="edit" then return end
    self.valid=self:scan()
    local _,err,count=self:capacity()
    if err or count==0 then return self:set("edit",err or "empty") end
    local a=C_AuctionHouse
    if (C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid("COMMODITY_PURCHASED"))
        or not (a and a.StartCommoditiesPurchase and a.ConfirmCommoditiesPurchase and
            a.CancelCommoditiesPurchase and hooksecurefunc and GetMoney) then
        return self:set("edit","unsupported")
    end
    watch()
    self.queue,self.index={},1
    for _,r in ipairs(self.rows) do
        if (r.qty or 0)>0 then self.queue[#self.queue+1]=r end
    end
    self.fast=ns.config.skipRestockConfirm==true
    self:quote()
end

function R:skip()
    if self.phase~="priced" and self.phase~="retry" then return end
    self:release()
    self.current.qty,self.current.manual=0,true
    self.index=self.index+1
    self.phase="retry"
    self:quote()
end

function R:tick()
    if self.phase=="priced" and (GetTime()>=self.deadline or (remaining() or 1)<=0) then
        self:fail("expired")
    elseif self.phase=="waiting" and GetTime()>=self.deadline then
        self:fail("unavailable")
    elseif self.phase=="paying" and GetTime()>=self.deadline then
        self:stop("uncertain")
    end
end

function R:buy(ticket)
    if self.phase~="priced" or not self.owned or ticket~=self.ticket then return end
    if InCombatLockdown() then return self:stop("stopped") end
    self.valid=self:scan()
    local _,err=self:capacity()
    if err then return self:stop(err) end
    if ticket.id~=self.current.id or ticket.qty~=self.current.qty then return self:fail("expired") end
    if (number(GetMoney()) or 0)<ticket.total then return self:fail("poor") end
    self:tick()
    if self.phase~="priced" then return end
    self.owned=false
    self.deadline=GetTime()+15
    self:set("paying","paying")
    self.calling=true
    local ok=pcall(C_AuctionHouse.ConfirmCommoditiesPurchase,ticket.id,ticket.qty)
    self.calling=false
    if not ok then self:stop("uncertain") end
end

function R:event(event,a,b)
    if event=="GET_ITEM_INFO_RECEIVED" then
        local row=self.byID[number(a)]
        if row and not row.stack and b and loadItem(row) then self.redraw(self) end
    elseif event=="BAG_UPDATE_DELAYED" then
        self.valid=self:scan()
        if self.valid and self.phase=="edit" then
            for _,row in ipairs(self.rows) do fillDefault(row) end
        end
        self.redraw(self)
    elseif event=="COMMODITY_PRICE_UPDATED" and self.owned then
        local total=number(b)
        if self.phase~="waiting" then return self:fail("expired") end
        if not total or total<=0 or total~=math.floor(total) then return self:fail("unavailable") end
        self.ticket={id=self.current.id,qty=self.current.qty,total=total}
        self.deadline=GetTime()+math.min(remaining() or 5,15)
        self:set("priced")
    elseif event=="COMMODITY_PRICE_UNAVAILABLE" and self.owned then
        self:fail("unavailable")
    elseif self.phase=="paying" then
        if event=="COMMODITY_PURCHASE_FAILED" then
            self:fail("failed")
        elseif event=="COMMODITY_PURCHASED" then
            local t=self.ticket
            if number(a)~=t.id or number(b)~=t.qty then return self:stop("uncertain") end
            self.spent,self.bought=self.spent+t.total,self.bought+1
            self.current.paid,self.current.qty,self.current.manual=self.current.paid+t.qty,0,true
            self.index=self.index+1
            -- StartCommoditiesPurchase itself requires a hardware event.
            self.current=self.queue[self.index]
            if self.current then self:set("retry","nextItem") else self:stop("done") end
        end
    end
end
