local ns=...
local rows={}
for i=1,#ns.engine.rows do rows[i]={cfg={index=i,order=i,slot=i%3==0 and 16 or nil}} end
local grid=ns.newPanelLayout(rows)
for n=0,#rows do
    for i,r in ipairs(rows) do r.show=i<=n end
    for _,separate in ipairs({true,false}) do
        for mode=1,2 do
            for limit=1,30 do
                local gap=limit%25
                local caption=limit%2==0 and 18 or 0
                grid:update({separateWeapons=separate,layoutMode=mode,maxRows=limit,
                    maxColumns=limit,iconSpacing=gap},caption)
                local lines,ys={},{}
                local visible,maxWidth=0,0
                local lastY={}
                for i,r in ipairs(rows) do
                    assert(r.panelVisible==(i<=n))
                    if r.panelVisible then
                        local x,y=r.panelX,r.panelY
                        if not lines[y] then lines[y]={}; ys[#ys+1]=y end
                        local line=lines[y]
                        local section=separate and r.cfg.slot and 2 or 1
                        assert(not line.section or line.section==section)
                        assert(not lastY[section] or y<=lastY[section])
                        lastY[section]=y
                        if #line>0 then assert(x-line[#line]==40+gap) end
                        line[#line+1],line.section=x,section
                        visible=visible+1
                    end
                end
                table.sort(ys,function(a,b)return a>b end)
                local counts={0,0}
                local previousSection=1
                for j,y in ipairs(ys) do
                    local line=lines[y]
                    counts[line.section]=counts[line.section]+1
                    assert(line.section>=previousSection and line[1]==-line[#line])
                    previousSection=line.section
                    if j>1 then assert(ys[j-1]-y==40+caption+gap) end
                    if mode==1 then assert(#line<=limit) end
                    maxWidth=math.max(maxWidth,line[#line]-line[1]+40)
                end
                local weapons=separate and math.floor(n/3) or 0
                for section,total in ipairs({n-weapons,weapons}) do
                    assert(counts[section]==(mode==1 and math.ceil(total/limit) or math.min(limit,total)))
                end
                assert(visible==n and grid.width==maxWidth)
                assert(grid.height==#ys*(40+caption)+math.max(0,#ys-1)*gap)
                if n>0 then assert(ys[1]+ys[#ys]==caption) end
            end
        end
    end
end
for i,r in ipairs(rows) do r.show=i<=3 end
local config={hideActiveBuffs=true,separateWeapons=false,maxColumns=2}
grid:update(config,0)
rows[2].effect={}
grid:update(config,0,nil,true)
assert(grid.pending and rows[2].panelVisible)
grid:update(config,0)
assert(not grid.pending and not rows[2].panelVisible and grid.height==40)
assert(rows[1].panelX==-23 and rows[3].panelX==23 and rows[1].panelY==rows[3].panelY)
print("PASS 0-"..#rows.." visible icons, both grid modes, active buff filtering, combat deferral and separate weapon sections")
