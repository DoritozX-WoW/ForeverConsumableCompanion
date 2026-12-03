"""Check the game install path, TOC files and pinned shared source in the release ZIP."""
import sys
from pathlib import Path
from zipfile import ZipFile

from shared import sources


def verify(path):
    folder = "ForeverConsumableCompanion/"
    with ZipFile(path) as archive:
        bad = archive.testzip()
        if bad:
            raise ValueError(f"CRC check failed for {bad}")
        if len(archive.namelist()) != len(set(archive.namelist())):
            raise ValueError("Duplicate ZIP member")
        files = {n for n in archive.namelist() if not n.endswith("/")}
        toc = folder + "ForeverConsumableCompanion.toc"
        contents = archive.read(toc).decode("utf-8-sig")
        assert "## Interface: 16001" in contents and "@project-version@" not in contents
        assert "## SavedVariables: ForeverConsumableCompanionDB" in contents.splitlines()
        assert "## X-Curse-Project-ID: 1848049" in contents.splitlines()
        entries = {folder+p.strip() for p in contents.splitlines() if p.strip().endswith(".lua")}
        assert entries <= files
        for name, code in sources():
            assert folder+name in entries
            assert archive.read(folder+name).decode("utf8").replace("\r\n","\n") == code
        for name in files:
            assert name.startswith(folder) and ".." not in Path(name).parts
            rel = name[len(folder):]
            assert rel in {"LICENSE","CHANGELOG.md","shared.lock","ForeverConsumableCompanion.toc"} or name in entries or (
                "/" not in rel and rel.lower().startswith("changelog") and Path(rel).suffix in {".txt",".md"}), rel
        print(path, len(entries), "runtime Lua files verified")


if __name__ == "__main__":
    if len(sys.argv) != 2 or not Path(sys.argv[1]).is_file():
        raise SystemExit("Expected exactly one generated addon ZIP: " + repr(sys.argv[1:]))
    verify(sys.argv[1])
