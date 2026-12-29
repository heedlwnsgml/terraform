import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

RELEASE = os.getenv("RELEASE", "local")
MESSAGE = "Mini Project 3 - v2"


class Handler(BaseHTTPRequestHandler):
    server_version = "web"
    sys_version = ""

    def do_GET(self):
        pages = {"/": MESSAGE, "/healthz": "ok", "/version": RELEASE}
        data = pages.get(self.path, "not found").encode()
        self.send_response(200 if self.path in pages else 404)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
