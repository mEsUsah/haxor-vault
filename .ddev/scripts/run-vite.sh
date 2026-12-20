#!/bin/bash
# Waits for npm deps and the venv (django-vite-plugin calls python3), then runs Vite.
cd /var/www/html
until [ -x node_modules/.bin/vite ] && [ -x .venv/bin/python ]; do sleep 2; done
export PATH="/var/www/html/.venv/bin:$PATH"
exec npm run dev
