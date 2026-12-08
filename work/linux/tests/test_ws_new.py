"""Regression tests using real Git and stubbed tmux/uv (no MongoDB build)."""

import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "bin" / "ws-new"


class WorkstreamBaseTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="ws-new-test-", dir="/tmp/opencode")
        self.addCleanup(self.temp.cleanup)
        self.home = Path(self.temp.name)
        self.repo = self.home / "mongo"
        self.repo.mkdir()
        self.env = dict(os.environ, HOME=str(self.home), TMUX="", GIT_CONFIG_NOSYSTEM="1")
        self.git("init", "-q", "-b", "master")
        self.git("config", "user.name", "Test")
        self.git("config", "user.email", "test@example.com")
        sync = self.repo / "buildscripts" / "uv_sync.sh"
        sync.parent.mkdir()
        sync.write_text("#!/bin/sh\nexit 0\n")
        sync.chmod(0o755)
        self.git("add", ".")
        self.git("commit", "-qm", "initial")
        self.base_commit = self.git("rev-parse", "HEAD")
        self.git("remote", "add", "origin", str(self.repo))
        self.git("update-ref", "refs/remotes/origin/dsc-release-10", "HEAD")
        # Make master different so an accidental fallback to master is caught.
        self.git("commit", "-q", "--allow-empty", "-m", "master only")
        bin_dir = self.home / "bin"
        bin_dir.mkdir()
        for name, body in {
            "tmux": '[ "$1" != has-session ]',
            "uv": 'mkdir -p "$3/bin"; touch "$3/bin/activate"',
        }.items():
            stub = bin_dir / name
            stub.write_text("#!/bin/sh\n" + body + "\n")
            stub.chmod(0o755)
        self.env["PATH"] = str(bin_dir) + os.pathsep + os.environ["PATH"]

    def git(self, *args, repo=None):
        return subprocess.check_output(
            ["git", "-C", str(repo or self.repo), *args],
            env=self.env, text=True, stderr=subprocess.PIPE,
        ).strip()

    def run_ws(self, *args):
        return subprocess.run(
            ["zsh", str(SCRIPT), "my-feature", *args],
            env=self.env, text=True, capture_output=True,
        )

    def assert_created(self, result, branch, commit):
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        worktree = self.home / "my-feature"
        self.assertEqual(self.git("symbolic-ref", "--short", "HEAD", repo=worktree), branch)
        self.assertEqual(self.git("rev-parse", "HEAD", repo=worktree), commit)

    def test_remote_only_base_keeps_workstream_branch_name(self):
        result = self.run_ws("--base", "dsc-release-10")
        self.assert_created(result, "my-feature", self.base_commit)
        self.assertEqual(self.git("branch", "--list", "dsc-release-10"), "")

    def test_explicit_remote_base_and_custom_branch(self):
        result = self.run_ws("--base", "origin/dsc-release-10", "--branch", "fix/backport")
        self.assert_created(result, "fix/backport", self.base_commit)

    def test_local_base_takes_precedence(self):
        self.git("branch", "dsc-release-10", "master")
        result = self.run_ws("--base", "dsc-release-10")
        self.assert_created(result, "my-feature", self.git("rev-parse", "master"))

    def test_default_base(self):
        self.assert_created(self.run_ws(), "my-feature", self.git("rev-parse", "master"))

    def test_missing_base_creates_nothing(self):
        result = self.run_ws("--base", "missing")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("does not resolve to a commit", result.stdout)
        self.assertFalse((self.home / "my-feature").exists())
        self.assertFalse((self.home / ".workstreams").exists())
        self.assertEqual(self.git("branch", "--list", "my-feature"), "")


if __name__ == "__main__":
    unittest.main()
