import argparse
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"scripts"))
import update_consumables as gen


class CatalogueTests(unittest.TestCase):
    def test_elemental_purging(self):
        snap = gen.read(gen.SNAPSHOT)
        item = snap["items"]["250954"]
        self.assertEqual((item["aura"], item["durationMs"], item["catalogueLevel"]), (1252558, 300000, 40))
        self.assertTrue(item["auctionVerified"])
        for key, rows in snap["profiles"].items():
            self.assertEqual(rows.get("62", {}).get("order", []), [250954] if key.endswith("/caster") else [], key)

    def test_healthstones(self):
        snap = gen.read(gen.SNAPSHOT)
        stones = [19013,19012,9421, 19011,19010,5510, 19009,19008,5509,
                  19007,19006,5511, 19005,19004,5512]
        for key, rows in snap["profiles"].items():
            self.assertEqual(rows["61"]["order"], stones, key)
        for item in stones:
            self.assertFalse(snap["items"][str(item)]["auctionVerified"])

    def test_all_profiles_and_phase(self):
        snap = gen.read(gen.SNAPSHOT)
        data = gen.base()
        self.assertEqual(set(data.profileIDs), set(snap["profiles"]))
        self.assertEqual(len({k.split("/")[0] for k in snap["profiles"]}), 27)
        blocked = {int(i) for i,x in snap["items"].items() if x["phase"]=="blocked"}
        for key,rows in snap["profiles"].items():
            self.assertTrue(set(data.plans[data.profileIDs[key]]) <= {int(r) for r in rows})
            for rec in rows.values():
                self.assertEqual(len(rec["order"]), len(set(rec["order"])))
                self.assertTrue(all(str(i) in snap["items"] for i in rec["order"]))
                self.assertFalse(blocked.intersection(rec["order"]))
        p = snap["profiles"]
        self.assertNotEqual(p["11608/healer"]["27"]["order"], p["11615/healer"]["27"]["order"])
        self.assertIn("38", p["11622/caster"])
        self.assertIn(12662, p["11622/caster"]["45"]["order"])
        self.assertEqual([p[k+"/caster"]["47"]["order"][0] for k in ("11582","11594","11601")],
                         [277502,277500,277501])

    def test_regional_flask_evidence(self):
        snap = gen.read(gen.SNAPSHOT)
        items = snap["items"]
        for i in range(4):
            item = items[str(274273 + i)]
            self.assertEqual((item["aura"], item["useSpells"], item["durationMs"], item["stats"]),
                             (1293740 + i, [1293740 + i], 7200000, {"2": 30}))
            self.assertTrue({616, 16597, 16871} <= set(item["zoneStats"][0]["zoneIds"]))
            self.assertTrue(item["auctionVerified"])
            self.assertEqual(item["phase"], "available")
        for rows in snap["profiles"].values():
            self.assertTrue(rows["6"]["order"])
            self.assertFalse(any(rows.get(str(i), {}).get("order") for i in range(7, 11)))

    def test_alcohol(self):
        snap = gen.read(gen.SNAPSHOT)
        grog = snap["items"]["18269"]
        self.assertEqual((grog["aura"],grog["durationMs"],grog["stats"],grog["auraGroup"]), (22789,900000,{"2":10},"rum"))
        drink = snap["items"]["18284"]
        self.assertEqual((drink["aura"],drink["durationMs"],drink["stats"]), (22790,900000,{"3":-5,"13":25}))
        self.assertEqual(drink["auraGroup"], snap["items"]["21151"]["auraGroup"])
        self.assertFalse(drink["auctionVerified"])
        for key,rows in snap["profiles"].items():
            order = [18284,21151] if "27" in rows else [21151,18284]
            self.assertEqual(rows["50"]["order"], order+[18269], key)
            self.assertEqual(rows["50"]["tiers"]["18284"], "Situational")

    def test_raid_coverage(self):
        data = gen.base()
        snap = gen.read(gen.SNAPSHOT)
        for key, rows in snap["profiles"].items():
            tree, role = key.split("/")
            checks = {20:250329,21:13445,22:3826,50:21151}
            if role in ("melee","tank","tankcaster"):
                checks[49] = 247755
            if role.startswith("tank"):
                checks[4] = 12460
            if role == "healer":
                checks[19] = 8424
            if role == "ranged" or key == "11347/melee":
                checks[6] = 13511
            if role == "ranged":
                checks.update({30:20747,31:20747})
                self.assertEqual(rows["4"]["order"], [12460])
            if key == "11347/melee":
                checks[25] = 250341
            if role in ("melee","tank","tankcaster"):
                checks.update({17:18262,18:18262})
            if tree in ("11559","11541"):
                checks[52] = 3824
            plan_id = data.profileIDs[key]
            for row, item in checks.items():
                self.assertIn(item, rows[str(row)]["order"], (key,row))
                if data.database[row].kind == "long":
                    self.assertIn(row, data.planOrder[plan_id].values())
            for row in (49,50,51,52):
                if str(row) in rows:
                    self.assertNotIn("best", rows[str(row)])
        for item, spell, seconds in ((247755,1245249,3600),(21151,25804,900),(12217,15852,600)):
            rec=snap["items"][str(item)]
            self.assertEqual((rec["aura"],rec["durationMs"]), (spell,seconds*1000))
        self.assertNotIn("aura",snap["items"]["3824"])
        self.assertEqual(snap["items"]["3824"]["temporaryEnchant"]["effectId"],25)

    def test_download_failure_retains_all_outputs(self):
        paths = [gen.SOURCE,gen.SNAPSHOT,gen.OUTPUT]
        old = [p.read_bytes() for p in paths]
        args=argparse.Namespace(check=False,latest=True,upstream=None,report=None,verify=False)
        with patch.object(gen,"git",side_effect=OSError("offline")), self.assertRaises(OSError):
            gen.update(args)
        self.assertEqual(old,[p.read_bytes() for p in paths])

    def test_ts_and_siml(self):
        text="const DefaultConsumables = ConsumesSpec.create({foodId: Consumables.A.id,});"
        text+="const Arms = ConsumesSpec.create({...DefaultConsumables, ohImbueId: 0,});"
        self.assertEqual(gen.extract_ts(text,"Arms",{"A":17}),{"foodId":[17],"ohImbueId":[]})
        self.assertEqual(gen.extract_siml("consumables:\n  elixir a,\n      b\n  potions c\nsettings:",{"a":2,"b":5}),
                         {"elixirIds":[2,5]})

    def test_comparable_metrics_only(self):
        rows={"1":{"order":[10,20],"tiers":{"10":"Rule","20":"Alternative"}}}
        study={"context":dict(build="test",phase="CN launch (pre-raid)",encounter="fixture",seconds=120,targets=1,
                               baseline="none",level=60,engine="test",source="test",license="FCC"),
               "metric":"DPS","gainPercent":{"10":1.0,"20":2.0},"completeForPhase":True}
        gen.simulations("11594/caster",rows,{"1":study},"CN launch (pre-raid)")
        self.assertEqual(rows["1"]["measuredOrder"],[20,10])
        self.assertEqual(rows["1"]["best"],20)
        with self.assertRaises(ValueError):
            gen.simulations("11615/healer",rows,{"1":study},"CN launch (pre-raid)")
        with self.assertRaises(ValueError):
            gen.simulations("11347/tank",rows,{"1":study},"CN launch (pre-raid)")
        partial=dict(study,gainPercent={"20":2})
        rows["1"].pop("best")
        gen.simulations("11594/caster",rows,{"1":partial},"CN launch (pre-raid)")
        self.assertNotIn("best",rows["1"])

if __name__ == "__main__":
    unittest.main()
