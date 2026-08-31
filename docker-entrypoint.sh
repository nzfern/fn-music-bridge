#!/bin/sh
set -eu

mkdir -p /data

term_handler() {
  if [ -n "${SERVICE_PID:-}" ]; then kill -TERM "$SERVICE_PID" 2>/dev/null || true; fi
  if [ -n "${API_PID:-}" ]; then kill -TERM "$API_PID" 2>/dev/null || true; fi
}
trap term_handler INT TERM

yinqiao-api &
API_PID=$!

yinqiao-service &
SERVICE_PID=$!

# Exit the container when either process stops. Docker's restart policy will
# restart both components together so the bridge cannot remain half-alive.
while kill -0 "$API_PID" 2>/dev/null && kill -0 "$SERVICE_PID" 2>/dev/null; do
  sleep 2
done

term_handler
wait "$SERVICE_PID" 2>/dev/null || true
wait "$API_PID" 2>/dev/null || true
exit 1
