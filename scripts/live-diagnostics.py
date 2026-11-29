#!/usr/bin/env python3
"""Receive opted-in Apple TV diagnostics as private JSONL on a specific LAN IP."""

import argparse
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

    def reply(self, status):
        self.send_response_only(status)
        self.send_header("Content-Length", "0")
        self.send_header("Connection", "close")
        self.end_headers()
        self.close_connection = True

    def do_POST(self):
        if self.path != "/diagnostics":
            self.reply(404)
            return
        supplied = self.headers.get("Authorization", "").encode()
        if not hmac.compare_digest(supplied, self.server.authorization):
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
    parser.add_argument("--pair", action="store_true", help="Show the pairing code and exit without listening")
    args = parser.parse_args()
    if not args.bind.is_private or args.bind.is_unspecified or args.bind.is_multicast or not 1 <= args.port <= 65535:
        parser.error("Use a specific private LAN (or loopback) address and a valid port.")
    os.umask(0o077)
    root = Path(__file__).resolve().parent.parent / ".data" / "live-diagnostics"
    root.mkdir(parents=True, exist_ok=True, mode=0o700)
    if root.stat().st_mode & 0o077:
        parser.error(f"Pairing directory is not private: {root}")
    cert, key, token_file = (root / name for name in ("receiver.pem", "receiver.key", "token"))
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
    if args.pair:
        fingerprint = hashlib.sha256(ssl.PEM_cert_to_DER_cert(cert.read_text())).hexdigest()
        print(f"Receiver: {address}\nPairing code: {fingerprint}:{token}")
        return
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    path = root / f"capture-{now}-{secrets.token_hex(3)}.jsonl"
    tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    tls.minimum_version = ssl.TLSVersion.TLSv1_2
    tls.load_cert_chain(cert, key)
    with Receiver((str(args.bind), args.port), Handler) as server, path.open("x") as output:
        server.tls = tls
        server.authorization = f"Bearer {token}".encode()
        server.output = output
        print(f"Listening on {address}\nWriting {path}", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
        finally:
            print(f"Capture saved: {path}", flush=True)


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
