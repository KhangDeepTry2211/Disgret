"""Serves the local reel library for the web version during development.

    python tools/serve_reels.py            # http://127.0.0.1:8788, files of reels-cdn/public
    flutter run -d chrome --dart-define=REELS_BASE_URL=http://127.0.0.1:8788

It listens on this computer only, answers with the cross-origin header the real host sends for
clips (reels-cdn/firebase.json) and supports byte ranges, which video players ask for. The app
accepts an http address only for localhost and only outside a release build. Nothing is published.
"""

import argparse
import http.server
import os
import re
from functools import partial
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "reels-cdn" / "public"


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {".mp4": "video/mp4", "": "application/octet-stream"}

    def end_headers(self):
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Accept-Ranges", "bytes")
        super().end_headers()

    def list_directory(self, path):
        self.send_error(404)
        return None

    def send_head(self):
        match = re.fullmatch(r"bytes=(\d*)-(\d*)", self.headers.get("Range", ""))
        path = self.translate_path(self.path)
        if not match or not any(match.groups()) or not os.path.isfile(path):
            self._left = None
            return super().send_head()
        size = os.path.getsize(path)
        first, last = match.groups()
        start = int(first) if first else max(size - int(last), 0)
        end = min(int(last), size - 1) if first and last else size - 1
        if start > end:
            self.send_error(416)
            return None
        source = open(path, "rb")
        source.seek(start)
        self._left = end - start + 1
        self.send_response(206)
        self.send_header("Content-Type", self.guess_type(path))
        self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
        self.send_header("Content-Length", str(self._left))
        self.end_headers()
        return source

    def copyfile(self, source, outputfile):
        try:
            if self._left is None:
                super().copyfile(source, outputfile)
                return
            while self._left > 0:
                block = source.read(min(65536, self._left))
                if not block:
                    break
                outputfile.write(block)
                self._left -= len(block)
        except (BrokenPipeError, ConnectionError):
            pass  # The player closed the clip.


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--port", type=int, default=8788)
    parser.add_argument("--dir", type=Path, default=ROOT)
    args = parser.parse_args()
    if not (args.dir / "clips").is_dir():
        raise SystemExit(f"No clips folder in {args.dir}. See tools/reels/README.md.")
    server = http.server.ThreadingHTTPServer(
        ("127.0.0.1", args.port), partial(Handler, directory=str(args.dir))
    )
    print(f"Serving {args.dir} on http://127.0.0.1:{args.port}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
