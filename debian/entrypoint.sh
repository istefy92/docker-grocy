#!/usr/bin/env bash
set -euo pipefail

[[ "$PUID" =~ ^[1-9][0-9]*$ && "$PGID" =~ ^[1-9][0-9]*$ ]] || {
  echo "PUID and PGID must be non-root numeric IDs" >&2
  exit 1
}
[[ "$TZ" != *..* && -f "/usr/share/zoneinfo/$TZ" ]] || {
  echo "Invalid TZ" >&2
  exit 1
}

mkdir -p /config/data
cp -an /defaults-data/. /config/data/
if [[ ! -f /config/data/config.php ]]; then
  cp /app/www/config-dist.php /config/data/config.php
fi
chown -R "$PUID:$PGID" /config

cat > /usr/local/etc/php-fpm.d/zz-grocy.conf <<EOF
[www]
user = $PUID
group = $PGID
clear_env = no
EOF
cat > /usr/local/etc/php/conf.d/zz-grocy.ini <<EOF
date.timezone = "$TZ"
variables_order = "EGPCS"
upload_max_filesize = 200M
post_max_size = 210M
cgi.fix_pathinfo = 0
memory_limit = 256M
EOF

php-fpm -F &
php_pid=$!
nginx -g 'daemon off;' &
nginx_pid=$!
shutdown() {
  kill -TERM "$php_pid" "$nginx_pid" 2>/dev/null || true
  wait "$php_pid" "$nginx_pid" 2>/dev/null || true
}
trap 'shutdown; exit 0' TERM INT
wait -n "$php_pid" "$nginx_pid" || true
shutdown
echo "A service exited unexpectedly" >&2
exit 1
