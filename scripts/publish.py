"""Publish a verified tag artifact to GitHub and submit it once to CurseForge."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
from urllib.request import Request, urlopen
from zipfile import ZipFile

from verify_zip import verify

PROJECT = 1848049
API = "https://wow.curseforge.com/api"


def gh(*args):
    return subprocess.check_output(["gh", *args], text=True).strip()


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def finish(tag, draft):
    if draft:
        gh("release", "edit", tag, "--draft=false")


def submit(archive, metadata, token):
    meta = Path("upload-metadata.json")
    meta.write_text(json.dumps(metadata), encoding="utf8")
    response = subprocess.run([
        "curl", "--fail-with-body", "--silent", "--show-error", "--header", "@-",
        "--form", "metadata=<" + str(meta), "--form", "file=@" + str(archive),
        API + f"/projects/{PROJECT}/upload-file",
    ], input="X-Api-Token: " + token + "\n", text=True, capture_output=True)
    if response.returncode:
        details = (response.stderr + "\n" + response.stdout).replace(token, "[redacted]")
        raise RuntimeError(f"CurseForge upload failed ({response.returncode})\n{details}")
    return int(json.loads(response.stdout)["id"])


def main():
    tag = os.environ["GITHUB_REF_NAME"]
    archive, = Path("dist").rglob("*.zip")
    wa, = Path("dist").rglob("import.txt")
    verify(archive, wa)
    with ZipFile(archive) as z:
        toc = z.read("ForeverConsumableCompanion/ForeverConsumableCompanion.toc").decode("utf-8-sig")
        if f"## Version: {tag}" not in toc.splitlines():
            raise ValueError("Packaged version differs from the release tag")
    channel = "alpha" if "-alpha." in tag else "beta" if "-beta." in tag else "release"
    receipt = Path("curseforge-receipt.json")
    intent = Path("curseforge-upload-intent.json")
    exists = subprocess.run(["gh","release","view",tag], stdout=subprocess.DEVNULL).returncode == 0
    if not exists:
        gh("release","create",tag,"--verify-tag","--draft","--title",tag,"--notes-file","CHANGELOG.md",
           *(["--prerelease"] if channel!="release" else []))
    release = json.loads(gh("release","view",tag,"--json","assets,isDraft"))
    assets = {a["name"]: a for a in release["assets"]}

    if receipt.name in assets:
        gh("release","download",tag,"-p",receipt.name)
        saved = json.loads(receipt.read_bytes())
        if (saved["project"] != PROJECT or saved["releaseType"] != channel or not saved["file"]
                or assets[archive.name]["digest"] != "sha256:" + saved["sha256"]
                or assets[wa.name]["digest"] != "sha256:" + saved["waSha256"]):
            raise ValueError("Release assets or destination differ from the saved upload receipt")
        finish(tag, release["isDraft"])
        print("Verified existing release and CurseForge file", saved["file"])
        return
    if intent.name in assets:
        raise RuntimeError("An upload was already reserved. Reconcile the author file list and the "
                           "original run log before attaching a receipt. No automatic resubmission.")
    # Keep the first verified artifacts, even when a rebuild has different ZIP timestamps.
    for path in (archive, wa):
        if path.name in assets:
            gh("release","download",tag,"-p",path.name)
            saved = Path(path.name)
            if assets[path.name]["digest"] != "sha256:" + sha256(saved):
                raise ValueError("Downloaded release asset digest mismatch: " + path.name)
            if path == archive:
                verify(saved, wa)
                with ZipFile(archive) as built, ZipFile(saved) as staged:
                    if (set(built.namelist()) != set(staged.namelist()) or
                            any(built.read(n) != staged.read(n) for n in built.namelist())):
                        raise ValueError("Staged ZIP contents differ from the tested build")
                archive = saved
            else:
                wa = saved
        else:
            gh("release","upload",tag,str(path))

    token = os.environ["CF_API_TOKEN"]
    request = Request(API+"/game/versions", headers={"X-Api-Token": token})
    with urlopen(request, timeout=30) as response:
        version, = [v["id"] for v in json.load(response)
                    if v["name"]=="1.60.1" and v["gameVersionTypeID"]==88568]
    record = {"project":PROJECT, "tag":tag, "releaseType":channel, "versionId":version,
              "gameVersion":"1.60.1", "gameVersionTypeId":88568, "sha256":sha256(archive),
              "waSha256":sha256(wa)}
    intent.write_text(json.dumps(record)+"\n")
    # The unique release asset reserves the single POST, even if a runner dies after submission.
    gh("release","upload",tag,str(intent))
    metadata = {"changelog":Path("CHANGELOG.md").read_text(encoding="utf8"),
                "changelogType":"markdown","displayName":tag,"gameVersions":[version],"releaseType":channel}
    record["file"] = submit(archive, metadata, token)
    print("CurseForge upload receipt", json.dumps(record), flush=True)
    receipt.write_text(json.dumps(record)+"\n")
    gh("release","upload",tag,str(receipt))
    finish(tag, release["isDraft"])


if __name__ == "__main__":
    main()
