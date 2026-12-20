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
# Exit code: 0 on success, non-zero on any failure (errors go to stderr).
#
# One-time prerequisites:
#   - build deps (as admin):  sudo apt-get install build-essential pkg-config default-libmysqlclient-dev
#   - uv for the site user (as that user):  curl -LsSf https://astral.sh/uv/install.sh | sh
#   - allow the restart (as admin, via visudo -f /etc/sudoers.d/site-<user>):
#       <user> ALL=(root) NOPASSWD: /usr/bin/systemctl restart site-<user>.service
set -Eeuo pipefail
trap 'echo "Error: deploy failed (exit $?) at line $LINENO: $BASH_COMMAND" >&2' ERR

PYTHON_VERSION="3.14"

fail() {
    echo "Error: $*" >&2
    exit 1
}

# Everything runs inside main, so bash has read the whole script before `git pull`
# can replace this file.
main() {
    local force_rebuild=false pulled=false arg
    for arg in "$@"; do
        case $arg in
            --rebuild-venv) force_rebuild=true ;;
            --pulled) pulled=true ;;  # internal: set when re-executed after git pull
            *) fail "unknown argument: $arg (usage: $0 [--rebuild-venv])" ;;
        esac
    done

    local site_user service project_root
    site_user="$(whoami)"
    service="site-$site_user.service"
    project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
    cd "$project_root"

    [[ -f manage.py && -f requirements.txt ]] \
        || fail "$project_root does not look like a Django project (manage.py / requirements.txt missing)."
    [[ $site_user == "$(stat -c %U "$project_root")" ]] \
        || fail "run as the site user that owns $project_root ($(stat -c %U "$project_root")), not $site_user."

    export PATH="$HOME/.local/bin:$PATH"
    systemctl cat "$service" >/dev/null 2>&1 || fail "systemd unit $service not found."
    command -v uv >/dev/null || fail "uv is not installed for $site_user. See the prerequisites at the top of $0."

    if ! $pulled; then
        local before
        before="$(git hash-object deploy.sh)"
        git pull
        # Deploy script changed: run the new version for the rest of this deploy
        if [[ "$(git hash-object deploy.sh)" != "$before" ]]; then
            echo "deploy.sh changed, re-running the updated version..."
            exec "$project_root/deploy.sh" --pulled "$@"
        fi
    fi

    # Install, or upgrade to the latest patch release of, uv-managed Python
    uv python install "$PYTHON_VERSION"
    uv python upgrade "$PYTHON_VERSION"
    local uv_python_dir
    uv_python_dir="$(uv python dir)"

    if $force_rebuild || ! venv_ok "$uv_python_dir"; then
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
    sudo -n /usr/bin/systemctl restart "$service"
    systemctl is-active --quiet "$service" || fail "$service failed to start, see: journalctl -u $service"
    echo "Deployed $project_root as $service with $(venv/bin/python --version)"
}

# Venv is OK only if it runs Python $PYTHON_VERSION from uv's managed installs ($1)
venv_ok() {
    [[ -x venv/bin/python ]] && venv/bin/python - "$PYTHON_VERSION" "$1" <<'PY'
import sys
want, uv_dir = sys.argv[1], sys.argv[2].rstrip("/") + "/"
ok = "%d.%d" % sys.version_info[:2] == want and sys.base_prefix.startswith(uv_dir)
sys.exit(0 if ok else 1)
PY
}

main "$@"
exit
