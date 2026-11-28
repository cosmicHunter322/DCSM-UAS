import sqlite3
import jwt
import datetime
import os
import json
import sys

DATA_DIR = os.getenv("GATEWAY_DATA_DIR", "/tmp/gateway-data")
os.makedirs(DATA_DIR, exist_ok=True)

DB_FILE = os.path.join(DATA_DIR, "gateway.db")
AUDIT_LOG_FILE = os.path.join(DATA_DIR, "audit.json")
SECRET_KEY = os.environ["JWT_SECRET_KEY"]


def init_db():
    conn = sqlite3.connect(DB_FILE)
    cursor = conn.cursor()
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE,
            password TEXT,
            role TEXT,
            clearance INTEGER
        )
    ''')

    default_users = [
        ("admin", os.environ["ADMIN_PASSWORD"], "Admin", 3),
        ("staff", os.environ["STAFF_PASSWORD"], "Staff", 2),
        ("public", os.environ["PUBLIC_PASSWORD"], "Public", 1),
    ]
    for username, password, role, clearance in default_users:
        cursor.execute(
            "INSERT OR IGNORE INTO users (username, password, role, clearance) VALUES (?, ?, ?, ?)",
            (username, password, role, clearance),
        )
    conn.commit()
    conn.close()


def authenticate_user(username, password):
    conn = sqlite3.connect(DB_FILE)
    cursor = conn.cursor()
    cursor.execute(
        "SELECT username, role, clearance FROM users WHERE username=? AND password=?",
        (username, password),
    )
    user = cursor.fetchone()
    conn.close()

    if user:
        token = jwt.encode(
            {
                "username": user[0],
                "role": user[1],
                "clearance": user[2],
                "exp": datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=2),
            },
            SECRET_KEY,
            algorithm="HS256",
        )
        return token, user[1], user[2]
    return None, None, None


def verify_token(token):
    try:
        return jwt.decode(token, SECRET_KEY, algorithms=["HS256"])
    except Exception:
        return None


def check_bell_lapadula_read(user_clearance, file_required_clearance=3):
    return user_clearance >= file_required_clearance


def write_audit_log(username, action, filename, sha256_hash, source_node, status="ALLOW"):
    log_entry = {
        "timestamp": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "subject": username,
        "action": action,
        "target": filename,
        "sha256_hash": sha256_hash,
        "source_node": source_node,
        "decision": status,
    }

    # Emit single-line JSON to stdout so kubectl logs and cluster log collectors capture it cleanly.
    print(json.dumps(log_entry), file=sys.stdout, flush=True)

    logs = []
    if os.path.exists(AUDIT_LOG_FILE):
        try:
            with open(AUDIT_LOG_FILE, "r") as f:
                logs = json.load(f)
        except Exception:
            logs = []

    logs.append(log_entry)
    with open(AUDIT_LOG_FILE, "w") as f:
        json.dump(logs, f, indent=2)
