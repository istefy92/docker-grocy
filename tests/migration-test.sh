#!/usr/bin/env bash
set -euo pipefail

candidate="${1:?Usage: bash tests/migration-test.sh IMAGE}"
# Last LinuxServer Grocy 4.8.0 build, pinned to its multi-platform manifest.
baseline="ghcr.io/linuxserver/grocy:v4.8.0-ls355@sha256:59ccbca5983fa1dd2d1a2c4cd5fdd9c9bebbbd0fd4a6caa06aa1588547fb7bc4"
volume=""
container=""
tests_dir="$(cd "$(dirname "$0")" && pwd)"

cleanup() {
  result=$?
  if [[ -n "$container" ]]; then
    if (( result != 0 )); then
      docker inspect --format 'Container state: {{.State.Status}}; exit={{.State.ExitCode}}; error={{.State.Error}}' "$container" || true
      docker logs "$container" || true
      # Test volumes contain synthetic data only. Report service/config errors
      # that may not be forwarded to the container's stdout/stderr.
      docker exec "$container" sh -c '
        if command -v nginx >/dev/null 2>&1; then nginx -t 2>&1 || :; fi
        if command -v php-fpm85 >/dev/null 2>&1; then php-fpm85 -t 2>&1 || :;
        elif command -v php-fpm >/dev/null 2>&1; then php-fpm -t 2>&1 || :; fi
        for log in /config/log/nginx/error.log /config/log/php/error.log; do
          if [ -f "$log" ]; then echo "=== $log ==="; tail -n 100 "$log"; fi
        done
      ' || true
    fi
    docker rm -f "$container" >/dev/null 2>&1 || true
  fi
  if [[ -n "$volume" ]]; then docker volume rm "$volume" >/dev/null 2>&1 || true; fi
  exit "$result"
}
trap cleanup EXIT

start_container() {
  container="$(docker run -d -e PUID=1000 -e PGID=1000 -e TZ=Etc/UTC \
    -v "$volume:/config" -p 127.0.0.1::80 "$1")"
  local address
  address="$(docker port "$container" 80/tcp)"
  local status=000 login_status=not-tested attempt
  for attempt in $(seq 1 90); do
    status="$(curl --max-time 30 --max-redirs 5 -L -s -o /dev/null -w '%{http_code}' "http://$address/" || true)"
    if [[ "$status" == 200 || "$status" == 302 ]]; then
      login_status="$(curl --max-time 5 -s -o /dev/null -w '%{http_code}' "http://$address/login" || true)"
      if [[ "$login_status" == 200 ]]; then
        return 0
      fi
    fi
    if (( attempt == 1 || attempt % 15 == 0 )); then
      echo "Waiting for Grocy (attempt $attempt/90; /: $status; /login: $login_status)" >&2
    fi
    sleep 3
  done
  echo "Grocy did not become ready (/: $status; /login: $login_status)" >&2
  return 1
}

stop_container() {
  docker stop "$container" >/dev/null
  docker rm "$container" >/dev/null
  container=""
}

database_check() {
  docker run --rm --network none --entrypoint php \
    -v "$volume:/config" -v "$tests_dir:/tests:ro" "$1" /tests/database.php "$2"
}

# GHCR can temporarily rate-limit pulls on shared CI runners. Retry a bounded
# number of times, but never proceed if the pinned image could not be pulled.
pull_baseline() {
  local attempt
  for attempt in 1 2 3 4; do
    if docker pull "$baseline"; then return 0; fi
    if (( attempt == 4 )); then break; fi
    echo "Baseline pull failed (attempt $attempt/4); retrying" >&2
    sleep "$(( 15 * attempt ))"
  done
  echo "Unable to pull pinned baseline image after 4 attempts" >&2
  return 1
}
pull_baseline
volume="$(docker volume create)"
echo "Starting isolated baseline"
start_container "$baseline"
stop_container
before="$(database_check "$baseline" seed)"
echo "Baseline migration: $before"

echo "Starting candidate with the same disposable volume"
start_container "$candidate"
stop_container
after="$(database_check "$candidate" verify)"
echo "Candidate migration: $after"
if ! [[ "$before" =~ ^[0-9]+$ && "$after" =~ ^[0-9]+$ ]] || (( after <= before )); then
  echo "Expected a newer migration than the baseline" >&2
  exit 1
fi

echo "Checking restart and persistence"
start_container "$candidate"
stop_container
restarted="$(database_check "$candidate" verify)"
[[ "$restarted" == "$after" ]] || { echo "Migration version changed on restart" >&2; exit 1; }
echo "SQLite integrity, fixture preservation and migration checks passed"
