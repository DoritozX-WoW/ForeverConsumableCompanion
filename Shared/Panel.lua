-- Presentation only. The host supplies the mounted rows and applies the resulting positions.
local _,ns=...
local size=40
local lastFiveMinutes=5*60
local function limit(value,default,lo,hi)
    if type(value)~="number" or value~=value then return default end
    return math.max(lo,math.min(hi,math.floor(value)))
end

function ns.shouldShowPanel(config)
    -- Keep manual visibility separate from temporary raid and combat restrictions.
    -- The editor and developer preview must remain usable while solo.
    if not ns.preview and not ns.sorting and (config.showPanel==false
        or (config.hideOutsideRaid and not IsInRaid())) then return false,false end
    local combat=InCombatLockdown()
    return not (combat and config.hideInCombat),not (combat and config.hideCombatBarInCombat)
end

function ns.newPanelLayout(rows)
    local grid={order={},shown=true,width=0,height=0}
    for i,row in ipairs(rows) do grid.order[i]=row end
    table.sort(grid.order,function(a,b)
        local x,y=a.cfg.order or 100+a.cfg.index,b.cfg.order or 100+b.cfg.index
        if x==y then return a.cfg.index<b.cfg.index end
        return x<y
    end)
    local sections={{},{},{}}
    local covered={[16]={},[17]={}}
    function grid:update(config,caption,mounted,blocked)
        local show,combatShow=ns.shouldShowPanel(config)
        local columns=limit(config.maxColumns,8,1,30)
        local rowsMax=limit(config.maxRows,2,1,30)
        local gap=limit(config.iconSpacing,6,0,24)
        local fixedRows=config.layoutMode==2
        local heightPerRow=size+caption
        local lines,width=0,0
        local now=config.hideActiveBuffs and GetTime()
        self.filterDeadline=nil
        for _,section in ipairs(sections) do wipe(section) end
        wipe(covered[16]); wipe(covered[17])
        for _,r in ipairs(self.order) do
            local visible=show
            if r.cfg.combat then visible=combatShow end
            r.nextVisible=visible and r.show and (not mounted or mounted[r.cfg.index]~=nil) or false
            local coat=r.activeCoat
            if r.nextVisible and coat then covered[r.cfg.slot][coat.kind]=coat.id end
        end
        for _,r in ipairs(self.order) do
            if r.cfg.mode=="buff" then
                local slot=r.cfg.slot
                r.nextCoat=r.nextVisible and ns.uncoveredCoating(ns.engine.coatings[slot],covered[slot]) or nil
                r.nextVisible=r.nextCoat~=nil
            end
            -- Filter after matching weapon layers so a hidden oil cannot reappear as a status icon.
            -- An editor placeholder occupies a cell but must never mount an item button.
            r.nextPlaceholder=false
            if r.nextVisible and self.hideIcon and self.hideIcon(r) then
                r.nextVisible=false
                r.nextPlaceholder=self.editing==true
            elseif r.nextVisible and config.hideActiveBuffs and not self.editing then
                local active=r.effect or r.activeCoat or (r.nextCoat and r.nextCoat.active and r.nextCoat)
                if active then
                    local expires=active.expires
                    -- Unknown timers stay hidden. Wake at the reveal boundary, then at expiry.
                    r.nextVisible=config.showLastFiveMinutes==true and expires~=nil and expires<=now+lastFiveMinutes
                    local wake=not ns.preview and expires
                    if config.showLastFiveMinutes and expires and not r.nextVisible then
                        wake=expires-lastFiveMinutes
                    end
                    if wake and wake>now and (not self.filterDeadline or wake<self.filterDeadline) then
                        self.filterDeadline=wake
                    end
                end
            end
            if r.nextVisible or r.nextPlaceholder then
                local section=sections[r.cfg.combat and 3 or config.separateWeapons~=false and r.cfg.slot and 2 or 1]
                section[#section+1]=r
            end
        end
        local mainShown=show
        show=show or #sections[3]>0
        for _,section in ipairs(sections) do
            local n=#section
            local count=fixedRows and math.min(rowsMax,n) or math.ceil(n/columns)
            local index=1
            for line=1,count do
                local length
                if fixedRows then
                    length=math.floor(n/count)+(line<=n%count and 1 or 0)
                else
                    length=math.min(columns,n-index+1)
                end
                width=math.max(width,length*size+(length-1)*gap)
                for col=1,length do
                    local r=section[index]
                    r.nextX=(col-(length+1)/2)*(size+gap)
                    r.nextY=-lines*(heightPerRow+gap)
                    index=index+1
                end
                lines=lines+1
            end
        end
        local height=lines*heightPerRow+math.max(0,lines-1)*gap
        local offset=(height-size)/2
        local changed=self.shown~=show or self.width~=width or self.height~=height or self.caption~=caption
        for _,r in ipairs(self.order) do
            local placed=r.nextVisible or r.nextPlaceholder
            if placed then r.nextY=r.nextY+offset end
            if (not not r.panelVisible)~=r.nextVisible or (not not r.panelPlaceholder)~=r.nextPlaceholder or
                (placed and (r.panelX~=r.nextX or r.panelY~=r.nextY)) then changed=true end
        end
        if changed and blocked then
            if not self.pending then print(ns.locale().panelDeferred) end
            self.pending=true
            return
        end
        self.pending=false
        self.mainShown=mainShown
        self.combatTop=sections[3][1] and sections[3][1].nextY+size/2
        self.width,self.height,self.caption,self.shown=width,height,caption,show
        for _,r in ipairs(self.order) do
            r.panelVisible,r.panelPlaceholder=r.nextVisible,r.nextPlaceholder
            r.panelCoat=r.nextCoat
            if r.nextVisible or r.nextPlaceholder then r.panelX,r.panelY=r.nextX,r.nextY end
        end
    end
    return grid
end
