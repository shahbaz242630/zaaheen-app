# Zaaheen App

A mobile app for remembering birthdays, anniversaries and important renewal dates.

**Status:** foundation only. There is no release yet.

## Layout

| Path              | What it holds                                         |
| ----------------- | ----------------------------------------------------- |
| `apps/mobile`     | The iOS and Android app (Expo, React Native)          |
| `apps/api`        | The API the app talks to (Hono on Cloudflare Workers) |
| `packages/shared` | Code both use                                         |
| `supabase`        | Database migrations and isolation tests               |

## Working on it

Needs Node 24 and, for the database tests, Docker.

```sh
corepack enable pnpm
pnpm install
pnpm check      # format, lint, types, unit tests
pnpm db:start   # local Postgres with every migration applied
pnpm db:test    # proves one account cannot reach another's data
```

## How changes land

1. Branch from `staging` and open a pull request into `staging`.
2. Every required check must pass, then the change is squash-merged.
3. A release is a pull request from `staging` into `main`.

Neither branch accepts direct pushes, force-pushes or deletion. After cloning, run `git config core.hooksPath .githooks` and install [gitleaks](https://github.com/gitleaks/gitleaks).

See [SECURITY.md](SECURITY.md) to report a vulnerability.
