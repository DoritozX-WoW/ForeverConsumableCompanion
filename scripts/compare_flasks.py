"""Reproduce the December CN review with the WoWSims Forever v1.0.46 CLI."""
import argparse
import json
import subprocess
import tempfile
from pathlib import Path

REVISION = "b493565a7fd2627997bb742643b360eb11ef4d6d"


def compare(repo, cli):
    if subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=repo, text=True).strip() != REVISION:
        raise ValueError("Use the reviewed simulator checkout")
    with tempfile.TemporaryDirectory() as tmp:
        settings = Path(tmp) / "settings.json"
        for build, apl in (("bm", "turret_hawk"), ("mm", "turret"), ("sv", "turret")):
            path = f"ui/specs/hunter/dps/apls/{apl}.apl.siml"
            profile = json.loads((repo / f"sim/siml/testdata/builds/hunter_dps_{build}.json").read_bytes())
            for zone in ([16597, 0] if build == "mm" else [16597]):
                profile["encounter"].update(zoneId=zone, duration=180, durationVariation=0)
                for flask in (0, 13510, 13511, 13512, 13513, 274273, 274274, 274275, 274276):
                    profile["player"]["consumables"]["flaskId"] = flask
                    settings.write_text(json.dumps(profile), encoding="utf8")
                    run(cli, repo, build, zone, flask, path, (repo/path).read_text(encoding="utf8"), settings)

        path = "ui/specs/priest/dps/defaults.siml"
        source = (repo/path).read_text(encoding="utf8").replace("duration_variation 5", "duration_variation 0")
        apl = "siml 1\nspec dps_priest\n" + source[source.index("\napl:"):]
        settings = Path(tmp) / "shadow.siml"
        for flask, token in ((0, ""), (13510, "the_titans"), (13511, "distilled_wisdom"), (13512, "supreme_power"),
                             (13513, "chromatic_resistance"), (274273, "natural_accuracy"), (274274, "natural_aggression"),
                             (274275, "natural_precision"), (274276, "natural_swiftness")):
            line = "  flask flask_of_" + token if token else ""
            settings.write_text(source.replace("  flask flask_of_supreme_power", line), encoding="utf8")
            run(cli, repo, "shadow", 16597, flask, "ui/specs/priest/dps/apls/review.apl.siml", apl, settings)


def run(cli, repo, build, zone, flask, path, apl, settings):
    request = dict(path=path, siml=apl, settingsFile=str(settings), iterations=2000, seed=751)
    result = json.loads(subprocess.check_output([str(cli), "siml", "sim"], cwd=repo,
                        input=json.dumps(request).encode()))
    if result.get("error") or result["iterations"] != 2000:
        raise ValueError(result.get("error", "Incomplete simulation"))
    print(build, zone, flask, f'{result["dps"]["mean"]:.2f}', flush=True)



if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repository", type=Path)
    parser.add_argument("cli", type=Path)
    args = parser.parse_args()
    compare(args.repository.resolve(), args.cli.resolve())
