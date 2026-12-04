"""Exercise upload reservation and retry behavior without contacting either service."""
import contextlib
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import publish


class ReleaseTests(unittest.TestCase):
    tag = "v0.1.0-beta.1"
    channel = "beta"

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        prev = Path.cwd()
        os.chdir(tmp.name)
        self.addCleanup(os.chdir, prev)
        Path("dist").mkdir()
        self.archive = Path("dist/test.zip")
        with ZipFile(self.archive, "w") as archive:
            archive.writestr("ForeverConsumableCompanion/ForeverConsumableCompanion.toc",
                             "## Version: "+self.tag+"\n")
        Path("dist/import.txt").write_text("WA import")
        Path("CHANGELOG.md").write_text("Beta")
        self.assets = {}
        self.draft = True
        self.created = []
        self.files = []
        self.stack = contextlib.ExitStack()
        self.addCleanup(self.stack.close)
        self.stack.enter_context(patch.dict(os.environ, GITHUB_REF_NAME=self.tag, CF_API_TOKEN="test"))
        for key, fn in [("verify", lambda path, wa: None), ("gh", self.gh), ("submit", self.submit)]:
            self.stack.enter_context(patch.object(publish, key, fn))
        self.stack.enter_context(patch.object(publish.subprocess, "run", side_effect=lambda *a, **kw:
            publish.subprocess.CompletedProcess([], 0 if self.created else 1)))
        self.stack.enter_context(patch.object(publish, "urlopen", side_effect=self.versions))

    def versions(self, *args, **kwargs):
        from io import BytesIO
        return BytesIO(b'[{"id":17053,"name":"1.60.1","gameVersionTypeID":88568}]')

    def gh(self, verb, op, tag, *args):
        self.assertEqual((verb, tag), ("release", self.tag))
        if op == "view":
            assets = [{"name":k,"digest":"sha256:"+hashlib.sha256(v).hexdigest()}
                      for k,v in self.assets.items()]
            return json.dumps({"isDraft":self.draft,"assets":assets})
        if op == "upload":
            path = Path(args[0])
            self.assertNotIn(path.name, self.assets)
            self.assets[path.name] = path.read_bytes()
        elif op == "download":
            Path(args[1]).write_bytes(self.assets[args[1]])
        elif op == "edit":
            self.draft = False
        elif op == "create":
            self.assertIn("--draft", args)
            self.created.append(args)
        else:
            self.fail(op)

    def submit(self, path, metadata, token):
        self.assertIn("curseforge-upload-intent.json", self.assets)
        self.assertEqual(metadata["releaseType"], self.channel)
        self.assertEqual(metadata["gameVersions"], [17053])
        self.assertEqual(self.assets["test.zip"], path.read_bytes())
        self.files.append(42)
        return 42

    def test_completed_retry(self):
        publish.main()
        publish.main()
        self.assertEqual(self.files, [42])
        self.assertFalse(self.draft)
        self.assertEqual(len(self.created), 1)
        self.assertEqual("--prerelease" in self.created[0], self.channel != "release")

    def test_uncertain_upload(self):
        with patch.object(publish, "submit", side_effect=TimeoutError("missing response")):
            with self.assertRaises(TimeoutError):
                publish.main()
        with self.assertRaisesRegex(RuntimeError, "already reserved"):
            publish.main()
        self.assertTrue(self.draft)
        self.assertEqual(self.files, [])

    def test_retry_with_staged_assets(self):
        self.assets.update({"test.zip":self.archive.read_bytes(),"import.txt":b"WA import"})
        publish.main()
        self.assertEqual(self.files, [42])


class StableReleaseTests(ReleaseTests):
    tag = "v0.1.0"
    channel = "release"
