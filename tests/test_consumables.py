import argparse
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"scripts"))
import update_consumables as gen


class CatalogueTests(unittest.TestCase):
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
