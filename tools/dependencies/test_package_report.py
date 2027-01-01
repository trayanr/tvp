"""Only the selected package or family should reach the focused evaluator."""

from contextlib import redirect_stderr, redirect_stdout
import io
import json
import unittest
from unittest.mock import patch

import report


def release(version, selector, resolved):
    return {
        "consumer": "example_" + version, "version": version, "builder": "build.nix",
        "definition": version, "status": {"level": "ok"},
        "dependencies": [{
            "dependency": "lib", "dependencyScope": "recipe",
            "selection": {"selector": selector},
            "resolved": {"family": "lib", "version": resolved},
            "reason": "older headers" if selector == "lib_1" else None,
        }],
    }


class PackageReportTests(unittest.TestCase):
    def query(self, arguments, result, **request):
        frozen = {"revision": "abc"}
        with patch("report.evaluate", side_effect=AssertionError("global inventory evaluated")), \
                patch("report.snapshot", return_value=frozen) as snapshot, \
                patch("recursive.evaluate_selection", return_value=result) as select, \
                redirect_stdout(io.StringIO()) as output:
            self.assertEqual(report.main(arguments), 0)
        snapshot.assert_called_once()
        select.assert_called_once_with(frozen, "packageReport", request)
        return output.getvalue()

    def test_grouping_keeps_release_specific_choices_and_reasons(self):
        rows = [release("1", "lib_1", "1.5"), release("2", "lib_1", "1.5"),
                release("3", "lib_2", "2.9"), release("4", "lib_2_9", "2.9")]
        args = ["example", "--by-builder"]
        text = self.query(args, rows, name="example", byBuilder=True, files=False, details=False)
        self.assertIn("lib_1 -> lib 1.5  [1, 2]", text)
        self.assertEqual(text.count("older headers"), 1)
        self.assertIn("lib_2 -> lib 2.9  [3]", text)
        self.assertIn("lib_2_9 -> lib 2.9  [4]", text)
        result = self.query(args + ["--json"], rows, name="example", byBuilder=True, files=False, details=True)
        self.assertEqual(json.loads(result)["byBuilder"], {"build.nix": rows})

    def test_single_release_and_files_are_separate_queries(self):
        row = release("2", "lib_1", "1.5")
        text = self.query(["example_2", "--json"], [row], name="example_2", byBuilder=False,
                          files=False, details=True)
        self.assertEqual(json.loads(text)["package"], row)
        with patch("output_files.report", return_value=0) as files:
            self.query(["--files", "example_2"], row, name="example_2", byBuilder=False,
                       files=True, details=False)
        files.assert_called_once_with(row, {"revision": "abc"}, False)

    def test_steps_show_order_boundary_and_disabled_commands(self):
        plan = [
            {"name": "example.build", "kind": "command", "enabled": True},
            {"name": "example.finalize", "kind": "split", "enabled": True},
            {"name": "output.strip", "kind": "command", "enabled": False},
        ]
        args = ["--steps", "example"]
        request = {"name": "example", "steps": True, "step": None}
        text = self.query(args, plan, **request)
        self.assertEqual(text.splitlines(), [
            "Compilation", "  01  example.build", "  example.finalize  [cached artifact boundary]",
            "Finalization", "  02  output.strip  [disabled]",
        ])
        result = self.query(args + ["--json"], plan, **request)
        self.assertEqual(json.loads(result)["steps"], plan)

    def test_show_one_command_and_inputs(self):
        command = {"name": "example.build", "kind": "command", "enabled": True,
                   "cwd": "source", "tools": ["/make"], "libraries": ["/lib"],
                   "env": {"DEBUG": "1"}, "run": "make all\n"}
        name = "example_1.variants.debug"
        text = self.query(["--steps", name, "example.build"], [command],
                          name=name, steps=True, step="example.build")
        self.assertEqual(text.splitlines(), [
            "example.build", "  Working directory: source", "  Tools: /make",
            "  Libraries: /lib", "  DEBUG=1", "make all",
        ])

    def test_details_distinguish_editable_features(self):
        row = dict(release("2", "lib_1", "1.5"), outputs={}, editableFeatures=["static"],
                   buildFeatures={"static": False, "shared": True})
        text = self.query(["example_2", "--details"], [row], name="example_2",
                          byBuilder=False, files=False, details=True)
        self.assertIn("Editable: buildFeatures.static = false", text)
        self.assertNotIn("Editable: buildFeatures.shared", text)

    def test_reject_incompatible_flags_before_snapshot(self):
        for args in (["--steps"], ["example", "example.build"], ["--steps", "example", "--files"],
                     ["--steps", "example", "--by-builder"], ["--steps", "example", "--tree"],
                     ["--by-builder"], ["--files"], ["--files", "example", "--by-builder"],
                     ["--by-builder", "example", "--tree"], ["example", "--compare", "old"],
                     ["example", "--scope", "ordinary"], ["--files", "example", "--recursive"]):
            with self.subTest(args=args), patch("report.snapshot") as snapshot, \
                    redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
                report.main(args)
            snapshot.assert_not_called()


if __name__ == "__main__":
    unittest.main()
