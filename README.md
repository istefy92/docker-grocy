# docker-grocy

Container image for [Grocy](https://github.com/grocy/grocy), published as
`ghcr.io/istefy92/grocy` in this FM14 fork. Based on [Dinth/docker-grocy](https://github.com/Dinth/docker-grocy).

This is a continuation of [linuxserver/docker-grocy](https://github.com/linuxserver/docker-grocy),
which LinuxServer.io deprecated on 2026-12-19
([notice](https://info.linuxserver.io/issues/2026-12-19-grocy/)). It keeps
their Dockerfile and init scripts and still builds on their maintained
`baseimage-alpine-nginx`, so it is a drop-in replacement: same `/config`
layout, same `PUID`/`PGID`/`TZ` variables, same ports. This is a personal
build. It is not affiliated with or supported by LinuxServer.io or the Grocy
project.

Changes from the last LinuxServer.io build (`4.8.0-ls355`):

- Uses Alpine's own `sqlite-libs` again instead of one pinned from Alpine edge.
  Grocy 4.8.1+ supports the affected SQLite 3.54.x
  ([grocy/grocy#3034](https://github.com/grocy/grocy/issues/3034)).
- Removed the deprecation notice and LinuxServer.io's CI (Jenkins, templates).
- amd64 only.

## Tags

| Tag | Meaning |
| --- | --- |
| `4.8.1` | Grocy 4.8.1, rebuilt weekly on the current base image |
| `4.8.1-20261221` | One specific build, never overwritten |
| `latest` | The newest Grocy release |

A daily GitHub Actions run builds a new Grocy release as soon as it appears.
Every Monday the current release is rebuilt to pick up base image security
fixes. Each image is started and checked to answer HTTP before it is pushed.

## Dependency updates

The [Mend Renovate app](https://developer.mend.io/github/istefy92/docker-grocy)
checks the Dockerfile and GitHub Actions. The repository's `renovate.json`
enables digest tracking for the LinuxServer base image. Updates require manual
review and merge. Community jobs are normally scheduled about every four
hours, with additional runs possible after relevant repository events.

The [build workflow](.github/workflows/build.yml) independently checks for new
Grocy releases daily and rebuilds on Mondays for base package updates. Merging
a change to `main` also triggers a build. The workflow smoke-tests the image
before publishing it to GHCR. FM14's separate Gitea Renovate instance watches
the published image tags and digests for deployment.

## Branch protection

The `main` branch requires pull requests, including for administrators.
No additional approval is required for the single-maintainer workflow.
Force pushes and branch deletion are disabled. Required PR checks are not yet
configured because the build currently runs on pushes to `main`.

## Usage

```yaml
services:
  grocy:
    image: ghcr.io/istefy92/grocy:4.8.1
    environment:
      PUID: "1000"
      PGID: "1000"
      TZ: "Etc/UTC"
    volumes:
      - /path/to/grocy/config:/config
    ports:
      - 9283:80
```

Switching from `linuxserver/grocy`: change only the `image:` line and keep the
same `/config` volume.

## License

GPL-3.0, as the original LinuxServer.io repository (see `LICENSE`). Git
history before the fork is LinuxServer.io's.
