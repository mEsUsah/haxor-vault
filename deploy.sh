#! /bin/bash
# Deploy latest commits of a Django project on prod. Generic: copy it into any project root.
# Run as the site-isolated user that owns the project dir; the systemd unit restarted at the
# end is derived from that user: site-<user>.service.
#
# The venv is always built with Python 3.14, installed by uv into the site user's home
# (independent of the Ubuntu release, so it survives 22.04 -> 24.04). If venv/ is missing
# or uses another Python version, it is rebuilt beside the live one and swapped in.
#
# Usage: ./deploy.sh [--rebuild-venv]   (force a rebuild, e.g. after an OS upgrade)
#
# One-time prerequisites:
#   - uv for the site user (as that user):  curl -LsSf https://astral.sh/uv/install.sh | sh
#   - build deps (as admin):  sudo apt-get install build-essential pkg-config default-libmysqlclient-dev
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
uv python install "$PYTHON_VERSION"

venv_ok() {
    [[ -x venv/bin/python ]] && venv/bin/python -c "import sys; sys.exit(sys.version_info[:2] != tuple(map(int, '$PYTHON_VERSION'.split('.'))))"
}

if $FORCE_REBUILD || ! venv_ok; then
    echo "Building new venv with Python $PYTHON_VERSION..."
    # Build beside the live venv, so the running app is untouched until the swap.
    # --relocatable keeps script shebangs relative, so the venv still works after mv.
    rm -rf venv.new
    uv venv --relocatable --python "$PYTHON_VERSION" venv.new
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
