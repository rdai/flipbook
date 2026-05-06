#!/usr/bin/env python3
"""Dev/production server for Flutter web.

Default mode (port 8080): serves build/web/ for the app shell, plus
app/assets/stories/ for /stories/ so content changes are live without rebuilding.

Stories-only mode (--stories-only, default port 8081): serves only /stories/
with CORS headers, for use alongside `flutter run`. Run both:

    python3 serve.py --stories-only &
    flutter run -d chrome --dart-define=STORIES_BASE=http://localhost:8081/stories/
"""

import argparse
import http.server
import json
import mimetypes
import os
import re

ROOT = os.path.dirname(os.path.abspath(__file__))
WEB_DIR = os.path.join(ROOT, "app", "build", "web")
STORIES_DIR = os.path.join(ROOT, "app", "assets", "stories")

mimetypes.add_type("application/json", ".json")
mimetypes.add_type("audio/mpeg", ".mp3")
mimetypes.add_type("text/plain", ".txt")

parser = argparse.ArgumentParser()
parser.add_argument("--stories-only", action="store_true",
                    help="Serve only /stories/ with CORS (for flutter run dev)")
parser.add_argument("--port", type=int, default=None)
args = parser.parse_args()

STORIES_ONLY = args.stories_only
PORT = args.port if args.port is not None else (8081 if STORIES_ONLY else 8080)


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self._handle("GET")

    def do_HEAD(self):
        self._handle("HEAD")

    def do_OPTIONS(self):
        self.send_response(204)
        self._cors()
        self.end_headers()

    def _cors(self):
        if STORIES_ONLY:
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Access-Control-Allow-Methods", "GET, HEAD, OPTIONS")

    def _handle(self, method):
        path = self.path.split("?")[0]
        if path.startswith("/stories/"):
            self._serve_story(method, path[len("/stories/"):])
        elif STORIES_ONLY:
            self.send_response(404)
            self.end_headers()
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
            self._cors()
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            if method == "GET":
                self.wfile.write(body)
            return

        file_path = os.path.join(STORIES_DIR, subpath)
        if not os.path.isfile(file_path):
            self.send_response(404)
            self._cors()
            self.end_headers()
            return

        mime = mimetypes.guess_type(file_path)[0] or "application/octet-stream"
        size = os.path.getsize(file_path)
        self.send_response(200)
        self._cors()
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
    if STORIES_ONLY:
        print(f"Stories server on http://localhost:{PORT}/stories/ (CORS enabled)")
        print(f"Run Flutter with: flutter run -d chrome --dart-define=STORIES_BASE=http://localhost:{PORT}/stories/")
    else:
        print(f"Serving on http://localhost:{PORT}")
    http.server.HTTPServer(("", PORT), Handler).serve_forever()
