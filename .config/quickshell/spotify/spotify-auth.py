#!/usr/bin/env python3
"""Spotify sign-in for the Quickshell Spotify window (OAuth with PKCE, no client secret).

  spotify-auth.py login CLIENT_ID   sign in once in the browser
  spotify-auth.py token             print a valid access token, refreshing it if needed
  spotify-auth.py logout            forget the sign-in

Exit code 2 means "sign in first". The tokens live in ~/.local/state/quickshell-spotify,
outside of the config folder, so they never end up in the dotfiles repository.
"""
import base64
import fcntl
import hashlib
import http.server
import json
import os
import re
import secrets
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

PORT = 8974
REDIRECT = f"http://127.0.0.1:{PORT}/callback"   # must be registered in the Spotify dashboard
SCOPES = " ".join([
    "user-library-read", "user-library-modify",
    "playlist-read-private", "playlist-read-collaborative",
    "user-read-playback-state", "user-modify-playback-state", "user-read-currently-playing",
])
STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"),
                     "quickshell-spotify")
FILE = os.path.join(STATE, "auth.json")


def fail(text, code=1):
    print(text, file=sys.stderr)
    sys.exit(code)


def request_token(**form):
    data = urllib.parse.urlencode(form).encode()
    with urllib.request.urlopen("https://accounts.spotify.com/api/token", data, timeout=15) as reply:
        return json.load(reply)


def save(client_id, reply, old_refresh=None):
    auth = {
        "client_id": client_id,
        "access_token": reply["access_token"],
        # Spotify may or may not send a new refresh token
        "refresh_token": reply.get("refresh_token") or old_refresh,
        "expires": time.time() + reply["expires_in"],
    }
    temp = FILE + ".tmp"
    with open(os.open(temp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
        json.dump(auth, f)
    os.replace(temp, FILE)
    return auth


def login(client_id):
    if not re.fullmatch(r"[0-9a-f]{32}", client_id):
        fail("This does not look like a Client ID (32 characters, 0-9 and a-f)")
    verifier = secrets.token_urlsafe(64)
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).rstrip(b"=").decode()
    state = secrets.token_urlsafe(16)
    result = {}

    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            url = urllib.parse.urlparse(self.path)
            query = dict(urllib.parse.parse_qsl(url.query))
            valid = url.path == "/callback" and secrets.compare_digest(query.get("state", ""), state)
            if valid:
                result.update(query)
            self.send_response(200 if valid else 404)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.end_headers()
            self.wfile.write(b"Done, you can close this tab." if valid else b"Not found")

        def log_message(self, *args):
            pass

    server = http.server.HTTPServer(("127.0.0.1", PORT), Handler)
    server.timeout = 5
    url = "https://accounts.spotify.com/authorize?" + urllib.parse.urlencode({
        "client_id": client_id, "response_type": "code", "redirect_uri": REDIRECT,
        "scope": SCOPES, "state": state, "code_challenge_method": "S256", "code_challenge": challenge,
    })
    print("Opening the browser. If nothing happens, open this address:\n" + url, flush=True)
    subprocess.Popen(["xdg-open", url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    deadline = time.time() + 300
    while not result and time.time() < deadline:
        server.handle_request()
    server.server_close()
    if "code" not in result:
        fail("Sign-in failed: " + result.get("error", "no answer within 5 minutes"))

    save(client_id, request_token(grant_type="authorization_code", code=result["code"],
                                  redirect_uri=REDIRECT, client_id=client_id, code_verifier=verifier))
    print("Signed in")


def token():
    try:
        with open(FILE) as f:
            auth = json.load(f)
    except FileNotFoundError:
        fail("Not signed in", 2)
    if auth["expires"] < time.time() + 120:
        try:
            reply = request_token(grant_type="refresh_token", refresh_token=auth["refresh_token"],
                                  client_id=auth["client_id"])
        except urllib.error.HTTPError as error:
            # 400: access was revoked or the refresh token is no longer valid
            fail(f"Spotify refused to renew the sign-in ({error.code})", 2 if error.code == 400 else 1)
        auth = save(auth["client_id"], reply, auth["refresh_token"])
    print(json.dumps({"token": auth["access_token"], "expires": auth["expires"]}))


def main():
    args = sys.argv[1:]
    os.makedirs(STATE, mode=0o700, exist_ok=True)
    # One process at a time: two parallel refreshes could invalidate each other
    with open(os.path.join(STATE, "lock"), "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        try:
            if len(args) == 2 and args[0] == "login":
                login(args[1].strip())
            elif args == ["token"]:
                token()
            elif args == ["logout"]:
                if os.path.exists(FILE):
                    os.remove(FILE)
            else:
                fail(__doc__)
        except urllib.error.HTTPError as error:
            fail(f"Spotify error {error.code}: {error.read().decode(errors='replace')[:300]}")
        except OSError as error:
            fail(f"Error: {error}")


main()
