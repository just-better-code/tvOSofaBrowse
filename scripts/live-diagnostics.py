#!/usr/bin/env python3
"""Receive opted-in Apple TV diagnostics as private JSONL on a specific LAN IP."""

import argparse
from contextlib import nullcontext
import datetime
import hashlib
import hmac
from http.server import BaseHTTPRequestHandler, HTTPServer
import ipaddress
import json
import os
from pathlib import Path
import secrets
import ssl
import subprocess
import sys
import threading
import time


class Receiver(HTTPServer):
    def get_request(self):
        connection, address = super().get_request()
        connection.settimeout(3)
        try:
            return self.tls.wrap_socket(connection, server_side=True), address
        except OSError:
            connection.close()
            raise


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def reply(self, status, body=b""):
        self.send_response_only(status)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Connection", "close")
        self.end_headers()
        self.close_connection = True
        if body:
            self.wfile.write(body)

    def do_HEAD(self):
        self.reply(204 if self.path == "/pair" and self.server.pairing else 404)

    def pair(self):
        server = self.server
        if not server.pairing:
            self.reply(404)
            return
        try:
            if self.headers.get("Content-Length") != "32":
                raise ValueError()
            nonce = self.rfile.read(32).decode("ascii")
            if len(nonce) != 32 or any(char not in "0123456789abcdef" for char in nonce):
                raise ValueError()
        except (ValueError, OSError):
            self.reply(400)
            return
        if self.path == "/pair":
            if server.nonce is not None:
                self.reply(409)
                return
            server.nonce = nonce
            server.deadline = time.monotonic() + 120
            digest = hashlib.sha256(f"{server.fingerprint}:{nonce}".encode()).digest()
            code = int.from_bytes(digest[:4], "big") % 1000000
            print(f"Pairing code: {code:06d}", flush=True)

            def confirm():
                try:
                    server.approved = input("If the TV shows the same code, type y and press Enter: ").strip().lower() == "y"
                except EOFError:
                    pass

            threading.Thread(target=confirm, daemon=True).start()
            self.reply(204)
        elif nonce != server.nonce or time.monotonic() >= server.deadline:
            self.reply(403)
        elif not server.approved:
            self.reply(409)
        else:
            self.reply(200, server.token.encode("ascii"))
            server.pairing = False
            print("Apple TV paired. Stop pairing with Ctrl-C.", flush=True)

    def do_POST(self):
        if self.path in ("/pair", "/pair/confirm"):
            self.pair()
            return
        if self.path != "/diagnostics":
            self.reply(404)
            return
        supplied = self.headers.get("Authorization", "").encode()
        if self.server.output is None or not hmac.compare_digest(supplied, self.server.authorization):
            self.reply(403)
            return
        try:
            size = int(self.headers.get("Content-Length", ""))
            if not 0 < size <= 256 * 1024:
                raise ValueError("invalid size")
            payload = json.loads(self.rfile.read(size))
            records = payload["records"]
            dropped = payload["dropped"]
            if not isinstance(records, list) or not 0 < len(records) <= 16 or type(dropped) is not int or dropped < 0:
                raise ValueError("invalid batch")
            for record in records:
                if (not isinstance(record, dict) or record.get("schema") != 1 or
                        not isinstance(record.get("event"), str) or
                        not isinstance(record.get("stream"), str) or type(record.get("sequence")) is not int):
                    raise ValueError("invalid record")
            lines = [json.dumps({"senderDroppedRecords": dropped, "stream": records[0]["stream"]})] if dropped else []
            lines.extend(json.dumps(record, ensure_ascii=True, separators=(",", ":")) for record in records)
        except (ValueError, TypeError, KeyError, OSError):
            self.reply(400)
            return
        self.server.output.write("\n".join(lines) + "\n")
        self.server.output.flush()
        self.reply(204)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bind", required=True, type=ipaddress.IPv4Address, help="Explicit IPv4 address of this computer")
    parser.add_argument("--port", type=int, default=47443)
    parser.add_argument("--pair", action="store_true", help="Advertise a one-time pairing session (no log recording)")
    args = parser.parse_args()
    if not args.bind.is_private or args.bind.is_unspecified or args.bind.is_multicast or not 1 <= args.port <= 65535:
        parser.error("Use a specific private LAN (or loopback) address and a valid port.")
    os.umask(0o077)
    root = Path(__file__).resolve().parent.parent / ".data" / "live-diagnostics"
    root.mkdir(parents=True, exist_ok=True, mode=0o700)
    if root.stat().st_mode & 0o077:
        parser.error(f"Pairing directory is not private: {root}")
    cert, key, token_file = (root / name for name in ("receiver.pem", "receiver.key", "token-v2"))
    if not cert.exists() and not key.exists():
        subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes",
                        "-sha256", "-days", "365", "-subj", "/CN=tvOSofaBrowse Live Diagnostics",
                        "-keyout", str(key), "-out", str(cert)],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if not token_file.exists():
        with token_file.open("x") as file:
            file.write(secrets.token_hex(32))
    if any(path.stat().st_mode & 0o077 for path in (key, token_file)):
        parser.error("The receiver key or token is readable by other users.")
    token = token_file.read_text().strip()
    address = f"https://{args.bind}:{args.port}"
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    path = root / f"capture-{now}-{secrets.token_hex(3)}.jsonl"
    tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    tls.minimum_version = ssl.TLSVersion.TLSv1_2
    tls.load_cert_chain(cert, key)
    with Receiver((str(args.bind), args.port), Handler) as server, (
            nullcontext() if args.pair else path.open("x")) as output:
        server.tls = tls
        server.authorization = f"Bearer {token}".encode()
        server.token = token
        server.output = output
        server.pairing = args.pair
        server.fingerprint = hashlib.sha256(ssl.PEM_cert_to_DER_cert(cert.read_text())).hexdigest()
        server.nonce, server.deadline, server.approved = None, 0, False
        advertisement = None
        try:
            if args.pair:
                advertisement = subprocess.Popen(["avahi-publish-service", "--no-fail",
                    "tvOSofaBrowse Diagnostics", "_tvosofa-debug._tcp", str(args.port), f"ip={args.bind}"])
                print(f"Pairing on {address}. On the TV, choose Pair Diagnostics Receiver.", flush=True)
            else:
                print(f"Listening on {address}\nWriting {path}", flush=True)
            server.serve_forever()
        except KeyboardInterrupt:
            pass
        finally:
            if advertisement:
                advertisement.terminate()
                advertisement.wait()
            if output:
                print(f"Capture saved: {path}", flush=True)


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
