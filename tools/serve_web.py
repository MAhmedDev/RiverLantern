"""Serves a web build on this computer only, so it can be tried in a browser.  python3 -I tools/serve_web.py build/web [port]"""
import functools, http.server, sys

class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm"}

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")      # always the build that was just made
        super().end_headers()

    def log_message(self, *args):
        pass

port = int(sys.argv[2]) if len(sys.argv) > 2 else 8060
http.server.ThreadingHTTPServer(("127.0.0.1", port), functools.partial(Handler, directory=sys.argv[1])).serve_forever()
