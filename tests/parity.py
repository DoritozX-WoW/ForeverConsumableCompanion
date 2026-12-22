"""Drive both public host entry points in independent Lua 5.1 clients."""
import sys
from pathlib import Path
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "wa"))
from build import generate


def lua_table(vm, value):
    if isinstance(value, dict):
        return vm.table_from({int(k) if str(k).isdigit() else k: lua_table(vm, v)
                              for k, v in value.items()})
    return value


def plain(value):
    if hasattr(value, "items"):
        return {k: plain(v) for k, v in value.items()}
    return value


def client(is_wa, saved=None):
    vm = LuaRuntime(unpack_returned_tuples=True)
    g = vm.globals()
    vm.execute('client=dofile("tests/client.lua"); function send(...) client.fire(...);client.drain() end')
    if is_wa:
        g.defs = lua_table(vm, generate())
        vm.execute("""
            local factories={}
            local triggers={}
            states={}
            function replaceTriggerEnv(old,new)
                for _,t in ipairs(triggers) do if t.env==old then t.env=new; return end end
                error("Missing trigger environment")
            end
            WeakAuras={
                GetData=function(id)return defs[id] end, IsAuraLoaded=function(id)return defs[id] and defs[id].regionType=="icon" end,
                LoadFunction=function(s)
                    if not factories[s] then factories[s]=assert(loadstring(s))() end
                    return factories[s]
                end,
                ScanEvents=function(name,sender)
                    for _,t in ipairs(triggers) do
                        aura_env=t.env; t.trigger(t.state,name,sender)
                    end
                end,
            }
            for id,def in pairs(defs) do
                if def.regionType=="icon" then
                    aura_env={id=id,region=CreateFrame("Frame"),config=def.config}
                    assert(loadstring(def.actions.init.customOnLoad))()
                    ns=aura_env.fcc
                    local state={}
                    states[aura_env.fccIndex]=state
                    triggers[#triggers+1]={env=aura_env,state=state,
                        trigger=assert(loadstring("return "..def.triggers[2].trigger.custom))()}
                end
            end
            client.drain()
            function change()
                local root=defs[ns.root]
                for k in pairs(root.config) do root.config[k]=ns.config[k] end
                for k in pairs(ns.controlEnv.config) do ns.controlEnv.config[k]=ns.config[k] end
                ns.schedule()
            end
        """)
    else:
        g.ns = vm.table()
        if saved is not None:
            g.ForeverConsumableCompanionDB = lua_table(vm, saved)
        for path in (ROOT / "ForeverConsumableCompanion.toc").read_text(encoding="utf8").splitlines():
            if path.endswith(".lua"):
                vm.execute((ROOT / path).read_text(encoding="utf8"), "ForeverConsumableCompanion", g.ns)
        vm.execute('client.fire("ADDON_LOADED","ForeverConsumableCompanion"); change=ns.configure')
    vm.execute("""
        function snapshot()
            local result={}
            for index,r in ipairs(ns.engine.rows) do
                local state=states and states[index][""]
                if states then
                    if state and state.show then
                        assert(state.itemID==r.first and state.alternateID==r.second and state.purchaseID==r.recommended)
                        assert(state.priority==r.priority and state.exclusiveGroup==r.group)
                        assert(state.stacks==r.stacks)
                    end
                end
                local b=r.button
                local visible
                if states then visible=state and state.show else visible=r.visible end
                result[index]={visible=not not visible,show=not not r.show,category=r.category, first=r.first, alternate=r.second, stacks=r.stacks,
                    buy=r.recommended, priority=r.priority, group=r.group, spell=r.effect and r.effect.spell,
                    gains=ns.engine.gains(r.first or r.recommended,r.effect),
                    alternateGains=ns.engine.gains(r.second,r.effect),
                    left=b and b:GetAttribute("item1"),right=b and b:GetAttribute("item2")}
            end
            return result
        end
        function scenario(class,tree,power,mode)
            world.class,world.tree,world.power=class,tree,power
            world.shadow=false
            world.level=mode==2 and 42 or 60
            world.map=mode==3 and 1 or 2482
            world.auraLocked=mode==4
            world.auras={}
            if mode==3 then
                for i,s in ipairs({1250920,17626,10692,27841,15473}) do
                    world.auras[i]={auraInstanceID=i,spellId=s,name="Effect "..s,icon=s,
                                    duration=1800,expirationTime=41000,timeMod=1}
                end
            end
            for _,list in ipairs(ns.data.lists) do
                for _,id in ipairs(list) do world.bag[id]=(mode==1 or id%5==0) and 3 or 0 end
            end
            for _,rows in pairs(ns.recommendations.profiles) do
                for _,rec in pairs(rows) do
                    for _,id in ipairs(rec.order) do world.bag[id]=(mode==1 or id%5==0) and 3 or 0 end
                end
            end
            world.charges={[20748]={3,5},[20749]={2,4}}
            world.restrictedChargeID=mode==4 and 20748 or nil
            ns.config.showCombat=true; ns.config.showArthas=true
            ns.config.showMissing=mode~=4; ns.config.language=mode%2==0 and 2 or 3
            ns.config.coatingClickMode=1+(mode%3)
            change();send("PLAYER_ENTERING_WORLD")
            return snapshot()
        end
    """)
    return g


def main():
    addon, wa = client(False), client(True)
    for host in (addon, wa):
        host.scenario("PRIEST", 11608, 0, 1)
        host.ns.config.coatingClickMode = 1
        host.loadfile("tests/oil_bottles.lua")(host.ns)
    trees = {"MAGE":[11582,11594,11601],"DRUID":[11328,11347,11340],"HUNTER":[11372,11371,11370],
             "PALADIN":[11486,11541,11559],"PRIEST":[11608,11615,11622],"ROGUE":[11580,11573,11572],
             "SHAMAN":[11326,11363,11362],"WARLOCK":[11629,11636,11637],"WARRIOR":[11650,11657,11670]}
    scenarios = comparisons = 0
    seen = set()
    for cls, tabs in trees.items():
        for tree in tabs:
            for power in ([1,3] if tree==11347 else [0]):
                for mode in range(1,5):
                    args = cls, tree, power, mode
                    a, w = plain(addon.scenario(*args)), plain(wa.scenario(*args))
                    for index, row in a.items():
                        assert row==w[index], (args, index, row, w[index])
                        for name in ("gains","first","buy","group","spell","right"):
                            if row.get(name): seen.add(name)
                    comparisons += len(a)
                    scenarios += 1
                addon.scenario(cls, tree, power, 1)
                role = addon.ns.engine.preset()[2]
                if role == "caster":
                    expected = 250337
                elif role == "healer":
                    expected = 250337 if cls == "SHAMAN" else 250338
                else:
                    expected = 13452
                for host in (addon, wa):
                    host.scenario(cls, tree, power, 1)
                    flask = (13510 if role in ("tank", "tankcaster") else 13511 if role == "healer"
                             else 274274 if cls in ("WARRIOR", "HUNTER", "ROGUE") or (cls == "DRUID" and power == 3)
                             else 13512)
                    flask_row = host.ns.engine.rows[6]
                    assert flask_row.show and flask_row.first == flask, (cls, tree, power, flask)
                    assert all(not host.ns.engine.rows[i].show for i in range(7, 11))
                    host.wipe(host.world.bag)
                    host.send("BAG_UPDATE_DELAYED")
                    assert flask_row.missing and flask_row.recommended == flask and flask_row.first is None
                    row = host.ns.engine.rows[1]
                    assert row.missing and row.recommended == expected and row.first is None, (cls, tree, power)
                    for item in (250337, 250338, 250348, 250351, 13452):
                        host.world.bag[item] = 1
                    host.send("BAG_UPDATE_DELAYED")
                    assert row.first == expected and not row.missing, (cls, tree, power)
                    host.world.bag[13452] = None
                    host.send("BAG_UPDATE_DELAYED")
                    if role in ("melee", "tank", "tankcaster"):
                        assert row.first == 250351, (cls, tree, power)

    for host in (addon, wa):
        host.scenario("PRIEST", 11622, 0, 1)
        host.wipe(host.world.bag)
        host.world.bag[13452] = 1
        host.send("BAG_UPDATE_DELAYED")
        row = host.ns.engine.rows[1]
        assert row.first == 13452 and not row.missing
        host.world.bag[250337] = 1
        host.world.bag[250338] = 1
        host.send("BAG_UPDATE_DELAYED")
        assert row.first == 250337
        host.loadstring("""
            world.auras={{spellId=10157,name="Intellect",auraInstanceID=1,duration=1800,expirationTime=41000}}
            send("UNIT_AURA","player",{isFullUpdate=true})
        """)()
        assert row.first == 250338
        host.loadstring("""
            world.auras={{spellId=ns.data.itemAura[13452],name="Mongoose",auraInstanceID=2,duration=1800,expirationTime=41000}}
            send("UNIT_AURA","player",{isFullUpdate=true})
        """)()
        assert row.effect.spell == host.ns.data.itemAura[13452] and row.first == 13452 and not row.missing
        host.wipe(host.world.auras)
        host.wipe(host.world.bag)
        for item in (250337, 250338, 250348, 250351):
            host.world.required[item] = 55
        host.world.required[13452] = 46
        host.world.level = 50
        host.send("PLAYER_ENTERING_WORLD")
        assert row.recommended == 13452
    assert seen=={"gains","first","buy","group","spell","right"}
    for host in (addon, wa):
        rows = plain(host.scenario("PRIEST",11608,0,1))
        i = next(i for i, r in rows.items() if r.get("first")==20748)
        assert rows[i]["stacks"] == 8
        host.world.charges[20748][1] = 2
        host.send("ITEM_COUNT_CHANGED",20748)
        assert plain(host.snapshot())[i]["stacks"] == 7
        host.world.noChargeID = 20748
        host.send("BAG_UPDATE_DELAYED")
        assert plain(host.snapshot())[i]["stacks"] == 2
    for is_wa in (False, True):
        host = client(is_wa)
        rows = plain(host.scenario("PRIEST", 11608, 0, 1))
        index = next(i for i, row in rows.items() if row.get("first") == 20748)
        host.ns.config.language = 2 if is_wa else 3
        host.change()
        host.client.drain()
        host.loadfile("tests/tooltip.lua")(host.ns, host.client, host.ns.engine.rows[index])
    for host in (addon, wa):
        host.loadfile("tests/raid_consumables.lua")(host.ns, host.client)
    for is_wa in (False, True):
        host = client(is_wa)
        host.loadfile("tests/last_five_minutes.lua")(host.ns, host.client)
        host = client(is_wa)
        host.loadfile("tests/combat_bar.lua")(host.ns, host.client)
        host = client(is_wa)
        host.loadfile("tests/raid_visibility.lua")(host.ns, host.client)
        host = client(is_wa)
        host.loadfile("tests/enchant_display.lua")(host.ns, host.client)
        host.loadfile("tests/natural_flasks.lua")(host.ns, host.client)
    print(f"PASS {scenarios} paired inputs, {comparisons} row comparisons")


if __name__=="__main__":
    main()
