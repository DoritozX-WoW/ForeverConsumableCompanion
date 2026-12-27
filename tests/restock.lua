local ns,client=...
local cfg=ns.config
local fire=client.fire
cfg.language=2
cfg.roleMode=1
cfg.crossWeaponOptions=true
world.class,world.tree,world.slots,world.shadow="PRIEST",11622,{[16]=7},false
fire("PLAYER_ENTERING_WORLD")
client.drain()
ns.refreshSettings()
local function click(b)
    assert(b.shown and b.enabled~=false,b.text)
    if b.scripts.OnMouseDown then b.scripts.OnMouseDown(b,"LeftButton") end
    b.scripts.OnClick(b,"LeftButton")
end
local toggle
for _,f in ipairs(client.frames) do
    for _,str in ipairs(f.strings) do
        if str.text==ns.zhCN.option_skipRestockConfirm then toggle=str.point[2] end
    end
end
assert(toggle and not cfg.skipRestockConfirm)
StaticPopupDialogs={}
local popup
function StaticPopup_Show(k) popup=StaticPopupDialogs[k] end
toggle:SetChecked(true)
click(toggle)
assert(popup.text:find("扣款") or popup.text:find("付款"))
assert(not cfg.skipRestockConfirm and not toggle.checked)
popup.OnAccept()
assert(cfg.skipRestockConfirm and toggle.checked)
toggle:SetChecked(false)
click(toggle)
assert(not cfg.skipRestockConfirm)

local free,coins,seconds,orders,quotes,cancels=2,100000,0,0,0,0
local A,B,oil,stone=13444,13446,20747,18262
local bag={A,B,oil,stone}
local counts={}
local cold={}
C_Item.GetItemInfo=function(id)
    if not cold[id] then return "ID"..id,"",1,1,1,"","",id==oil and 1 or 5,"",id end
end
C_Item.RequestLoadItemDataByID=function() end
C_Container={
    GetContainerNumSlots=function(i) return i==0 and #bag+free or 3 end,
    GetContainerNumFreeSlots=function(i) if i==0 then return free,0 end return 3,32 end,
    GetContainerItemInfo=function(i,j)
        if i==0 and bag[j] then return {itemID=bag[j],stackCount=counts[j] or 2,isLocked=false} end
    end,
}
function GetMoney() return coins end
function hooksecurefunc(t,k,fn)
    local original=t[k]
    t[k]=function(...) original(...);fn(...) end
end
local last,searchID,listings
local function listed(n,price,own)
    return {quantity=n,unitPrice=price,numOwnerItems=own or 0}
end
listings={listed(6,200),listed(3,100,1)}
C_AuctionHouse={
    MakeItemKey=function(id) return {itemID=id} end,
    SendSearchQuery=function(key) searchID=key.itemID end,
    GetNumCommoditySearchResults=function(id) assert(id==searchID);return #listings end,
    GetCommoditySearchResultInfo=function(id,i) assert(id==searchID);return listings[i] end,
    StartCommoditiesPurchase=function(id,n) last={id,n};quotes=quotes+1 end,
    CancelCommoditiesPurchase=function() seconds=0;cancels=cancels+1 end,
    ConfirmCommoditiesPurchase=function(id,n)
        assert(id==last[1] and n==last[2] and seconds>0)
        orders=orders+1
        seconds=0
    end,
    GetQuoteDurationRemaining=function() return seconds end,
}
cfg.hiddenIcons={[B]=true,["16:"..oil]=true,["enchant:17:2506"]=true}
cold[B]=true
local s=ns.restock.new(function() end)
local function checkOrder(rows)
    local rank=0
    for i,r in ipairs(rows) do
        local nextRank=r.flask and 1 or r.have>0 and 2 or 3
        assert(nextRank>=rank and (not r.flask or i<=9))
        rank=nextRank
    end
end
checkOrder(s.rows)
assert(s.byID[20747] and s.byID[20750], "Restock should list Lesser Mana Oil and Wizard Oil")
assert(not s.byID[20748] and not s.byID[20749], "Brilliant oils are not available for restocking")
assert(not s.byID[20744] and not s.byID[20745] and not s.byID[20746])
assert(s.rows[1].id==13512 and s.rows[1].flask and not s.rows[2].flask and not s.byID[274274])
assert(not s.byID[118] and not s.byID[13443] and not s.byID[250932] and not s.byID[9155])
assert(s.byID[13454] and s.byID[13444] and s.byID[13446] and s.byID[250937])
for _,r in ipairs(s.rows) do assert(r.qty==0) end
s:topUp()
assert(not searchID and orders==0 and quotes==0)
assert(s.byID[A].qty==3 and s.byID[B].qty==0 and s.byID[oil].qty==0 and s.byID[stone].qty==0)
assert(s:capacity()==0 and s.byID[9264] and not s.byID[277501])
counts[1]=5
s:event("BAG_UPDATE_DELAYED")
s:topUp()
assert(s.byID[A].qty==0)
bag[5]=A
s:event("BAG_UPDATE_DELAYED")
s:topUp()
assert(s.byID[A].have==7 and s.byID[A].qty==0)
counts[1],bag[5]=nil,nil
s:event("BAG_UPDATE_DELAYED")
assert(s.byID[A].qty==0)
s:topUp()
assert(s.byID[A].qty==3)
assert(s.byID[13512].qty==0 and not s.byID[18284] and s.byID[20520])
bag[5],bag[6],counts[5],counts[6]=13512,274274,1,1
s:event("BAG_UPDATE_DELAYED")
checkOrder(s.rows)
s:topUp()
assert(s.byID[13512].qty==0 and not s.byID[274274])
s.byID[13512].qty=4
s:topUp()
assert(s.byID[13512].qty==4 and not s.byID[274274])
s.byID[13512].qty=0
cfg.hiddenIcons[13512]=true
local hiddenFlask=ns.restock.new(function() end)
assert(hiddenFlask.byID[13512].qty==0)
cfg.hiddenIcons[13512]=nil
counts[5],counts[6]=2,3
s:event("BAG_UPDATE_DELAYED")
assert(s.byID[13512].qty==0 and not s.byID[274274])
bag[5],bag[6],counts[5],counts[6]=nil,nil,nil,nil
s:event("BAG_UPDATE_DELAYED")
assert(s.byID[13512].qty==0 and not s.byID[274274])
cold[B]=nil
s:event("GET_ITEM_INFO_RECEIVED",B,true)
assert(s.byID[B].qty==0 and s.byID[B].stack==5)
s.byID[B].qty=3
assert(s:capacity()==0)
s.byID[A].qty=5
assert(s:capacity()==1 and s.free==2)
s.byID[B].qty=9
s:begin()
assert(s.message=="full" and quotes==0)
s.byID[B].qty=4
assert(s:capacity()==2)
local function request()
    s:event("COMMODITY_SEARCH_RESULTS_UPDATED",searchID)
    assert(s.phase=="estimate")
    s:requestPurchase(s.estimate)
    assert(s.phase=="waiting")
    seconds=8
end
local function price()
    request()
    s:event("COMMODITY_PRICE_UPDATED",math.floor(901/s.current.qty),901)
    assert(s.phase=="priced")
    return s.ticket
end
s:begin()
assert(s.phase=="searching" and searchID==A and quotes==0)
s:event("COMMODITY_PRICE_UPDATED",100,500)
assert(s.phase=="searching" and orders==0)
local previous=listings
listings={listed(5,100,1)}
s:event("COMMODITY_SEARCH_RESULTS_UPDATED",A)
assert(s.message=="notEnough" and quotes==0)
s:quote()
s:event("ADDON_ACTION_BLOCKED","ForeverConsumableCompanion","UNKNOWN()")
assert(s.phase=="manual" and s.message=="searchBlocked" and quotes==0)
s:stop("stopped")
s:begin()
world.now=world.now+11
s:tick()
assert(s.message=="searchError" and cancels==0 and quotes==0)
listings=previous
s:quote()
s:event("COMMODITY_SEARCH_RESULTS_UPDATED",B)
assert(s.phase=="searching" and quotes==0)
s:event("COMMODITY_SEARCH_RESULTS_UPDATED",A)
assert(s.phase=="estimate" and s.estimate.total==800 and quotes==0 and orders==0)
s:requestPurchase(s.estimate)
assert(s.phase=="waiting" and last[1]==A and last[2]==5)
s:event("ADDON_ACTION_BLOCKED","OtherAddon","UNKNOWN()")
assert(s.phase=="waiting")
s:event("ADDON_ACTION_BLOCKED","ForeverConsumableCompanion","UNKNOWN()")
assert(s.phase=="manual" and s.message=="blocked" and orders==0 and cancels==0)
s:stop("stopped")
s:begin()
request()
world.now=world.now+11
s:event("COMMODITY_PRICE_UPDATED",100,500)
assert(s.message=="expired" and orders==0)
s:quote()
request()
s:event("COMMODITY_PRICE_UPDATED",999,500)
assert(s.message=="unavailable" and orders==0)
s:quote()
request()
s:stop("stopped")
s:event("COMMODITY_PRICE_UPDATED",100,500)
assert(orders==0 and s.phase=="edit")
s:begin()
local stale=price()
seconds=0
s:buy(stale)
assert(orders==0 and s.message=="expired")
s:quote()
local t=price()
s:buy(stale)
assert(orders==0)
coins=500
s:buy(t)
assert(orders==0 and s.message=="poor")
coins=1000
s:quote()
t=price()
s:event("COMMODITY_PRICE_UPDATED",120,600)
s:buy(t)
assert(orders==0 and s.message=="expired")
s:quote()
t=price()
free=1
s:buy(t)
assert(orders==0 and s.message=="full")
free=2
s:begin()
t=price()
local old=cancels
C_AuctionHouse.StartCommoditiesPurchase(13512,20)
s:buy(t)
assert(orders==0 and s.message=="conflict" and cancels==old)
seconds=0
s:begin()
t=price()
s:buy(t)
s:buy(t)
assert(orders==1 and s.phase=="paying")
s:event("COMMODITY_PURCHASE_SUCCEEDED")
assert(s.phase=="searching" and searchID==B and s.bought==1)
s:event("COMMODITY_PURCHASED",A,5)
client.drain()
assert(s.phase=="searching" and last[1]==A and searchID==B)
s:event("COMMODITY_SEARCH_RESULTS_UPDATED",B)
s:requestPurchase(s.estimate)
assert(s.bought==1 and s.spent==901 and s:capacity()==2 and last[1]==B)
s:event("COMMODITY_PRICE_UNAVAILABLE")
assert(s.phase=="retry")
s:skip()
assert(orders==1 and s.message=="done" and s:capacity()==1)
s.byID[A].qty=1
s:begin()
s:buy(price())
s:event("COMMODITY_PURCHASED",B,1)
s:begin()
assert(s.phase=="halt" and orders==2)

-- Drive the actual launcher, quantity field, inline purchase and modal buttons.
AuctionHouseFrame=CreateFrame("Frame",nil,UIParent)
fire("AUCTION_HOUSE_SHOW")
local launcher=UIParent.children[#UIParent.children]
assert(launcher.text=="FCC 自动补货")
assert(launcher.point[1]=="BOTTOMLEFT" and launcher.point[2]==AuctionHouseFrame and launcher.point[3]=="TOPLEFT")
launcher.StartMoving=function(self) self.dragging=true end
launcher.StopMovingOrSizing=function(self) self.dragging=false end
UIParent.cx,UIParent.cy=600,400
launcher.cx,launcher.cy=475,670
launcher.scripts.OnDragStart(launcher)
assert(launcher.dragging)
launcher.scripts.OnDragStop(launcher)
assert(not launcher.dragging and cfg.restockX==-125 and cfg.restockY==270)
fire("AUCTION_HOUSE_CLOSED")
fire("AUCTION_HOUSE_SHOW")
assert(launcher.point[2]==UIParent and launcher.point[4]==-125 and launcher.point[5]==270)
launcher.scripts.OnMouseDown(launcher,"RightButton")
launcher.scripts.OnClick(launcher,"RightButton")
assert(not cfg.restockX and not cfg.restockY and launcher.point[3]=="TOPLEFT")
click(launcher)
local w=UIParent.children[#UIParent.children]
local function lineFor(id)
    for _,line in ipairs(w.lines) do if line.row and line.row.id==id then return line end end
    error("Expected on first page: "..id)
end
local first,second=lineFor(A),lineFor(B)
assert(w.lines[1].row.flask and lineFor(13512) and not w.lines[2].row.flask)
assert(second.edit.text=="0" and second.name.text:find("已隐藏"))
assert(first.edit.text=="0" and not w.start.enabled and not w.clear.enabled)
local flask=lineFor(13512).edit
flask:SetText("2")
flask.scripts.OnTextChanged(flask,true)
local beforeSearch=searchID
click(w.topUp)
assert(searchID==beforeSearch and first.edit.text=="3" and second.edit.text=="0" and flask.text=="2")
local edited=second.edit
edited:SetText("1")
edited.scripts.OnTextChanged(edited,true)
click(first.zero)
assert(first.edit.text=="0" and second.row.qty==1)
fire("BAG_UPDATE_DELAYED")
assert(first.row.qty==0 and second.row.qty==1)
w.search:SetText(tostring(A))
w.search.scripts.OnTextChanged(w.search,true)
click(w.clear)
w.search:SetText("")
w.search.scripts.OnTextChanged(w.search,true)
assert(second.row.qty==0 and flask.text=="0" and not w.start.enabled)
local e=second.edit
e:SetText("2")
e.scripts.OnTextChanged(e,true)
click(w.start)
local d,m=w.order.dialog,w.order.main
local function clickBuy()
    local before=quotes
    fire("COMMODITY_SEARCH_RESULTS_UPDATED",searchID)
    local card=cfg.skipRestockConfirm and m or d
    assert(card.shown and card.accept.text=="购买" and quotes==before)
    click(card.accept)
    assert(quotes==before+1)
end
clickBuy()
assert(last[1]==B and last[2]==2)
seconds=10
fire("COMMODITY_PRICE_UPDATED",10001,20003)
assert(d.shown and not m.shown and d.price.text:find("2金 0银 3铜"))
click(d.cancel)
assert(w.list.shown and orders==2 and seconds==0)
click(w.start)
clickBuy()
seconds=10
fire("COMMODITY_PRICE_UPDATED",110,220)
assert(orders==2 and d.accept.text=="确认新价")
click(d.skip)
assert(w.list.shown and orders==2)
e:SetText("2")
e.scripts.OnTextChanged(e,true)
click(w.start)
clickBuy()
seconds=10
fire("COMMODITY_PRICE_UPDATED",90,180)
assert(orders==3 and not d.shown)
fire("COMMODITY_PRICE_UPDATED",90,180)
assert(orders==3)
fire("COMMODITY_PURCHASE_SUCCEEDED")
assert(w.list.shown and second.row.qty==0)
click(w.close)
cfg.skipRestockConfirm=true
click(launcher)
assert(not w.start.enabled)
click(w.topUp)
click(w.start)
clickBuy()
seconds=10
fire("COMMODITY_PRICE_UPDATED",166,500)
assert(d.shown and d.note.text:find("涨价") and orders==3)
click(d.cancel)
click(w.start)
clickBuy()
seconds=10
fire("COMMODITY_PRICE_UPDATED",133,400)
assert(m.shown and not d.shown and orders==4)
fire("COMMODITY_PURCHASE_FAILED")
click(m.cancel)
click(w.start)
clickBuy()
seconds=10
fire("AUCTION_HOUSE_CLOSED")
fire("COMMODITY_PRICE_UPDATED",100,300)
assert(not w.shown and not launcher.shown and seconds==0 and orders==4)
fire("AUCTION_HOUSE_SHOW")
click(launcher)
local panel=w.cap
local function typeCap(text)
    panel.edit:SetText(text)
    panel.edit.scripts.OnTextChanged(panel.edit,true)
end
assert(cfg.restockCapCopper==500000 and panel.value.text=="50 金")
assert(panel.point[1]=="TOPRIGHT" and panel.point[2]==w)
click(w.topUp)
for _,bad in ipairs({"","-2","1e4","0.12345","1,000","123456789"}) do
    typeCap(bad)
    assert(not w.start.enabled and not panel.apply.enabled)
    panel.edit.scripts.OnEnterPressed(panel.edit)
    assert(cfg.restockCapCopper==500000)
end
panel.edit.scripts.OnEscapePressed(panel.edit)
assert(w.start.enabled and panel.edit.text=="50")
typeCap("12.3456")
assert(panel.apply.enabled and not w.start.enabled)
click(panel.apply)
assert(cfg.restockCapCopper==123456 and panel.value.text=="12.3456 金")
click(w.close)
click(launcher)
assert(panel.edit.text=="12.3456" and panel.value.text=="12.3456 金")
typeCap("0")
panel.edit.scripts.OnEnterPressed(panel.edit)
assert(cfg.restockCapCopper==0 and panel.help.text:find("暂停"))
local initialQuotes=quotes
local function twoUnits()
    local entry=lineFor(A).edit
    entry:SetText("2")
    entry.scripts.OnTextChanged(entry,true)
end
coins=10000000
twoUnits()
click(w.start)
fire("COMMODITY_SEARCH_RESULTS_UPDATED",A)
assert(m.price.text:find("拦截") and orders==4 and quotes==initialQuotes)
click(panel.reset)
assert(cfg.restockCapCopper==500000 and m.accept.text=="重新询价" and orders==4)
-- Per-unit prices below the cap can still exceed the total by one copper.
listings={listed(1,250000),listed(1,250001)}
click(m.accept)
fire("COMMODITY_SEARCH_RESULTS_UPDATED",A)
assert(m.price.text:find("50金 0银 1铜") and m.accept.text=="重新询价" and quotes==initialQuotes)
listings={listed(2,250000)}
click(m.accept)
clickBuy()
assert(not panel.edit.enabled and not panel.reset.enabled)
seconds=10
fire("COMMODITY_PRICE_UPDATED",250000,500001)
assert(orders==4 and seconds==0 and m.price.text:find("拦截") and not d.shown)
typeCap("51")
click(panel.apply)
assert(orders==4 and m.accept.text=="重新询价")
click(m.accept)
clickBuy()
seconds=10
fire("COMMODITY_PRICE_UPDATED",250000,500001)
assert(d.shown and d.accept.text=="确认新价")
click(panel.reset)
assert(not d.shown and seconds==0 and orders==4)
click(m.accept)
clickBuy()
seconds=10
fire("COMMODITY_PRICE_UPDATED",250000,500000)
assert(orders==5 and not panel.edit.enabled)
fire("COMMODITY_PURCHASE_SUCCEEDED")
assert(w.list.shown and panel.edit.enabled)
click(w.close)
-- The final payment gate must recheck the cap even for an outstanding ticket.
local guarded=ns.restock.new(function() end)
guarded.byID[A].qty=2
guarded:begin()
guarded:event("COMMODITY_SEARCH_RESULTS_UPDATED",A)
cfg.restockCapCopper=499999
guarded:requestPurchase(guarded.estimate)
assert(guarded.message=="overCap" and orders==5)
guarded:setCap(510000)
guarded:quote()
guarded:event("COMMODITY_SEARCH_RESULTS_UPDATED",A)
guarded:requestPurchase(guarded.estimate)
assert(not guarded:setCap(600000))
seconds=10
guarded:event("COMMODITY_PRICE_UPDATED",250000,500001)
assert(guarded.phase=="priced")
cfg.restockCapCopper=500000
guarded:buy(guarded.ticket)
assert(orders==5 and seconds==0 and guarded.message=="overCap")
guarded:stop("stopped")
fire("AUCTION_HOUSE_CLOSED")
print("PASS 50g per-order limit, exact copper, zero guard, persistence, reset, estimate, live quote and final payment gates")
fire("AUCTION_HOUSE_SHOW")
click(launcher)
local function search(id)
    w.search:SetText(tostring(id))
    w.search.scripts.OnTextChanged(w.search,true)
    return w.lines[1].row and w.lines[1].row.id
end
assert(search(20747)==20747 and search(20750)==20750)
assert(search(20748)==nil and search(20749)==nil)
assert(search(250954)==250954)
assert(search(9264)==9264 and search(277501)==nil)
assert(w.filter.text:find("自动") and cfg.roleMode==1)
assert(not w.clear.enabled)
assert(search(9264)==9264)
local amount=w.lines[1].edit
amount:SetText("1")
amount.scripts.OnTextChanged(amount,true)
assert(w.start.enabled)
click(w.filter)
assert(w.filter.text==ns.zhCN.roleMode2 and cfg.roleMode==1)
assert(search(250954)==nil)
assert(search(9264)==nil and not w.start.enabled and select(3,ns.engine.preset())=="caster")
w.filter.scripts.OnClick(w.filter,"RightButton")
assert(search(9264)==9264 and w.lines[1].edit.text=="1" and w.start.enabled)
for i=2,7 do
    click(w.filter)
    assert(w.filter.text==ns.zhCN["roleMode"..i] and w.lines[1].row)
    assert(search(20748)==nil and search(20749)==nil)
    w.search:SetText("")
    w.search.scripts.OnTextChanged(w.search,true)
end
click(w.close)
cfg.roleMode=2
ns.configure()
client.drain()
click(launcher)
assert(w.filter.text:find("自动") and search(9264)==9264 and select(3,ns.engine.preset())=="healer")
cfg.roleMode=1
ns.configure()
client.drain()
world.tree=11608
fire("ACTIVE_TALENT_GROUP_CHANGED")
client.drain()
assert(w.shown and search(9264)==nil and search(A)==A)
world.shadow=true
fire("UNIT_AURA","player",{isFullUpdate=true})
client.drain()
assert(w.shown and search(9264)==9264)
world.class,world.tree,world.slots,world.shadow="MAGE",11601,{[16]=10},false
fire("PLAYER_ENTERING_WORLD")
client.drain()
assert(w.shown and search(277501)==277501 and search(9264)==nil)
world.class,world.tree="WARRIOR",11657
fire("PLAYER_ENTERING_WORLD")
client.drain()
assert(w.shown and search(A)==nil and search(B)==B)
assert(search(274274)==274274 and search(13510)==nil and search(274275)==nil)
fire("AUCTION_HOUSE_CLOSED")
print("PASS draggable restock launcher, top-ups, per-item and global zero, active spec search and switches")
print("PASS zero defaults, pinned manual flasks, carried items first, one-click top-up without auction calls")
print("PASS read-only search, multi-price totals, price changes and blocked lock")
print("PASS single preferred flask, rank filtering, one-click price ceiling, increases, duplicates and late quotes")
