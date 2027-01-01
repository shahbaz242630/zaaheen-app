# Zaaheen App

A mobile app for remembering birthdays, anniversaries and important renewal dates.

**Status:** foundation only. There is no release yet.

## How changes land

1. Branch from `staging` and open a pull request into `staging`.
2. Every required check must pass, then the change is squash-merged.
3. A release is a pull request from `staging` into `main`.

Neither branch accepts direct pushes, force-pushes or deletion. After cloning, run `git config core.hooksPath .githooks` and install [gitleaks](https://github.com/gitleaks/gitleaks).

See [SECURITY.md](SECURITY.md) to report a vulnerability.
