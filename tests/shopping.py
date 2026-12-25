"""Exercise the visible native frames, WA trigger states and root Custom Options."""
import argparse
import itertools
import json
import re
from pathlib import Path
from parity import ROOT, client, plain

TREES = {
    "DRUID": (11328, 11347, 11340), "HUNTER": (11372, 11371, 11370),
    "MAGE": (11582, 11594, 11601), "PALADIN": (11486, 11541, 11559),
    "PRIEST": (11608, 11615, 11622), "ROGUE": (11580, 11573, 11572),
    "SHAMAN": (11326, 11363, 11362), "WARLOCK": (11629, 11636, 11637),
    "WARRIOR": (11650, 11657, 11670),
}
CATEGORIES = ("core", "showDefensive", "showSpecial", "showCombat")
REPORT = ROOT / "docs" / "shopping-profiles.md"
SETUP = r"""
function empty(class,tree,power)
    world.class,world.tree,world.power,world.level=class,tree,power,60
    world.map,world.shadow,world.auraLocked,world.combat=1,false,false,false
    world.bag,world.auras,world.charges,world.enchant={},{},{},{}
    world.slots={[16]=10}
    if class=="ROGUE" or tree==11657 or tree==11363 then world.slots={[16]=7,[17]=7}
    elseif class=="WARRIOR" or class=="PALADIN" then world.slots[16]=tree==11541 and 4 or 7
    elseif class=="PRIEST" then world.slots[16]=4 end
    send("PLAYER_ENTERING_WORLD")
end
function switches(d,s,c,m)
    local cfg=ns.config
    if states then
        -- The root options editor writes to the control leaf and reloads it.
        local env=ns.controlEnv
        local leaf=defs[env.id]
        local root=defs[ns.root]
        root.config.showMissing=m
        cfg=leaf.config
        cfg.showDefensive,cfg.showSpecial,cfg.showCombat=d,s,c
        aura_env=env
        assert(loadstring(leaf.actions.init.customOnLoad))()
    else
        cfg.showMissing=m
        cfg.showDefensive,cfg.showSpecial,cfg.showCombat=d,s,c
        ns.configure()
    end
    client.drain()
end
function checkRestockFilters()
    local class,tree,role=ns.engine.preset()
    assert(select(3,ns.engine.shoppingPreset(1))==role)
    for mode=1,7 do
        local found={}
        ns.engine.eachProfileItem(mode,function(id)
            local data=ns.recommendations
            assert(data.phase[id]~="blocked")
            if data.acquisition[id]=="trade" or data.auctionAlso[id] then found[id]=true end
        end)
        assert(next(found) and not found[19013])
        if class=="WARRIOR" or class=="ROGUE" then assert(not found[13444]) end
        local c,t,r=ns.engine.preset()
        assert(c==class and t==tree and r==role and ns.config.roleMode==1)
    end
end
function visible()
    local result={}
    for i,r in ipairs(ns.engine.rows) do
        local shown
        if states then shown=states[i][""] and states[i][""].show else shown=r.visible end
        if shown then
            assert(r.show)
            if r.missing then assert(r.recommended and not r.first and not r.second) end
            result[i]={r.category,r.recommended or r.first,r.missing}
        else
            assert(not r.first and not r.recommended or r.cfg.mode=="buff")
        end
    end
    return result
end
function tooltipText(i)
    local b=ns.engine.rows[i].button
    b.scripts.OnEnter(b)
    local t=table.concat(client.lines(),"\n")
    b.scripts.OnLeave(b)
    return t
end
"""

def main(atlas=None):
    games = [client(False), client(True)]
    for g in games:
        g.loadstring(SETUP)()
    a,w=games
    entries={}
    scenarios=0
    for cls, trees in TREES.items():
        for tree in trees:
            for power in ((3,1) if tree==11347 else (0,)):
                for g in games:
                    g.empty(cls,tree,power)
                key=f"{tree}/{a.ns.engine.preset()[2]}"
                a.checkRestockFilters()
                opts = (True,True,False,True)
                for flags in (opts, *itertools.product((False,True), repeat=4)):
                    for g in games:
                        g.switches(*flags)
                    left,right = (plain(g.visible()) for g in games)
                    assert left==right,(key, flags,left,right)
                    rows = [left[i] for i in sorted(left) if left[i].get(2)]
                    for r in rows:
                        assert flags[3] and r[3] and (r[1]=="core" or flags[CATEGORIES.index(r[1])-1])
                    if flags[-1] and not any(flags[:3]):
                        assert rows, key
                    if flags==opts:
                        entries[key]=(a.ns.zhCN[cls]+a.ns.zhCN["tree"+str(tree)]
                                      +({1:"（熊）",3:"（猫）"}.get(power,"")), rows)
                    if flags[0] and flags[3]:
                        assert left[50][2]==(18284 if key.endswith("/healer") or tree==11622 else 21151)
                    else:
                        assert 50 not in left
                    if tree==11622 and flags[0] and flags[3]:
                        assert left[20][2]==250329 and left[22][2]==20004
                    if tree in (11670,11541) and flags[3]:
                        assert left[20][1]=="core" and left[20][2]
                    if tree==11622 and not flags[1] and flags[3]:
                        assert left[27][2]==11563 and left[19][2]==8423 and 51 not in left
                    scenarios+=1
    for host in games:
        host.empty("PRIEST",11622,0)
        host.switches(True,True,False,True)
        host.loadfile("tests/shopping_events.lua")(host.ns)
    if atlas:
        names=json.loads(Path(atlas).read_bytes())
        lines=["# 28 种专精与形态的空背包清单 · 2026-12-15", "",
               "以下为 60 级、非海加尔、无已有增益、默认设置的模拟 UI 输出。括号内为国服物品 ID。空栏代表该条件下无独立推荐。战斗分类默认关闭。",
               "测试装备为单主手。盗贼、狂暴战和增强萨采用双持，双手使用同一种涂层时按槽位分别计入。装备、已生效的增益和实际库存会改变清单。", "",
               "| 专精与形态 | 核心推荐 | 防御与生存 | 特殊增益 | 战斗 |",
               "|---|---|---|---|---|"]
        for key,(label,rows) in entries.items():
            columns=["、".join(f"{names[str(r[2])]['name']} ({r[2]})" for r in rows if r[1]==cat)
                     or "—" for cat in CATEGORIES]
            lines.append("| "+" | ".join([f"{label} `{key}`", *columns])+" |")
        REPORT.write_text("\n".join(lines)+"\n",encoding="utf8")
    else:
        checked={}
        for line in REPORT.read_text(encoding="utf8").splitlines():
            m=re.search(r"`(\d+/\w+)`",line)
            if m:
                cols=line.strip("| ").split("|")[1:]
                checked[m[1]]=[[int(i) for i in re.findall(r"\((\d+)\)",col)] for col in cols]
        assert set(checked)==set(entries)
        for key,(_,rows) in entries.items():
            assert checked[key]==[[r[2] for r in rows if r[1]==c] for c in CATEGORIES], key
    print(f"PASS {len(entries)} profiles; {scenarios} paired scenarios, {scenarios*len(a.ns.engine.rows)} row visibility checks")

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--atlas", help="Regenerate the report with official Simplified Chinese item names")
    main(parser.parse_args().atlas)
