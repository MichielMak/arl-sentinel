# arl-sentinel

Keeps a Deezer ARL cookie valid across deemix, spotizerr and Music Assistant.

- Every few hours it checks the current ARL against Deezer.
- Drop a new ARL into `/inbox/new_arl.txt` and it is validated and written to deemix (`login.json`), spotizerr (`accounts.db`) and Music Assistant (over its API). deemix and spotizerr are restarted through a Docker socket proxy.
- When the ARL expires it sends a Gotify notification, and can try to log in to Deezer itself through a shared headless Chrome (`auto_login.py`).
- `webapp.py` serves a small page that shows the current ARL and whether Deezer still accepts it.

Deployed from [docker-stacks](https://github.com/MichielMak/docker-stacks/tree/main/arl-sentinel).

## Image

`ghcr.io/michielmak/arl-sentinel:<version>`, built on [Docker Hardened Images](https://hub.docker.com/hardened-images/catalog/dhi/python) (`dhi.io/python:3.15-debian13`): no shell, no package manager, runs as nonroot (65532). `linux/amd64` only.

One image runs both programs. The entrypoint is `python3`:

| Program | Command |
|---------|---------|
| Sentinel | default (`sentinel.py`) |
| Web UI | `webapp.py` |

### Mounts

| Path | Use |
|------|-----|
| `/data` | `state.json` (the known-good ARL) and auto-login debug screenshots |
| `/inbox` | `new_arl.txt`, read and removed |
| `/targets/deemix` | deemix config dir (`login.json`) |
| `/targets/spotizerr` | spotizerr creds dir (`accounts.db`) |

Run it as the user that owns these files (`user:` in compose). It can't change file owners as non-root.

### Environment

| Variable | Default | Use |
|----------|---------|-----|
| `CHECK_INTERVAL_SECONDS` | `21600` | Time between checks |
| `GOTIFY_URL`, `GOTIFY_TOKEN` | empty | Notifications; without them it only logs |
| `DOCKERPROXY_URL` | `http://arl-dockerproxy:2375` | Socket proxy used to restart deemix and spotizerr |
| `ATTEMPT_AUTO_LOGIN` | `false` | Try a Deezer login when the ARL expires |
| `DEEZER_EMAIL`, `DEEZER_PASSWORD` | empty | Credentials for the auto-login |
| `MUSICASSISTANT_URL`, `MUSICASSISTANT_TOKEN` | empty | Music Assistant target; empty skips it |
| `WEB_PORT` | `8080` | Port of the web UI |

## Releases

Squash-merge PRs with a [Conventional Commits](https://www.conventionalcommits.org) title. `feat`, `fix`, `perf`, `refactor` and image dependency updates (`fix(deps)`) are released; `ci`, `docs` and `chore` are not.

On every push to `main`, `release.yml` opens or updates a `chore(release): vX.Y.Z` PR with the new `CHANGELOG.md` and `VERSION`, made by [git-cliff](https://git-cliff.org), and turns on auto-merge. Once CI is green it merges, which tags the version, pushes the image and creates a GitHub release. There is no `latest` tag. docker-stacks' Renovate then bumps the deployed image.

Secrets:

| Secret | Used for |
|--------|----------|
| `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN` | Pulling the `dhi.io` base images |
| `RENOVATE_CLIENT_ID`, `RENOVATE_PRIVATE_KEY` | Renovate App token for the release PR. With `GITHUB_TOKEN`, GitHub doesn't run CI on it |

Renovate (self-hosted from [renovate-config](https://github.com/MichielMak/renovate-config)) keeps the base image, Python packages, actions and pre-commit hooks up to date.
