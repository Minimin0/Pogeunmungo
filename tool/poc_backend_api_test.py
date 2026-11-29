"""Local-only Auth and Data API checks; uses no admin key or real user data."""

import json
import secrets
import subprocess
import urllib.error
import urllib.parse
import urllib.request


status = json.loads(subprocess.check_output(["supabase", "status", "--output-format", "json"]))
assert status["linked_project"] is None, "Refusing a linked project"
api = status["API_URL"]
assert api == "http://127.0.0.1:55321", "Refusing a non-POC API"
key = status["ANON_KEY"]


def request(path, method="GET", token=None, payload=None, prefer=None):
    headers = {"apikey": key, "Authorization": "Bearer " + (token or key)}
    if payload is not None:
        headers["Content-Type"] = "application/json"
    if prefer:
        headers["Prefer"] = prefer
    body = json.dumps(payload).encode() if payload is not None else None
    req = urllib.request.Request(api + path, data=body, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=10) as response:
            raw = response.read()
            return response.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as error:
        raw = error.read()
        return error.code, json.loads(raw) if raw else None


def check(condition, label):
    assert condition, label
    print("PASS", label)


suffix = secrets.token_hex(6)
password_a = secrets.token_urlsafe(20)
password_b = secrets.token_urlsafe(20)
email_a = f"poc-a-{suffix}@example.invalid"
email_b = f"poc-b-{suffix}@example.invalid"

code, rows = request("/rest/v1/poc_conversations?select=id")
check(code in (401, 403), "guest private data denied")

code, a = request("/auth/v1/signup", "POST", payload={"email": email_a, "password": password_a})
check(code in (200, 201) and a.get("access_token"), "A signup and session")
code, b = request("/auth/v1/signup", "POST", payload={"email": email_b, "password": password_b})
check(code in (200, 201) and b.get("access_token"), "B signup and session")
aid, bid = a["user"]["id"], b["user"]["id"]
at, bt = a["access_token"], b["access_token"]

code, _ = request("/auth/v1/token?grant_type=password", "POST", payload={"email": email_a, "password": "wrong"})
check(code in (400, 401), "wrong password rejected")
code, _ = request("/rest/v1/poc_conversations?select=id", token="invalid.jwt.token")
check(code in (401, 403), "invalid token rejected")

code, _ = request("/rest/v1/poc_conversations", "POST", at,
                  {"user_id": aid}, "return=representation")
check(code in (401, 403), "conversation blocked before consent")
code, rows = request("/rest/v1/poc_conversations?select=id", token=at)
check(code == 200 and rows == [], "no conversation stored before consent")

for token, uid, label in ((at, aid, "A"), (bt, bid, "B")):
    code, _ = request("/rest/v1/poc_consent", "POST", token,
                      {"user_id": uid, "save_conversations": True})
    check(code in (201, 204), f"{label} consent saved")

code, rows = request("/rest/v1/poc_conversations", "POST", at,
                     {"user_id": aid}, "return=representation")
check(code == 201 and len(rows) == 1, "A conversation saved after consent")
conversation = rows[0]["id"]
code, _ = request("/rest/v1/poc_messages", "POST", at,
                  {"user_id": aid, "conversation_id": conversation, "body": "fictional fixture"})
check(code in (201, 204), "A message saved")
code, _ = request("/rest/v1/poc_recommendations", "POST", bt,
                  {"user_id": bid, "book_id": "fixture-b"})
check(code in (201, 204), "B recommendation saved")
code, _ = request("/rest/v1/poc_bookshelf", "POST", bt,
                  {"user_id": bid, "book_id": "fixture-b"})
check(code in (201, 204), "B bookshelf saved")

for path in ("poc_conversations", "poc_messages"):
    code, rows = request(f"/rest/v1/{path}?select=*", token=bt)
    check(code == 200 and rows == [], f"B cannot read A {path}")
code, rows = request("/rest/v1/poc_consent?select=user_id", token=bt)
check(code == 200 and len(rows) == 1 and rows[0]["user_id"] == bid,
      "B sees only B consent")
for path in ("poc_recommendations", "poc_bookshelf"):
    code, rows = request(f"/rest/v1/{path}?select=*", token=at)
    check(code == 200 and rows == [], f"A cannot read B {path}")

target = urllib.parse.quote(conversation)
code, rows = request(f"/rest/v1/poc_conversations?id=eq.{target}", "PATCH", bt,
                     {"created_at": "2020-01-01T00:00:00Z"}, "return=representation")
check(code == 200 and rows == [], "B cannot update A conversation")
code, rows = request(f"/rest/v1/poc_conversations?id=eq.{target}", "DELETE", bt,
                     prefer="return=representation")
check(code == 200 and rows == [], "B cannot delete A conversation")
code, _ = request("/rest/v1/poc_conversations", "POST", bt, {"user_id": aid})
check(code in (401, 403), "B cannot forge A owner")
code, _ = request("/rest/v1/poc_messages", "POST", bt,
                  {"user_id": bid, "conversation_id": conversation, "body": "forged"})
check(code in (400, 401, 403, 409), "B cannot attach to A conversation")
code, _ = request(f"/rest/v1/poc_conversations?id=eq.{target}", "PATCH", at,
                  {"user_id": bid})
check(code in (401, 403, 409), "A cannot transfer conversation to B")

code, refreshed = request("/auth/v1/token?grant_type=refresh_token", "POST",
                          payload={"refresh_token": a["refresh_token"]})
check(code == 200 and refreshed.get("access_token"), "A session refresh")
at = refreshed["access_token"]
code, _ = request(f"/rest/v1/poc_conversations?id=eq.{target}", "DELETE", at)
check(code in (200, 204), "A deletes own conversation")
code, rows = request("/rest/v1/poc_messages?select=id", token=at)
check(code == 200 and rows == [], "A message cascaded")
code, rows = request("/rest/v1/poc_recommendations?select=id", token=bt)
check(code == 200 and len(rows) == 1, "B data survives A deletion")

code, _ = request("/auth/v1/logout", "POST", at)
check(code in (200, 204), "A logout")
code, _ = request("/auth/v1/token?grant_type=refresh_token", "POST",
                  payload={"refresh_token": refreshed["refresh_token"]})
check(code in (400, 401), "A logged-out refresh token rejected")
code, switched = request("/auth/v1/token?grant_type=password", "POST",
                         payload={"email": email_b, "password": password_b})
check(code == 200 and switched["user"]["id"] == bid, "account switch to B")
bt = switched["access_token"]
code, rows = request("/rest/v1/poc_conversations?select=id", token=bt)
check(code == 200 and rows == [], "B sees no prior A conversation after switch")
for path in ("poc_recommendations", "poc_bookshelf"):
    code, rows = request(f"/rest/v1/{path}?user_id=eq.{bid}", "DELETE", bt,
                         prefer="return=representation")
    check(code == 200 and len(rows) == 1, f"B deletes own {path}")
print("RESULT: PASS")
