import json
import os
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse


HOSTNAME = os.getenv("HOSTNAME", "local")
PORT = int(os.getenv("PORT", "8080"))


def burn_cpu(milliseconds: int) -> int:
    deadline = time.perf_counter() + milliseconds / 1000
    iterations = 0
    value = 0
    while time.perf_counter() < deadline:
        value = (value * 31 + iterations) % 1000003
        iterations += 1
    return iterations + value


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        path = urlparse(self.path)
        if path.path in ("/healthz", "/readyz"):
            self.respond({"status": "ok", "pod": HOSTNAME})
            return

        if path.path == "/burn":
            params = parse_qs(path.query)
            requested = int(params.get("ms", ["250"])[0])
            duration = max(10, min(requested, 5000))
            iterations = burn_cpu(duration)
            self.respond(
                {
                    "status": "burned",
                    "pod": HOSTNAME,
                    "requestedMs": requested,
                    "actualMs": duration,
                    "iterations": iterations,
                }
            )
            return

        self.respond(
            {
                "service": "k8s-autoscaler-web",
                "pod": HOSTNAME,
                "endpoints": ["/healthz", "/readyz", "/burn?ms=250"],
            }
        )

    def log_message(self, format, *args):
        return

    def respond(self, payload, status=200):
        body = json.dumps(payload, separators=(",", ":")).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    server.serve_forever()
