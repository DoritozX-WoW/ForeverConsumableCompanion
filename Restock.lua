-- Addon only. Never invoke a payment from an event, timer or queue advance.
local addon,ns=...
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

local function before(a,b)
    if a.flask~=b.flask then return a.flask end
    if (a.have>0)~=(b.have>0) then return a.have>0 end
    if (not a.name)~=(not b.name) then return not b.name end
    if a.name==b.name then return a.id<b.id end
    return a.name<b.name
end

local function loadItem(row)
    local name,_,_,_,_,_,_,stack,_,texture=C_Item.GetItemInfo(row.id)
    name,stack=scalar(name,"string"),number(stack)
    if not name or not stack or stack<1 then return end
    row.name,row.stack,row.texture=name,stack,number(texture)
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
            local aura=ns.data.auraIndex[ns.data.itemAura[id]]
            row={id=id,paid=0,qty=0,hidden=hidden(id),flask=aura~=nil and aura.group=="flask"}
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
    table.sort(self.rows,before)
end

-- Only edit quantities for the selected profile. Never search or place orders.
function R:topUp()
    if self.phase~="edit" then return end
    self.valid=self:scan()
    if not self.valid then return self:set("edit","bagError") end
    table.sort(self.rows,before)
    for _,r in ipairs(self.rows) do
        if r.have>0 and not r.flask and not r.hidden and not r.stack then
            return self:set("edit","loading")
        end
    end
    local any=false
    for _,r in ipairs(self.rows) do
        if r.have>0 and not r.flask and not r.hidden then
            r.qty=math.max(0,r.stack-r.have-r.paid)
            if r.qty>0 then any=true end
        end
    end
    self:set("edit",any and "filled" or "noTopUp")
end

-- Reserve space for items mailed in this session as well as all outstanding lines.
function R:capacity()
    if not self.valid then return nil,"bagError" end
    local needed,count=0,0
    for _,r in pairs(self.byID) do
        local qty=r.selected and r.qty or 0
        if not r.stack and qty>0 then return nil,"loading" end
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

-- Listing searches never reserve stock. Sum the cheapest available units,
-- excluding our own auctions, without assuming the order of the result rows.
local function estimateTotal(id,qty)
    local a=C_AuctionHouse
    local levels={}
    local n=number(a.GetNumCommoditySearchResults(id))
    if not n then return nil,"partial" end
    for i=1,n do
        local row=record(a.GetCommoditySearchResultInfo(id,i))
        if not row then return nil,"partial" end
        local price,units,own=number(row.unitPrice),number(row.quantity),number(row.numOwnerItems)
        if not own and scalar(row.containsOwnerItem,"boolean")==false then own=0 end
        if not price or price<=0 or not units or not own or own<0 or units<own then return nil,"partial" end
        if units>own then levels[#levels+1]={price=price,units=units-own} end
    end
    table.sort(levels,function(x,y) return x.price<y.price end)
    local total=0
    for _,level in ipairs(levels) do
        local take=math.min(qty,level.units)
        total,qty=total+take*level.price,qty-take
        if qty==0 then return total end
    end
end

function R:quote()
    if self.phase~="retry" and self.phase~="edit" then return end
    if InCombatLockdown() then return self:stop("stopped") end
    local r=self.queue[self.index]
    if not r then return self:stop("done") end
    self.current,self.estimate,self.ticket=r,nil,nil
    self.more=false
    local a=C_AuctionHouse
    if r.stack==1 then return self:set("manual","single") end
    if a.IsThrottledMessageSystemReady and not a.IsThrottledMessageSystemReady() then
        return self:set("retry","busy")
    end
    self.deadline=GetTime()+10
    self:set("searching","searching")
    local key=a.MakeItemKey(r.id,0,0,0)
    local ok=pcall(a.SendSearchQuery,key,{},true)
    if not ok then self:set("retry","searchError") end
end

function R:searchResult()
    local r=self.current
    local total,err=estimateTotal(r.id,r.qty)
    if err then return self:set("retry",err) end
    if not total then
        local a=C_AuctionHouse
        if a.HasFullCommoditySearchResults and not a.HasFullCommoditySearchResults(r.id) then
            if not self.more and a.RequestMoreCommoditySearchResults then
                self.more=true
                if pcall(a.RequestMoreCommoditySearchResults,r.id) then return end
            end
            return self:set("retry","partial")
        end
        return self:set("retry","notEnough")
    end
    self.estimate={id=r.id,qty=r.qty,total=total}
    self:set("estimate")
end

-- Only a separate click on the visible lock button can request a firm quote.
function R:lock(estimate)
    if self.phase~="estimate" or not estimate or self.estimate~=estimate then return end
    if InCombatLockdown() then return self:stop("stopped") end
    local r=self.current
    if estimate.id~=r.id or estimate.qty~=r.qty then return self:set("retry","expired") end
    local a=C_AuctionHouse
    if not (a.StartCommoditiesPurchase and a.ConfirmCommoditiesPurchase and
            a.CancelCommoditiesPurchase and hooksecurefunc and GetMoney) then
        return self:set("manual","blocked")
    end
    if (remaining() or 0)>0 then return self:set("retry","conflict") end
    self.valid=self:scan()
    local _,err=self:capacity()
    if err then return self:stop(err) end
    watch()
    active=self
    self.owned=true
    self.deadline=GetTime()+10
    self.phase,self.message="waiting","waiting"
    self.calling=true
    C_AuctionHouse.StartCommoditiesPurchase(r.id,r.qty)
    self.calling=false
    if self.phase=="waiting" then self.redraw(self) end
end

function R:begin()
    if self.phase~="edit" then return end
    self.valid=self:scan()
    local _,err,count=self:capacity()
    if err or count==0 then return self:set("edit",err or "empty") end
    local a=C_AuctionHouse
    if not (a and a.MakeItemKey and a.SendSearchQuery and a.GetNumCommoditySearchResults
            and a.GetCommoditySearchResultInfo) then
        return self:set("edit","unsupported")
    end
    self.queue,self.index={},1
    for _,r in ipairs(self.rows) do
        if (r.qty or 0)>0 then self.queue[#self.queue+1]=r end
    end
    self.fast=ns.config.skipRestockConfirm==true
    self:quote()
end

function R:skip()
    if self.phase~="priced" and self.phase~="retry" and self.phase~="estimate" and self.phase~="manual" then return end
    self:release()
    self.current.qty=0
    self.index=self.index+1
    self.phase="retry"
    self:quote()
end

function R:tick()
    if self.phase=="priced" and (GetTime()>=self.deadline or (remaining() or 1)<=0) then
        self:fail("expired")
    elseif self.phase=="searching" and GetTime()>=self.deadline then
        self:fail("searchError")
    elseif self.phase=="waiting" and GetTime()>=self.deadline then
        self:fail("lockTimeout")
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
    self.phase,self.message="paying","paying"
    self.calling=true
    C_AuctionHouse.ConfirmCommoditiesPurchase(ticket.id,ticket.qty)
    self.calling=false
    if self.phase=="paying" then self.redraw(self) end
end

function R:event(event,a,b)
    if event=="GET_ITEM_INFO_RECEIVED" then
        local row=self.byID[number(a)]
        if row and not row.stack and b and loadItem(row) then
            if self.message=="loading" then self.message=nil end
            self.redraw(self)
        end
    elseif event=="BAG_UPDATE_DELAYED" then
        self.valid=self:scan()
        if self.valid then table.sort(self.rows,before) end
        self.redraw(self)
    elseif (event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN") and scalar(a,"string")==addon then
        if self.phase=="searching" then
            self:set("manual","searchBlocked")
        elseif self.phase=="waiting" then
            self.owned=false
            self:set("manual","blocked")
        elseif self.phase=="paying" then
            self:stop("uncertain")
        end
    elseif (event=="COMMODITY_SEARCH_RESULTS_UPDATED" or event=="COMMODITY_SEARCH_RESULTS_ADDED")
        and self.phase=="searching" and number(a)==self.current.id then
        self:searchResult()
    elseif event=="ITEM_SEARCH_RESULTS_UPDATED" and self.phase=="searching" and record(a) and number(a.itemID)==self.current.id then
        self:set("manual","single")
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
        elseif event=="COMMODITY_PURCHASED" or event=="COMMODITY_PURCHASE_SUCCEEDED" then
            local t=self.ticket
            if event=="COMMODITY_PURCHASED" and (number(a)~=t.id or number(b)~=t.qty) then
                return self:stop("uncertain")
            end
            self.spent,self.bought=self.spent+t.total,self.bought+1
            self.current.paid,self.current.qty=self.current.paid+t.qty,0
            self.index=self.index+1
            self.phase="retry"
            self:quote()
        end
    end
end
