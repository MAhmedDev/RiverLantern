"""Serves a web build on this computer only, so it can be tried in a browser.  python3 -I tools/serve_web.py build/web [port]
/diag.html is the same game with tools/web_diag.js in it: what it reports goes into <folder>_diag.log, also when the tab hangs."""
import functools, http.server, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDER = os.path.abspath(sys.argv[1])
LOG = FOLDER + "_diag.log"

class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm"}

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")      # always the build that was just made
        super().end_headers()

    def answer(self, body, kind):
        self.send_response(200); self.send_header("Content-Type", kind); self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)

    def do_GET(self):
        if self.path.split("?")[0] == "/loading": self.path = self.path.replace("/loading", "/index.html", 1)          # the game sees the address and shows only its loading screen
        if self.path.split("?")[0] != "/diag.html": return super().do_GET()
        open(LOG, "w").close()
        with open(os.path.join(FOLDER, "index.html"), encoding="utf-8") as f: page = f.read()
        with open(os.path.join(HERE, "web_diag.js"), encoding="utf-8") as f: script = f.read()
        self.answer(page.replace("<head>", "<head><script>" + script + "</script>", 1).encode(), "text/html; charset=utf-8")

    def do_POST(self):
        size = min(int(self.headers.get("Content-Length", 0)), 4000)
        text = self.rfile.read(size).decode("utf-8", "replace").replace("\n", " ")
        if self.path == "/log" and (not os.path.exists(LOG) or os.path.getsize(LOG) < 4_000_000):
            with open(LOG, "a", encoding="utf-8") as f: f.write("".join(c for c in text if c.isprintable()) + "\n")
        self.answer(b"", "text/plain")

    def log_message(self, *args):
        pass

class Server(http.server.ThreadingHTTPServer):
    def handle_error(self, request, client):      # a tab that is closed or reloaded while it loads drops what it was fetching: nothing to report
        if not isinstance(sys.exc_info()[1], (ConnectionResetError, BrokenPipeError)): super().handle_error(request, client)

port = int(sys.argv[2]) if len(sys.argv) > 2 else 8060
try:
    Server(("127.0.0.1", port), functools.partial(Handler, directory=FOLDER)).serve_forever()
except KeyboardInterrupt:
    print("\nStopped. A game that is already open runs on in the browser until its tab is closed.")
