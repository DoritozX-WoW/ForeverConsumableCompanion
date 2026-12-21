local ns,client=...
local cfg=ns.config
local drink,bomb=ns.engine.rows[50],ns.engine.rows[53]
local function apply()
    change()
    client.drain()
end
local function roster(raid,party)
    world.raid,world.party=raid,party or 0
    send("GROUP_ROSTER_UPDATE")
end
local function visible(row)
    if states then
        local state=states[row.cfg.index][""]
        return not not (state and state.show)
    end
    local frame=row.button.parent
    local shown=frame:IsShown() and frame.parent:IsShown() and row.button:IsShown()
    assert(shown==(not not row.visible))
    return shown
end
local function check(upper,lower)
    assert(visible(drink)==upper and visible(bomb)==lower)
    assert(ns.panelShown==(upper or lower))
    if not states then assert(ns.combatBarShown==lower) end
end
world.class,world.tree,world.shadow="PRIEST",11608,false
world.raid,world.party=0,0
world.bag={[18269]=1,[10646]=1}
cfg.showCombat,cfg.showMissing=true,false
apply()
send("PLAYER_ENTERING_WORLD")
assert(cfg.hideOutsideRaid==false)
check(true,true)
cfg.hideOutsideRaid=true
apply()
check(false,false)
assert(cfg.showPanel)
roster(0,4)
check(false,false)
roster(2)
check(true,true)
world.raid=25
client.fire("GROUP_ROSTER_UPDATE")
assert(#client.callbacks==0)
roster(0)
check(false,false)
if not states then
    assert(not bomb.button:GetAttribute("item1"))
    ns.setSorting(true)
    check(true,true)
    ns.setSorting(false)
    check(false,false)
end
cfg.showPanel=false
apply()
roster(10)
check(false,false)
assert(not cfg.showPanel)
cfg.showPanel=true
apply()
check(true,true)
for _,main in ipairs({false,true}) do
    for _,lower in ipairs({false,true}) do
        cfg.hideInCombat,cfg.hideCombatBarInCombat=main,lower
        apply()
        world.combat=true
        send("PLAYER_REGEN_DISABLED")
        check(not main,not lower)
        roster(0,4)
        check(false,false)
        roster(10)
        check(not main,not lower)
        world.combat=false
        send("PLAYER_REGEN_ENABLED")
        check(true,true)
    end
end
cfg.hideInCombat,cfg.hideCombatBarInCombat=false,false
apply()
roster(0)
world.combat=true
send("PLAYER_REGEN_DISABLED")
roster(10)
-- No protected combat items were bound before this fight.
check(true,states~=nil)
world.combat=false
send("PLAYER_REGEN_ENABLED")
check(true,true)
roster(0,4)
cfg.hideOutsideRaid=false
apply()
check(true,true)
assert(cfg.showPanel)
print("PASS solo, party, raid, manual hide, combat roster changes and independent bar switches")
