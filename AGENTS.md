# AGENTS.md

graffiti.moe — a PHP/SQLite "graffiti wall": browsers compose messages on `/add`; terminals `curl` a random message. See `README.md` and `buildnotes.md` for the full command reference.

## Cursor Cloud specific instructions

### Requires PHP 8.4+ (not just 8.1)

`composer.json` declares `php >=8.1`, but the test suite only passes on **PHP 8.4+**. `src/MessageRepository.php` starts write transactions with a raw `$pdo->exec('BEGIN IMMEDIATE')` and later calls `$pdo->commit()`. Only PHP 8.4's PDO_SQLite syncs `inTransaction()` state for transactions opened via `exec()`, so `commit()` succeeds. On PHP 8.3 and earlier, 9 `MessageRepositoryTest` cases fail with `PDOException: There is no active transaction`. The cloud VM snapshot has PHP 8.4 installed and selected via `update-alternatives --set php /usr/bin/php8.4`; keep using it. Do not "fix" the transaction code — it is correct for the target runtime.

### Service (single process)

There is one service: the PHP built-in web server. Run it from the repo root (docroot is `public/`, with a custom router):

```bash
php -S localhost:8080 -t public public/router.php
```

- Local config lives at `config/config.php` (gitignored; copied from `config/config.example.php`). For local HTTP dev it sets `base_url` to the local server and `session_cookie_secure => false` so admin/session cookies stick over plain HTTP. The SQLite DB is created on first request under `data/graffiti.sqlite`.
- The app reads `GRAFFITI_CONFIG` (a config file path) if set, overriding `config/config.php`. The smoke scripts use this to point at a throwaway DB.
- Browsers hitting `/` redirect to `/add`; non-browser (curl) clients hitting `/` behave like `/random`. Endpoints: `GET /random`, `GET /id/{id}` (add `?color=always` for ANSI), `POST /add`, `/admin`, `GET /flagged` (admin-gated).

### Tests / smoke scripts

- PHPUnit: `./vendor/bin/phpunit` (this is the lint+test gate; there is no separate linter).
- The smoke scripts each **spin up their own temporary PHP server on port 8080** — do NOT start your own server first or the port will clash: `./scripts/smoke.sh`, `./tests/cli_smoke.sh`, `./tests/cli_logo.sh`, `node tests/paint_remap_smoke.js`.
