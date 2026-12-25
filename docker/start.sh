#!/usr/bin/env sh
if [ -z "$DATABASE_URL" ]; then
  echo "Error: no DATABASE_URL was specified." >&2
  echo "Set it to a Postgres URL, e.g. postgres://USER:PASSWORD@HOST:5432/margaret" >&2
  exit 1
fi

if [ -z "$SECRET_TOKEN" ]; then
  echo "Warning: no SECRET_TOKEN set; sessions will not survive a restart." >&2
fi

exec /usr/bin/supervisord -c /etc/supervisord.conf
