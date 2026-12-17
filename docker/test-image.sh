#!/bin/sh
# Tests an image: new install, upgrade from a release, no root, external Postgres.
#   sh docker/test-image.sh <image> [release image]
set -eu

IMAGE="$1"
RELEASE_IMAGE="${2:-ghcr.io/zhfahim/anchor:latest}"
NAME="anchor-image-test"
PORT="${PORT:-3099}"
TIMEOUT="${TIMEOUT:-120}"
URL="http://localhost:$PORT"
CREDENTIALS='"email":"image-test@example.com","password":"Image-test-12345"'

cleanup() {
  docker rm -fv "$NAME" "$NAME-db" >/dev/null 2>&1 || true
  docker volume rm "$NAME" >/dev/null 2>&1 || true
  docker network rm "$NAME" >/dev/null 2>&1 || true
}

fail() {
  echo "[image-test] FAILED: $1"
  docker logs --tail 50 "$NAME" 2>&1 || true
  exit 1
}

scenario() {
  cleanup
  echo "[image-test] $1"
}

# start <image> [docker run options...]
start() {
  image="$1"
  shift
  docker run -d --name "$NAME" -p "$PORT:3000" "$@" "$image" >/dev/null
  wait_until_ready
}

wait_until_ready() {
  waited=0
  until curl -fs -o /dev/null "$URL/api/health"; do
    [ "$(docker inspect -f '{{.State.Running}}' "$NAME")" = "true" ] || fail "the container stopped"
    [ "$waited" -lt "$TIMEOUT" ] || fail "not ready after ${TIMEOUT}s"
    sleep 2
    waited=$((waited + 2))
  done
}

post() {
  curl -fsS -X POST -H "Content-Type: application/json" -d "$2" "$URL$1"
}

register() {
  post /api/auth/register "{$CREDENTIALS,\"name\":\"Image test\"}" >/dev/null || fail "could not register"
}

sign_in() {
  TOKEN=$(post /api/auth/login "{$CREDENTIALS}" | sed -E 's/.*"access_token":"([^"]+)".*/\1/')
  [ -n "$TOKEN" ] || fail "could not sign in"
}

check_no_root() {
  if docker exec "$NAME" ps -o user,args | grep -E 'entrypoint|postgres|node ' | grep -q '^root'; then
    fail "a service runs as root"
  fi
  [ -z "$(docker exec "$NAME" find /data/uploads -user root)" ] || fail "root owns the uploads folder"
}

check_clean_start() {
  if docker logs "$NAME" 2>&1 | grep -q "not properly shut down"; then
    fail "Postgres did not shut down cleanly"
  fi
}

trap cleanup EXIT

scenario "new install"
start "$IMAGE"
curl -fsS -o /dev/null "$URL/login" || fail "the login page did not load"
check_no_root
volumes=$(docker inspect -f '{{range .Mounts}}{{if eq .Type "volume"}}{{.Destination}} {{end}}{{end}}' "$NAME")
[ "$volumes" = "/data " ] || fail "unexpected volumes: $volumes"
register
sign_in

# Restart with an open sync stream
curl -fsN -o /dev/null -H "Authorization: Bearer $TOKEN" "$URL/api/sync/events" &
SYNC_STREAM=$!
sleep 1
kill -0 "$SYNC_STREAM" 2>/dev/null || fail "could not open the sync stream"
docker restart "$NAME" >/dev/null
wait_until_ready
check_clean_start
sign_in

# The container stops when the API does
docker exec "$NAME" pkill -f dist/src/main
[ "$(timeout 20 docker wait "$NAME")" = "1" ] || fail "still running without the API"
docker start "$NAME" >/dev/null
wait_until_ready
check_clean_start

scenario "upgrade from $RELEASE_IMAGE"
docker volume create "$NAME" >/dev/null
start "$RELEASE_IMAGE" -v "$NAME:/data"
register
docker stop "$NAME" >/dev/null
docker rm -v "$NAME" >/dev/null
start "$IMAGE" -v "$NAME:/data"
check_clean_start
check_no_root
sign_in

scenario "no root, read-only, own DATA_DIR"
docker volume create "$NAME" >/dev/null
docker run --rm --entrypoint chown -v "$NAME:/notes" "$IMAGE" 1234:1234 /notes
start "$IMAGE" -v "$NAME:/notes" -e DATA_DIR=/notes \
  --user 1234:1234 --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges
register
sign_in
docker exec "$NAME" test -s /notes/postgres/PG_VERSION || fail "the database is not in DATA_DIR"
docker exec "$NAME" test -s /notes/.jwt_secret || fail "the JWT secret is not in DATA_DIR"

scenario "external Postgres"
DB_PASSWORD='p@s/s#w?r%d"1'
docker network create "$NAME" >/dev/null
docker run -d --name "$NAME-db" --network "$NAME" \
  -e POSTGRES_USER=anchor -e POSTGRES_DB=anchor -e POSTGRES_PASSWORD="$DB_PASSWORD" postgres:18-alpine >/dev/null
until docker exec "$NAME-db" pg_isready -q -h 127.0.0.1 -U anchor; do sleep 1; done
start "$IMAGE" --network "$NAME" -e PG_HOST="$NAME-db" -e PG_PASSWORD="$DB_PASSWORD"
register
sign_in
if docker exec "$NAME" test -e /data/postgres; then
  fail "an embedded database was created"
fi

echo "[image-test] passed"
