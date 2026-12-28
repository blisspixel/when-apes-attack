"""Local tests. No requests or credentials are needed."""

import json
from contextlib import redirect_stderr, redirect_stdout
from email.message import Message
from io import BytesIO, StringIO
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase
from unittest.mock import patch
from urllib.error import HTTPError

if __package__:
    from . import generate_elevenlabs_sfx as sfx
else:
    import generate_elevenlabs_sfx as sfx


class CueTest(TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        self.enterContext(
            patch.object(sfx, "__file__", str(root / "scripts" / "sfx.py"))
        )
        # Restoring the entire Windows environment drops empty Git config values.
        self.enterContext(
            patch.object(sfx, "os", environ={"ELEVENLABS_API_KEY": "test-secret"})
        )
        self.enterContext(
            patch.object(sfx.sys, "argv", ["sfx", "--only", "pistol", "--overwrite"])
        )
        self.opener = self.enterContext(
            patch.object(sfx.urllib.request, "build_opener")
        )
        self.output = root / "game" / "assets" / "sfx_deluxe" / "pistol.mp3"
        self.output.parent.mkdir(parents=True)
        self.output.write_bytes(b"original")
        self.errors = self.enterContext(redirect_stderr(StringIO()))
        self.enterContext(redirect_stdout(StringIO()))

    def respond(self, body, mime="audio/mpeg", size=None):
        resp = BytesIO(body)
        resp.headers = Message()
        resp.headers["Content-Type"] = mime
        if size:
            resp.headers["Content-Length"] = str(size)
        self.opener.return_value.open.return_value = resp
        return sfx.main()

    def test_headers_and_success(self):
        self.assertEqual(self.respond(b"ID3test"), 0)
        self.assertEqual(self.output.read_bytes(), b"ID3test")
        request = self.opener.return_value.open.call_args.args[0]
        payload = json.loads(request.data.decode("utf-8"))
        self.assertEqual(payload["model_id"], "eleven_text_to_sound_v3")
        self.assertNotIn("eleven_text_to_sound_v2", request.data.decode("utf-8"))
        self.assertFalse(request.headers.get("Xi-api-key"))
        self.assertEqual(request.get_header("Xi-api-key"), "test-secret")
        handler = self.opener.call_args.args[0]
        self.assertIsNone(
            handler.redirect_request(request, None, 307, "", {}, "about:blank")
        )
        sfx.sys.argv.pop()
        self.assertEqual(sfx.main(), 0)
        self.opener.assert_called_once()

    def test_fail_closed(self):
        self.assertEqual(self.respond(b"ID3test", "text/plain"), 1)
        self.assertEqual(self.respond(b"ID3test", size=8), 1)
        self.assertEqual(self.respond(b"ID3test", size="abc"), 1)
        self.assertEqual(self.respond(b"test-secret"), 1)
        self.assertEqual(self.respond(b"ID3" + bytes(sfx.MAX_AUDIO_BYTES)), 1)
        with patch.object(Path, "is_symlink", return_value=True):
            self.assertEqual(self.respond(b"ID3test"), 1)
        self.opener.return_value.open.side_effect = HTTPError(
            sfx.API_URL, 403, "test-secret", {}, BytesIO(b"test-secret")
        )
        self.assertEqual(sfx.main(), 1)
        self.assertNotIn("test-secret", self.errors.getvalue())
        self.assertEqual(self.output.read_bytes(), b"original")
        self.assertEqual(list(self.output.parent.iterdir()), [self.output])
