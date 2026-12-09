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
                                   (52, "FCC | 暗影之油", "fccShadowOil021", 134400)):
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
    # 1.4.22 的根组选项页遍历叶节点。在固定叶节点声明一次，避免合并出重复复选框。
    controls = next(node for node in nodes if node.get("_row") == 1)
    keys = ("showDefensive", "showSpecial", "showCombat")
    controls["authorOptions"] = {str(i): deepcopy(opt) for i, opt in enumerate(
        (opt for opt in root["authorOptions"].values() if opt.get("key") in keys), 1)}
    # 旧根组的配置由宿主按声明的键验证。这两个非交互项只保留旧值，不创建开关。
    for key in ("showBurst", "showEmergency"):
        root["authorOptions"][str(len(root["authorOptions"]) + 1)] = {
            "type": "space", "key": key, "default": False}
    controls["config"] = {key: root["config"][key] for key in keys}
    for node in nodes:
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
