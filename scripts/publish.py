"""Publish the exact CI artifact to GitHub and CurseForge."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
from urllib.request import Request, urlopen

from verify_zip import verify

PROJECT = 1848049
API = "https://wow.curseforge.com/api"


def gh(*args):
    return subprocess.check_output(["gh", *args], text=True).strip()


def main():
    tag = os.environ["GITHUB_REF_NAME"]
    archive, = Path("dist").rglob("*.zip")
    wa, = Path("dist").rglob("import.txt")
    verify(archive)
    headers = {"X-Api-Token": os.environ["CF_API_TOKEN"]}
    with urlopen(Request(API + "/game/versions", headers=headers), timeout=30) as response:
        version, = [v["id"] for v in json.load(response)
                    if v["name"]=="1.60.1" and v["gameVersionTypeID"]==88568]
    checksum = hashlib.sha256(archive.read_bytes()).hexdigest()
    description = Path("CHANGELOG.md").read_text(encoding="utf8")
    release_type = "alpha" if "alpha" in tag.lower() else "beta" if "beta" in tag.lower() else "release"
    # Keep the hosting service receipt with the GitHub release for retrying partial publishes.
    receipt = Path("curseforge-receipt.json")
    exists = subprocess.run(["gh","release","view",tag],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL).returncode == 0
    if not exists:
        gh("release","create",tag,"--verify-tag","--draft","--title",tag,"--notes-file","CHANGELOG.md",
           *(["--prerelease"] if release_type!="release" else []))
    release = json.loads(gh("release","view",tag,"--json","assets,isDraft"))
    assets = {a["name"]: a for a in release["assets"]}
    for path in (archive, wa):
        if path.name not in assets:
            gh("release","upload",tag,str(path))
        else:
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
            if assets[path.name].get("digest")!="sha256:"+digest:
                raise SystemExit("Existing release file differs: "+path.name)
    if receipt.name in assets:
        gh("release","download",tag,"-p",receipt.name)
        if json.loads(receipt.read_text())["sha256"]!=checksum:
            raise SystemExit("Existing CurseForge receipt differs from the tested ZIP")
    else:
        metadata = {"changelog":description,"changelogType":"markdown","displayName":tag,
                    "gameVersions":[version],"releaseType":release_type}
        with tempfile.TemporaryDirectory() as tmp:
            meta = Path(tmp)/"metadata.json"
            meta.write_text(json.dumps(metadata),encoding="utf8")
            # Supply the token on stdin so command arguments and logs contain no credential.
            result = subprocess.run(["curl","--fail-with-body","--silent","--show-error",
                "--header","@-","--form","metadata=<"+str(meta),"--form","file=@"+str(archive),
                API+f"/projects/{PROJECT}/upload-file"],input="X-Api-Token: "+headers["X-Api-Token"]+"\n",
                stdout=subprocess.PIPE,text=True,check=True)
        file_id = json.loads(result.stdout)["id"]
        receipt.write_text(json.dumps({"project":PROJECT,"file":file_id,"sha256":checksum})+"\n")
        gh("release","upload",tag,str(receipt))
        print("CurseForge file",file_id)
    if release["isDraft"]:
        gh("release","edit",tag,"--draft=false")
    print("Released",tag,checksum)


if __name__=="__main__":
    main()
