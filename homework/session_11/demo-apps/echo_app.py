#!/usr/bin/env python3
"""Ung dung gia lap cho bai tap Nginx.

Tra ve JSON gom ten dich vu, duong dan nhan duoc, IP ket noi truc tiep toi ung dung
va cac header ma reverse proxy truyen sang. Dung de quan sat Nginx dinh tuyen va
chuyen header the nao.

Cach chay: python3 echo_app.py <ten-dich-vu> <cong>
"""
import json
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

SERVICE = sys.argv[1]
PORT = int(sys.argv[2])
FORWARDED_HEADERS = ("Host", "X-Real-IP", "X-Forwarded-For", "X-Forwarded-Proto")

# File tinh gia lap cua frontend: bundle JS lon (de thu Gzip) va file 5MB (de thu reload/restart)
STATIC_FILES = {
    "/static/app.js": (
        "application/javascript",
        "".join(
            "export function renderProduct%d(p){return `<div class=\"product\">${p.name} - ${p.price}</div>`;}\n" % i
            for i in range(2500)
        ).encode(),
    ),
    "/static/video.bin": ("application/octet-stream", bytes(range(256)) * 20480),
}


class Handler(BaseHTTPRequestHandler):
    def _reply(self):
        # Ghi log ngay khi nhan request (de dem so lan backend bi goi)
        sys.stderr.write("%s RECEIVED %s %s\n" % (SERVICE, self.command, self.path))
        # ?delay=N: gia lap tac vu xu ly lau (vd. export bao cao mat N giay)
        query = parse_qs(urlparse(self.path).query)
        if "delay" in query:
            time.sleep(int(query["delay"][0]))
        if self.path in STATIC_FILES:
            content_type, data = STATIC_FILES[self.path]
            self.send_response(200)
            self.send_header("Content-Type", content_type)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            return
        length = int(self.headers.get("Content-Length") or 0)
        if length:
            self.rfile.read(length)
        body = {
            "service": SERVICE,
            "method": self.command,
            "path": self.path,
            # IP cua ben ket noi truc tiep toi ung dung (khi qua Nginx thi la IP cua Nginx)
            "client_addr": self.client_address[0],
            "headers": {h: self.headers.get(h) for h in FORWARDED_HEADERS},
            "body_bytes": length,
        }
        data = (json.dumps(body, indent=2) + "\n").encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    do_GET = do_POST = do_PUT = _reply

    def do_HEAD(self):
        # HEAD (curl -I): chi tra status + header, khong co body
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()

    def log_message(self, fmt, *args):
        sys.stderr.write("%s %s\n" % (SERVICE, fmt % args))


ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
