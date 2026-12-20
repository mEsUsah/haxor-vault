---
name: run
description: Launch and view the vault.haxor.no app locally. Use this whenever asked to run, start, build, or screenshot the app, or to verify a frontend/backend change works.
---

The app runs in **ddev** (project `vault.haxor.no`): Python 3.14 venv at `.venv`, Node 22, MySQL 8.4.
Django `runserver` and Vite run as ddev `web_extra_daemons` (see `.ddev/config.yaml`). Do **not** start your own `runserver` or `npm run dev`.

| Service | URL |
| --- | --- |
| Django (via ddev router) | https://vault.haxor.no.ddev.site |
| Vite dev server (HMR) | https://vault.haxor.no.ddev.site:5173 |

## Checking / controlling
- Status: `ddev describe`, or `ddev exec supervisorctl status`
- If the project is stopped, `ddev start` brings everything up (post-start hook runs `.ddev/scripts/setup.sh`: venv, deps, migrations, daemon restarts). Ask the user before starting it if it was deliberately stopped.
- Restart one daemon: `ddev exec supervisorctl restart webextradaemons:django` (or `:vite`)
- Logs: `ddev logs -f`
- Django commands: `ddev manage <cmd>`; Python: `ddev python`
- Production asset build: `ddev npm run prod`

Edits under `resources/` hot-reload through Vite; Python edits are picked up by runserver's autoreloader.
