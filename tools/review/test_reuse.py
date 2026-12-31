"""Exercise review selection in a disposable repository, including untracked files."""
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class ReviewTest(unittest.TestCase):
    def test_selection(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            script = root / "tools/review/reuse.py"
            script.parent.mkdir(parents=True)
            shutil.copyfile(Path(__file__).with_name("reuse.py"), script)

            def run(*args, check=True):
                return subprocess.run(args, cwd=root, check=check, capture_output=True, text=True)

            run("git", "init", "-q")
            run("git", "add", ".")
            run("git", "-c", "user.name=Test", "-c", "user.email=test@example.invalid", "commit", "-qm", "base")
            cmd = (sys.executable, str(script))
            self.assertIn("Terrain3D", run(*cmd).stdout)
            self.assertIn("No automatic matches", run(*cmd, "--base", "HEAD").stdout)
            (root / "keeper test.gd").touch()
            output = run(*cmd, "--base", "HEAD").stdout
            for marker in ["Recast", "Jolt", "LimboAI", "keeper test.gd"]:
                self.assertIn(marker, output)
            self.assertNotIn("Terrain3D", output)
            (root / "project.godot").touch()
            run("git", "add", "project.godot")
            self.assertIn("Terrain3D", run(*cmd, "--base", "HEAD").stdout)
            self.assertNotEqual(0, run(*cmd, "--base", "missing-ref", check=False).returncode)


if __name__ == "__main__":
    unittest.main()
