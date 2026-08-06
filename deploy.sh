#! /bin/bash
PROD_HOST="c1.haxor.no"
PROD_USER="stanley"
PROJECT_ROOT="/var/www/vault.haxor.no"

if [[ `hostname` == $PROD_HOST && `whoami` == $PROD_USER && `pwd` == $PROJECT_ROOT ]]; then
    sudo -u www-data git pull
    sudo -u www-data bash -c "source venv/bin/activate && pip install -r requirements.txt"
    sudo -u www-data bash -c "source venv/bin/activate && python3 manage.py migrate"
    sudo supervisorctl restart vault_haxor
else
    echo "Error: Incorrect host, user, or directory."
fi