"""Assemble the WA host with the exact core used by the packaged addon."""
import argparse
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "scripts"))
from shared import sources


def text(name):
    return (HERE / name).read_text(encoding="utf8").strip()


def generate():
    nodes = json.loads((HERE / "layout.json").read_bytes())
    from copy import deepcopy
    template = next(n for n in nodes if n.get("_row") == 29)
    parent = next(n for n in nodes if n["id"] == template["parent"])
    for index, name, uid, icon in ((45, "FCC | 回蓝符文", "fccRuneV020", 134417),
                                   (46, "FCC | 防御药水", "fccDefPV020", 134758),
                                   (47, "FCC | 主手灌注", "fccImbMH020", 134937),
                                   (48, "FCC | 副手灌注", "fccImbOH020", 134937),
                                   (49, "FCC | 初级威力", "fccForce021", 134400),
                                   (50, "FCC | 黑标美味朗姆酒", "fccRum021", 134400),
                                   (51, "FCC | 龙息红椒", "fccChili021", 134400),
                                   (52, "FCC | 暗影之油", "fccShadowOil021", 134400),
                                   (53, "FCC | 工兵炸药", "fccSapper01", 132788),
                                   (54, "FCC | 手榴弹", "fccGrenad01", 132788),
                                   (55, "FCC | 炸弹", "fccBomb0001", 132788),
                                   (56, "FCC | 炸药", "fccDynami01", 132788),
                                   (57, "FCC | 简易投掷手雷", "fccEZGren01", 132788),
                                   (58, "FCC | 简易投掷炸弹", "fccEZBomb01", 132788),
                                   (59, "FCC | 简易投掷炸药", "fccEZDyna01", 132788),
                                   (60, "FCC | 奥术炸弹", "fccArcBmb01", 132788),
                                   (61, "FCC | 治疗石", "fccHealth01", 135230),
                                   (62, "FCC | 元素清除药水", "fccPurge001", r"Interface\Icons\INV_Alchemy_80_Potion02Blue")):
        source_row = 32 if index in (47,48,52) else 1 if index in (49,50,51) else 29
        template = next(n for n in nodes if n.get("_row") == source_row)
        parent = next(n for n in nodes if n["id"] == template["parent"])
        node = deepcopy(template)
        node.update(_row=index, id=name, uid=uid, displayIcon=icon)
        nodes.append(node)
        children = parent["controlledChildren"]
        children[str(len(children)+1)] = name
    chunks = ["local function install(ns)"]
    for _, source in sources():
        chunks.append("(function(...)\n" + source + "\nend)(\"FCC\", ns);")
    chunks.extend(["end", text("Adapter.lua")])
    root = next(node for node in nodes if not node.get("parent"))
    # The 1.4.22 root editor walks the leaves. Declare each control on one stable leaf.
    controls = next(node for node in nodes if node.get("_row") == 1)
    keys = ("showDefensive", "showSpecial", "showCombat")
    controls["authorOptions"] = {str(i): deepcopy(opt) for i, opt in enumerate(
        (opt for opt in root["authorOptions"].values() if opt.get("key") in keys), 1)}
    # Keep the two legacy keys valid without adding interactive controls.
    for key in ("showBurst", "showEmergency"):
        root["authorOptions"][str(len(root["authorOptions"]) + 1)] = {
            "type": "space", "key": key, "default": False}
    controls["config"] = {key: root["config"][key] for key in keys}
    panel_options = [
        dict(key="showPanel", type="toggle", default=True, name="显示消耗品面板 / Show consumable panel"),
        dict(key="hideOutsideRaid", type="toggle", default=False, name="非团队时自动隐藏（单人和普通小队） / Hide outside raid groups"),
        dict(key="hideInCombat", type="toggle", default=False, name="战斗中隐藏上方消耗品栏 / Hide main rows in combat"),
        dict(key="hideCombatBarInCombat", type="toggle", default=False, name="战斗中隐藏下方战斗快捷栏 / Hide lower combat bar in combat"),
        dict(key="hideActiveBuffs", type="toggle", default=False, name="隐藏已生效的增益图标 / Hide active buff icons"),
        dict(key="showLastFiveMinutes", type="toggle", default=False,
             name="↳ 隐藏时，剩余 5 分钟内重新显示 / Show hidden buffs in the last 5 min",
             useDesc=True, desc="仅在隐藏已生效的增益图标时生效。 / Requires Hide active buff icons."),
        dict(key="layoutMode", type="select", default=1, name="网格排列方式 / Grid layout",
             values={"1":"固定列数 / Fixed columns", "2":"固定行数 / Fixed rows"}),
        dict(key="maxColumns", type="range", default=8, min=1, max=30, step=1, name="每组列数 / Columns per group"),
        dict(key="maxRows", type="range", default=2, min=1, max=30, step=1, name="每组行数 / Rows per group"),
        dict(key="separateWeapons", type="toggle", default=True, name="武器涂层在下方独立排列 / Separate weapon grid below"),
        dict(key="iconSpacing", type="range", default=6, min=0, max=24, step=1, name="图标间距 / Icon spacing"),
    ]
    for option in panel_options:
        controls["authorOptions"][str(len(controls["authorOptions"])+1)] = option
        controls["config"][option["key"]] = option["default"]
    controls["authorOptions"][str(len(controls["authorOptions"])+1)] = {
        "type": "description", "fontSize": "medium",
        "text": ("欢迎在 CurseForge 或新手盒子的 FCC 页面留言，也可以在游戏内联系我。每条反馈我都会认真看，并及时更新光环。\n"
                 "Leave a comment on FCC’s CurseForge or WCLBox page, or message me in game. "
                 "I read every comment and update the aura promptly.\n"
                 f"游戏内联系 / In game  {root['author']}")}
    for node in nodes:
        if node["regionType"] == "dynamicgroup":
            node["customGrow"] = text("Grow.lua")
        if not node.get("parent"):
            node["actions"]["init"].update(do_custom=True, custom="\n".join(chunks))
        if "_row" in node:
            index = node.pop("_row")
            if index not in (43,44):
                for condition in node.get("conditions", {}).values():
                    check = condition["check"]
                    if check.get("variable") == "enchanted" and check.get("trigger") == 1:
                        check.update(trigger=2, variable="activeEffect")
            node["actions"]["init"].update(do_custom_load=True, do_custom_unload=True,
                customOnLoad=text("Load.lua").replace("__ROW__", str(index)),
                customOnUnload="if aura_env.fcc then aura_env.fcc.detach(aura_env.fccIndex); aura_env.fcc=nil end")
            node["triggers"]["2"]["trigger"]["custom"] = text("Trigger.lua")
    return {node["id"]: node for node in nodes}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--libs", type=Path, required=True, help="ForeverAuras/Libs directory")
    parser.add_argument("--out", type=Path, default=HERE / "dist")
    args = parser.parse_args()
    from codec import export
    args.out.mkdir(parents=True, exist_ok=True)
    export(generate(), args.libs, args.out / "import.txt")
