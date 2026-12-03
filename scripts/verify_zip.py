"""Check the game install path, TOC files and pinned shared source in the release ZIP."""
import sys
from pathlib import Path
from zipfile import ZipFile

from shared import sources


def verify(path):
    folder = "ForeverConsumableCompanion/"
    with ZipFile(path) as archive:
        files = {n for n in archive.namelist() if not n.endswith("/")}
        toc = folder + "ForeverConsumableCompanion.toc"
        contents = archive.read(toc).decode("utf-8-sig")
        assert "## Interface: 16001" in contents and "@project-version@" not in contents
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
    for filename in sys.argv[1:]:
        verify(filename)
