"""Exercise the addon and emitted WA against the real engine in Lua 5.1 clients."""
from parity import ROOT, client, plain

PROFILES = {
    "WARRIOR": [11650, 11657, 11670], "PALADIN": [11486, 11541, 11559],
    "HUNTER": [11372, 11371, 11370], "ROGUE": [11580, 11573, 11572],
    "PRIEST": [11608, 11615, 11622], "SHAMAN": [11326, 11363, 11362],
    "MAGE": [11582, 11594, 11601], "WARLOCK": [11629, 11636, 11637],
    "DRUID": [11328, 11347, 11347, 11340],
}


def exercise():
    live = client(False)
    live.loadstring("""
        world.map=1; world.slots={[16]=10}; world.shadow=false
        world.bag=setmetatable({}, {__index=function() return 2 end})
        world.charges={}
        for id in pairs(ns.data.multiUse) do world.charges[id]={3,5} end
    """)()
    games = [client(False), client(True)]
    for g in games:
        g.loadstring("""
            function disarmed()
                for _,r in ipairs(ns.engine.rows) do
                    if r.button then
                        for _,key in ipairs({"type1","type2","item1","item2","target-slot1","target-slot2","unit1","unit2"}) do
                            assert(r.button:GetAttribute(key)==nil,key)
                        end
                    end
                end
            end
            ns.config.roleMode=5
            change()
            world.bag={[13452]=1}; send("PLAYER_ENTERING_WORLD")
            originalCount=C_Item.GetItemCount
            if states then
                local page=FCCDeveloperPreviewController.launcher
                local button=page.children[1]
                button.scripts.OnClick(button)
            else
                SlashCmdList.FOREVERCONSUMABLECOMPANION("test")
            end
            disarmed()
            client.drain()
            assert(ns.config.roleMode==5 and ns.preview and ns.panelShown)
            assert(ns.previewTitle():find(ns.locale().WARRIOR,1,true))
            assert(ns.locale().preview:find("开发者",1,true))
            assert(C_Item.GetItemCount==originalCount)
        """)()
    for class_index, (name, trees) in enumerate(PROFILES.items(), 1):
        for spec_index, tree in enumerate(trees, 1):
            live.world["class"], live.world.tree = name, tree
            live.world.power = (3 if spec_index == 2 else 1) if tree == 11347 else 0
            live.send("PLAYER_ENTERING_WORLD")
            expected = plain(live.snapshot())
            for g in games:
                g.ns.selectPreview("class", class_index)
                g.ns.selectPreview("spec", spec_index)
                g.client.drain()
                assert g.ns.engine.preset() == live.ns.engine.preset()
                for i, preview in plain(g.snapshot()).items():
                    for key in ("visible","priority","first","alternate","buy","gains","group","stacks"):
                        assert preview.get(key) == expected[i].get(key), (name, spec_index, i, key)
                g.disarmed()

    for g in games:
        g.loadstring("""
            local c=FCCDeveloperPreviewController
            -- Drive the actual class dropdown and one specialization through their buttons.
            local function pick(field,option)
                local button=c.panel.buttons[field]
                button.scripts.OnClick(button)
                local entry=c.panel.menu.children[option]
                assert(entry:IsShown() and entry.text)
                entry.scripts.OnClick(entry)
                client.drain()
            end
            pick(1,1); pick(2,2); pick(5,2); pick(6,6); pick(7,6)
            assert(ns.engine.rows[17].activeCoat.id==2506 and ns.engine.rows[18].activeCoat.id==2506)
            disarmed()
            pick(1,7); pick(2,2); pick(3,1); pick(4,3); pick(5,2); pick(6,3); pick(7,3)
            assert(ns.previewTitle():find(ns.locale().tree11594,1,true))
            ns.config.language=3;change();client.drain()
            assert(c.panel.title.text=="Preview · Mage · Fire")
            assert(c.panel.close.text=="Exit preview")
            ns.config.language=2;change();client.drain()
            assert(ns.engine.rows[1].missing and not ns.engine.rows[1].first)
            assert(ns.engine.rows[6].effect.expires==GetTime()+10)
            assert(ns.engine.rows[32].activeCoat.id==2627 and ns.engine.rows[33].activeCoat.id==2627)
            pick(5,3); assert(not ns.engine.rows[33].activeCoat)
            pick(5,4); assert(not ns.engine.rows[32].activeCoat)
            pick(5,1); pick(6,2); assert(ns.engine.coatings[16].id==25 and not ns.engine.coatings[17].id)
            pick(4,2); assert(ns.engine.rows[6].effect.expires==GetTime()+1800)
            pick(4,3); client.advance()
            assert(not ns.engine.rows[6].effect)
            world.class,world.tree,world.shadow="PRIEST",11608,false
            world.bag={[13452]=3};world.auras={{spellId=3593,auraInstanceID=22,duration=1800,timeMod=1,expirationTime=GetTime()+111}}
            world.enchant={[0]={{hasEnchant=true,enchantType=2,enchantID=2627,timeLeft=45000}}}
            send("BAG_UPDATE_DELAYED");send("ACTIVE_TALENT_GROUP_CHANGED")
            assert(ns.engine.preset()=="MAGE")
            world.combat=true
            send("PLAYER_REGEN_DISABLED")
            ns.selectPreview("class",4)
            assert(ns.engine.preset()=="MAGE")
            if states then ns.closePreview() else SlashCmdList.FOREVERCONSUMABLECOMPANION("test off") end
            assert(ns.preview and c.pendingExit); disarmed()
            world.combat=false; send("PLAYER_REGEN_ENABLED")
            assert(not ns.preview and not ns.previewDisarmed and not c.panel:IsShown())
            local class,tree,role=ns.engine.preset()
            assert(class=="PRIEST" and tree==11608 and role=="tank")
            assert(ns.config.roleMode==5 and not ns.config.preview and not ns.config.test)
            assert(ns.engine.counts[13452]==3 and ns.engine.rows[20].effect.expires==GetTime()+111)
            assert(ns.engine.coatings[16].expires==GetTime()+45)
            local r=ns.engine.rows[1]
            assert(r.first==13452 and r.button:GetAttribute("item1")=="item:13452")
            world.combat=true; ns.openPreview(); assert(not ns.preview)
            world.combat=false; ns.openPreview(); disarmed()
            client.drain(); c.panel.close.scripts.OnClick();client.drain()
            assert(C_Item.GetItemCount==originalCount and not ns.preview)
        """)()

    # Join the addon to an already active standalone WA session.
    wa = games[1]
    wa.ns.openPreview()
    wa.addon = wa.loadstring("return {}")()
    for name in (ROOT / "ForeverConsumableCompanion.toc").read_text(encoding="utf8").splitlines():
        if name.endswith(".lua"):
            wa.loadfile(name)("ForeverConsumableCompanion", wa.addon)
    wa.send("ADDON_LOADED","ForeverConsumableCompanion")
    wa.loadstring("""
        assert(addon.preview and ns.preview)
        addon.selectPreview("class",5); client.drain()
        assert(addon.engine.preset()=="PRIEST" and ns.engine.preset()=="PRIEST")
        SlashCmdList.FOREVERCONSUMABLECOMPANION("test off");client.drain()
        assert(not addon.preview and not ns.preview)
        addon.openPreview();client.drain()
        assert(not ForeverConsumableCompanionDB.preview and not ns.controlEnv.config.preview)
    """)()
    fresh = client(False, plain(wa.ForeverConsumableCompanionDB))
    fresh.send("PLAYER_ENTERING_WORLD")
    assert fresh.ns.preview is None and fresh.FCCDeveloperPreviewController.state is None
    assert client(True).FCCDeveloperPreviewController.state is None
    print("PASS all 28 previews against live engine inputs, both hosts, clicks, timers, combat exit, shared session and reload")


if __name__ == "__main__":
    exercise()
