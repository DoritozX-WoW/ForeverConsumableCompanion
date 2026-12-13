"""Resolve both host builds against the same immutable Git objects."""
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FILES = ("Locales/zhCN.lua", "Locales/enUS.lua", "Database.lua", "GeneratedConsumables.lua", "Engine.lua", "WeaponEnchants.lua", "Actions.lua", "Panel.lua", "Preview.lua")


def sources():
    revision = (ROOT / "shared.lock").read_text().strip()
    if not re.fullmatch(r"[0-9a-f]{40}", revision):
        raise ValueError("shared.lock needs the full core commit")
    for filename in FILES:
        path = "Shared/" + filename
        blob = subprocess.check_output(["git", "show", revision + ":" + path], cwd=ROOT)
        if blob != (ROOT / path).read_bytes().replace(b"\r\n", b"\n"):
            raise ValueError(f"{path} differs from {revision}. Update the shared pin for both hosts.")
        yield path, blob.decode("utf8")


if __name__ == "__main__":
    for name, _ in sources():
        print(name)
