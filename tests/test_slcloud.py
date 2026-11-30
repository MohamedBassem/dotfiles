import os
import shutil
import subprocess
import sys
import tempfile
import unittest

SLCLOUD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts", "slcloud")


def write(path, text, mode="w"):
    with open(path, mode) as f:
        f.write(text)


def sh(cwd, *cmd):
    # SLCLOUD_SYNCING mutes the global slcloud hooks so syncs only run when asked
    env = dict(os.environ, HGPLAIN="1", SLCLOUD_SYNCING="1", GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t",
               GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
    p = subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, text=True)
    if p.returncode:
        raise AssertionError(f"{cmd} failed:\n{p.stdout}\n{p.stderr}")
    return p.stdout


@unittest.skipUnless(shutil.which("sl"), "sapling not installed")
class SyncTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.tmp)
        t = self.tmp
        sh(t, "git", "init", "-q", "--bare", "-b", "main", "remote.git")
        sh(t, "git", "init", "-q", "--bare", "cloud.git")
        sh(t, "git", "clone", "-q", "remote.git", "seed")
        seed = os.path.join(t, "seed")
        write(os.path.join(seed, "a"), "a\n")
        sh(seed, "git", "add", "a")
        sh(seed, "git", "commit", "-qm", "init")
        sh(seed, "git", "push", "-q", "origin", "main")
        self.a, self.b = (self.clone(n) for n in "ab")

    def clone(self, name):
        sh(self.tmp, "sl", "clone", "-q", "--git", f"file://{self.tmp}/remote.git", name)
        d = os.path.join(self.tmp, name)
        sh(d, "sl", "config", "--local", "slcloud.url", f"file://{self.tmp}/cloud.git")
        sh(d, "sl", "config", "--local", "ui.username", "t <t@t>")
        sh(d, sys.executable, SLCLOUD, "join", "ws")
        return d

    def commit(self, d, f):
        write(os.path.join(d, f), f + "\n")
        sh(d, "sl", "commit", "-qAm", f)
        return sh(d, "sl", "log", "-r", ".", "-T", "{node}")

    def sync(self, d):
        sh(d, sys.executable, SLCLOUD, "sync", "-q")

    def drafts(self, d):
        return set(sh(d, "sl", "log", "-r", "draft()", "-T", "{desc}\n").split())

    def bookmarks(self, d):
        return sh(d, "sl", "log", "-r", "bookmark()", "-T", "{bookmarks}={desc}\n").split()

    def test_roundtrip(self):
        a, b = self.a, self.b
        self.commit(a, "x")
        self.commit(a, "y")
        sh(a, "sl", "bookmark", "feat")
        self.sync(a)
        self.sync(b)
        self.assertEqual(self.drafts(b), {"x", "y"})
        self.assertEqual(self.bookmarks(b), ["feat=y"])

        # amend on a replaces y on b
        sh(a, "sl", "goto", "-q", "desc(y)")
        write(os.path.join(a, "y"), "more\n", "a")
        sh(a, "sl", "amend", "-qm", "y2")
        self.sync(a)
        self.sync(b)
        self.assertEqual(self.drafts(b), {"x", "y2"})
        self.assertEqual(self.bookmarks(b), ["feat=y2"])

        # concurrent: both commit, b syncs second and must merge
        sh(b, "sl", "goto", "-q", "remote/main")
        self.commit(b, "z")
        sh(a, "sl", "goto", "-q", "remote/main")
        self.commit(a, "w")
        self.sync(a)
        self.sync(b)
        self.sync(a)
        self.assertEqual(self.drafts(a), {"x", "y2", "z", "w"})
        self.assertEqual(self.drafts(b), {"x", "y2", "z", "w"})
        self.assertEqual(self.bookmarks(a), ["feat=y2"])
        self.assertEqual(self.bookmarks(b), ["feat=y2"])

        # hide on b propagates (keeping hidden head's parent), bookmark deletion too
        sh(b, "sl", "goto", "-q", "remote/main")
        sh(b, "sl", "bookmark", "-d", "feat")
        sh(b, "sl", "hide", "-q", "-r", "desc(y2)", "-r", "desc(z)")
        self.sync(b)
        self.sync(a)
        self.assertEqual(self.drafts(a), {"x", "w"})
        self.assertEqual(self.bookmarks(a), [])

    def test_amend_elsewhere_marks_obsolete(self):
        a, b = self.a, self.b
        self.commit(a, "x")
        self.sync(a)
        self.sync(b)
        sh(b, "sl", "goto", "-q", "desc(x)")
        self.commit(b, "d")  # not yet synced
        sh(a, "sl", "amend", "-qm", "x2")
        self.sync(a)

        # smartlog hint sees the change once the cached cloud ref is fetched
        sh(b, sys.executable, SLCLOUD, "fetch")
        env = {k: v for k, v in os.environ.items() if k != "SLCLOUD_SYNCING"}
        hint = subprocess.run([sys.executable, SLCLOUD, "hint"], cwd=b, env=env, capture_output=True, text=True)
        self.assertIn("changed on", hint.stderr)

        self.sync(b)
        self.assertEqual(sh(b, "sl", "log", "-r", "obsolete()", "-T", "{desc}\n").split(), ["x"])
        sh(b, "sl", "rebase", "-q", "--restack")
        self.sync(b)
        self.sync(a)
        self.assertEqual(self.drafts(a), {"x2", "d"})
        self.assertEqual(self.drafts(b), {"x2", "d"})


if __name__ == "__main__":
    unittest.main()
