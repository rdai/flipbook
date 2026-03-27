#!/usr/bin/env python3
"""SPA-aware dev server for Flutter web. Serves build/web/ and falls back
to index.html for unknown paths so deep links work locally."""

import http.server
import os

WEB_DIR = os.path.join(os.path.dirname(__file__), "app", "build", "web")
PORT = 8080


class SPAHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=WEB_DIR, **kwargs)

    def do_GET(self):
        path = self.translate_path(self.path)
        if not os.path.exists(path) or os.path.isdir(path) and not os.path.exists(
            os.path.join(path, "index.html")
        ):
            self.path = "/index.html"
        super().do_GET()

    def log_message(self, format, *args):
        pass  # silence per-request noise


if __name__ == "__main__":
    os.chdir(WEB_DIR)
    print(f"Serving on http://localhost:{PORT}")
    http.server.test(SPAHandler, port=PORT)
