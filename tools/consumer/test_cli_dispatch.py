"""Public dependency dispatch must not inspect a downstream flake or lockfile."""

import argparse
from contextlib import redirect_stderr, redirect_stdout
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

import cli


PINNED_FLAKE = "path:/nix/store/pinned-tvp-source"


class ExecReplaced(BaseException):
    """Successful exec never returns to the consumer CLI."""


class DependencyDispatchTests(unittest.TestCase):
    def forwarded(self, arguments):
        with patch("cli.os.execvp", side_effect=ExecReplaced) as execute, \
                patch("cli.dependency_flake", return_value=PINNED_FLAKE), \
                patch("cli.Path.resolve", side_effect=AssertionError("consumer filesystem inspected")), \
                patch("cli.read_inventory", side_effect=AssertionError("consumer inventory evaluated")):
            with self.assertRaises(ExecReplaced):
                cli.main(arguments)
        return execute

    def test_dependency_arguments_are_forwarded_exactly_without_consumer_evaluation(self):
        arguments = ["--tree", "nodejs_22_13_0", "--depth", "2", "--flake",
                     'path:/tmp/with spaces/${literal};not-a-shell-command']
        self.forwarded(["dependencies", *arguments]).assert_called_once_with(
            "tvp-dependencies", ["tvp-dependencies", "--flake", PINNED_FLAKE, *arguments])

    def test_dependency_help_belongs_to_the_dependency_command(self):
        self.forwarded(["dependencies", "--help"]).assert_called_once_with(
            "tvp-dependencies", ["tvp-dependencies", "--flake", PINNED_FLAKE, "--help"])

    def test_files_uses_the_same_pinned_source_and_forwards_overrides(self):
        arguments = ["mpfr_4_2_2", "--json", "--flake", "path:/tmp/another tvp", "--system", "x86_64-linux"]
        self.forwarded(["files", *arguments]).assert_called_once_with(
            "tvp-dependencies", ["tvp-dependencies", "--flake", PINNED_FLAKE, "--files", *arguments])

    def test_step_inspection_uses_pinned_tvp(self):
        self.forwarded(["steps", "ruby_2_7_0", "ruby.configure"]).assert_called_once_with(
            "tvp-dependencies", ["tvp-dependencies", "--flake", PINNED_FLAKE, "--steps",
                                 "ruby_2_7_0", "ruby.configure"])

    def test_default_argv_dispatches_the_script_invocation(self):
        with patch("sys.argv", ["tvp", "dependencies", "--json"]), \
                patch("cli.dependency_flake", return_value=PINNED_FLAKE), \
                patch("cli.os.execvp", side_effect=ExecReplaced) as execute:
            with self.assertRaises(ExecReplaced):
                cli.main()
        execute.assert_called_once_with(
            "tvp-dependencies", ["tvp-dependencies", "--flake", PINNED_FLAKE, "--json"])

    def test_missing_dependency_command_has_a_nonzero_diagnostic(self):
        stderr = io.StringIO()
        with patch("cli.os.execvp", side_effect=FileNotFoundError("tvp-dependencies missing")), \
                patch("cli.dependency_flake", return_value=PINNED_FLAKE), \
                redirect_stderr(stderr):
            self.assertEqual(cli.main(["dependencies", "--help"]), 1)
        self.assertIn("tvp-dependencies", stderr.getvalue())

    def test_missing_dependency_configuration_fails_before_exec(self):
        stderr = io.StringIO()
        with patch("cli.dependency_flake", side_effect=FileNotFoundError("dependencies.json missing")), \
                patch("cli.os.execvp") as execute, redirect_stderr(stderr):
            self.assertEqual(cli.main(["dependencies", "--tree", "nodejs_22_13_0"]), 1)
        execute.assert_not_called()
        self.assertIn("dependencies.json", stderr.getvalue())

    def test_consumer_commands_do_not_read_dependency_configuration(self):
        with tempfile.TemporaryDirectory() as temporary:
            project = Path(temporary)
            (project / "flake.nix").write_text("{}")
            (project / "flake.lock").write_text("{}")
            with patch("cli.dependency_flake", side_effect=AssertionError("dependency config read")), \
                    patch("cli.read_inventory", return_value={}), \
                    patch("cli.format_report", return_value="selected"), \
                    redirect_stdout(io.StringIO()) as output:
                self.assertEqual(cli.main(["used", "--flake", str(project)]), 0)
            self.assertEqual(output.getvalue(), "selected\n")

    def test_only_the_agreed_public_commands_are_exposed(self):
        parser = cli.parser()
        choices = next(action.choices for action in parser._actions
                       if isinstance(action, argparse._SubParsersAction))
        self.assertEqual(set(choices), {"used", "diff", "update", "audit", "dependencies", "files", "steps"})
        help_text = parser.format_help()
        self.assertIn("dependencies", help_text)
        self.assertIn("files", help_text)
        self.assertEqual(parser.parse_args(["used"]).input, "tvp")
        self.assertEqual(parser.parse_args(["diff", "before.lock"]).before, Path("before.lock"))
        self.assertTrue(parser.parse_args(["update", "--preview"]).preview)
        self.assertEqual(parser.parse_args(["audit"]).backend, "grype")

    def test_real_exec_preserves_arguments_and_exit_status_without_a_project(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            packaged = directory / "libexec"
            packaged.mkdir()
            shutil.copyfile(cli.__file__, packaged / "cli.py")
            (packaged / "dependencies.json").write_text(json.dumps({"flake": PINNED_FLAKE}))
            executable = directory / "tvp-dependencies"
            executable.write_text(
                f"#!{sys.executable}\n"
                "import json, sys\nprint(json.dumps(sys.argv[1:]))\nraise SystemExit(23)\n")
            executable.chmod(0o755)
            arguments = ["--tree", "nodejs_22_13_0", "--flake", "path:/project with spaces"]
            result = subprocess.run(
                [sys.executable, "-B", str(packaged / "cli.py"), "dependencies", *arguments],
                cwd=directory, env={**os.environ, "PATH": str(directory),
                                    "PYTHONPATH": str(Path(cli.__file__).resolve().parent)},
                capture_output=True, text=True,
            )
            self.assertEqual(result.returncode, 23, result.stderr)
            self.assertEqual(json.loads(result.stdout), ["--flake", PINNED_FLAKE, *arguments])
            self.assertFalse((directory / "flake.lock").exists())


if __name__ == "__main__":
    unittest.main()
