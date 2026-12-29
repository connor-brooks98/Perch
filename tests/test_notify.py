from __future__ import annotations

import threading
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from unittest import mock

from common import notify


class NotifyTests(unittest.TestCase):
    def test_emoji_titles_reach_the_server(self) -> None:
        received = []

        class Handler(BaseHTTPRequestHandler):
            def do_POST(self):
                body = self.rfile.read(int(self.headers["Content-Length"]))
                title = self.headers["Title"].encode("latin-1").decode("utf-8")
                received.append((title, body.decode("utf-8")))
                self.send_response(200)
                self.end_headers()

            def log_message(self, *_args):
                pass

        server = HTTPServer(("127.0.0.1", 0), Handler)
        self.addCleanup(server.server_close)
        thread = threading.Thread(target=server.handle_request)
        thread.start()
        url = f"http://127.0.0.1:{server.server_port}/perch"
        with mock.patch.object(notify, "NTFY_URL", url), mock.patch.dict(
            "os.environ", {"NO_PROXY": "127.0.0.1"}
        ):
            notify.push("identified: Blue Jay", title="🐦 new visitor")
        thread.join(timeout=5)

        self.assertEqual(received, [("🐦 new visitor", "identified: Blue Jay")])


if __name__ == "__main__":
    unittest.main()
