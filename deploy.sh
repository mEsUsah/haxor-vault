#! /bin/bash
# Deploy latest commits of a Django project on prod. Generic: copy it into any project root.
# Run as the site-isolated user that owns the project dir; the systemd unit restarted at the
# end is derived from that user: site-<user>.service.
#
# The venv is always built with uv-managed Python 3.14, installed in the site user's home.
# It doesn't depend on the distro's Python, so it survives Ubuntu release upgrades. Each
# deploy upgrades it to the latest 3.14 patch release; existing venvs follow transparently.
# If venv/ is missing or isn't based on uv-managed 3.14, it is rebuilt beside the live one
# and swapped in.
#
# Usage: ./deploy.sh [--rebuild-venv]   (force a rebuild, e.g. after an OS upgrade)
#
# One-time prerequisites:
#   - build deps (as admin):  sudo apt-get install build-essential pkg-config default-libmysqlclient-dev
#   - uv for the site user (as that user):  curl -LsSf https://astral.sh/uv/install.sh | sh
#   - allow the restart (as admin, via visudo -f /etc/sudoers.d/site-<user>):
#       <user> ALL=(root) NOPASSWD: /usr/bin/systemctl restart site-<user>.service
set -euo pipefail

PYTHON_VERSION="3.14"

SITE_USER="$(whoami)"
SERVICE="site-$SITE_USER.service"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$PROJECT_ROOT"

if [[ ! -f manage.py || ! -f requirements.txt ]]; then
    echo "Error: $PROJECT_ROOT does not look like a Django project (manage.py / requirements.txt missing)."
    exit 1
fi
if [[ $SITE_USER != `stat -c %U "$PROJECT_ROOT"` ]]; then
    echo "Error: run as the site user that owns $PROJECT_ROOT (`stat -c %U "$PROJECT_ROOT"`)."
    exit 1
fi

FORCE_REBUILD=false
[[ "${1:-}" == "--rebuild-venv" ]] && FORCE_REBUILD=true

export PATH="$HOME/.local/bin:$PATH"
if ! systemctl cat "$SERVICE" >/dev/null 2>&1; then
    echo "Error: systemd unit $SERVICE not found."
    exit 1
fi
if ! command -v uv >/dev/null; then
    echo "Error: uv is not installed for $SITE_USER. See the prerequisites at the top of $0."
    exit 1
fi

git pull

# Install, or upgrade to the latest patch release of, uv-managed Python
uv python install "$PYTHON_VERSION"
uv python upgrade "$PYTHON_VERSION"
UV_PYTHON_DIR="$(uv python dir)"

# Venv is OK only if it runs Python $PYTHON_VERSION from uv's managed installs
venv_ok() {
    [[ -x venv/bin/python ]] && venv/bin/python - "$PYTHON_VERSION" "$UV_PYTHON_DIR" <<'PY'
import sys
want, uv_dir = sys.argv[1], sys.argv[2].rstrip("/") + "/"
ok = "%d.%d" % sys.version_info[:2] == want and sys.base_prefix.startswith(uv_dir)
sys.exit(0 if ok else 1)
PY
}

if $FORCE_REBUILD || ! venv_ok; then
    echo "Building new venv with uv-managed Python $PYTHON_VERSION..."
    # Build beside the live venv, so the running app is untouched until the swap.
    # --relocatable keeps script shebangs relative, so the venv still works after mv.
    rm -rf venv.new
    uv venv --relocatable --managed-python --python "$PYTHON_VERSION" venv.new
    uv pip install --python venv.new/bin/python -r requirements.txt
    rm -rf venv.prev
    [[ ! -e venv ]] || mv venv venv.prev
    mv venv.new venv
    echo "Previous venv kept as venv.prev (rollback: mv venv venv.bad && mv venv.prev venv && restart)"
else
    uv pip install --python venv/bin/python -r requirements.txt
fi

venv/bin/python manage.py migrate --no-input
sudo -n /usr/bin/systemctl restart "$SERVICE"
systemctl is-active --quiet "$SERVICE" || { echo "Error: $SERVICE failed to start, see: journalctl -u $SERVICE"; exit 1; }
echo "Deployed $PROJECT_ROOT as $SERVICE with `venv/bin/python --version`"
