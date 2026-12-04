#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../app"
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python -m compileall -q src
python - <<'PY'
from src.main import app
client = app.test_client()
assert client.get("/").status_code == 200
assert client.get("/health").json["status"] == "healthy"
assert client.get("/ready").json["status"] == "ready"
print("Application smoke tests passed.")
PY
