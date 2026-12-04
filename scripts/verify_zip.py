"""Check the game install path, TOC files and pinned shared source in the release ZIP."""
import argparse
from pathlib import Path
from zipfile import ZipFile

from shared import sources


def verify(path, wa=None):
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
        for library in ("LibStub", "CallbackHandler-1.0", "LibDataBroker-1.1", "LibDBIcon-1.0"):
            rel = f"Libs/{library}.lua"
            assert folder+rel in entries
            source = (Path(__file__).resolve().parents[1] / rel).read_bytes()
            assert archive.read(folder+rel).splitlines() == source.splitlines(), rel
        if wa is not None:
            assert archive.read(folder+"import.txt") == wa.read_bytes(), "Packaged WA differs from the standalone import"
        license_text = (Path(__file__).resolve().parents[1] / "LICENSE").read_bytes()
        assert archive.read(folder+"LICENSE").splitlines() == license_text.splitlines(), "Packaged LICENSE differs"
        for name, code in sources():
            assert folder+name in entries
            assert archive.read(folder+name).decode("utf8").replace("\r\n","\n") == code
        for name in files:
            assert name.startswith(folder) and ".." not in Path(name).parts
            rel = name[len(folder):]
            assert rel in {"LICENSE","CHANGELOG.md","shared.lock","ForeverConsumableCompanion.toc","import.txt"} or name in entries or (
                "/" not in rel and rel.lower().startswith("changelog") and Path(rel).suffix in {".txt",".md"}), rel
        print(path, len(entries), "runtime Lua files verified")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--wa", type=Path, help="Compare the packaged WA with the independent build")
    args = parser.parse_args()
    verify(args.archive, args.wa)
