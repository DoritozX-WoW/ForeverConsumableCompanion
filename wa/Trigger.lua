function(states,event,sender)
    local ns=aura_env.fcc
    if not ns then return false end
    if event=="OPTIONS" then ns.schedule() end
    if sender and sender~=ns then return false end
    local row=ns.engine.rows[aura_env.fccIndex]
    if not row.ready then return false end
    local cfg=row.cfg
    local coat=cfg.slot and ns.engine.coatings[cfg.slot]
    local effect=row.effect or coat
    local expires=effect and effect.expires
    local duration=effect and effect.duration
    local timed=expires and duration and duration>0 and expires>GetTime()
    local unknown=effect and (effect.timeUnknown or effect.unknown)
        or not effect and ns.engine.partial() and (cfg.kind=="long" or cfg.kind=="food" or cfg.kind=="special"
            or cfg.kind=="flask" or cfg.tracksEffect)
    local show=row.show and (cfg.mode~="buff" or (coat and (coat.active or coat.unknown)))
    local state=states[""]
    if not state and not show then return false end
    state=state or {}
    states[""]=state
    local changed=false
    local function set(k,v)
        if state[k]~=v then state[k]=v; changed=true end
    end
    set("show",show and true or false)
    set("name",row.name)
    set("icon",cfg.mode=="buff" and coat and coat.icon or row.icon)
    set("category",ns.locale()[cfg.label])
    set("stacks",row.stacks)
    set("missing",row.missing)
    set("statusUnknown",unknown==true)
    set("activeEffect",row.effect~=nil or (coat and coat.active) or false)
    set("hasTimer",timed==true)
    set("progressType",timed and "timed" or "static")
    set("duration",timed and duration or nil)
    set("expirationTime",timed and expires or nil)
    set("alertAt",timed and ns.config.expiryWarning>0 and expires-ns.config.expiryWarning or nil)
    set("value",1)
    set("total",1)
    set("itemID",row.first)
    set("alternateID",row.second)
    set("purchaseID",row.recommended)
    set("priority",row.priority)
    set("exclusiveGroup",row.group)
    state.changed=changed
    return changed
end
