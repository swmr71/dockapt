#!/usr/bin/env python3
"""POST /api/upload で .deb を受け取り、リポジトリに登録する。"""
import hmac
import os
import subprocess
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

TOKEN = os.environ.get("API_TOKEN", "")
MAX_BYTES = 200 * 1024 * 1024  # nginx.conf の client_max_body_size と合わせる
TMP_DIR = "/data/tmp"
lock = threading.Lock()


class Handler(BaseHTTPRequestHandler):
    timeout = 60

    def reply(self, status, message):
        body = (message.rstrip() + "\n").encode()
        self.send_response(status)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        if self.path != "/api/upload":
            return self.reply(404, "not found")
        if len(TOKEN) < 16:
            return self.reply(503, "API is disabled: set API_TOKEN (16+ characters)")
        given = self.headers.get("Authorization", "").encode("latin-1")
        if not hmac.compare_digest(given, f"Bearer {TOKEN}".encode()):
            return self.reply(401, "unauthorized")

        try:
            length = int(self.headers.get("Content-Length", ""))
        except ValueError:
            return self.reply(411, "Content-Length required")
        if not 0 < length <= MAX_BYTES:
            return self.reply(413, "empty or too large")

        with tempfile.NamedTemporaryFile(dir=TMP_DIR, suffix=".deb") as tmp:
            left = length
            while left:
                chunk = self.rfile.read(min(left, 1 << 20))
                if not chunk:
                    return self.reply(400, "incomplete upload")
                tmp.write(chunk)
                left -= len(chunk)
            tmp.flush()

            info = subprocess.run(
                ["dpkg-deb", "-W", "--showformat=${Package} ${Version} ${Architecture}", tmp.name],
                capture_output=True, text=True,
            )
            if info.returncode != 0:
                return self.reply(400, "not a valid .deb")

            with lock:
                result = subprocess.run(["add-deb", tmp.name], capture_output=True, text=True)

        log = (result.stdout + result.stderr).strip()
        if result.returncode != 0:
            print(f"api FAILED: {info.stdout}\n{log}", flush=True)
            return self.reply(409, f"failed: {info.stdout}\n{log}")
        print(f"api added: {info.stdout}", flush=True)
        self.reply(200, f"ok: {info.stdout}\n{log}")


if __name__ == "__main__":
    ThreadingHTTPServer(("127.0.0.1", 8000), Handler).serve_forever()
