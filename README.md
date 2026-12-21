# Vault Haxor
Simple webapp for storing encrypted credentials using client-side encryption,
and client-side hashing of password for authentication.


# Getting Started (ddev)
The recommended local setup is [ddev](https://ddev.com): Python 3.14 (installed with uv), Node 22 and PostgreSQL 18, as in production.

```bash
# Create .env (DB_HOST/DB_DATABASE/DB_USER/DB_PASSWORD = db/db/db/db, DEBUG/DEV_MODE = True)
cp .env.example .env
vim .env

# Build and start. The post-start hook creates .venv, installs Python + npm deps
# and runs migrations; Django runserver and Vite run as ddev daemons.
ddev start

# Create superuser account
ddev manage createsuperuser
```

* Site: https://vault.haxor.no.ddev.site (Vite HMR on :5173)
* Outgoing mail is captured by Mailpit: `ddev mailpit` (use `EMAIL_HOST=localhost`, `EMAIL_PORT=1025`, `EMAIL_USE_TLS=False`)
* `ddev manage <cmd>` runs manage.py, `ddev python` runs the venv's Python, `ddev ssh` gets a shell with the venv active
* Server logs: `ddev logs` (Django and Vite output), `/var/log/django/vault.haxor.no/` inside the container
* After changing requirements.txt or package.json: `ddev restart`


# Getting Started (without ddev)
## Installation
```bash
# Install build essentials (Linux Debian/Ubuntu)
sudo apt-get install python3-dev python3-venv default-libmysqlclient-dev build-essential pkg-config libxml2-dev

# Setup log directory and files (set correct user as file owner)
sudo mkdir -p /var/log/django/vault.haxor.no/
sudo touch /var/log/django/vault.haxor.no/info.log
sudo touch /var/log/django/vault.haxor.no/error.log

# Install Python dependencies
python3 -m venv venv
chmod +x venv/bin/activate 
source venv/bin/activate
pip install -r requirements.txt

# Install JavaScript dependencies
npm install
```

## PostgreSQL setup
The app runs on PostgreSQL (18 in production; DDEV runs the same). Without DDEV, create a user
and a database it owns (`sudo -u postgres psql`):
```SQL
CREATE ROLE vaulthaxor LOGIN PASSWORD 'vaulthaxor';
CREATE DATABASE vaulthaxor OWNER vaulthaxor;
```
and set `DB_ENGINE=postgresql` and the other `DB_*` values in `.env` (see `.env.example`).

## Setup
Copy the example .env file, and add correct data.
```bash
# Create .env file
cp .env.example .env

# Edit .env file
vim .env
```

Populate DB with tables and base data.
```bash
# Create DB tables and add basic data
python3 manage.py migrate

# Create superuser account
python3 manage.py createsuperuser
```

# Dev
## Start developing
In the .env file set the following variables
```Dotenv
DEBUG=True
DEV_MODE=True
```

Start services.
```bash
# start python devserver
python3 manage.py runserver

# In a separate shell
# NB! Remember to activate the venv in this shell also.
npm run dev

# The site will be accessible (with live reload) at http://localhost:8000
```

# Prod
Static files (Vite build output, icons, favicons) are served by the app itself via
[WhiteNoise](https://whitenoise.readthedocs.io/) from `staticfiles/`; no S3 bucket is involved.
`./deploy.sh` builds and collects them on every deploy, but the manual steps are:

## Build assets
```bash
npm ci
npm run prod
```

## Collect static files into STATIC_ROOT (staticfiles/)
```bash
python3 manage.py collectstatic --no-input
```


## Env. variables
In the .env file set the following variables
```Dotenv
DEBUG=False
DEV_MODE=False
```

## uWSGI server
On the prod server, uWSGI runs as the site user under systemd, in `site-haxorvault.service`
(created by sites.haxor.no; see it with `systemctl cat site-haxorvault.service`):
```bash
/var/www/vault.haxor.no/venv/bin/uwsgi --master --die-on-term --need-app \
    --socket /run/site-haxorvault/uwsgi.sock --chmod-socket=660 --vacuum \
    --chdir /var/www/vault.haxor.no --virtualenv /var/www/vault.haxor.no/venv \
    --module vaulthaxor.wsgi --processes 1 --threads 4
```
Nginx talks to it with `uwsgi_pass unix:/run/site-haxorvault/uwsgi.sock` and `include uwsgi_params`,
so Nginx sets `REMOTE_ADDR` to the client's IP address. Only Nginx and the site user may connect
to the socket. Anyone who can could claim any IP address, and get it banned by fail2ban:
* `/run/site-haxorvault/` is created by systemd (`RuntimeDirectory=site-haxorvault`, `RuntimeDirectoryMode=0750`), owned by `haxorvault:haxorvault`
* the socket is `srw-rw----` (`--chmod-socket=660`)
* `www-data` is the only member of the `haxorvault` group (`getent group haxorvault`)

## fail2ban for failed logins
Every failed login (login form, `/jwt/v1/token`, and the admin when `DEBUG` is on) appends a line to
`/var/log/auth-fail/<user>.log`, named after the user the app runs as (see `users/signals.py`
and `users/authfail.py`). The app never creates the file; if it is missing, a warning is
logged and the login works as normal (as in ddev). One-time setup, as admin:
```bash
sudo install -d -o root -g root -m 0755 /var/log/auth-fail
sudo install -o haxorvault -g adm -m 0640 /dev/null /var/log/auth-fail/haxorvault.log
```
plus the `webapp-auth` filter and jail and the logrotate config from
https://www.haxor.no/en/article/fail2ban-for-web-app-logins. Restart `site-haxorvault.service`
afterwards, so the app opens the new file.

## Deploy new commits
On the prod server, as the site user that owns the project directory (restarts `site-<user>.service`, i.e. `site-haxorvault.service`):
```bash
./deploy.sh                 # git pull, deps, build assets, collectstatic, migrate, restart
./deploy.sh --rebuild-venv  # force a fresh venv, e.g. after an Ubuntu upgrade
```
The venv (`venv/`) is always built with uv-managed Python 3.14 in the site user's home, so
it doesn't depend on the distro's Python; each deploy upgrades it to the latest 3.14 patch.
One-time setup is described at the top of `deploy.sh` (build deps, uv in `/usr/local/bin`, Node.js/npm, sudoers rule for
restarting `site-<user>.service`).

# Cleanup / Uninstalling
## Uninstall 
```bash
deactivate
```

## Update Python dependency list
```bash
ddev exec uv pip freeze > requirements.txt
```

# Resources
* [WhiteNoise](https://whitenoise.readthedocs.io/)
* [django-vite-plugin](https://github.com/protibimbok/django-vite-plugin)