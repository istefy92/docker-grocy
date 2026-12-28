# docker-grocy

An unofficial container image for [Grocy](https://github.com/grocy/grocy), published as
`ghcr.io/istefy92/grocy`. Based on
[Dinth/docker-grocy](https://github.com/Dinth/docker-grocy) and the original
[LinuxServer.io image](https://github.com/linuxserver/docker-grocy), which was
[deprecated](https://info.linuxserver.io/issues/2026-12-19-grocy/).

This is a community-maintained image. It is not affiliated with or supported
by Grocy or LinuxServer.io. The image retains the LinuxServer-style `/config`
layout and `PUID`, `PGID` and `TZ` settings.

## Quick start

Create a `compose.yaml`:

```yaml
services:
  grocy:
    image: ghcr.io/istefy92/grocy:4.8.1
    environment:
      PUID: "1000"
      PGID: "1000"
      TZ: "Etc/UTC"
    volumes:
      - ./grocy-config:/config
    ports:
      - "127.0.0.1:9283:80"
    restart: unless-stopped
```

Set PUID and PGID to the IDs of the account that should own the config files.
Run `docker compose up -d`, then open http://localhost:9283 on the Docker host.
Change the default Grocy credentials immediately. For remote access, configure
a secured reverse proxy or use a trusted network; the example binds only to
localhost. The published image currently targets **amd64**.

## Migrating from LinuxServer.io

1. Stop the old Grocy container and back up the entire host directory mounted
   at `/config`, including the SQLite database. Keep the backup outside that
   directory.
2. Keep the existing volume mount and environment settings. Change the
   `image:` value to a suitable `ghcr.io/istefy92/grocy` version.
3. Run `docker compose pull grocy` and `docker compose up -d grocy`.
4. Open the root page to allow any Grocy database migrations to finish, then
   verify your data and login.

If a migration fails, stop the container and restore the matching pre-upgrade
backup together with the previous image. Do not run an older image against a
migrated database without checking compatibility.

## Tags and updates

| Tag | Meaning |
| --- | --- |
| `4.8.1` | Example Grocy version tag, rebuilt on Mondays (UTC); mutable |
| `4.8.1-20261221` | Example date-stamped tag; another build that day may overwrite it |
| `latest` | Most recently published build; mutable |

For reproducible deployments, pin an image digest (`image: ...@sha256:...`).
Back up `/config` before updating. For a version-tag update, edit the Compose
image tag, pull the image and recreate the Grocy service. Review digest changes
as well as version changes.

## Builds and maintenance

The [GitHub Actions workflow](.github/workflows/build.yml) checks daily for new
Grocy releases and rebuilds the current release on Mondays (UTC) to pick up
available base-image updates. Builds run PHP/SQLite and HTTP smoke tests
before publishing to GHCR. These tests do not replace application-level
migration testing.

[Renovate](renovate.json) proposes dependency updates for review, including
the LinuxServer base-image digest. Changes to `main` can trigger a build;
documentation-only changes are excluded. Review updates and test against a
backup before deploying them.

## Debian variant

The `Dockerfile.debian` build uses PHP-FPM on Debian Trixie with Nginx.
The manually triggered [publishing workflow](.github/workflows/publish-debian.yml)
publishes tested images under versioned `<version>-debian-<commit>` tags.
The regular `build` workflow publishes the Alpine variant. Pin the desired
Debian tag and digest for reproducible deployments.

Build and test locally with Bash, Docker and curl:

```bash
docker build -f Dockerfile.debian --build-arg GROCY_RELEASE=v4.8.1 -t grocy:debian .
bash tests/migration-test.sh grocy:debian
```

The [Debian workflow](.github/workflows/debian.yml) also checks a fresh
installation. The image supports `PUID`, `PGID`, `TZ` and the `/config` mount.
It serves HTTP on port 80. TLS and LinuxServer's Nginx configuration files
are not managed by this variant. Review custom proxy configuration before
testing a migration. Use a copy of the data for any evaluation.

## Image security reports

Trivy scans locally built Alpine and Debian images in the build, publishing
and compatibility workflows. Each run includes a summary and a downloadable
JSON artifact retained for 14 days. Critical findings produce a GitHub Actions
warning. Scan failures also produce a warning. Neither currently blocks
publication. Review findings and available fixes before deploying an image.
A clean scan does not guarantee that the image is secure.

The Debian Dockerfile's PHP dependency is limited by Renovate to the 8.5
FPM Trixie series while Grocy requires PHP 8.5. Review upstream Composer
requirements and test a separate build before allowing PHP 8.6.

## SQLite migration tests

The compatibility workflow builds an image locally and upgrades a disposable
volume from the pinned LinuxServer Grocy 4.8.0 image. It creates a synthetic
product and checks SQLite integrity, migration progress, data persistence and
a container restart. The publishing workflow runs the same check before
pushing an image.

To run it locally after building an image named `grocy:compat`:

```bash
bash tests/migration-test.sh grocy:compat
```

The test creates and removes its own Docker volume and containers. It needs
Docker, Bash and curl. Never point it at a production volume. The pinned
baseline should be updated deliberately when testing newer upgrade paths.

## Security and contributions

See [SECURITY.md](SECURITY.md) for private vulnerability reporting. For ordinary
bugs or documentation improvements, open an issue or pull request. Grocy
application issues belong in [grocy/grocy](https://github.com/grocy/grocy/issues).

## License and credits

The container scripts are distributed under GPL-3.0 as inherited from
LinuxServer.io; see [LICENSE](LICENSE). Grocy itself is a separate project
with its own [license](https://github.com/grocy/grocy/blob/master/LICENSE.md).
Thanks to Dinth and the LinuxServer.io contributors for the foundation.
