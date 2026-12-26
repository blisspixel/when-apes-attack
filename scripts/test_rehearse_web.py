"""Unit tests for the single-threaded Web export helper (offline, no Godot/browser)."""

import tempfile
import unittest
from pathlib import Path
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

        with (
            mock.patch.object(web.subprocess, "Popen", side_effect=fake_popen),
            mock.patch.object(web.os, "killpg", None, create=True),
            self.assertRaises(RuntimeError) as ctx,
        ):
            web._smoke_url_in_chromium("/bin/false", "http://127.0.0.1:9999/index.html", readiness_s=1.0, retries=1)
        self.assertEqual(len(calls), 2)
        self.assertIn("rc=1", str(ctx.exception))
        self.assertIn("fake chromium crash line", str(ctx.exception))

    def test_browser_shutdown_without_process_groups(self):
        proc = mock.Mock()
        proc.poll.return_value = None
        proc.wait.side_effect = [web.subprocess.TimeoutExpired("browser", 5), 0]
        with mock.patch.object(web.os, "killpg", None, create=True):
            web._stop_browser(proc)
        proc.terminate.assert_called_once_with()
        proc.kill.assert_called_once_with()
        self.assertEqual(proc.wait.call_count, 2)

    def test_browser_shutdown_targets_its_session_and_falls_back_on_error(self):
        proc = mock.Mock()
        proc.poll.return_value = None
        with mock.patch.object(web.os, "killpg", create=True) as stop:
            web._stop_browser(proc)
            stop.assert_called_once_with(proc.pid, web.signal.SIGTERM)
            proc.terminate.assert_not_called()
            stop.side_effect = OSError()
            web._stop_browser(proc)
            proc.terminate.assert_called_once_with()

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
