"""Replay beta.1 config retention and editing with the pinned host validator and setter."""
import hashlib
import itertools
import json
import sys
from pathlib import Path
from parity import client, generate

def source(path, first, last):
    text=path.read_text(encoding="utf8")
    return text[text.index(first):text.index(last,text.index(first))]

def main(codec):
    lib=codec/"ForeverAuras"
    editor=codec/"ForeverAurasOptions"/"AuthorOptions.lua"
    text=(lib/"ForeverAuras.lua").read_text(encoding="utf8")
    start=text.index("local function customOptionIsValid")
    end=text.index("\nend\n",text.index("for i = #options, 1, -1 do",start))+5
    validate=text[start:end]+"\nreturn validateUserConfig"
    setter=source(editor,"local function setUser(data, option)","local function setStr")+"\nreturn setUser"
    types=source(lib/"Types.lua","Private.author_option_classes = {","\n}")
    dynamic = (lib/"RegionTypes"/"DynamicGroup.lua").read_text(encoding="utf8")
    native = dynamic.split("  CUSTOM = function(data)\n    local growStr",1)[1].split("\n  end\n}",1)[0]
    native = "return function(data)\n    local growStr"+native+"\nend"
    data=generate()
    root = next(n for n in data.values() if not n.get("parent"))
    assert all("EoF" in node["author"] for node in data.values())
    feedback = [opt["text"] for node in data.values() for opt in node.get("authorOptions", {}).values()
                if opt.get("type") == "description" and "CurseForge" in opt["text"]]
    assert len(feedback) == 1 and "新手盒子" in feedback[0] and root["author"] in feedback[0]
    assert root["version"] > 5 and all((n["version"], n["semver"]) == (root["version"], root["semver"]) for n in data.values())
    for node in data.values():
        init = node.get("actions", {}).get("init", {}).get("customOnLoad", "")
        if "factory(env,43," in init or "factory(env,44," in init:
            assert node["triggers"]["activeTriggerMode"] == 2 and node["iconSource"] == -1
            assert node["progressSource"]["1"] == -1 and node["subRegions"]["2"]["text_text"] == "%2.p"
            assert all(c["check"]["trigger"] == 2 for c in node["conditions"].values())
    additions={n["uid"] for n in data.values() if any("factory(env,"+str(i)+"," in n.get("actions",{}).get("init",{}).get("customOnLoad","") for i in range(53,63))}
    assert len(additions)==10 and {"fccHealth01","fccPurge001"} <= additions and len({n["uid"] for n in data.values()})==len(data)
    shape=sorted((node["id"],node["uid"],node.get("parent")) for node in data.values() if node["uid"] not in additions)
    signature=hashlib.sha256(json.dumps(shape,ensure_ascii=False).encode()).hexdigest()
    assert signature=="8ea698e85fae2e49ef277d1ca2df1ffc4a2607663320c84d46efc6ecfb37fcd9", "Existing beta.1 display IDs, UIDs or parents changed"
    for burst,emergency in itertools.product((False,True),repeat=2):
        old={"showBurst":burst,"showEmergency":emergency,"language":3,"expiryWarning":17,"x":37,"scale":1.25}
        addon=client(False,old)
        assert addon.ns.config.hideActiveBuffs is False
        assert addon.ns.config.showLastFiveMinutes is False
        assert addon.ns.config.showCombat==(burst or emergency)
        assert addon.ns.config.x==37 and addon.ns.config.scale==1.25
        w=client(True)
        w.loadstring("Private={};"+types+"\n}")()
        w.validate=w.loadstring(validate)()
        w.hostSetter=w.loadstring(setter)()
        w.loadstring("""
            WeakAuras.split=function(s)
                local keys={}
                for key in s:gmatch("%S+") do keys[#keys+1]=key end
                return keys
            end
            L={}; Private.ActivateAuraEnvironment=function() end
            Private.GetErrorHandlerId=function() return error end
            -- WoW passes arguments through xpcall; stock Lua 5.1 needs a closure.
            local original=xpcall
            xpcall=function(fn,handler,...)
                local args={...}
                return original(function() return fn(unpack(args)) end,handler)
            end
        """)()
        w.nativeGrow=w.loadstring(native)()
        w.burst,w.emergency=burst,emergency
        w.loadstring("""
            local env=ns.controlEnv
            root=defs[ns.root]; leaf=defs[env.id]
            root.config={showBurst=burst,showEmergency=emergency,language=3,expiryWarning=17}
            root.xOffset=37; root.scale=1.25
            leaf.config={} -- the old leaf had no author options
            validate(root,root.authorOptions,root.config)
            validate(leaf,leaf.authorOptions,leaf.config)
            assert(root.config.showBurst==burst and root.config.showEmergency==emergency)
            function reloadLeaf()
                local old=ns.controlEnv
                local saved=old.saved
                local region=old.region
                aura_env=old
                assert(loadstring(leaf.actions.init.customOnUnload))()
                aura_env={id=leaf.id,region=region,config=leaf.config,saved=saved}
                replaceTriggerEnv(old,aura_env)
                assert(loadstring(leaf.actions.init.customOnLoad))()
                client.drain()
            end
            function button(key,v)
                local opt={key=key,references={{data=leaf,config=leaf.config}}}
                hostSetter(root,opt)(nil,v)
            end
            WeakAuras.Add=function(d) assert(d==leaf);reloadLeaf() end
            WeakAuras.ClearAndUpdateOptions=function(id,children) assert(id==root.id and children) end
            aura_env=env;reloadLeaf()
            world.class,world.tree,world.shadow="PRIEST",11622,false
            send("PLAYER_ENTERING_WORLD")
            assert(ns.config.language==3 and ns.config.expiryWarning==17 and root.xOffset==37 and root.scale==1.25)
            assert(leaf.config.hideActiveBuffs==false and ns.config.hideActiveBuffs==false)
            assert(leaf.config.showLastFiveMinutes==false and ns.config.showLastFiveMinutes==false)
            button("hideActiveBuffs",true)
            button("showLastFiveMinutes",true)
            reloadLeaf()
            assert(leaf.config.hideActiveBuffs and ns.config.hideActiveBuffs)
            assert(leaf.config.showLastFiveMinutes and ns.config.showLastFiveMinutes)
            button("hideActiveBuffs",false)
            assert((not not ns.engine.rows[11].show)==burst)
            assert((not not ns.engine.rows[29].show)==emergency)
            assert(ns.config.showCombat==(burst or emergency))
            button("showCombat",true)
            assert(ns.engine.rows[29].show and ns.engine.rows[11].show)
            button("showCombat",false)
            reloadLeaf()
            assert(not ns.config.showCombat and not ns.engine.rows[29].show and not ns.engine.rows[11].show)
            button("showDefensive",false)
            reloadLeaf()
            assert(not ns.engine.rows[20].show)
            button("showPanel",false)
            reloadLeaf()
            assert(not ns.panelShown and not leaf.config.showPanel)
            for i,r in ipairs(ns.engine.rows) do
                assert(not states[i][""] or not states[i][""].show, "Hidden WA row "..i)
                if r.button then assert(not r.button:IsShown()) end
            end
            button("layoutMode",2)
            button("maxRows",3)
            button("separateWeapons",false)
            button("iconSpacing",11)
            button("showPanel",true)
            assert(ns.panelShown)
            assert(leaf.config.hideOutsideRaid==false and ns.config.hideOutsideRaid==false)
            world.raid=0
            button("hideOutsideRaid",true)
            reloadLeaf()
            assert(ns.config.hideOutsideRaid and not ns.panelShown and leaf.config.showPanel)
            world.raid=10
            send("GROUP_ROSTER_UPDATE")
            assert(ns.panelShown)
            button("hideOutsideRaid",false)
            assert(leaf.config.hideInCombat==false and ns.config.hideInCombat==false)
            assert(leaf.config.hideCombatBarInCombat==false)
            button("hideCombatBarInCombat",true)
            reloadLeaf()
            assert(ns.config.hideCombatBarInCombat and not ns.config.hideInCombat)
            button("hideCombatBarInCombat",false)
            button("hideInCombat",true)
            reloadLeaf()
            assert(ns.config.hideInCombat)
            world.combat=true
            send("PLAYER_REGEN_DISABLED")
            assert(not ns.panelShown and leaf.config.showPanel)
            for i,r in ipairs(ns.engine.rows) do
                assert(not states[i][""] or not states[i][""].show)
                if r.button then assert(not r.button:IsShown() and not r.button.mouseEnabled) end
            end
            world.combat=false
            send("PLAYER_REGEN_ENABLED")
            assert(ns.panelShown and leaf.config.showPanel)
            button("hideInCombat",false)
            local points,count={},0
            for _,d in pairs(defs) do
                if d.regionType=="dynamicgroup" then
                    assert(d.grow=="CUSTOM" and d.yOffset==0 and d.selfPoint=="CENTER")
                    local grow,events=nativeGrow(d)
                    assert(events.fccX and events.fccY)
                    local active,positions={},{}
                    for i,id in pairs(ns.ids) do
                        local state=states[i][""]
                        if defs[id].parent==d.id and state and state.show then
                            active[#active+1]={region={state=state}}
                        end
                    end
                    grow(positions,active)
                    for i,child in ipairs(active) do
                        local state=child.region.state
                        assert(positions[i][1]==state.fccX and positions[i][2]==state.fccY)
                        local key=state.fccX..","..state.fccY
                        assert(not points[key]); points[key]=true; count=count+1
                    end
                end
            end
            assert(count>3)
            world.combat=true
            local i=next(ns.regions)
            ns.regions[i].protected=true
            -- Simulate a config delivery from the host while a region is protected.
            leaf.config.showPanel=false
            ns.controlEnv.config=leaf.config
            ns.schedule();client.drain()
            assert(ns.panelShown)
            world.combat=false
            send("PLAYER_REGEN_ENABLED")
            assert(not ns.panelShown)
            ns.regions[i].protected=false
            button("showPanel",true)
            assert(ns.panelShown)
        """)()
        subset=("burst" if burst else "emergency") if burst!=emergency else None
        assert addon.ns.config.combatSubset==subset
    print("PASS beta.1 UID hierarchy, host validation, four legacy settings, native checkbox edits and persistence")

if __name__=="__main__":
    main(Path(sys.argv[1]))
