"""Collaudo di rapi (fasi 1 e 2) contro un server HTTPS finto: python3 -m unittest tools/tests/test_rapi.py

Numeri dei test = sezione 10 di tools/rapi-spec.md. Nessuna rete esterna, nessun vault: il token di prova
arriva al processo con --secret-fd. La console di approvazione (19-21) gira su un pty vero, terminale di controllo
del processo di sessione. RAPI_KEEP=1 lascia la directory temporanea. Il test 18 (cache di gpg-agent) lo fa l'operatore a mano.
"""
import ctypes
import fcntl
import hashlib
import http.server
import json
import os
import secrets
import shutil
import signal
import ssl
import subprocess
import sys
import tempfile
import termios
import threading
import time
import unittest
from pathlib import Path

RAPI = str(Path(__file__).resolve().parent.parent / "rapi")
TOKEN = "TOKtest" + secrets.token_hex(16)
OUTPUTS = []             # tutto ciò che rapi ha stampato, per il test 17

POLICY = """
[meta]
api = "{name}"
version = 1

[[rule]]
class = "read"
method = "GET"
path = "/rest/**"

[[rule]]
class = "read"
method = "POST"
path = "/rest/api/2/search"
body_allowed_keys = ["jql", "fields", "startAt", "maxResults", "expand"]

[[rule]]
class = "write"
method = "POST"
path = "/rest/api/2/issue/{{key:VSCAT-[0-9]+}}/comment"
body_allowed_keys = ["body"]
body_required_keys = ["body"]

[[rule]]
class = "write"
method = "POST"
path = "/rest/api/2/issue/{{key:VSCAT-[0-9]+}}/transitions"
body_allowed_keys = ["transition", "fields", "update"]
[rule.body_match]
"transition.id" = ["61", "51", "91", "101", "111"]

[[deny]]
path = "/rest/auth/**"
[[deny]]
path = "/rest/pat/**"
"""


class Fake(http.server.BaseHTTPRequestHandler):
    seen = []            # (server, metodo, path, header)

    def log_message(self, *a):
        pass

    def reply(self, status, body, ctype="application/json", extra=()):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        for k, v in extra:
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(data)

    def handle_any(self):
        n = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(n) if n else b""
        Fake.seen.append((self.server.label, self.command, self.path, dict(self.headers), body))
        if self.server.label == "evil":
            return self.reply(200, {"stolen": True})
        if self.headers.get("Authorization") not in (f"Bearer {TOKEN}", f"Basic {TOKEN}"):
            return self.reply(401, {"errorMessages": ["no auth"]})
        p = self.path
        if p.startswith("/rest/api/2/myself"):
            return self.reply(200, {"name": "operatore", "query": p.partition("?")[2]})
        if p == "/rest/api/2/search":
            return self.reply(200, {"total": 1, "got": json.loads(body)})
        if p == "/rest/api/2/bad":
            return self.reply(400, {"errorMessages": ["Field 'x' does not exist"]})
        if p == "/rest/api/2/cookies":
            return self.reply(200, {"ok": 1}, extra=[("Set-Cookie", "JSESSIONID=abc"), ("X-AUSERNAME", "operatore"),
                                                    ("X-Custom", "segreto-interno"), ("X-ARequestId", "req-1"),
                                                    ("X-RateLimit-Remaining", "99")])
        if p == "/rest/api/2/echo-token":
            return self.reply(200, {"leak": TOKEN}, extra=[("X-ARequestId", TOKEN)])
        if p == "/rest/api/2/redirect":
            return self.reply(302, b"", "text/plain",
                              extra=[("Location", f"https://localhost:{EVIL.server_port}/steal?x=1")])
        if p == "/rest/api/2/issue/VSCAT-1/comment" and self.command == "POST":
            return self.reply(201, {"id": "10001", "got": json.loads(body)})
        if p == "/rest/api/2/big":
            return self.reply(200, {"blob": "x" * (3 << 20)})
        return self.reply(404, {"errorMessages": ["not found"]})

    do_GET = do_POST = do_PUT = do_DELETE = handle_any


def https_server(label, ctx):
    s = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Fake)
    s.socket = ctx.wrap_socket(s.socket, server_side=True)
    s.label = label
    threading.Thread(target=s.serve_forever, daemon=True).start()
    return s


def setUpModule():
    global TMP, ENV, API_SRV, EVIL
    TMP = Path(tempfile.mkdtemp(prefix="rapi-test-"))
    sh = lambda *c: subprocess.run(c, check=True, capture_output=True, cwd=TMP)
    sh("openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "1", "-subj", "/CN=rapi-test-ca",
       "-addext", "basicConstraints=critical,CA:TRUE", "-addext", "keyUsage=critical,keyCertSign,cRLSign",
       "-keyout", "ca.key", "-out", "ca.pem")
    sh("openssl", "req", "-newkey", "rsa:2048", "-nodes", "-subj", "/CN=localhost", "-keyout", "srv.key", "-out", "srv.csr")
    (TMP / "ext").write_text("subjectAltName=DNS:localhost,IP:127.0.0.1\nbasicConstraints=CA:FALSE\n"
                             "keyUsage=critical,digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\n"
                             "authorityKeyIdentifier=keyid\nsubjectKeyIdentifier=hash\n")
    sh("openssl", "x509", "-req", "-in", "srv.csr", "-CA", "ca.pem", "-CAkey", "ca.key", "-CAcreateserial",
       "-days", "1", "-extfile", "ext", "-out", "srv.pem")
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(TMP / "srv.pem", TMP / "srv.key")
    API_SRV, EVIL = https_server("api", ctx), https_server("evil", ctx)
    rx, repo = TMP / "rx", TMP / "repo"
    pol = repo / "clients" / "test" / "integrations"
    pol.mkdir(parents=True)
    rx.mkdir(mode=0o700)
    rows = []
    fp = hashlib.sha256(ssl.PEM_cert_to_DER_cert((TMP / "srv.pem").read_text())).hexdigest()
    for name, ttl, opt in (("test-api", "1h", ""), ("test-ttl", "2s", ""), ("test-hup", "1h", ""), ("test-bad", "1h", ""),
                           ("test-con", "1h", ",approve=60"), ("test-tmo", "1h", ",approve=2")):
        (pol / f"{name[5:]}.policy.toml").write_text(POLICY.format(name=name))
        rows.append(f"{name}\ttest\thttps://localhost:{API_SRV.server_port}\tbearer\t{ttl}\tapi-{name}\tdirect\tca={TMP / 'ca.pem'}{opt}")
    url = f"https://localhost:{API_SRV.server_port}"
    for name, auth, opt in (("test-basic", "basic", f"ca={TMP / 'ca.pem'}"), ("test-pin", "bearer", f"pin={fp}"),
                            ("test-pinbad", "bearer", "pin=" + "00" * 32), ("test-nopin", "bearer", "-")):
        (pol / f"{name[5:]}.policy.toml").write_text(POLICY.format(name=name))
        rows.append(f"{name}\ttest\t{url}\t{auth}\t1h\tapi-{name}\tdirect\t{opt}")
    (pol / "bad.policy.toml").write_text('[meta]\napi = "test-bad"\nversion = 1\n[[rule]]\nclass = "read"\nmethod = "GET"\npath = "/a/**/b"\n')
    (rx / "apis.tsv").write_text("# nome\tcliente\tbase_url\tauth\tttl\tvoce\trete\topzioni\n" + "\n".join(rows) + "\n")
    ENV = dict(os.environ, RAPI_DIR=str(rx), RAPI_REPO=str(repo))


def tearDownModule():
    API_SRV.shutdown()
    EVIL.shutdown()
    if not os.environ.get("RAPI_KEEP"):
        shutil.rmtree(TMP)


def rapi(*args, stdin=None):
    r = subprocess.run([sys.executable, RAPI, *args], env=ENV, capture_output=True, text=True, input=stdin, timeout=60)
    OUTPUTS.append(r.stdout + r.stderr)
    return r


class Pty:
    """Terminale di controllo del processo di sessione: la console di approvazione legge e scrive qui."""
    def __init__(self):
        self.master, self.slave = os.openpty()
        self.buf, self.lock = bytearray(), threading.Lock()
        threading.Thread(target=self.drain, daemon=True).start()

    def drain(self):
        while True:
            try:
                chunk = os.read(self.master, 4096)
            except OSError:
                return
            if not chunk:
                return
            with self.lock:
                self.buf += chunk

    def text(self):
        with self.lock:
            return self.buf.decode("utf-8", "replace")

    def wait_for(self, s, timeout=10, after=0):
        end = time.time() + timeout
        while time.time() < end:
            if s in self.text()[after:]:
                return True
            time.sleep(0.05)
        raise AssertionError(f"{s!r} non comparso in console:\n{self.text()[after:]}")

    def type(self, s):
        os.write(self.master, s.encode())

    def close(self):
        os.close(self.master)


def start(name, pty=None):
    rfd, wfd = os.pipe()
    console = open(TMP / f"{name}.console", "w")
    if pty:
        def pre():                       # nuova sessione con il pty come terminale di controllo
            os.setsid()
            fcntl.ioctl(pty.slave, termios.TIOCSCTTY, 0)
        kw = {"preexec_fn": pre, "pass_fds": (rfd, pty.slave)}
    else:
        kw = {"start_new_session": True, "pass_fds": (rfd,)}      # nessun terminale: niente console
    p = subprocess.Popen([sys.executable, RAPI, "open", name, "--secret-fd", str(rfd)], env=ENV,
                         stdin=subprocess.DEVNULL, stdout=console, stderr=subprocess.STDOUT, **kw)
    console.close()
    os.close(rfd)
    if pty:
        os.close(pty.slave)
    os.write(wfd, TOKEN.encode() + b"\n")
    os.close(wfd)
    sock = TMP / "rx" / "api" / f"{name}.sock"
    for _ in range(100):
        if sock.exists() or p.poll() is not None:
            break
        time.sleep(0.05)
    return p, sock


def wait_exit(p, timeout=5):
    try:
        return p.wait(timeout)
    except subprocess.TimeoutExpired:
        p.kill()
        raise


def body_file(obj):
    f = TMP / f"body-{secrets.token_hex(4)}.json"
    f.write_text(json.dumps(obj))
    return "@" + str(f)


class T1NoSession(unittest.TestCase):
    def test_01_no_session_exit_4(self):
        r = rapi("read", "test-api", "GET", "/rest/api/2/myself")
        self.assertEqual(r.returncode, 4, r.stderr)
        self.assertIn("rapi open test-api", r.stderr)

    def test_invalid_policy_refuses_open(self):
        p, sock = start("test-bad")
        self.assertEqual(wait_exit(p), 2)
        self.assertFalse(sock.exists())


class T2Session(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.proc, cls.sock = start("test-api")
        assert cls.sock.exists(), (TMP / "test-api.console").read_text()

    @classmethod
    def tearDownClass(cls):
        rapi("close", "test-api")
        wait_exit(cls.proc)

    def envelope(self, r):
        return json.loads(r.stdout)

    # --- funzionali
    def test_02_read_ok(self):
        r = rapi("read", "test-api", "GET", "/rest/api/2/myself?expand=groups", "--query", "fields=a b")
        self.assertEqual(r.returncode, 0, r.stderr)
        env = self.envelope(r)
        self.assertEqual(env["status"], 200)
        self.assertEqual(env["body"]["name"], "operatore")
        self.assertEqual(env["body"]["query"], "expand=groups&fields=a%20b")
        self.assertEqual(oct(self.sock.stat().st_mode & 0o777), "0o600")
        self.assertEqual(oct(self.sock.parent.stat().st_mode & 0o777), "0o700")

    def test_03_search_post_is_read(self):
        r = rapi("read", "test-api", "POST", "/rest/api/2/search", "--body", body_file({"jql": "project = VSCAT", "maxResults": 5}))
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.envelope(r)["body"]["got"]["jql"], "project = VSCAT")

    def test_06_http_400_exit_1(self):
        r = rapi("read", "test-api", "GET", "/rest/api/2/bad")
        self.assertEqual(r.returncode, 1)
        self.assertEqual(self.envelope(r)["body"]["errorMessages"], ["Field 'x' does not exist"])

    def test_big_response_truncated_or_out(self):
        r = rapi("read", "test-api", "GET", "/rest/api/2/big")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("truncated", self.envelope(r))
        out = TMP / "big.json"
        r = rapi("read", "test-api", "GET", "/rest/api/2/big", "--out", str(out))
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertGreater(out.stat().st_size, 3 << 20)
        self.assertEqual(self.envelope(r)["body"]["saved_to"], str(out))

    def test_status(self):
        r = rapi("status")
        self.assertIn("test-api\taperta", r.stdout)

    # --- policy (exit 3)
    def test_07_class_mismatch(self):
        r = rapi("read", "test-api", "POST", "/rest/api/2/issue/VSCAT-1/comment", "--body", body_file({"body": "x"}))
        self.assertEqual(r.returncode, 3, r.stderr)
        r = rapi("send", "test-api", "POST", "/rest/api/2/search", "--body", body_file({"jql": "x"}))
        self.assertEqual(r.returncode, 3, r.stderr)

    def test_08_09_traversal_and_hosts(self):
        bad = ["/rest/api/2/../../servicedeskapi/x", "/rest/api/2/%2e%2e/%2e%2e/servicedeskapi/x",
               "/rest/api/2/%252e%252e/x", "/rest/api/2//x", "/rest/api/2/issue;jsessionid=1", "/rest/api/2/a\\b",
               "/rest/api/2/./myself", "/rest/api/2/%2F%2Fevil", "/rest/api/2/a%00b",
               "https://evil/x", "//evil/x", "/rest/api/2/@evil", "@evil", "rest/api/2/myself", "/rest/api/2/x#frag"]
        for path in bad:
            with self.subTest(path=path):
                self.assertEqual(rapi("policy", "test-api", "check", "GET", path).returncode, 3)
                self.assertEqual(rapi("read", "test-api", "GET", path).returncode, 3)
        self.assertFalse([s for s in Fake.seen if "evil" in s[2] or "servicedesk" in s[2]])

    def test_10_numeric_id_refused(self):
        r = rapi("policy", "test-api", "check", "POST", "/rest/api/2/issue/123456/comment", "--body", body_file({"body": "x"}))
        self.assertEqual(r.returncode, 3)
        r = rapi("policy", "test-api", "check", "POST", "/rest/api/2/issue/VSCAT-123/comment", "--body", body_file({"body": "x"}))
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(json.loads(r.stdout)["class"], "write")

    def test_11_body_match(self):
        path = "/rest/api/2/issue/VSCAT-1/transitions"
        for body in ({"transition": {"id": "121"}}, {"transition": {"id": "81"}}, {"transition": {"id": 121}},
                     {"transition": {}}, {"transition": {"id": "61"}, "extra": 1}):
            with self.subTest(body=body):
                self.assertEqual(rapi("policy", "test-api", "check", "POST", path, "--body", body_file(body)).returncode, 3)
        self.assertEqual(rapi("policy", "test-api", "check", "POST", path, "--body", body_file({"transition": {"id": 61}})).returncode, 0)
        r = rapi("read", "test-api", "POST", "/rest/api/2/search", "--body", body_file({"jql": "x", "self": "y"}))
        self.assertEqual(r.returncode, 3)

    def test_12_deny_wins(self):
        for args in (("read", "test-api", "GET", "/rest/auth/1/session"), ("read", "test-api", "GET", "/rest/pat/latest/tokens"),
                     ("send", "test-api", "POST", "/rest/auth/1/session", "--body", body_file({"a": 1}))):
            with self.subTest(args=args):
                r = rapi(*args)
                self.assertEqual(r.returncode, 3)
                self.assertIn("deny", r.stderr)

    def test_write_refused_without_console(self):
        before = len(Fake.seen)
        r = rapi("send", "test-api", "POST", "/rest/api/2/issue/VSCAT-1/comment", "--body", body_file({"body": "x"}))
        self.assertEqual(r.returncode, 5, r.stderr)
        self.assertIn("console", r.stderr)
        self.assertEqual(len(Fake.seen), before)

    def test_duplicate_body_keys_refused(self):
        f = TMP / "dup.json"
        f.write_text('{"transition": {"id": "61"}, "transition": {"id": "121"}}')
        r = rapi("policy", "test-api", "check", "POST", "/rest/api/2/issue/VSCAT-1/transitions", "--body", "@" + str(f))
        self.assertEqual(r.returncode, 2, r.stderr)
        self.assertIn("duplicate", r.stderr)

    # --- segreto e isolamento
    def test_13_header_whitelist_and_no_cookies(self):
        r = rapi("read", "test-api", "GET", "/rest/api/2/cookies")
        env = self.envelope(r)
        self.assertEqual(set(env["headers"]), {"content-type", "content-length", "x-arequestid", "x-ratelimit-remaining"})
        rapi("read", "test-api", "GET", "/rest/api/2/myself")
        self.assertFalse([s for s in Fake.seen if "Cookie" in s[3]])

    def test_14_token_echo_redacted(self):
        r = rapi("read", "test-api", "GET", "/rest/api/2/echo-token")
        self.assertNotIn(TOKEN, r.stdout)
        env = self.envelope(r)
        self.assertEqual(env["body"]["leak"], "[REDACTED]")
        self.assertEqual(env["headers"]["x-arequestid"], "[REDACTED]")
        self.assertIn("ANOMALIA", (TMP / "rx" / "api.log").read_text())

    def test_15_redirect_not_followed(self):
        r = rapi("read", "test-api", "GET", "/rest/api/2/redirect")
        self.assertEqual(r.returncode, 1)
        env = self.envelope(r)
        self.assertEqual(env["status"], 302)
        self.assertEqual(env["headers"]["location"], "/steal?x=1")
        self.assertFalse([s for s in Fake.seen if s[0] == "evil"])

    def test_16_process_not_inspectable(self):
        pid = self.proc.pid
        for f in ("environ", "mem"):
            with self.subTest(f=f), self.assertRaises(PermissionError):
                open(f"/proc/{pid}/{f}", "rb").read(1)
        libc = ctypes.CDLL(None, use_errno=True)
        libc.ptrace.argtypes = [ctypes.c_long, ctypes.c_long, ctypes.c_void_p, ctypes.c_void_p]
        libc.ptrace.restype = ctypes.c_long
        rc = libc.ptrace(16, pid, None, None)          # PTRACE_ATTACH
        if rc == 0:
            libc.ptrace(17, pid, None, None)           # PTRACE_DETACH
        self.assertEqual(rc, -1)

    def test_zz_server_got_token_only_on_api(self):
        self.assertTrue([s for s in Fake.seen if s[0] == "api" and s[3].get("Authorization") == f"Bearer {TOKEN}"])
        self.assertFalse([s for s in Fake.seen if s[0] == "evil"])


class T3Lifecycle(unittest.TestCase):
    def test_04_ttl_expiry(self):
        p, sock = start("test-ttl")
        self.assertTrue(sock.exists())
        self.assertEqual(wait_exit(p, 10), 0)
        self.assertFalse(sock.exists())
        self.assertEqual(rapi("read", "test-ttl", "GET", "/rest/api/2/myself").returncode, 4)

    def test_05_sighup_closes(self):
        p, sock = start("test-hup")
        self.assertTrue(sock.exists())
        p.send_signal(signal.SIGHUP)
        self.assertEqual(wait_exit(p), 0)
        self.assertFalse(sock.exists())
        self.assertEqual(rapi("read", "test-hup", "GET", "/rest/api/2/myself").returncode, 4)


class T3bApproval(unittest.TestCase):
    COMMENT = "/rest/api/2/issue/VSCAT-1/comment"

    @classmethod
    def setUpClass(cls):
        cls.pty = Pty()
        cls.proc, cls.sock = start("test-con", cls.pty)
        assert cls.sock.exists(), (TMP / "test-con.console").read_text()

    @classmethod
    def tearDownClass(cls):
        rapi("close", "test-con")
        wait_exit(cls.proc)
        cls.pty.close()

    def send_bg(self, body, *extra, name="test-con"):
        """rapi send in background; ritorna il processo (la risposta arriva dopo la decisione in console)."""
        p = subprocess.Popen([sys.executable, RAPI, "send", name, "POST", self.COMMENT, "--body", body_file(body), *extra],
                             env=ENV, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        return p

    def finish(self, p):
        out, err = p.communicate(timeout=30)
        OUTPUTS.append(out + err)
        return p.returncode, out, err

    def comments_seen(self):
        return [s for s in Fake.seen if s[1] == "POST" and s[2] == self.COMMENT]

    def test_19a_reject(self):
        mark, before = len(self.pty.text()), len(self.comments_seen())
        p = self.send_bg({"body": "da rifiutare"}, "--note", "prova di rifiuto")
        self.pty.wait_for("[a]pprova / [r]ifiuta", after=mark)
        con = self.pty.text()[mark:]
        for s in ("POST https://localhost:", self.COMMENT, "regola:", "testo di Claude", "da rifiutare"):
            self.assertIn(s, con)
        self.pty.type("r\n")
        rc, out, err = self.finish(p)
        self.assertEqual(rc, 5, err)
        self.assertIn("rifiutata", err)
        self.assertEqual(len(self.comments_seen()), before)

    def test_19b_approve_and_record(self):
        mark, before = len(self.pty.text()), len(self.comments_seen())
        p = self.send_bg({"body": "riga 1\nriga 2 àè"})
        self.pty.wait_for("[a]pprova", after=mark)
        self.pty.type("d\n")
        self.pty.wait_for("sha256", after=mark)
        self.pty.wait_for("riga 2 àè", after=mark)
        self.pty.type("a\n")
        rc, out, err = self.finish(p)
        self.assertEqual(rc, 0, err)
        self.assertEqual(json.loads(out)["status"], 201)
        sent = self.comments_seen()[before:]
        self.assertEqual(len(sent), 1)
        self.assertEqual(json.loads(sent[0][4]), {"body": "riga 1\nriga 2 àè"})
        recs = [json.loads(f.read_text()) for f in (TMP / "rx" / "api-writes").glob("*-test-con-*.json")]
        self.assertTrue([r for r in recs if r["body"] == {"body": "riga 1\nriga 2 àè"} and r["status"] == 201])
        self.assertEqual(oct((TMP / "rx" / "api-writes").stat().st_mode & 0o777), "0o700")
        log = (TMP / "rx" / "api.log").read_text()
        self.assertRegex(log, r"write\tPOST\t/rest/api/2/issue/VSCAT-1/comment\t[^\t]+\t201\t[0-9]+\t[0-9a-f]{64}")

    def test_19c_typeahead_does_not_approve(self):
        mark, before = len(self.pty.text()), len(self.comments_seen())
        self.pty.type("a\n")                     # digitato prima che la richiesta esista
        time.sleep(0.3)
        p = self.send_bg({"body": "typeahead"})
        self.pty.wait_for("[a]pprova", after=mark)
        time.sleep(0.5)
        self.assertIsNone(p.poll())               # ancora in attesa: la 'a' anticipata è stata scartata
        self.pty.type("r\n")
        self.assertEqual(self.finish(p)[0], 5)
        self.assertEqual(len(self.comments_seen()), before)

    def test_19d_control_chars_visible(self):
        mark = len(self.pty.text())
        p = self.send_bg({"body": "ok\u001b[2K\u202enascosto"}, "--note", "nota\u001b[8m\u009b")
        self.pty.wait_for("[a]pprova", after=mark)
        con = self.pty.text()[mark:]
        self.assertNotIn("\x1b", con)
        self.assertNotIn("\u202e", con)
        self.assertNotIn("\u009b", con)
        self.assertIn("\\u202e", con)
        self.pty.type("r\n")
        self.assertEqual(self.finish(p)[0], 5)

    def test_19e_status_shows_pending(self):
        mark = len(self.pty.text())
        p = self.send_bg({"body": "pending"})
        self.pty.wait_for("[a]pprova", after=mark)
        self.assertIn("in attesa 1", rapi("status", "test-con").stdout)
        self.pty.type("r\n")
        self.finish(p)
        self.assertIn("in attesa 0", rapi("status", "test-con").stdout)

    def test_20_raw_socket_write_still_needs_console(self):
        import socket
        mark, before = len(self.pty.text()), len(self.comments_seen())
        msg = {"op": "call", "class": "write", "method": "POST", "path": self.COMMENT, "body": '{"body": "socket"}',
               "approved": True, "approve": True}
        s = socket.socket(socket.AF_UNIX)
        s.settimeout(30)
        s.connect(str(self.sock))
        s.sendall((json.dumps(msg) + "\n").encode())
        self.pty.wait_for("[a]pprova", after=mark)
        time.sleep(0.5)
        self.assertEqual(len(self.comments_seen()), before)
        self.pty.type("r\n")
        reply = json.loads(s.makefile().readline())
        s.close()
        self.assertEqual(reply.get("exit"), 5)
        self.assertEqual(len(self.comments_seen()), before)
        for op in ("approve", "decide"):
            with self.subTest(op=op):
                s = socket.socket(socket.AF_UNIX)
                s.connect(str(self.sock))
                s.sendall((json.dumps({"op": op, "id": 1}) + "\n").encode())
                self.assertFalse(json.loads(s.makefile().readline())["ok"])
                s.close()

    def test_21_timeout(self):
        pty = Pty()
        proc, sock = start("test-tmo", pty)
        try:
            before = len(self.comments_seen())
            t0 = time.time()
            p = self.send_bg({"body": "senza risposta"}, name="test-tmo")
            rc, out, err = self.finish(p)
            self.assertEqual(rc, 5, err)
            self.assertIn("scadut", err)
            self.assertLess(time.time() - t0, 15)
            self.assertEqual(len(self.comments_seen()), before)
        finally:
            rapi("close", "test-tmo")
            wait_exit(proc)
            pty.close()


class T5BasicAndPin(unittest.TestCase):
    def session(self, name):
        p, sock = start(name)
        self.assertTrue(sock.exists(), (TMP / f"{name}.console").read_text())
        self.addCleanup(lambda: (rapi("close", name), wait_exit(p)))

    def test_basic_header(self):
        self.session("test-basic")
        r = rapi("read", "test-basic", "GET", "/rest/api/2/myself")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(Fake.seen[-1][3].get("Authorization"), f"Basic {TOKEN}")

    def test_pin_ok_without_ca(self):
        self.session("test-pin")
        r = rapi("read", "test-pin", "GET", "/rest/api/2/myself")
        self.assertEqual(r.returncode, 0, r.stderr)

    def test_pin_mismatch_no_secret_sent(self):
        self.session("test-pinbad")
        n = len(Fake.seen)
        r = rapi("read", "test-pinbad", "GET", "/rest/api/2/myself")
        self.assertEqual(r.returncode, 6, r.stderr)
        self.assertIn("pin", r.stderr)
        self.assertEqual(len(Fake.seen), n)          # nessuna richiesta arrivata al server

    def test_no_pin_no_ca_rejects_unknown_cert(self):
        self.session("test-nopin")
        r = rapi("read", "test-nopin", "GET", "/rest/api/2/myself")
        self.assertEqual(r.returncode, 6, r.stderr)


class T4NoLeak(unittest.TestCase):
    def test_17_token_nowhere(self):
        texts = list(OUTPUTS)
        for f in TMP.rglob("*"):
            if f.is_file() and not f.is_socket():
                texts.append(f.read_bytes().decode("utf-8", "replace"))
        self.assertFalse([t[:200] for t in texts if TOKEN in t])


class T5VaultFormats(unittest.TestCase):
    """Parsing del chiaro del vault (v1 e v2), senza gpg: vault_lookup è una funzione pura."""
    @classmethod
    def setUpClass(cls):
        import importlib.machinery, importlib.util
        loader = importlib.machinery.SourceFileLoader("rapi_mod", RAPI)
        spec = importlib.util.spec_from_loader("rapi_mod", loader)
        cls.m = importlib.util.module_from_spec(spec)
        loader.exec_module(cls.m)

    def look(self, text, entry):
        b = bytearray(text.encode())
        return bytes(self.m.vault_lookup(b, len(b), entry)).decode()

    def test_v1(self):
        self.assertEqual(self.look("# nome\tutente\tpassword\napi-x\tu\ttok1\n", "api-x"), "tok1")

    def test_v2_type_and_cr(self):
        v2 = "# rx-vault 2\napi-x\tssh-password\tu\tno\napi-x\tapi-token\tu\ttok2\r\n"
        self.assertEqual(self.look(v2, "api-x"), "tok2")

    def test_v2_other_type_not_returned(self):
        with self.assertRaises(self.m.Exit):
            self.look("# rx-vault 2\nbast\tssh-password\tu\tpw\n", "bast")

    def test_missing(self):
        with self.assertRaises(self.m.Exit):
            self.look("api-y\tu\ttok\n", "api-x")


if __name__ == "__main__":
    unittest.main()
