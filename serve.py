#!/usr/bin/env python3
"""SPA-aware dev server for Flutter web.

Serves build/web/ for the app shell, and app/assets/stories/ for /stories/
so content changes (images, audio, subtitles) are live without rebuilding.
"""

import http.server
import json
import mimetypes
import os
import re

ROOT = os.path.dirname(os.path.abspath(__file__))
WEB_DIR = os.path.join(ROOT, "app", "build", "web")
STORIES_DIR = os.path.join(ROOT, "app", "assets", "stories")
PORT = 8080

mimetypes.add_type("application/json", ".json")
mimetypes.add_type("audio/mpeg", ".mp3")
mimetypes.add_type("text/plain", ".txt")


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self._handle("GET")

    def do_HEAD(self):
        self._handle("HEAD")

    def _handle(self, method):
        path = self.path.split("?")[0]
        if path.startswith("/stories/"):
            self._serve_story(method, path[len("/stories/"):])
        else:
            self._serve_app(method, path)

    def _serve_story(self, method, subpath):
        # Generate index.json dynamically from directory listing
        if subpath == "index.json":
            stories = sorted(
                [d for d in os.listdir(STORIES_DIR)
                 if os.path.isdir(os.path.join(STORIES_DIR, d))],
                key=lambda x: int(re.sub(r"[^0-9]", "", x) or "0"),
            )
            body = json.dumps(stories).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            if method == "GET":
                self.wfile.write(body)
            return

        file_path = os.path.join(STORIES_DIR, subpath)
        if not os.path.isfile(file_path):
            self.send_response(404)
            self.end_headers()
            return

        mime = mimetypes.guess_type(file_path)[0] or "application/octet-stream"
        size = os.path.getsize(file_path)
        self.send_response(200)
        self.send_header("Content-Type", mime)
        self.send_header("Content-Length", str(size))
        self.end_headers()
        if method == "GET":
            with open(file_path, "rb") as f:
                self.wfile.write(f.read())

    def _serve_app(self, method, path):
        file_path = os.path.join(WEB_DIR, path.lstrip("/"))
        if not os.path.isfile(file_path):
            file_path = os.path.join(WEB_DIR, "index.html")

        mime = mimetypes.guess_type(file_path)[0] or "application/octet-stream"
        size = os.path.getsize(file_path)
        self.send_response(200)
        self.send_header("Content-Type", mime)
        self.send_header("Content-Length", str(size))
        self.end_headers()
        if method == "GET":
            with open(file_path, "rb") as f:
                self.wfile.write(f.read())

    def log_message(self, format, *args):
        pass  # silence per-request noise


if __name__ == "__main__":
    print(f"Serving on http://localhost:{PORT}")
    http.server.HTTPServer(("", PORT), Handler).serve_forever()
