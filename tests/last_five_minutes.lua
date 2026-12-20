local ns,client=...
local cfg=ns.config
local flask,drink=ns.engine.rows[6],ns.engine.rows[50]
local function visible(row)
    if states then
        local s=states[row.cfg.index][""]
        return s and s.show or false
    end
    return row.visible and row.button.parent:IsShown() and row.button.parent.parent:IsShown()
end
local function configure()
    change()
    client.drain()
end
local function aura(spell,left)
    return {auraInstanceID=spell,spellId=spell,name="Active "..spell,icon=1,
        duration=900,expirationTime=GetTime()+left,timeMod=1}
end
world.level,world.class,world.tree,world.shadow=60,"PRIEST",11608,false
world.bag={[18269]=3,[13510]=1}
world.auras={aura(17626,301),aura(22789,470)}
cfg.hideActiveBuffs=true
cfg.expiryWarning=0
configure()
send("PLAYER_ENTERING_WORLD")
assert(not visible(flask) and not visible(drink) and client.alarm().time==GetTime()+301)
cfg.showLastFiveMinutes=true
configure()
assert(not visible(flask) and not visible(drink) and client.alarm().time==GetTime()+1)
client.advance() -- no UNIT_AURA at 5:00
assert(visible(flask) and not visible(drink) and flask.effect.expires==GetTime()+300)
assert(flask.button:IsShown() and flask.button.mouseEnabled)
assert(client.alarm().time==GetTime()+169)
-- Extending a buff hides it again and replaces the old timer.
world.auras[1]=aura(17626,900)
send("UNIT_AURA","player")
assert(not visible(flask))
client.advance()
assert(visible(drink) and not visible(flask) and drink.effect.expires==GetTime()+300)
assert(client.alarm().time==GetTime()+300)
cfg.showLastFiveMinutes=false
configure()
assert(not visible(drink))
cfg.hideActiveBuffs=false
cfg.showLastFiveMinutes=true
configure()
assert(visible(drink) and visible(flask))
cfg.hideActiveBuffs=true
cfg.expiryWarning=60
configure()
world.auras={aura(22789,299)}
send("PLAYER_ENTERING_WORLD")
assert(visible(drink))
if states then assert(states[50][""].alertAt==GetTime()+239)
else assert(client.alarm().time==GetTime()+239) end
world.auras[1].expirationTime=SECRET
send("UNIT_AURA","player")
assert(drink.effect.timeUnknown and not visible(drink) and not client.alarm())
world.auras={}
send("UNIT_AURA","player")
assert(visible(drink) and not drink.effect)
print("PASS five-minute reveal, renewal, unknown timers, expiry warnings and master toggle")
