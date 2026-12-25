local _,ns=...
local words={
    title={"FCC 自动补货","FCC Restock"},
    capTitle={"单次购买上限","Per-purchase limit"},
    capValue={"%s 金","%s gold"},
    capHint={"按当前物品的购买总价计算。\n超过上限不会付款。","Applies to the full quantity of one item. Higher totals are blocked."},
    gold={"金","Gold"}, apply={"应用","Apply"}, resetCap={"恢复 50 金","Reset to 50g"},
    capPending={"请应用新上限，或按 Esc 撤销。","Apply the change or press Esc."},
    capInvalid={"请输入非负金数，最多 4 位小数。","Enter 0 or more, up to 4 decimals."},
    capPaused={"上限为 0，已暂停购买。","Buying paused at 0 gold."},
    capReady={"输入新上限后按回车或应用。","Press Enter or Apply to save."},
    capLocked={"交易处理中，上限已锁定。","Limit locked during purchase."},
    capChanged={"上限已修改，请重新询价。","Limit changed. Get a new quote."},
    overCap={"|cffff5959已拦截，总价 %s|r","|cffff5959Blocked total %s|r"},
    capExceeded={"超出单次上限，未付款。可调整上限后重新询价，或跳过。","Over limit. No payment sent. Adjust the limit and retry, or skip."},
    auto={"自动 · %s","Auto · %s"},
    filter={"补货专精筛选","Restock role"},
    filterHint={"左键切换，右键返回上一项。只影响补货清单，重新打开时恢复自动。","Click to cycle, right-click to go back. Applies to this list only. Reopens in Auto."},
    preview={"请先退出开发者预览，再按当前专精补货。","Exit developer preview before restocking."},
    changed={"专精或形态已切换，请重新核对补货清单。","Spec or form changed. Review your new list."},
    hint={"默认全部为 0。首选合剂请手填，其他有货物品可补足一组。","All quantities start at 0. Enter your preferred flask quantity manually."},
    topUp={"补足一组","Top up to one stack"},
    topUpHint={"按当前专精所有页的背包库存填写差额。跳过合剂、缺货和手动隐藏的物品。不询价，不付款。",
        "Fill missing units across this role’s pages. Skips flasks, absent and hidden items. No search or payment."},
    filled={"已填写补货数量，请核对后再询价。","Quantities filled. Review before requesting quotes."},
    noTopUp={"当前没有需要补足一组的物品。","No partial stacks to top up."},
    move={"左键点击打开或关闭，按住左键拖动，右键恢复位置。","Click to toggle, drag to move, right-click to reset position."},
    search={"搜索","Search"}, have={"背包","Bags"}, stack={"每组","Stack"}, qty={"购买数量","Buy qty"},
    hidden={"已隐藏","Hidden"}, reset={"全部清零","Clear all"}, zero={"清零","Zero"}, close={"关闭","Close"},
    start={"开始询价","Get quotes"}, retry={"重新询价","New quote"},
    estimate={"预估总价 %s","Estimated total %s"},
    buyHint={"点击购买将按不高于此总价直接付款，涨价时另行确认。","Buy pays up to this total. Higher prices require confirmation."},
    changedPrice={"|cffff5959已涨价，原预估 %s。请确认新总价。|r","|cffff5959Price increased from %s. Confirm the new total.|r"},
    searching={"正在查询在售商品…","Checking listings…"},
    busy={"拍卖行繁忙，请稍后重新询价。","Auction house busy. Retry shortly."},
    searchError={"未收到在售价格，请重新询价。","No listing response. Retry the search."},
    searchBlocked={"客户端拦截了在售查询，请手动搜索。","Search blocked. Use the Auction House search."},
    partial={"在售数据不完整，请重新询价。","Partial listings. Retry the search."},
    notEnough={"当前可购买数量不足。","Not enough units available."},
    single={"单件拍卖，请在拍卖行手动购买。","Buy individual listings in the Auction House."},
    blocked={"客户端拦截了锁价，请在拍卖行手动购买。","Price lock blocked. Buy in the Auction House."},
    lockTimeout={"未收到锁价回复，尚未付款。","No firm quote received. No payment sent."},
    summary={"已选 %d 种  ·  需 %d 格 / 空余 %d 格","%d selected  ·  %d slots needed / %d free"},
    bought={"已购 %d 种，共 %s，请查收邮件。","Bought %d for %s. Check your mail."},
    bagError={"暂时无法读取背包，请稍后重试。","Bags unavailable. Try again later."},
    loading={"正在读取物品堆叠信息…","Loading item stack sizes…"},
    full={"背包空间不足，请减少数量。","Not enough space. Reduce quantities."},
    empty={"请先填写购买数量。","Enter a quantity first."},
    unsupported={"当前客户端不支持商品询价。","Commodity quotes unavailable on this client."},
    stopped={"已取消剩余补货。","Remaining orders cancelled."},
    conflict={"拍卖行有其他操作，请结束后重试。","Finish the other auction action first."},
    done={"清单处理完毕。","List complete."},
    expired={"报价已变化或过期。","Quote changed or expired."},
    unavailable={"当前无法锁价，请重新询价或跳过。","No firm quote. Retry the search or skip."},
    waiting={"正在核价，未涨价将直接购买…","Checking price. Buying if within your limit…"}, paying={"正在等待成交回执，请勿重复购买。","Waiting for receipt. Do not buy again."},
    uncertain={"成交结果不明，已停止。请核对邮件和金币，切勿重复购买。","Order status unknown. Check mail and gold before buying again."},
    poor={"金币不足。","Not enough gold."}, failed={"购买失败，请重新询价或跳过。","Purchase failed. Get a new quote or skip."},
    total={"新总价 %s","New total %s"}, buy={"购买","Buy"}, confirm={"确认新价","Accept price"}, skip={"跳过","Skip"}, cancel={"取消","Cancel"},
    prompt={"确认购买这项消耗品？","Buy this item?"},
    cost={"%d金 %d银 %d铜","%dg %ds %dc"},
    risk={"|cffff5959点击购买将直接付款|r","|cffff5959Buy spends gold|r"},
    note={"跳过只略过当前项，取消将停止剩余补货。","Skip this item or cancel all remaining orders."},
}
local function L(key,...)
    local str=words[key][ns.locale()==ns.zhCN and 1 or 2]
    if select("#",...)>0 then return str:format(...) end
    return str
end
local function money(n) return L("cost",math.floor(n/10000),math.floor(n/100)%100,n%100) end
local function goldText(copper)
    local amount=("%d.%04d"):format(math.floor(copper/10000),copper%10000)
    return (amount:gsub("0+$",""):gsub("%.$",""))
end

local function label(parent,x,y,width,font)
    local f=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    f:SetPoint("TOPLEFT",x,-y)
    f:SetWidth(width)
    return f
end
local function button(parent,x,y,width,click)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetSize(width,26)
    b:SetPoint("TOPLEFT",x,-y)
    b:SetScript("OnClick",click)
    return b
end
local function input(parent,x,y,width)
    local e=CreateFrame("EditBox",nil,parent,"InputBoxTemplate")
    e:SetSize(width,24)
    e:SetPoint("TOPLEFT",x,-y)
    e:SetAutoFocus(false)
    e:SetScript("OnEscapePressed",e.ClearFocus)
    e:SetScript("OnEnterPressed",e.ClearFocus)
    return e
end
local function box(parent,w,h)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    f:SetSize(w,h)
    f:SetPoint("CENTER")
    f:EnableMouse(true)
    f:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8",edgeFile="Interface/Tooltips/UI-Tooltip-Border",edgeSize=15,
        insets={left=3,right=3,top=3,bottom=3}})
    f:SetBackdropColor(.035,.045,.065,.99)
    return f
end

local window,launcher,session
local pageSize=9
local function close()
    if not session then return end
    local s=session
    session=nil
    if s.phase=="paying" or s.phase=="halt" then print("FCC  "..L("uncertain")) end
    s:stop("stopped")
    window:Hide()
end
local function dismiss()
    if session and session.phase~="paying" then close() end
end

local function refreshCap(s)
    local panel=window.cap
    local limit=ns.restock.cap()
    local proposed=ns.restock.parseCap(panel.edit:GetText())
    local enabled=s:canEditCap()
    panel.pending=proposed~=limit
    panel.value:SetText(L("capValue",goldText(limit)))
    panel.edit:SetEnabled(enabled)
    panel.apply:SetEnabled(enabled and proposed~=nil and panel.pending)
    panel.reset:SetEnabled(enabled and (panel.pending or limit~=ns.defaultRestockCap))
    panel.help:SetText(L(not enabled and "capLocked" or not proposed and "capInvalid"
        or panel.pending and "capPending" or limit==0 and "capPaused" or "capReady"))
    panel.help:SetTextColor(1,not proposed and .3 or .85,not proposed and .3 or .55)
end
local function status(s)
    local w=window
    local need,err,count=s:capacity()
    local editing=s.phase=="edit"
    w.summary:SetText(need and L("summary",count,need,s.free) or "")
    w.summary:SetTextColor(1,err and .3 or .85,err and .3 or .4)
    local msg=not editing and s.message or err or s.message
    w.message:SetText(msg and L(msg) or (ns.config.skipRestockConfirm and L("risk") or ""))
    w.history:SetText(s.bought>0 and L("bought",s.bought,money(s.spent)) or "")
    w.start:SetEnabled(editing and not w.cap.pending and not err and count>0)
    w.topUp:SetEnabled(editing)
    w.clear:SetEnabled(editing and (count==nil or count>0))
    w.filter:SetEnabled(editing)
    w.filter:SetText(s.mode==1 and L("auto",ns.specName(ns.locale(),true)) or ns.locale()["roleMode"..s.mode])
end
local function drawRows(s)
    local w=window
    local items={}
    local term=w.search:GetText():lower()
    for _,r in ipairs(s.rows) do
        if (r.name or ""):lower():find(term,1,true) or tostring(r.id):find(term,1,true) then
            items[#items+1]=r
        end
    end
    local pages=math.max(1,math.ceil(#items/pageSize))
    w.page=math.max(1,math.min(w.page,pages))
    w.pages:SetText(w.page.." / "..pages)
    w.prev:SetEnabled(w.page>1)
    w.next:SetEnabled(w.page<pages)
    for i,line in ipairs(w.lines) do
        local r=items[(w.page-1)*pageSize+i]
        if line.row~=r then line.edit:ClearFocus() end
        line.row=r
        line:SetShown(r~=nil)
        if r then
            line.icon:SetTexture(r.texture or 134400)
            line.name:SetText((r.hidden and "|cffaaaaaa["..L("hidden").."]|r " or "")..(r.name or "#"..r.id))
            line.have:SetText(r.have)
            line.stack:SetText(r.stack or "…")
            line.edit:SetEnabled(s.phase=="edit" and r.stack~=nil)
            line.zero:SetText(L("zero"))
            line.zero:SetEnabled(s.phase=="edit")
            if not line.edit:HasFocus() then line.edit:SetText(tostring(r.qty)) end
        end
    end
    status(s)
end
local function redraw(s)
    if session~=s then return end
    local w=window
    refreshCap(s)
    local editing=s.phase=="edit" or s.phase=="halt"
    w.close:SetEnabled(s.phase~="paying")
    launcher:SetEnabled(s.phase~="paying")
    w.list:SetShown(editing)
    w.order:SetShown(not editing)
    if editing then
        drawRows(s)
        return
    end
    local r=s.current
    local priced=s.phase=="priced"
    local estimate=s.phase=="estimate"
    local dialog=priced or (estimate and not s.fast)
    local o=w.order
    o.dialog:SetShown(dialog)
    o.main:SetShown(not dialog)
    local card=dialog and o.dialog or o.main
    card.title:SetText(dialog and L("prompt") or (estimate and L("risk") or L("title")))
    card.name:SetText(("(%d/%d)  %s  × %d"):format(s.index,#s.queue,r.name,r.qty))
    local blocked=s.message=="overCap"
    card.price:SetText(blocked and L("overCap",money(s.blockedTotal))
        or priced and L("total",money(s.ticket.total)) or estimate and L("estimate",money(s.estimate.total)) or L(s.message))
    card.note:SetText(blocked and L("capExceeded") or priced and L("changedPrice",money(s.estimate.total))
        or s.phase=="manual" and s.estimate and L("estimate",money(s.estimate.total))
        or L(estimate and "buyHint" or "note"))
    card.accept:SetText(L(priced and "confirm" or estimate and "buy" or "retry"))
    card.accept:SetShown(priced or estimate or s.phase=="retry")
    card.accept:SetEnabled(not w.cap.pending)
    card.skip:SetEnabled(priced or estimate or s.phase=="retry" or s.phase=="manual")
    card.cancel:SetEnabled(s.phase~="paying")
    card.skip:SetText(L("skip"))
    card.cancel:SetText(L("cancel"))
end

local function controls(f)
    f.title=label(f,14,22,392,"GameFontNormalLarge")
    f.name=label(f,14,62,392)
    f.price=label(f,14,97,392,"GameFontNormalLarge")
    f.note=label(f,14,143,392,"GameFontHighlightSmall")
    f.accept=button(f,24,180,120,function(b)
        if window.cap.pending then return end
        if session.phase=="retry" then session:quote()
        elseif b.estimate then session:requestPurchase(b.estimate)
        elseif b.ticket then session:buy(b.ticket) end
        b.ticket,b.estimate=nil,nil
    end)
    -- A quote arriving between mouse-down and mouse-up is never a valid click.
    f.accept:HookScript("OnMouseDown",function(b)
        b.estimate=session.phase=="estimate" and session.estimate or nil
        b.ticket=session.phase=="priced" and session.ticket or nil
    end)
    f.cancel=button(f,150,180,120,function() session:stop("stopped") end)
    f.skip=button(f,276,180,120,function() session:skip() end)
end

local function selectProfile(mode)
    if not session or session.phase~="edit" then return end
    window.search:ClearFocus()
    window.search:SetText("")
    window.page=1
    for _,line in ipairs(window.lines) do line.edit:ClearFocus() end
    session:selectProfile(mode)
    redraw(session)
end

local function createCapPanel(w)
    local panel=box(w,196,274)
    panel:ClearAllPoints()
    panel:SetPoint("TOPRIGHT",w,"TOPRIGHT",0,0)
    panel.title=label(panel,10,17,176,"GameFontNormal")
    panel.value=label(panel,8,45,180,"GameFontNormalLarge")
    panel.hint=label(panel,12,79,172,"GameFontHighlightSmall")
    panel.edit=input(panel,24,127,115)
    panel.unit=label(panel,142,133,42)
    panel.help=label(panel,10,230,176,"GameFontHighlightSmall")
    local function resetInput()
        panel.edit:ClearFocus()
        panel.edit:SetText(goldText(ns.restock.cap()))
        redraw(session)
    end
    local function save(amount)
        if session and session:setCap(amount) then resetInput() end
    end
    local function apply()
        save(ns.restock.parseCap(panel.edit:GetText()))
    end
    panel.edit:SetScript("OnEditFocusGained",function(e) e:HighlightText() end)
    panel.edit:SetScript("OnTextChanged",function(_,user)
        if user and session then redraw(session) end
    end)
    panel.edit:SetScript("OnEscapePressed",resetInput)
    panel.edit:SetScript("OnEnterPressed",apply)
    panel.apply=button(panel,16,160,164,apply)
    panel.reset=button(panel,16,192,164,function() save(ns.defaultRestockCap) end)
    return panel
end

local function create()
    -- Clamp the two panels together, including the right-hand limit editor.
    local w=CreateFrame("Frame",nil,UIParent)
    window=w
    w:SetSize(682,526)
    w:SetPoint("CENTER")
    w:SetFrameStrata("DIALOG")
    w:SetClampedToScreen(true)
    w:SetMovable(true)
    local main=box(w,480,526)
    main:ClearAllPoints()
    main:SetPoint("TOPLEFT",w,"TOPLEFT",0,0)
    main:RegisterForDrag("LeftButton")
    main:SetScript("OnDragStart",function() w:StartMoving() end)
    main:SetScript("OnDragStop",function() w:StopMovingOrSizing() end)
    w.cap=createCapPanel(w)
    w:SetScript("OnUpdate",function() if session then session:tick() end end)
    w.title=label(main,10,16,139,"GameFontNormal")
    w.close=button(main,395,11,72,dismiss)
    local p=CreateFrame("Frame",nil,main)
    w.list=p
    p:SetAllPoints()
    w.filter=button(p,152,11,234,function(_,mouse)
        local step=mouse=="RightButton" and -1 or 1
        selectProfile((session.mode-1+step)%7+1)
    end)
    w.filter:RegisterForClicks("LeftButtonUp","RightButtonUp")
    w.filter:HookScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_TOP")
        GameTooltip:SetText(L("filter"))
        GameTooltip:AddLine(L("filterHint"),1,.85,.4,true)
        GameTooltip:Show()
    end)
    local function hideTip(b)
        if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    end
    w.filter:HookScript("OnLeave",hideTip)
    w.filter:HookScript("OnHide",hideTip)
    w.hint=label(p,10,44,460,"GameFontHighlightSmall")
    w.searchLabel=label(p,10,76,52,"GameFontNormal")
    w.search=input(p,70,70,106)
    w.search:SetScript("OnTextChanged",function(_,user)
        if user and session then w.page=1; drawRows(session) end
    end)
    local function turn(n) w.page=w.page+n; drawRows(session) end
    w.prev=button(p,286,69,37,function() turn(-1) end)
    w.prev:SetText("<")
    w.pages=label(p,323,76,94)
    w.next=button(p,417,69,45,function() turn(1) end)
    w.next:SetText(">")
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel",function(_,delta) turn(delta>0 and -1 or 1) end)
    w.have=label(p,228,102,52,"GameFontNormal")
    w.stack=label(p,282,102,52,"GameFontNormal")
    w.qty=label(p,336,102,68,"GameFontNormal")
    w.lines={}
    for i=1,pageSize do
        local line=CreateFrame("Frame",nil,p)
        line:SetPoint("TOPLEFT",0,-120-(i-1)*30)
        line:SetSize(470,30)
        line.icon=line:CreateTexture(nil,"ARTWORK")
        line.icon:SetSize(23,23)
        line.icon:SetPoint("TOPLEFT",18,-2)
        line.name=label(line,48,7,178)
        line.name:SetJustifyH("LEFT")
        line.name:SetWordWrap(false)
        line.have=label(line,228,7,52)
        line.stack=label(line,282,7,52)
        line.edit=input(line,343,1,57)
        line.zero=button(line,408,0,56,function()
            if not session or session.phase~="edit" or not line.row then return end
            line.row.qty=0
            line.edit:ClearFocus()
            line.edit:SetText("0")
            session.message=nil
            status(session)
        end)
        line.edit:SetNumeric(true)
        line.edit:SetMaxLetters(6)
        line.edit:SetScript("OnEditFocusGained",function(e) e:HighlightText() end)
        line.edit:SetScript("OnTextChanged",function(e,user)
            if not user or not line.row or not session or session.phase~="edit" then return end
            line.row.qty=e:GetNumber()
            session.message=nil
            status(session)
        end)
        w.lines[i]=line
    end
    w.summary=label(p,10,396,460,"GameFontNormal")
    w.message=label(p,10,419,460)
    w.history=label(p,10,451,460,"GameFontHighlightSmall")
    w.clear=button(p,184,69,96,function()
        session.message=nil
        for _,r in ipairs(session.rows) do r.qty=0 end
        for _,line in ipairs(w.lines) do line.edit:ClearFocus() end
        drawRows(session)
    end)
    w.topUp=button(p,24,482,210,function()
        for _,line in ipairs(w.lines) do line.edit:ClearFocus() end
        session:topUp()
    end)
    w.topUp:HookScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_TOP")
        GameTooltip:SetText(L("topUp"))
        GameTooltip:AddLine(L("topUpHint"),1,.85,.4,true)
        GameTooltip:Show()
    end)
    w.topUp:HookScript("OnLeave",hideTip)
    w.topUp:HookScript("OnHide",hideTip)
    w.start=button(p,246,482,210,function() session:begin() end)
    local o=CreateFrame("Frame",nil,main)
    w.order=o
    o:SetAllPoints()
    o.main=CreateFrame("Frame",nil,o)
    o.main:SetSize(420,230)
    o.main:SetPoint("CENTER")
    o.dialog=box(o,420,230)
    controls(o.main)
    controls(o.dialog)
    w:Hide()
end
local function open()
    if session then return dismiss() end
    if InCombatLockdown() then return end
    if ns.preview then print("FCC  "..L("preview")); return end
    if not window then create() end
    local w=window
    w:SetScale(math.min(1,(UIParent:GetWidth() or 702)/702,(UIParent:GetHeight() or 546)/546))
    w.cap.title:SetText(L("capTitle"))
    w.cap.hint:SetText(L("capHint"))
    w.cap.unit:SetText(L("gold"))
    w.cap.apply:SetText(L("apply"))
    w.cap.reset:SetText(L("resetCap"))
    w.cap.edit:SetText(goldText(ns.restock.cap()))
    for _,k in ipairs({"hint","have","stack","qty","start","close","topUp"}) do w[k]:SetText(L(k)) end
    w.title:SetText(L("title"))
    w.clear:SetText(L("reset"))
    w.searchLabel:SetText(L("search"))
    w.search:SetText("")
    w.page=1
    session=ns.restock.new(redraw)
    redraw(session)
    w:Show()
end

function ns.refreshRestockProfile()
    if not session then return end
    local class,tree,role=ns.engine.shoppingPreset(session.mode)
    if ns.preview or class~=session.class or tree~=session.tree or role~=session.role then
        if session.phase=="edit" and not ns.preview then selectProfile(session.mode) else close() end
        print("FCC  "..L(ns.preview and "preview" or "changed"))
    end
end

local function positionLauncher()
    local x,y=ns.config.restockX,ns.config.restockY
    launcher:ClearAllPoints()
    if type(x)=="number" and type(y)=="number" then
        launcher:SetPoint("CENTER",UIParent,"CENTER",x,y)
    elseif AuctionHouseFrame then
        launcher:SetPoint("BOTTOMLEFT",AuctionHouseFrame,"TOPLEFT",12,2)
    else
        launcher:SetPoint("TOPLEFT",UIParent,"TOPLEFT",12,-12)
    end
end

local function createLauncher()
    local moving,dragged
    local b=button(UIParent,0,0,152,function(_,mouse)
        if dragged then return end
        if mouse=="RightButton" then
            ns.config.restockX,ns.config.restockY=nil,nil
            positionLauncher()
        else
            open()
        end
    end)
    b:SetFrameStrata("DIALOG")
    b:SetClampedToScreen(true)
    b:SetMovable(true)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local function hideTip()
        if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    end
    b:HookScript("OnEnter",function()
        if moving then return end
        GameTooltip:SetOwner(b,"ANCHOR_BOTTOM")
        GameTooltip:SetText(L("title"))
        GameTooltip:AddLine(L("move"),1,.85,.4,true)
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave",hideTip)
    b:HookScript("OnMouseDown",function() dragged=false end)
    b:SetScript("OnDragStart",function()
        moving,dragged=true,true
        hideTip()
        b:StartMoving()
    end)
    local function finishDrag()
        if not moving then return end
        moving=false
        b:StopMovingOrSizing()
        local x,y=b:GetCenter()
        local px,py=UIParent:GetCenter()
        if x and y and px and py then
            ns.config.restockX,ns.config.restockY=x-px,y-py
        end
        positionLauncher()
    end
    b:SetScript("OnDragStop",finishDrag)
    b:HookScript("OnHide",function() finishDrag(); hideTip() end)
    return b
end

local events=CreateFrame("Frame")
for _,event in ipairs({"AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","PLAYER_LEAVING_WORLD","PLAYER_REGEN_DISABLED",
    "BAG_UPDATE_DELAYED","GET_ITEM_INFO_RECEIVED","COMMODITY_PRICE_UPDATED","COMMODITY_PRICE_UNAVAILABLE",
    "COMMODITY_SEARCH_RESULTS_UPDATED","COMMODITY_SEARCH_RESULTS_ADDED","ITEM_SEARCH_RESULTS_UPDATED",
    "ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN",
    "COMMODITY_PURCHASE_FAILED","COMMODITY_PURCHASE_SUCCEEDED","COMMODITY_PURCHASED"}) do
    if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid(event) then events:RegisterEvent(event) end
end
events:SetScript("OnEvent",function(_,event,...)
    if event=="AUCTION_HOUSE_SHOW" and not InCombatLockdown() then
        if not launcher then launcher=createLauncher() end
        positionLauncher()
        launcher:SetText(L("title"))
        launcher:SetEnabled(not session or session.phase~="paying")
        launcher:Show()
    elseif event=="AUCTION_HOUSE_CLOSED" or event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_REGEN_DISABLED" then
        close()
        if launcher then launcher:Hide() end
    elseif session then session:event(event,...) end
end)
