"""Unit tests for the single-threaded Web export helper (offline, no Godot/browser)."""

from pathlib import Path
import tempfile
import unittest

if __package__:
    from . import rehearse_web as web
else:
    import rehearse_web as web


class RehearseWebTest(unittest.TestCase):
    def test_inject_trial_bridge_is_allowlisted_and_idempotent(self):
        sample = """<script>
const engine = new Engine(GODOT_CONFIG);
engine.startGame({
    onProgress: () => {},
});
</script>"""
        patched = web.inject_trial_bridge(sample)
        self.assertIn("WAA_TRIAL_BRIDGE", patched)
        self.assertIn("args: _waaArgs,", patched)
        self.assertIn("switch_belt", patched)
        self.assertIn("open_belt", patched)
        self.assertNotIn("eval(", patched)
        self.assertEqual(web.inject_trial_bridge(patched), patched)

    def test_inject_trial_bridge_fails_without_anchor(self):
        with self.assertRaises(RuntimeError):
            web.inject_trial_bridge("<html><body>no engine</body></html>")

    def test_check_bundle_clean_rejects_prohibited_files(self):
        with tempfile.TemporaryDirectory() as tmp:
            stage = Path(tmp)
            (stage / "index.html").write_text("ok", encoding="utf-8")
            (stage / "lookout.html").write_text("ok", encoding="utf-8")
            web.check_bundle_clean(stage)

            (stage / "Frodo.exe").write_bytes(b"MZ")
            with self.assertRaises(RuntimeError):
                web.check_bundle_clean(stage)
            (stage / "Frodo.exe").unlink()

            (stage / "archive-2000").mkdir()
            (stage / "archive-2000/main.cpp").write_text("", encoding="utf-8")
            with self.assertRaises(RuntimeError):
                web.check_bundle_clean(stage)


if __name__ == "__main__":
    unittest.main()
