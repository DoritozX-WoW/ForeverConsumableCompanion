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
    chunks = ["local function install(ns)"]
    for _, source in sources():
        chunks.append("(function(...)\n" + source + "\nend)(\"FCC\", ns);")
    chunks.extend(["end", text("Adapter.lua")])
    for node in nodes:
        if not node.get("parent"):
            node["actions"]["init"].update(do_custom=True, custom="\n".join(chunks))
        if "_row" in node:
            index = node.pop("_row")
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
