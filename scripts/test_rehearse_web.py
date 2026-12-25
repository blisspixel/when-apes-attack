"""Unit tests for the single-threaded Web export helper (offline, no Godot/browser)."""

from pathlib import Path
import tempfile
import unittest
from unittest import mock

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

    def test_tail_file_limits_lines(self):
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / "err.log"
            log.write_text("\n".join(f"line {i}" for i in range(25)), encoding="utf-8")
            tailed = web._tail_file(log, max_lines=5).splitlines()
            self.assertEqual(tailed, [f"line {i}" for i in range(20, 25)])
            self.assertEqual(web._tail_file(Path(tmp) / "missing.log"), "")

    def test_smoke_url_retries_on_early_exit_and_includes_stderr(self):
        class _DeadProc:
            pid = 12345

            def poll(self):
                return 1

            def terminate(self):
                pass

            def wait(self, timeout=None):
                return 1

        calls = []

        def fake_popen(flags, stdout=None, stderr=None, start_new_session=False):
            calls.append(flags)
            stderr.write(b"fake chromium crash line\n")
            stderr.flush()
            return _DeadProc()

        with mock.patch.object(web.subprocess, "Popen", side_effect=fake_popen):
            with self.assertRaises(RuntimeError) as ctx:
                web._smoke_url_in_chromium("/bin/false", "http://127.0.0.1:9999/index.html", readiness_s=1.0, retries=1)
        self.assertEqual(len(calls), 2)
        self.assertIn("rc=1", str(ctx.exception))
        self.assertIn("fake chromium crash line", str(ctx.exception))

    def test_smoke_test_combines_default_and_trial_deep_link(self):
        with tempfile.TemporaryDirectory() as tmp:
            unpacked = Path(tmp)
            (unpacked / "lookout.html").write_text("<html>ok</html>", encoding="utf-8")
            (unpacked / "index.html").write_text("<html>ok</html>", encoding="utf-8")
            seen_urls = []

            def fake_smoke(chrome, url, timeout_s=45.0):
                seen_urls.append(url)
                return {
                    "passed": "trial=open_belt" not in url,
                    "canvas_ok": True,
                    "engine_started": True,
                    "exceptions": ["boom"] if "trial=open_belt" in url else [],
                    "bad_logs": [],
                    "console_marker_hits": [],
                    "console_lines_sample": [],
                }

            with (
                mock.patch.object(web, "_find_chromium", return_value="/usr/bin/chromium"),
                mock.patch.object(web, "_smoke_url_in_chromium", side_effect=fake_smoke),
            ):
                res = web.smoke_test_in_chromium(unpacked)
            self.assertEqual(len(seen_urls), 2)
            self.assertTrue(seen_urls[0].endswith("/index.html"))
            self.assertTrue(seen_urls[1].endswith("/index.html?trial=open_belt"))
            self.assertFalse(res["passed"])
            self.assertFalse(res["trial_deep_link_ok"])
            self.assertEqual(res["trial_smoke"]["exceptions"], ["boom"])


if __name__ == "__main__":
    unittest.main()
