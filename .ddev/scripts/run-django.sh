#!/bin/bash
# Waits for setup.sh to create the venv, then runs the Django dev server.
cd /var/www/html
until [ -x .venv/bin/python ] && .venv/bin/python -c 'import django' 2>/dev/null; do sleep 2; done
exec .venv/bin/python manage.py runserver 0.0.0.0:8000
