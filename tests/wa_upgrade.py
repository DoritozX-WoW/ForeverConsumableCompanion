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
    data=generate()
    shape=sorted((node["id"],node["uid"],node.get("parent")) for node in data.values())
    signature=hashlib.sha256(json.dumps(shape,ensure_ascii=False).encode()).hexdigest()
    assert signature=="8ea698e85fae2e49ef277d1ca2df1ffc4a2607663320c84d46efc6ecfb37fcd9", "Existing beta.1 display IDs, UIDs or parents changed"
    for burst,emergency in itertools.product((False,True),repeat=2):
        old={"showBurst":burst,"showEmergency":emergency,"language":3,"expiryWarning":17,"x":37,"scale":1.25}
        addon=client(False,old)
        assert addon.ns.config.showCombat==(burst or emergency)
        assert addon.ns.config.x==37 and addon.ns.config.scale==1.25
        w=client(True)
        w.loadstring("Private={};"+types+"\n}")()
        w.validate=w.loadstring(validate)()
        w.hostSetter=w.loadstring(setter)()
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
                assert(loadstring(leaf.actions.init.customOnUnload))()
                aura_env={id=leaf.id,region=region,config=leaf.config,saved=saved}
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
        """)()
        subset=("burst" if burst else "emergency") if burst!=emergency else None
        assert addon.ns.config.combatSubset==subset
    print("PASS beta.1 UID hierarchy, host validation, four legacy settings, native checkbox edits and persistence")

if __name__=="__main__":
    main(Path(sys.argv[1]))
