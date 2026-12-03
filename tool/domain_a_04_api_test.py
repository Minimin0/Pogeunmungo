"""Synthetic Auth/Data API security test for the isolated Domain A local stack."""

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

STACK = "pogeunmungo-domain-a-04"
DB = f"supabase_db_{STACK}"
status = json.loads(subprocess.check_output(
    ["supabase", "status", "--output-format", "json"], stderr=subprocess.DEVNULL
))
assert status["linked_project"] is None
assert status["API_URL"] == "http://127.0.0.1:55421"
assert ":55422/" in status["DB_URL"]
API, KEY = status["API_URL"], status["ANON_KEY"]
checks = 0
users = []


def db(sql):
    return subprocess.check_output(
        ["docker", "exec", DB, "psql", "-U", "postgres", "-d", "postgres", "-Atc", sql],
        text=True,
    ).strip()


def cleanup():
    for user in users:
        db(f"delete from auth.users where id = '{user['id']}' and email like 'domaina04-%@example.invalid'")


atexit.register(cleanup)


def check(condition, label):
    global checks
    assert condition, label
    checks += 1
    print("PASS", label)


def request(path, method="GET", token=None, payload=None, prefer=None):
    headers = {"apikey": KEY, "Authorization": "Bearer " + (token or KEY)}
    if payload is not None:
        headers["Content-Type"] = "application/json"
    if prefer:
        headers["Prefer"] = prefer
    req = urllib.request.Request(
        API + path,
        data=json.dumps(payload).encode() if payload is not None else None,
        headers=headers,
        method=method,
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as response:
            body = response.read()
            return response.status, json.loads(body) if body else None
    except urllib.error.HTTPError as error:
        body = error.read()
        return error.code, json.loads(body) if body else None


def table_path(table, user_id=None):
    suffix = f"?user_id=eq.{urllib.parse.quote(user_id)}&select=*" if user_id else "?select=*"
    return f"/rest/v1/{table}{suffix}"


def signed_expired_jwt(user_id):
    def encode(value):
        return base64.urlsafe_b64encode(json.dumps(value, separators=(",", ":")).encode()).rstrip(b"=")
    header = encode({"alg": "HS256", "typ": "JWT"})
    claims = encode({"aud": "authenticated", "role": "authenticated", "sub": user_id,
                     "iat": int(time.time()) - 7200, "exp": int(time.time()) - 3600})
    message = header + b"." + claims
    signature = base64.urlsafe_b64encode(
        hmac.new(status["JWT_SECRET"].encode(), message, hashlib.sha256).digest()
    ).rstrip(b"=")
    return (message + b"." + signature).decode()


suffix = secrets.token_hex(5)
for name in ("a", "b"):
    email = f"domaina04-{name}-{suffix}@example.invalid"
    code, result = request("/auth/v1/signup", "POST", payload={
        "email": email, "password": secrets.token_urlsafe(24),
    })
    check(code in (200, 201) and result.get("access_token"), f"{name} synthetic signup")
    users.append({"id": str(uuid.UUID(result["user"]["id"])), "email": email,
                  "token": result["access_token"], "refresh": result["refresh_token"]})
a, b = users

for table in ("user_preferences", "conversations", "conversation_messages"):
    code, _ = request(table_path(table))
    check(code in (401, 403), f"anon {table} denied")

code, _ = request("/rest/v1/rpc/save_conversation", "POST", payload={
    "p_request_id": str(uuid.uuid4()), "p_messages": [{"role": "user", "content": "synthetic"}],
})
check(code in (401, 403, 404), "anon save RPC denied")

code, _ = request("/rest/v1/user_preferences", "POST", a["token"],
                  {"user_id": a["id"], "save_conversations": True})
check(code in (401, 403), "initial preference cannot bypass false consent default")

for user in users:
    code, result = request("/rest/v1/user_preferences?select=*", "POST", user["token"],
                           {"user_id": user["id"]}, "return=representation")
    check(code == 201 and len(result) == 1 and result[0]["save_conversations"] is False,
          "owner preference created with false consent")

code, rows = request(table_path("user_preferences"), token=a["token"])
check(code == 200 and len(rows) == 1 and rows[0]["user_id"] == a["id"], "A sees only A preferences")
code, rows = request(table_path("user_preferences"), token=b["token"])
check(code == 200 and len(rows) == 1 and rows[0]["user_id"] == b["id"], "B sees only B preferences")
code, rows = request(table_path("user_preferences", b["id"]), token=a["token"])
check(code == 200 and rows == [], "A cannot read B preferences")
code, _ = request("/rest/v1/user_preferences", "POST", b["token"], {"user_id": a["id"]})
check(code in (401, 403, 409), "B cannot forge A preference owner")
code, _ = request(table_path("user_preferences", a["id"]), "PATCH", b["token"],
                  {"save_conversations": True}, "return=representation")
check(code in (200, 204), "B cross-owner update request handled")
code, rows = request(table_path("user_preferences", a["id"]), token=a["token"])
check(len(rows) == 1 and rows[0]["save_conversations"] is False, "B update changed no A row")
code, _ = request(table_path("user_preferences", b["id"]), "PATCH", a["token"],
                  {"save_conversations": True})
check(code in (200, 204), "A cross-owner update request handled")
check(db(f"select save_conversations from public.user_preferences where user_id = '{b['id']}'") == "f",
      "A update changed no B row")
code, _ = request(table_path("user_preferences", a["id"]), "PATCH", a["token"],
                  {"user_id": b["id"]})
check(code in (400, 401, 403), "owner column reassignment denied")

conversation_id = str(uuid.uuid4())
messages = [{"role": "user", "content": "synthetic user message"},
            {"role": "librarian", "content": "synthetic response"}]
rpc = "/rest/v1/rpc/save_conversation"
code, _ = request(rpc, "POST", a["token"], {"p_request_id": conversation_id, "p_messages": messages})
check(code in (400, 401, 403), "no-consent atomic save denied")
check(db(f"select count(*) from public.conversations where id = '{conversation_id}'") == "0",
      "no-consent save changed no DB row")
for table, payload in (("conversations", {"id": str(uuid.uuid4()), "user_id": a["id"]}),
                       ("conversation_messages", {"conversation_id": conversation_id,
                                                  "user_id": a["id"], "sequence_no": 1,
                                                  "role": "user", "content": "bypass"})):
    code, _ = request(f"/rest/v1/{table}", "POST", a["token"], payload)
    check(code in (401, 403), f"direct {table} INSERT bypass denied")

code, rows = request(table_path("user_preferences", a["id"]), "PATCH", a["token"],
                     {"save_conversations": True, "music_volume": 0.7}, "return=representation")
check(code == 200 and len(rows) == 1 and rows[0]["save_conversations"] is True,
      "A grants consent and updates audio preference")
code, _ = request(table_path("user_preferences", a["id"]), "PATCH", a["token"], {"music_volume": 2})
check(code in (400, 409), "volume check rejects out-of-range value")

bad_id = str(uuid.uuid4())
code, _ = request(rpc, "POST", a["token"], {"p_request_id": bad_id, "p_messages":
    [messages[0], {"role": "user", "content": " "}]})
check(code in (400, 409), "invalid second message rejects whole batch")
check(db(f"select count(*) from public.conversations where id = '{bad_id}'") == "0",
      "invalid batch left no parent")

code, result = request(rpc, "POST", a["token"],
                       {"p_request_id": conversation_id, "p_messages": messages})
check(code == 200 and result == conversation_id, "A saves atomic conversation")
code, result = request(rpc, "POST", a["token"],
                       {"p_request_id": conversation_id, "p_messages": messages})
check(code == 200 and result == conversation_id, "duplicate request is idempotent")
code, result = request(rpc, "POST", a["token"],
                       {"p_request_id": conversation_id,
                        "p_messages": [{"role": "user", "content": "different retry payload"}]})
check(code == 200 and result == conversation_id, "altered retry cannot replace original batch")
check(db(f"select count(*) from public.conversation_messages where conversation_id = '{conversation_id}'") == "2",
      "duplicate request did not duplicate messages")
check(db(f"select content from public.conversation_messages where conversation_id = '{conversation_id}' "
         "and sequence_no = 1") == "synthetic user message", "altered retry left original content unchanged")
a_extra_id = str(uuid.uuid4())
code, result = request(rpc, "POST", a["token"],
                       {"p_request_id": a_extra_id, "p_messages": messages})
check(code == 200 and result == a_extra_id, "A saves second conversation for deletion tests")
code, _ = request(table_path("user_preferences", b["id"]), "PATCH", b["token"],
                  {"save_conversations": True})
check(code in (200, 204), "B grants own consent")
b_conversation_id = str(uuid.uuid4())
code, result = request(rpc, "POST", b["token"],
                       {"p_request_id": b_conversation_id, "p_messages": messages})
check(code == 200 and result == b_conversation_id, "B saves own conversation")
for user, expected in ((a, 2), (b, 1)):
    code, rows = request(table_path("conversations"), token=user["token"])
    check(code == 200 and len(rows) == expected and rows[0]["user_id"] == user["id"],
          "conversation owner isolation")
    code, rows = request(table_path("conversation_messages"), token=user["token"])
    check(code == 200 and len(rows) == expected * 2 and all(row["user_id"] == user["id"] for row in rows),
          "message owner isolation")

code, _ = request(table_path("conversations", a["id"]), "DELETE", b["token"],
                  prefer="return=representation")
check(code in (200, 204), "B cross-owner delete request handled")
check(db(f"select count(*) from public.conversations where id = '{conversation_id}'") == "1",
      "B deletion changed no A row")
code, _ = request(table_path("conversations", b["id"]), "DELETE", a["token"])
check(code in (200, 204), "A cross-owner delete request handled")
check(db(f"select count(*) from public.conversations where id = '{b_conversation_id}'") == "1",
      "A deletion changed no B row")
code, _ = request(f"/rest/v1/conversations?id=eq.{conversation_id}", "DELETE", a["token"])
check(code in (200, 204), "A deletes one own conversation")
check(db(f"select count(*) from public.conversation_messages where conversation_id = '{conversation_id}'") == "0",
      "parent delete cascades messages")
check(db(f"select count(*) from public.conversations where id = '{a_extra_id}'") == "1",
      "individual deletion preserves other conversation")

# Hold the consent row in a transaction; the concurrent RPC must wait, then see false.
lock_sql = (f"begin; update public.user_preferences set save_conversations = false "
            f"where user_id = '{a['id']}'; select pg_sleep(1); commit;")
locker = subprocess.Popen(["docker", "exec", DB, "psql", "-U", "postgres", "-d", "postgres",
                           "-Atc", lock_sql], stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
time.sleep(0.2)
race_id = str(uuid.uuid4())
code, _ = request(rpc, "POST", a["token"], {"p_request_id": race_id, "p_messages": messages})
locker.communicate(timeout=10)
check(locker.returncode == 0 and code in (400, 401, 403), "save waits for consent revoke and is denied")
check(db(f"select count(*) from public.conversations where id = '{race_id}'") == "0",
      "revoke race left no conversation")
code, _ = request(rpc, "POST", a["token"], {"p_request_id": str(uuid.uuid4()), "p_messages": messages})
check(code in (400, 401, 403), "post-revoke save denied")

code, rows = request(table_path("conversations"), token=a["token"])
check(code == 200 and len(rows) == 1, "prior record retained pending policy decision")
code, _ = request(table_path("conversations", a["id"]), "DELETE", a["token"])
check(code in (200, 204), "A deletes all remaining own conversations")
check(db(f"select count(*) from public.conversations where id = '{a_extra_id}'") == "0",
      "delete-all removed A second conversation")

# Leave a real private row in place for the revoked-JWT and account-cascade checks.
code, _ = request(table_path("user_preferences", a["id"]), "PATCH", a["token"],
                  {"save_conversations": True})
check(code in (200, 204), "A reconsents for residual-token test fixture")
remaining_id = str(uuid.uuid4())
code, result = request(rpc, "POST", a["token"],
                       {"p_request_id": remaining_id, "p_messages": messages})
check(code == 200 and result == remaining_id, "private row exists before logout")
code, _ = request(f"/rest/v1/conversation_messages?conversation_id=eq.{remaining_id}",
                  "PATCH", a["token"], {"content": "tampered"})
check(code in (401, 403), "direct message UPDATE denied")
code, _ = request(f"/rest/v1/conversation_messages?conversation_id=eq.{remaining_id}",
                  "DELETE", a["token"])
check(code in (401, 403), "direct message DELETE denied")

code, _ = request(table_path("user_preferences"), token="invalid.jwt.signature")
check(code == 401, "invalid JWT denied")
code, _ = request(table_path("user_preferences"), token=signed_expired_jwt(a["id"]))
check(code == 401, "signed expired JWT denied")

old_token = a["token"]
code, _ = request("/auth/v1/logout", "POST", old_token)
check(code in (200, 204), "A logout succeeded")
code, rows = request(table_path("user_preferences"), token=old_token)
check(code == 200 and rows == [], "old JWT reads no preferences after logout")
code, rows = request(table_path("conversations"), token=old_token)
check(code == 200 and rows == [], "old JWT reads no conversations after logout")
code, _ = request(table_path("user_preferences", a["id"]), "PATCH", old_token,
                  {"save_conversations": False}, "return=representation")
check(code in (200, 204), "old JWT update request handled")
check(db(f"select save_conversations from public.user_preferences where user_id = '{a['id']}'") == "t",
      "old JWT changed no preference after logout")
check(db(f"select count(*) from public.conversations where id = '{remaining_id}'") == "1",
      "private row persists while old JWT sees none")
code, _ = request(rpc, "POST", old_token, {"p_request_id": str(uuid.uuid4()), "p_messages": messages})
check(code in (400, 401, 403), "old JWT cannot save after logout")
code, _ = request("/auth/v1/token?grant_type=refresh_token", "POST",
                  payload={"refresh_token": a["refresh"]})
check(code in (400, 401), "logged-out refresh token rejected")
code, rows = request(table_path("user_preferences"), token=b["token"])
check(code == 200 and len(rows) == 1 and rows[0]["user_id"] == b["id"],
      "B session remains isolated after A logout")

db(f"delete from auth.users where id = '{a['id']}' and email like 'domaina04-%@example.invalid'")
users.remove(a)
check(db(f"select count(*) from public.user_preferences where user_id = '{a['id']}'") == "0",
      "A account deletion cascades preferences")
check(db(f"select count(*) from public.conversations where user_id = '{a['id']}'") == "0",
      "A account deletion cascades conversations")
check(db(f"select count(*) from public.conversation_messages where conversation_id = '{remaining_id}'") == "0",
      "A account deletion cascades messages")
code, rows = request(table_path("user_preferences"), token=b["token"])
check(code == 200 and len(rows) == 1, "B account unaffected by A deletion")
check(db(f"select count(*) from public.conversations where id = '{b_conversation_id}'") == "1",
      "B conversation unaffected by A deletion")

print(f"RESULT: PASS ({checks} assertions)")
