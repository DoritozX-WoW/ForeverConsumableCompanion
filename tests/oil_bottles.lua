local ns=...
local id,alt=20748,20747
local function coating(hand)
    local row={cfg={slot=hand},show=true,first=id,second=alt}
    local parent=CreateFrame("Frame")
    ns.bind(row,parent)
    return row.button
end
local main,off=coating(16),coating(17)
local a,b,c={id,"A","5 Charges"},{id,"B","|cffffffff2次使用机会|r"},{id,"C","3 Charges"}
local bags={[0]={a,{alt,"D","5 Charges"}},[1]={c,b,{alt,"E","1 Charge"}}}
local reads=0
C_Container={
    GetContainerNumSlots=function(bag) return bags[bag] and 4 or 0 end,
    GetContainerItemID=function(bag,slot)
        reads=reads+1
        local item=bags[bag][slot]
        return item and item[1]
    end,
}
ItemLocation={CreateFromBagAndSlot=function(_,bag,slot) return bags[bag][slot] end}
C_Item.GetItemGUID=function(location) return location[2] end
C_TooltipInfo={GetBagItem=function(bag,slot)
    return {lines={{leftText="Lasts 30 minutes"},{leftText=bags[bag][slot][3]}}}
end}
local function click(button,key,expected,hand)
    local mouse=key==1 and "LeftButton" or "RightButton"
    local before=button:GetAttribute("item"..key)
    button.scripts.PreClick(button,mouse)
    assert(button:GetAttribute("item"..key)==expected)
    assert(button:GetAttribute("target-slot"..key)==hand)
    button.scripts.PostClick(button,mouse)
    assert(button:GetAttribute("item"..key)==before)
end
assert(reads==0)
click(main,1,"1 2",16)
click(main,1,"1 2",16) -- cancelled, still the same bottle
click(main,2,"1 3",16)
b[3]="1 Charge"
bags[0][3],bags[1][2]=b,{999,"other"}
click(off,1,"0 3",17) -- moved between bags
bags[0][3]=nil
click(main,1,"1 1",16)
bags[1][1]=nil
click(main,1,"0 1",16)
bags[0][1]=nil
click(main,1,"item:20748",16)

-- Without readable charge counts or GUIDs, keep using the chosen location.
C_Item.GetItemGUID=nil
bags[1][1],c[3]=c,SECRET
bags[1][2],b[3]=b,SECRET
click(main,1,"1 1",16)
bags[0][1]=a
click(off,1,"1 1",17)
bags[1][1]={999,"other"}
ITEM_SPELL_CHARGES="使用次数：%d"
b[3]="使用次数：1"
click(main,1,"1 2",16)
local prior=reads
world.combat=true
click(main,1,"item:20748",16)
world.combat=false
ns.config.coatingClickMode=3
click(coating(16),1,nil,nil)
assert(reads==prior)
ns.config.coatingClickMode=2
click(coating(16),1,"1 2",nil)
C_Container,C_TooltipInfo,ItemLocation,ITEM_SPELL_CHARGES=nil,nil,nil,nil
click(main,1,"item:20748",16)
print("PASS oil bottle selection, shared hands, alternatives, bag moves, exhaustion and restricted reads")
