#!/usr/bin/env sh
# Fetches feeds on a fixed interval and, optionally, clears out old read
# stories. Runs alongside the web server under supervisord.
#
#   FETCH_INTERVAL_MINUTES   minutes between fetches (default 5)
#   CLEANUP_INTERVAL_HOURS   hours between cleanups; 0 turns cleanup off (default 0)
#   CLEANUP_AFTER_DAYS       age at which read, unstarred stories go (default 30)

: "${FETCH_INTERVAL_MINUTES:=5}"
: "${CLEANUP_INTERVAL_HOURS:=0}"
: "${CLEANUP_AFTER_DAYS:=30}"

cd /app || exit 1

# Give the web process time to run migrations on first boot.
sleep "${SCHEDULER_START_DELAY:-30}"

last_cleanup=$(date +%s)

while true; do
  bundle exec rake fetch_feeds || echo "fetch_feeds failed" >&2

  if [ "$CLEANUP_INTERVAL_HOURS" -gt 0 ]; then
    now=$(date +%s)
    if [ $((now - last_cleanup)) -ge $((CLEANUP_INTERVAL_HOURS * 3600)) ]; then
      bundle exec rake "cleanup_old_stories[$CLEANUP_AFTER_DAYS]" \
        || echo "cleanup_old_stories failed" >&2
      last_cleanup=$now
    fi
  fi

  sleep $((FETCH_INTERVAL_MINUTES * 60))
done
