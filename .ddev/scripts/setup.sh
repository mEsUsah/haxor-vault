#!/bin/bash
# Runs on every `ddev start` (post-start hook): Python venv + npm deps, then restart daemons.
set -euo pipefail
cd /var/www/html

uv venv --allow-existing --python 3.14 .venv
uv pip install --python .venv/bin/python -r requirements.txt

if [ ! -d node_modules ] || [ package-lock.json -nt node_modules/.package-lock.json ]; then
    npm ci
fi

[ -f .env ] || echo "WARNING: no .env file found; copy .env.example to .env (see README, ddev section)"

.venv/bin/python manage.py migrate --no-input || echo "WARNING: migrate failed"

# Vite first: Django reads the dev-server URL from .hotfile, which Vite writes on startup
rm -f .hotfile
supervisorctl restart webextradaemons:vite >/dev/null || true
for _ in $(seq 1 30); do [ -f .hotfile ] && break; sleep 1; done
supervisorctl restart webextradaemons:django >/dev/null || true
