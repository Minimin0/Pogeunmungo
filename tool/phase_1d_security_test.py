"""Isolated local Auth/Data API matrix; synthetic users and no printed keys."""

import atexit
import base64
import hashlib
import hmac
import json
import secrets
import subprocess
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid


status = json.loads(subprocess.check_output(["supabase", "status", "--output-format", "json"], stderr=subprocess.DEVNULL))
assert status["linked_project"] is None
assert status["API_URL"] == "http://127.0.0.1:55321"
assert status["DB_URL"].startswith("postgresql://postgres:") and ":55322/" in status["DB_URL"]
api, key = status["API_URL"], status["ANON_KEY"]
checks = 0
fixture_ids = []


def cleanup_fixtures():
    for uid in fixture_ids:
        subprocess.run(["docker", "exec", "supabase_db_pogeunmungo-local", "psql", "-U", "postgres",
                        "-d", "postgres", "-Atc",
                        f"delete from auth.users where id = '{uid}' and email like 'phase1d-%@example.invalid'"],
                       capture_output=True)


atexit.register(cleanup_fixtures)


def check(condition, label):
    global checks
    assert condition, label
    checks += 1
    print("PASS", label)


def request(path, method="GET", token=None, payload=None, prefer=None):
    headers = {"apikey": key, "Authorization": "Bearer " + (token or key)}
    if payload is not None:
        headers["Content-Type"] = "application/json"
    if prefer:
        headers["Prefer"] = prefer
    req = urllib.request.Request(api + path, data=json.dumps(payload).encode() if payload is not None else None,
                                 method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=10) as response:
            data = response.read()
            return response.status, json.loads(data) if data else None
    except urllib.error.HTTPError as error:
        data = error.read()
        return error.code, json.loads(data) if data else None


def path(table, column, value):
    return f"/rest/v1/{table}?{column}=eq.{urllib.parse.quote(str(value))}&select=*"


def signed_expired_jwt(user_id):
    def encode(value):
        return base64.urlsafe_b64encode(json.dumps(value, separators=(",", ":")).encode()).rstrip(b"=")

    header = encode({"alg": "HS256", "typ": "JWT"})
    claims = encode({"aud": "authenticated", "role": "authenticated", "sub": user_id,
                     "iat": int(time.time()) - 7200, "exp": int(time.time()) - 3600})
    message = header + b"." + claims
    signature = base64.urlsafe_b64encode(hmac.new(status["JWT_SECRET"].encode(), message,
                                                 hashlib.sha256).digest()).rstrip(b"=")
    return (message + b"." + signature).decode()


suffix = secrets.token_hex(6)
users = {}
for name in ("a", "b"):
    email = f"phase1d-{name}-{suffix}@example.invalid"
    code, data = request("/auth/v1/signup", "POST", payload={"email": email, "password": secrets.token_urlsafe(24)})
    check(code in (200, 201) and bool(data.get("access_token")), f"{name} synthetic signup")
    users[name] = {"id": str(uuid.UUID(data["user"]["id"])), "token": data["access_token"],
                   "refresh": data["refresh_token"], "email": email}
    fixture_ids.append(users[name]["id"])

a, b = users["a"], users["b"]
for table in ("poc_consent", "poc_conversations", "poc_messages", "poc_recommendations", "poc_bookshelf"):
    code, _ = request(f"/rest/v1/{table}?select=*", token=None)
    check(code in (401, 403), f"guest denied {table}")
    for method in ("POST", "PATCH", "DELETE"):
        code, _ = request(f"/rest/v1/{table}?user_id=eq.00000000-0000-0000-0000-000000000000",
                          method, payload={} if method != "DELETE" else None)
        check(code in (401, 403), f"guest {method} denied {table}")

code, _ = request("/rest/v1/poc_consent?select=*", token=signed_expired_jwt(a["id"]))
check(code in (401, 403), "locally signed expired JWT denied")
code, _ = request("/rest/v1/poc_consent?select=*", token="invalid.jwt.signature")
check(code in (401, 403), "invalid JWT denied")

for name, user in users.items():
    token, uid = user["token"], user["id"]
    code, _ = request("/rest/v1/poc_consent", "POST", token, {"user_id": uid, "save_conversations": True})
    check(code in (201, 204), f"{name} consent insert")
    code, rows = request("/rest/v1/poc_conversations", "POST", token, {"user_id": uid}, "return=representation")
    check(code == 201 and len(rows) == 1, f"{name} conversation insert")
    user["conversation"] = rows[0]["id"]
    code, rows = request("/rest/v1/poc_messages", "POST", token,
                         {"user_id": uid, "conversation_id": user["conversation"], "body": "fictional fixture"},
                         "return=representation")
    check(code == 201 and len(rows) == 1, f"{name} message insert")
    user["message"] = rows[0]["id"]
    code, rows = request("/rest/v1/poc_recommendations", "POST", token,
                         {"user_id": uid, "book_id": f"fixture-{name}"}, "return=representation")
    check(code == 201 and len(rows) == 1, f"{name} recommendation insert")
    user["recommendation"] = rows[0]["id"]
    code, rows = request("/rest/v1/poc_bookshelf", "POST", token,
                         {"user_id": uid, "book_id": f"fixture-{name}"}, "return=representation")
    check(code == 201 and len(rows) == 1, f"{name} bookshelf insert")

tables = {
    "poc_consent": ("user_id", "id", {"save_conversations": True}),
    "poc_conversations": ("id", "conversation", {"created_at": "2020-01-01T00:00:00Z"}),
    "poc_messages": ("id", "message", {"body": "fictional updated fixture"}),
    "poc_recommendations": ("id", "recommendation", {"book_id": "fixture-updated"}),
    "poc_bookshelf": ("user_id", "id", {"book_id": "fixture-updated"}),
}
for table, (column, field, update) in tables.items():
    for name, own, other in (("a", a, b), ("b", b, a)):
        own_path = path(table, column, own[field])
        other_path = path(table, column, other[field])
        code, rows = request(own_path, token=own["token"])
        check(code == 200 and len(rows) == 1, f"{name} own SELECT {table}")
        code, rows = request(other_path, token=own["token"])
        check(code == 200 and rows == [], f"{name} cross SELECT {table}")
        code, rows = request(other_path, "PATCH", own["token"], update, "return=representation")
        check(code == 200 and rows == [], f"{name} cross UPDATE {table}")
        code, rows = request(other_path, "DELETE", own["token"], prefer="return=representation")
        check(code == 200 and rows == [], f"{name} cross DELETE {table}")
        code, rows = request(other_path, token=other["token"])
        check(code == 200 and len(rows) == 1, f"{name} cross mutation left owner row {table}")
        code, rows = request(own_path, "PATCH", own["token"], update, "return=representation")
        check(code == 200 and len(rows) == 1, f"{name} own UPDATE {table}")

for attacker, target, label in ((a, b, "A"), (b, a, "B")):
    for table, payload in (
        ("poc_consent", {"user_id": target["id"], "save_conversations": True}),
        ("poc_conversations", {"user_id": target["id"]}),
        ("poc_messages", {"user_id": target["id"], "conversation_id": target["conversation"], "body": "forged"}),
        ("poc_recommendations", {"user_id": target["id"], "book_id": "forged"}),
        ("poc_bookshelf", {"user_id": target["id"], "book_id": "forged"}),
    ):
        code, _ = request(f"/rest/v1/{table}", "POST", attacker["token"], payload)
        check(code in (400, 401, 403, 409), f"{label} owner spoof INSERT denied {table}")

for table, (column, field, _) in tables.items():
    code, _ = request(path(table, column, a[field]), "PATCH", a["token"], {"user_id": b["id"]})
    check(code in (400, 401, 403, 409), f"A owner transfer denied {table}")
    code, rows = request(path(table, column, a[field]), token=a["token"])
    check(code == 200 and len(rows) == 1 and rows[0]["user_id"] == a["id"], f"A owner unchanged {table}")

code, _ = request("/rest/v1/poc_messages", "POST", a["token"],
                  {"user_id": a["id"], "conversation_id": b["conversation"], "body": "forged"})
check(code in (400, 401, 403, 409), "A cannot attach message to B parent")

code, rows = request(path("poc_consent", "user_id", a["id"]), "PATCH", a["token"],
                     {"save_conversations": False}, "return=representation")
check(code == 200 and len(rows) == 1 and rows[0]["save_conversations"] is False, "A consent revoked")
code, _ = request("/rest/v1/poc_conversations", "POST", a["token"], {"user_id": a["id"]})
check(code in (401, 403), "conversation insert denied after revoke")
code, _ = request("/rest/v1/poc_messages", "POST", a["token"],
                  {"user_id": a["id"], "conversation_id": a["conversation"], "body": "after revoke"})
check(code in (401, 403), "message insert denied after revoke")
code, _ = request(path("poc_messages", "id", a["message"]), "PATCH", a["token"], {"body": "after revoke"})
check(code in (401, 403), "message update denied after revoke")
code, rows = request(path("poc_messages", "id", a["message"]), token=a["token"])
check(code == 200 and len(rows) == 1 and rows[0]["body"] != "after revoke", "original body unchanged after revoke")

old_token = a["token"]
code, _ = request("/auth/v1/logout", "POST", old_token)
check(code in (200, 204), "A logout")
code, rows = request(path("poc_consent", "user_id", a["id"]), token=old_token)
check(code == 200 and len(rows) == 1, "old access JWT still usable before expiry")
code, _ = request("/auth/v1/token?grant_type=refresh_token", "POST",
                  payload={"refresh_token": a["refresh"]})
check(code in (400, 401), "logged-out refresh token rejected")

code, switched = request("/auth/v1/token?grant_type=password", "POST",
                         payload={"email": b["email"], "password": "invalid"})
check(code in (400, 401), "invalid account switch credentials denied")
code, rows = request(path("poc_consent", "user_id", b["id"]), token=b["token"])
check(code == 200 and len(rows) == 1, "B session retains only B data")

def delete_fixture_user(user):
    uid = str(uuid.UUID(user["id"]))
    sql = f"delete from auth.users where id = '{uid}' and email like 'phase1d-%@example.invalid' returning id"
    result = subprocess.run(["docker", "exec", "supabase_db_pogeunmungo-local", "psql", "-U", "postgres",
                             "-d", "postgres", "-Atc", sql], capture_output=True, text=True, check=True)
    check(uid in result.stdout.splitlines(), "local fixture user deleted via DB admin")
    fixture_ids.remove(uid)


delete_fixture_user(a)
for table in tables:
    code, rows = request(f"/rest/v1/{table}?select=*", token=old_token)
    check(code == 200 and rows == [], f"A data cascaded after account deletion {table}")
code, rows = request(path("poc_consent", "user_id", b["id"]), token=b["token"])
check(code == 200 and len(rows) == 1, "B data unaffected by A account deletion")
delete_fixture_user(b)
print(f"RESULT: PASS ({checks} assertions)")
