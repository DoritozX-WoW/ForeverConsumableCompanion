"""Build the reviewed Forever catalogue without executing upstream code."""
import argparse
import math
import json
import re
import subprocess
import tempfile
from pathlib import Path

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
SOURCE = DATA / "consumables_sources.json"
SNAPSHOT = DATA / "consumables.json"
OUTPUT = ROOT / "Shared/GeneratedConsumables.lua"


def read(path):
    return json.loads(path.read_bytes())


def git(directory, *args):
    return subprocess.check_output(["git", "-C", str(directory), *args], text=True).strip()


def base():
    vm = LuaRuntime()
    ns = vm.table()
    vm.execute((ROOT / "Shared/Database.lua").read_text(encoding="utf8"), "FCC", ns)
    return ns.data


def extract_ts(text, symbol, names):
    match = re.search(r"(?:export )?const " + re.escape(symbol) + r" = ConsumesSpec\.create\(\{(.*?)\}\);", text, re.S)
    if not match and symbol.endswith("Build"):
        preset = re.search(r"export const "+re.escape(symbol)+r" = PresetUtils\.makePresetBuild\(.*?\n\}\);",text,re.S)
        if not preset:
            raise ValueError(f"Unknown build {symbol}")
        match = re.search(r"consumables: \{([^}]+)\}",preset[0])
    if not match:
        raise ValueError(f"Missing preset {symbol}")
    block = re.sub(r"//[^\n]*", "", match[1])
    inherited = re.match(r"\s*\.\.\.(\w+),", block)
    result = {}
    if inherited:
        if inherited[1] != "DefaultConsumables" or symbol == inherited[1]:
            raise ValueError("Unsupported inherited preset")
        result = extract_ts(text, inherited[1], names)
        block = block[inherited.end():]
    field = re.compile(r"\s*(\w+):\s*(\[[^]]*\]|Consumables\.\w+\.id|0)\s*,?")
    while block.strip():
        m = field.match(block)
        if not m:
            raise ValueError(f"Unknown TS preset expression: {block[:70]}")
        result[m[1]] = [names[x] for x in re.findall(r"Consumables\.(\w+)\.id", m[2])]
        block = block[m.end():]
    return result


def extract_siml(text, names):
    lines = re.sub(r"//[^\n]*", "", text).splitlines()
    start = lines.index("consumables:") + 1
    fields = {}
    for line in lines[start:]:
        if not line.strip():
            continue
        if not line.startswith(" "):
            break
        if line.startswith("    "):
            fields[key] += " " + line.strip()
        else:
            key, value = line.split(None, 1)
            fields[key] = fields.get(key, "") + " " + value
    mapping = {"elixir": "elixirIds", "extra": "extraIds", "flask": "flaskId", "food": "foodId",
               "conjured": "conjuredId", "resource_pot": "resourcePotId", "offensive_pot": "offensivePotId",
               "defensive_pot": "defensivePotId", "mh_imbue": "mhImbueId", "oh_imbue": "ohImbueId",
               "mh_weapon_imbue": "mhWeaponImbueId", "oh_weapon_imbue": "ohWeaponImbueId",
               "explosive": "explosiveId"}
    ignored = {"potions", "conjured_items", "swap_mh_imbue", "swap_oh_imbue", "swap_mh_weapon_imbue", "swap_oh_weapon_imbue"}
    if fields.keys() - mapping.keys() - ignored:
        raise ValueError(f"Unknown siml fields: {fields.keys() - mapping.keys() - ignored}")
    return {mapping[k]: [names[x] for x in re.findall(r"\w+", v)] for k, v in fields.items() if k in mapping}


def build(upstream, src, overrides):
    rev = git(upstream, "rev-parse", "HEAD")
    def blob(path):
        return subprocess.check_output(["git", "-C", str(upstream), "show", f"{rev}:{path}"]).decode("utf8")
    if blob("LICENSE").strip() not in (ROOT / "LICENSE").read_text(encoding="utf8"):
        raise ValueError("Upstream license changed; review before importing")
    db = json.loads(blob(src["database"]))["consumables"]
    by_id = {x["id"]: x for x in db}
    if len(by_id) != len(db) or not db:
        raise ValueError("Invalid upstream item catalogue")
    # Preserve existing CN items dropped from the current simulator export, including coating IDs.
    legacy = {x["id"]: x for x in overrides["legacyCatalogue"]["items"] if x["id"] not in by_id}
    by_id.update(legacy)
    symbols = {k: int(v) for k,v in re.findall(r"export const (\w+) = \{ id: (\d+) \};", blob("ui/features/settings/model/consumables_auto_gen.ts"))}
    tokens = json.loads(blob("sim/siml/names.json"))["items"]
    spell_data = blob("sim/core/spelldata/spells_auto_gen.go")
    spells = {}
    for m in re.finditer(r"^\s*\{ID: (\d+), Name: ([^\n]+)",spell_data,re.M):
        header=m[2]
        duration=re.search(r"DurationMs: (\d+)",header)
        refs=re.search(r"RefIDs: \[\]int32\{([^}]*)\}",header)
        labels=re.search(r"Labels: \[\]int16\{([^}]*)\}",header)
        def numbers(field):
            return [int(v) for v in re.findall(r"\d+",field[1])] if field else []
        spells[int(m[1])] = (int(duration[1]) if duration else None,numbers(refs),numbers(labels))
    food_auras = {i for i,(_,_,labels) in spells.items() if {4530,4697} <= set(labels)}
    if not {19705,1248421,1249520} <= food_auras:
        raise ValueError("Upstream food spell labels changed")
    d = base()
    if set(d.profileIDs.keys()) != set(src["profiles"]):
        raise ValueError("Source mapping does not cover all FCC profiles")
    allowed = {i for entry in overrides["availableEvidence"] for i in entry["ids"]}
    acquisition = {i: method for method, ids in overrides["acquisition"].items() for i in ids}
    blocked = set(overrides["blocked"])
    if len(acquisition) != sum(map(len, overrides["acquisition"].values())):
        raise ValueError("Each item must have one acquisition method")
    if allowed & blocked:
        raise ValueError("Conflicting phase overrides")
    if len(by_id)<len({i for xs in d.lists.values() for i in xs.values()}):
        raise ValueError("Upstream database is incomplete")
    # Match type and single stat before adding to a known row. Do not infer compound effects.
    stat_rows = {0:2,1:3,3:26,4:24,5:35,7:41,8:42,9:34,10:40,11:38,13:27,14:4,27:21,29:20,31:25,39:22}
    simple = {}
    for i,x in by_id.items():
        positive = [(j,v) for j,v in enumerate(x.get("stats",[])) if v]
        if x.get("type")!=11 or len(positive)!=1 or any(x.get("pseudoStats",[])) or any(
                x.get(k) for k in ("zoneStats","mobTypeStats","requiredProfession","classAllowlist","holiday")):
            continue
        j,v = positive[0]
        effects=x.get("itemEffects",[])
        if j not in stat_rows or v<=0 or len(effects)!=1 or not x.get("groupKey"):
            continue
        spell=effects[0].get("buffId")
        duration,refs,_=spells.get(spell,(None,[],[]))
        if not duration or duration<300000 or refs or (d.itemAura[i] and d.itemAura[i]!=spell):
            continue
        known=d.recommendationStats[i]
        if known and set(known)!={stat_rows[j]}:
            continue
        simple[i]=(stat_rows[j],v,spell)
    reviewed = {int(i): spec for i, spec in overrides["reviewedEffects"].items()}
    for i, spec in reviewed.items():
        item = by_id[i]
        spell = spec.get("aura") or spec["useSpell"]
        if [e.get("buffId") for e in item["itemEffects"]] != [spell]:
            raise ValueError(f"Reviewed item spell changed: {i}")
        block = re.search(r"^\s*\{ID: "+str(spell)+r", Name:.*?^\s*\}\},", spell_data, re.M | re.S)
        if not block:
            raise ValueError(f"Missing spell effects for {i}")
        if "aura" in spec:
            if ("Aura: dbcenums."+spec["effect"]) not in block[0] or spells[spell][0] != spec["seconds"]*1000:
                raise ValueError(f"Reviewed aura changed: {i}")
            if "stat" in spec and item["stats"][spec["upstreamStat"]] != spec["stat"][1]:
                raise ValueError(f"Reviewed stat changed: {i}")
            if "expectedStats" in spec and {str(k):v for k,v in enumerate(item["stats"]) if v} != spec["expectedStats"]:
                raise ValueError(f"Reviewed compound effect changed: {i}")
            if "group" in spec and item.get("groupKey", "").lower() != spec["group"]:
                raise ValueError(f"Reviewed stacking group changed: {i}")
        elif ("E_ENCHANT_ITEM_TEMPORARY" not in block[0] or item["temporaryEnchant"]["effectId"] != spec["enchant"]
              or item["weaponSubclassMask"] != spec["weaponMask"]):
            raise ValueError(f"Reviewed weapon enchant changed: {i}")
    result = {"items": {}, "profiles": {}, "foodAuras": sorted(food_auras)}
    for key, source in sorted(src["profiles"].items()):
        path, _, symbol = source.partition("#")
        text = blob(path)
        if path.endswith(".json"):
            fields = json.loads(text)["player"]["consumables"]
        elif path.endswith(".siml"):
            fields = extract_siml(text, tokens)
        else:
            fields = extract_ts(text, symbol or "DefaultConsumables", symbols)
        fields = {k: (v if isinstance(v,list) else [v]) for k,v in fields.items()
                  if k not in ("potions","conjuredItems") and not k.startswith("swap")}
        selected = {i for values in fields.values() for i in values if i}
        if not selected or selected - by_id.keys():
            raise ValueError(f"Unresolved preset for {key}: {selected - by_id.keys()}")
        rows = {}
        entries = dict(d.plans[d.profileIDs[key]].items())
        for slot,field in ((47,"mhWeaponImbueId"),(48,"ohWeaponImbueId")):
            picks=fields.get(field,[])
            if picks and any(by_id[i].get("type")==13 and not d.classLimits[i] for i in picks):
                entries.setdefault(slot,0)
        for row, entry in entries.items():
            if row in (47,48):
                field = "mhWeaponImbueId" if row==47 else "ohWeaponImbueId"
                ids = list(d.lists[int(entry)//128].values()) if entry else []
                ids = list(dict.fromkeys([i for i in fields.get(field,[]) if by_id[i].get("type")==13 and not d.classLimits[i]] + ids))
            else:
                ids = list(d.lists[int(entry)//128].values())
            cfg = d.database[row]
            relevant = selected
            if cfg.slot:
                hand = "mh" if cfg.slot == 16 else "oh"
                relevant = set(fields.get(hand+"ImbueId", []) + fields.get(hand+"WeaponImbueId", []))
            manual = overrides["prefer"].get(key, {}).get(str(row), [])
            if set(manual)-set(ids):
                raise ValueError(f"Unknown override for {key}/{row}")
            # Use the known food aura mapping for food from an upstream preset.
            if cfg.kind == "food":
                ids = list(dict.fromkeys([i for i in fields.get("foodId", []) if by_id[i]["type"] == 3] + ids))
            if cfg.kind == "long":
                # Add upstream candidates in the same group only when their restrictions are supported.
                groups = {by_id.get(i,{}).get("groupKey") for i in ids} - {None}
                extra = [i for i in sorted(relevant) if i not in ids and by_id[i].get("type")==11
                         and by_id[i].get("groupKey") in groups and d.itemAura[i] and d.recommendationStats[i]
                         and not any(by_id[i].get(k) for k in ("requiredProfession","classAllowlist","zoneStats"))]
                ids += extra
                new_ids = sorted((i for i,(r,_,_) in simple.items() if r==row and i not in ids and
                                  by_id[i]["groupKey"] in groups),key=lambda i:(-simple[i][1],i))
                ids += new_ids
                comparable=sorted((i for i in ids if i in simple and simple[i][0]==row),key=lambda i:-simple[i][1])
                iterator=iter(comparable)
                ids=[next(iterator) if i in simple and simple[i][0]==row else i for i in ids]
            guide_row = d.reviewRows[d.profileIDs[key]][row]
            ranks = {str(i): ("Rule" if i in manual else "Preset" if i in relevant else
                              "Situational" if (guide_row and guide_row[i]) or cfg.kind in ("burst","emergency","special") else "Alternative")
                     for i in ids if i not in blocked}
            order = list(dict.fromkeys(manual + [i for i in ids if i in relevant] + ids))
            # A preset's base Healthstone must not displace an improved stone of the same rank.
            if cfg.label == "healthstone":
                order = ids
            # Keep the reviewed alcohol priorities when a preset carries the weaker stamina drink.
            if row == 50 and 18269 in order:
                order.remove(18269)
                order.append(18269)
                ranks["18269"] = "Alternative"
            if row == 6:
                order = overrides["flaskOrders"][key]
                if set(fields.get("flaskId", [])) - set(order) - {0}:
                    raise ValueError(f"Review new upstream flask for {key}")
                if len(order) != len(set(order)) or any(
                        i not in by_id or not d.itemAura[i] or d.auraIndex[d.itemAura[i]].group != "flask"
                        for i in order):
                    raise ValueError(f"Invalid flask matrix for {key}")
                ids = order
                ranks = {str(i): ("Preset" if i in relevant else "Rule" if i == order[0] else "Situational")
                         for i in ids if i not in blocked}
            elif cfg.regional:
                # Keep legacy host row identities but emit a single mutually exclusive flask list.
                ids, order, ranks = [], [], {}
            if row == d.critStat:
                role = key.split("/")[1]
                groups, = (rule["groups"] for rule in overrides["critElixirPreferences"] if role in rule["roles"])
                priority = {item: rank for rank, group in enumerate(groups) for item in group}
                if set(priority) - set(ids):
                    raise ValueError(f"Unknown crit elixir for {key}")
                # Preserve upstream specialization order for ties.
                order.sort(key=lambda item: priority.get(item, len(groups)))
                if order[0] not in relevant:
                    ranks[str(order[0])] = "Rule"
            rows[str(row)] = {"order": [i for i in order if str(i) in ranks], "tiers": ranks}
            for i in ids:
                if str(i) in result["items"]:
                    continue
                x = by_id.get(i,{})
                item = {k:x[k] for k in ("type","groupKey","weaponSubclassMask","classAllowlist","requiredProfession","temporaryEnchant","zoneStats") if k in x}
                for field in ("stats","pseudoStats"):
                    if any(x.get(field, [])):
                        item[field] = {str(j):v for j,v in enumerate(x[field]) if v}
                item["useSpells"] = [e["buffId"] for e in x.get("itemEffects",[]) if e.get("buffId")]
                if d.itemAura[i]:
                    item["aura"] = d.itemAura[i]
                if x.get("type")==3:
                    effects={a for spell in item["useSpells"] for a in [spell]+spells.get(spell,(None,[],[]))[1] if a in food_auras}
                    if len(effects)==1:
                        item["aura"]=effects.pop()
                if i in simple:
                    row_index,amount,spell=simple[i]
                    item["ruleStat"]=[row_index,amount]
                    item["aura"]=spell
                if i in reviewed:
                    spec = reviewed[i]
                    item["catalogueLevel"] = x["lvl"]
                    if "aura" in spec:
                        item["aura"] = spec["aura"]
                        item["reviewedRow"] = spec["row"]
                        if "stat" in spec:
                            item["reviewedStat"] = spec["stat"]
                        if "group" in spec:
                            item["auraGroup"] = spec["group"]
                    else:
                        item["weaponSubclassMask"] = x["weaponSubclassMask"]
                duration = spells.get(item.get("aura"),(None,))[0]
                if duration:
                    item["durationMs"]=duration
                if d.multiUse[i]:
                    item["charges"]="client"
                item["phase"] = "blocked" if i in blocked else "available" if i in allowed else "unconfirmed"
                item["acquisition"] = acquisition.get(i, "unconfirmed")
                item["auctionVerified"] = item["acquisition"]=="trade" or i in overrides["auctionEvidenceExtra"]
                item["source"] = "WoWSims+FCC" if x else "FCC"
                if i in legacy:
                    item["sourceRevision"] = overrides["legacyCatalogue"]["revision"]
                result["items"][str(i)] = item
        simulations(key,rows,overrides.get("simulations",{}).get(key,{}),src["phase"])
        result["profiles"][key] = rows
    if (allowed | blocked) - {int(i) for i in result["items"]}:
        raise ValueError("Unmapped phase override")
    for key,labels in overrides.get("budget",{}).items():
        for row,items in labels.items():
            for item,evidence in items.items():
                if not all(evidence.get(k) for k in ("region","date","marketSource","comparison")):
                    raise ValueError("Budget tier requires dated market evidence and a comparator")
                if item not in result["profiles"][key][row]["tiers"] or result["items"][item]["phase"]!="available":
                    raise ValueError("Invalid budget item")
                result["profiles"][key][row]["tiers"][item]="Budget"
    return result


def simulations(key, rows, records, phase):
    for row, study in records.items():
        rec = rows[row]
        scope = study["context"]
        metric = study["metric"]
        role = key.split("/")[1]
        metrics = {"healer": {"HPS"}, "tank": {"survival"}, "tankcaster": {"survival"}}
        if metric not in metrics.get(role, {"DPS","mana"}) or not all(
                scope.get(k) for k in ("build","phase","encounter","seconds","targets","baseline","level","engine","source","license")):
            raise ValueError("Incomplete or incompatible simulation context")
        if scope["level"] != 60 or scope["phase"] != phase or scope["license"] not in {"MIT","CC0-1.0","FCC"}:
            raise ValueError("Unreviewed study phase, level or license")
        values = study["gainPercent"]
        if not values or any(i not in rec["tiers"] or not isinstance(v,(float,int)) or not math.isfinite(v)
                             for i,v in values.items()):
            raise ValueError("Invalid or unrelated gain")
        order = rec["order"]
        measured = sorted((i for i in order if str(i) in values),key=lambda i:-values[str(i)])
        rec["measuredOrder"] = [measured.pop(0) if str(i) in values else i for i in order]
        rec["study"] = study
        if set(values)==set(rec["tiers"]) and study.get("completeForPhase"):
            rec["best"] = rec["measuredOrder"][0]


def lua(data):
    lines = ["-- Generated file. Manual edits will be overwritten.", "local _, ns = ...", "ns.recommendations = {",
             f'    phaseReviewed="{data["phaseReviewed"]}",', f'    revision="{data["revision"]}",', "    phase = {"]
    for i,x in sorted(data["items"].items(),key=lambda t:int(t[0])):
        if x["phase"] != "unconfirmed":
            lines.append(f'        [{i}]="{x["phase"]}",')
    lines += ["    },", "    auctionAlso = {"]
    for i,x in sorted(data["items"].items(),key=lambda t:int(t[0])):
        if x["auctionVerified"] and x["acquisition"] != "trade":
            lines.append(f'        [{i}]=true,')
    lines += ["    },", "    acquisition = {"]
    for i,x in sorted(data["items"].items(),key=lambda t:int(t[0])):
        if x["acquisition"] != "unconfirmed":
            lines.append(f'        [{i}]="{x["acquisition"]}",')
    lines += ["    },", "    foodAuras={"+",".join(f"[{i}]=true" for i in data["foodAuras"])+"},","    groups = {"]
    for i,x in sorted(data["items"].items(),key=lambda t:int(t[0])):
        if x.get("type")==11 and x.get("groupKey"):
            lines.append(f'        [{i}]={json.dumps(x["groupKey"])},')
    lines += ["    },", "    profiles = {"]
    for key,rows in sorted(data["profiles"].items()):
        lines.append(f'        ["{key}"]={{')
        for row,rec in sorted(rows.items(),key=lambda t:int(t[0])):
            ids = ",".join(map(str,rec["order"]))
            tiers = ",".join(f'[{i}]="{rec["tiers"][str(i)]}"' for i in rec["order"] if rec["tiers"][str(i)] != "Alternative")
            study = rec.get("study")
            extra = ""
            if study:
                scope = study["context"]
                descriptor = f'{scope["build"]}, {scope["seconds"]}s, {scope["targets"]} target(s), {scope["baseline"]}'
                extra = ",metric="+json.dumps(study["metric"])+",context="+json.dumps(descriptor,ensure_ascii=False)
                extra += ",measured={"+",".join(map(str,rec["measuredOrder"]))+"},gains={"
                extra += ",".join(f"[{int(i)}]={v}" for i,v in study["gainPercent"].items())+"}"
                if rec.get("best"):
                    extra += f',best={rec["best"]}'
            lines.append(f"            [{row}]={{order={{{ids}}},tiers={{{tiers}}}{extra}}},")
        lines.append("        },")
    lines += ["    },","}","local d=ns.data"]
    for key,x in sorted(data["items"].items(),key=lambda t:int(t[0])):
        if "ruleStat" in x:
            row,value=x["ruleStat"]
            spell=x["aura"]
            lines += [f"d.itemAura[{key}]={spell}",f"d.recommendationStats[{key}]={{[{row}]={value}}}",
                      f"d.auraIndex[{spell}]=d.auraIndex[{spell}] or {{nodes={{{row}}},stats={{}}}}",
                      f"d.auraIndex[{spell}].stats[{row}]={value}"]
        if x.get("classAllowlist"):
            allowed=",".join(map(str,x["classAllowlist"]))
            lines.append(f"d.classLimits[{key}]=d.classLimits[{key}] or {{{allowed}}}")
        if "reviewedRow" in x:
            row, spell = x["reviewedRow"], x["aura"]
            stat, amount = x.get("reviewedStat", (None, None))
            stats = f"{{[{stat}]={amount}}}" if stat else "{}"
            group = ",group="+json.dumps(x["auraGroup"]) if "auraGroup" in x else ""
            lines += [f"d.itemAura[{key}]={spell}",f"d.auraIndex[{spell}]={{nodes={{{row}}},stats={stats}{group}}}"]
            if stat:
                lines.append(f"d.recommendationStats[{key}]={stats}")
    lines.append("ns.recommendations.weaponMasks={")
    for key,x in sorted(data["items"].items(),key=lambda t:int(t[0])):
        if x.get("weaponSubclassMask"):
            lines.append(f'    [{key}]={x["weaponSubclassMask"]},')
    lines.append("}")
    lines.append("ns.recommendations.enchants={")
    for key,x in sorted(data["items"].items(),key=lambda t:int(t[0])):
        effect=x.get("temporaryEnchant",{}).get("effectId")
        if effect:
            lines.append(f"    [{key}]={effect},")
    lines.append("}")
    return "\n".join(lines+[""])


def report(old, new):
    before, after = old.get("items", {}), new["items"]
    def ids(keys):
        return ", ".join(sorted(keys, key=int)) or "none"
    changes = ["# Consumable data review", "Added IDs: "+ids(after.keys()-before.keys()),
               "Removed IDs: "+ids(before.keys()-after.keys()),
               "Changed item attributes: "+ids(k for k in before.keys() & after.keys() if before[k]!=after[k])]
    for item in sorted(before.keys() & after.keys(), key=int):
        a, b = before[item], after[item]
        for field in sorted(a.keys() | b.keys()):
            if a.get(field) != b.get(field):
                changes.append(f"- Item {item}, {field}: {a.get(field)} → {b.get(field)}")
    for key in sorted(old.get("profiles",{}).keys() | new["profiles"].keys()):
        rows = new["profiles"].get(key,{})
        previous = old.get("profiles",{}).get(key,{})
        for row in sorted(previous.keys() | rows.keys(),key=int):
            a,b = previous.get(row,{}),rows.get(row,{})
            if a!=b:
                changes.append(f"- {key} row {row}: {a.get('order',[])} → {b.get('order',[])}; tiers {a.get('tiers',{})} → {b.get('tiers',{})}")
    return "\n\n".join(changes)+"\n"


def update(args):
    src = read(SOURCE)
    old = read(SNAPSHOT) if SNAPSHOT.exists() else {}
    if args.check:
        if old.get("phaseReviewed") != src["phaseReviewed"] or set(old.get("profiles",{})) != set(src["profiles"]):
            raise ValueError("Phase or profile mapping is out of sync")
        if not old or lua(old) != OUTPUT.read_text(encoding="utf8") or old["revision"] != src["revision"]:
            raise ValueError("Snapshot and generated Lua are out of sync")
        return
    with tempfile.TemporaryDirectory() as tmp:
        repo = args.upstream or Path(tmp)
        if not args.upstream:
            git(repo,"init","-q")
            ref = src["branch"] if args.latest else src["revision"]
            git(repo,"fetch","--depth=1",src["repository"],ref)
            git(repo,"checkout","-q","--detach","FETCH_HEAD")
        revision = git(repo,"rev-parse","HEAD")
        if not args.latest and revision != src["revision"]:
            raise ValueError("Checkout differs from pinned revision")
        result = build(repo,src,read(DATA/"consumables_overrides.json"))
        if args.verify:
            if any(old.get(k)!=v for k,v in result.items()) or OUTPUT.read_text(encoding="utf8")!=lua(dict(result,revision=revision,phaseReviewed=src["phaseReviewed"])):
                raise ValueError("Pinned upstream does not reproduce the checked-in data")
            return
        if args.report:
            args.report.write_text(report(old,result)+f"\nUpstream revision checked: {revision}\n",encoding="utf8")
        if old.get("phaseReviewed")==src["phaseReviewed"] and all(old.get(k)==v for k,v in result.items()) and old.get("revision")==src["revision"]:
            if OUTPUT.read_text(encoding="utf8") != lua(old):
                OUTPUT.write_text(lua(old),encoding="utf8",newline="\n")
            return
        result.update(revision=revision, dataDate=git(repo,"show","-s","--format=%cs","HEAD"),
                      phaseReviewed=src["phaseReviewed"], generatedOn=max(src["phaseReviewed"],git(repo,"show","-s","--format=%cs","HEAD")))
        src["revision"] = revision
        outputs = {SNAPSHOT:json.dumps(result,indent=1,sort_keys=True)+"\n",OUTPUT:lua(result),
                   SOURCE:json.dumps(src,indent=2,ensure_ascii=False)+"\n"}
        for path,value in outputs.items():
            stage=path.with_suffix(path.suffix+".tmp")
            stage.write_text(value,encoding="utf8",newline="\n")
            stage.replace(path)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--upstream", type=Path)
    parser.add_argument("--verify", action="store_true", help="Rebuild pinned inputs and compare without writing")
    parser.add_argument("--latest", action="store_true")
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--report", type=Path)
    update(parser.parse_args())
