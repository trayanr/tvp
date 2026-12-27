"""Installed outputs must be distinguished from absent paths and external link targets."""

from contextlib import redirect_stdout
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import output_files


class OutputFileTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.store = Path(temp.name)
        store = patch("recursive.STORE", str(self.store) + "/")
        store.start()
        self.addCleanup(store.stop)
        self.root = self.store / ("0" * 32 + "-example-1")
        self.package = {
            "consumer": "example_1", "pname": "example", "version": "1",
            "builder": "build.nix", "definition": "1", "status": {"level": "ok"},
            "outputs": {"out": str(self.root)},
        }

    def run_report(self, expected_status=0, as_json=True):
        with redirect_stdout(io.StringIO()) as text:
            status = output_files.report(self.package, {"revision": "abc"}, as_json)
        self.assertEqual(status, expected_status)
        return json.loads(text.getvalue()) if as_json else text.getvalue()

    def test_files_links_and_propagation(self):
        self.root.mkdir()
        (self.root / "lib.so.1").write_bytes(b"abc")
        (self.root / "lib.so").symlink_to("lib.so.1")
        support = self.root / "nix-support"
        support.mkdir()
        (support / "propagated-build-inputs").write_text("/nix/store/gmp /nix/store/zlib ")
        result = self.run_report()
        self.assertEqual(result["state"], "complete")
        self.assertEqual(result["snapshot"]["revision"], "abc")
        self.assertEqual(result["package"]["builder"], "build.nix")
        output = result["outputs"]["out"]
        self.assertEqual(output["files"][:2], [
            {"type": "symlink", "path": "lib.so", "target": "lib.so.1"},
            {"type": "file", "path": "lib.so.1", "bytes": 3},
        ])
        self.assertEqual(output["propagatedBuildInputs"], ["/nix/store/gmp", "/nix/store/zlib"])
        text = self.run_report(as_json=False)
        self.assertIn("lib.so -> lib.so.1", text)
        self.assertIn("Propagated build input: /nix/store/gmp", text)

    def test_missing_named_output_does_not_hide_an_empty_installed_output(self):
        self.root.mkdir()
        self.package["outputs"]["dev"] = str(self.root) + "-dev"
        result = self.run_report(1)
        self.assertEqual(result["state"], "partial")
        self.assertIsNone(result["outputs"]["dev"]["files"])
        self.assertEqual(result["outputs"]["out"]["files"], [])
        self.assertIn("Unavailable locally", self.run_report(1, as_json=False))

    def test_links_at_any_depth_are_listed_without_reading_their_targets(self):
        outside = self.store / "outside"
        outside.mkdir()
        (outside / "propagated-build-inputs").write_text("private")
        targets = {".": outside, "nix-support": outside,
                   "nix-support/propagated-build-inputs": outside / "propagated-build-inputs"}
        for index, (link, target) in enumerate(targets.items()):
            with self.subTest(link=link):
                root = self.store / f"{self.root.name}-{index}"
                self.package["outputs"]["out"] = str(root)
                entry = root / link
                entry.parent.mkdir(parents=True, exist_ok=True)
                entry.symlink_to(target)
                output = self.run_report()["outputs"]["out"]
                self.assertEqual([entry["path"] for entry in output["files"]], [link])
                self.assertIsNone(output["propagatedBuildInputs"])

    def test_broken_release_and_invalid_paths(self):
        self.package.update(status={"level": "broken", "reason": "missing source"}, outputs={})
        self.assertIn("missing source", self.run_report(1, as_json=False))
        with self.assertRaisesRegex(ValueError, "Invalid store path"):
            output_files.inspect_output(str(self.root) + "/../../outside")


if __name__ == "__main__":
    unittest.main()
