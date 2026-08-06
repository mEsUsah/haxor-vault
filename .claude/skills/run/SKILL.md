---
name: run
description: Launch and view the vault.haxor.no app locally. Use this whenever asked to run, start, build, or screenshot the app, or to verify a frontend/backend change works.
---

The dev servers for this project are already running in background terminals started manually by the user. Do **not** start new ones.

## Already running

| Server | Command | Port |
| --- | --- | --- |
| Django dev server | `python3 manage.py runserver` | http://127.0.0.1:8000 |
| Vite dev server (HMR) | `vite` (via `npm run dev`) | http://127.0.0.1:5173 |

Vite is configured with `django-vite-plugin`, which auto-reloads Django templates and hot-reloads Vue/SCSS changes — edits to files under `resources/` show up live at http://127.0.0.1:8000 without restarting anything.

## What to do instead of starting a server

- To verify a change: just hit http://127.0.0.1:8000 (e.g. via WebFetch, or ask the user to check their browser). The running Vite process already picked up file edits.
- Never run `npm run dev`, `npm run prod`, `vite`, `vite build`, or `python3 manage.py runserver` — a duplicate process will conflict with the ones already bound to ports 8000/5173.
- If you need to confirm the servers are still up: `ss -tlnp | grep -E ':(8000|5173)'` or check `ps aux | grep -E 'vite|runserver'` — don't restart them just to check.
- If the servers are genuinely down (ports not listed), ask the user before starting new ones — they may be running them in a terminal they're watching.
