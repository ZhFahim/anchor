#!/bin/sh
set -eu

# Starts Postgres (unless PG_HOST is set), runs the migrations, then runs the
# API and the web app. The container stops when any of them stops.

log() {
  echo "[anchor] $*"
}

# -----------------------------------------------------------------------------
# Settings
# -----------------------------------------------------------------------------
export DATA_DIR="${DATA_DIR:-/data}"
UPLOADS_DIR="$DATA_DIR/uploads"

# Versions up to 0.18.1 always kept the database and the secret in /data
STATE_DIR="$DATA_DIR"
if [ -s /data/postgres/PG_VERSION ] || [ -s /data/.jwt_secret ]; then
  STATE_DIR=/data
fi
export PGDATA="${PGDATA:-$STATE_DIR/postgres}"
JWT_SECRET_FILE="$STATE_DIR/.jwt_secret"

PG_HOST="${PG_HOST:-}"
PG_PORT="${PG_PORT:-5432}"
PG_USER="${PG_USER:-anchor}"
PG_PASSWORD="${PG_PASSWORD:-password}"
PG_DATABASE="${PG_DATABASE:-anchor}"

if [ -z "${JWT_SECRET:-}" ]; then
  if [ ! -s "$JWT_SECRET_FILE" ]; then
    mkdir -p "$STATE_DIR"
    (umask 077 && head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > "$JWT_SECRET_FILE")
    log "Generated new JWT_SECRET"
  fi
  JWT_SECRET=$(cat "$JWT_SECRET_FILE")
fi
export JWT_SECRET

# -----------------------------------------------------------------------------
# Drop root
# -----------------------------------------------------------------------------
AS_POSTGRES=""
if [ "$(id -u)" = 0 ]; then
  mkdir -p "$UPLOADS_DIR"
  set -- "$UPLOADS_DIR"
  [ ! -e "$JWT_SECRET_FILE" ] || set -- "$@" "$JWT_SECRET_FILE"
  find "$@" ! -user postgres -exec chown -h postgres:postgres {} + 2>/dev/null || true

  if [ -z "$PG_HOST" ]; then
    mkdir -p "$PGDATA"
    find "$PGDATA" ! -user postgres -exec chown -h postgres:postgres {} +
  fi

  if [ -r "${NODE_EXTRA_CA_CERTS:-}" ]; then
    install -m 644 "$NODE_EXTRA_CA_CERTS" /tmp/extra-ca.crt
    export NODE_EXTRA_CA_CERTS=/tmp/extra-ca.crt
  fi

  if [ -z "$(find "$@" ! -user postgres | head -n 1)" ]; then
    exec su-exec postgres "$0"
  fi

  log "WARNING: could not change the owner of $UPLOADS_DIR, so Anchor runs as root. Set 'user:' to the folder's owner to avoid this."
  AS_POSTGRES="su-exec postgres"
fi

# -----------------------------------------------------------------------------
# Processes
# -----------------------------------------------------------------------------
POSTGRES_PID=""
API_PID=""
WEB_PID=""

stop_services() {
  trap '' TERM INT
  log "Stopping..."
  for pid in $API_PID $WEB_PID; do
    kill -TERM "$pid" 2>/dev/null || true
  done
  if [ -n "$POSTGRES_PID" ]; then
    # SIGINT is Postgres' fast shutdown
    kill -INT "$POSTGRES_PID" 2>/dev/null || true
    wait "$POSTGRES_PID" || true
  fi
}

trap stop_services EXIT
trap 'exit 0' TERM INT

running() {
  kill -0 "$1" 2>/dev/null
}

# wait_until_ready <name> <pid> <check command...>
wait_until_ready() {
  name="$1"
  pid="$2"
  shift 2
  until "$@" >/dev/null 2>&1; do
    if ! running "$pid"; then
      log "ERROR: $name stopped while starting"
      exit 1
    fi
    sleep 0.5
  done
  log "$name ready"
}

# -----------------------------------------------------------------------------
# Database
# -----------------------------------------------------------------------------
if [ -z "$PG_HOST" ]; then
  log "Using embedded Postgres in $PGDATA"

  if [ ! -s "$PGDATA/PG_VERSION" ]; then
    log "Creating the database..."
    mkdir -p "$PGDATA"
    # initdb needs a user name, which a custom 'user:' may not have
    if ! id -un >/dev/null 2>&1; then
      echo "anchor:x:$(id -u):$(id -g)::/tmp:/bin/sh" > /tmp/passwd
      echo "anchor:x:$(id -g):" > /tmp/group
      export LD_PRELOAD=libnss_wrapper.so NSS_WRAPPER_PASSWD=/tmp/passwd NSS_WRAPPER_GROUP=/tmp/group
    fi
    $AS_POSTGRES initdb --username="$PG_USER" --encoding=UTF8 --locale=en_US.utf8 --auth=trust >/dev/null
    echo "CREATE DATABASE \"$PG_DATABASE\"" | $AS_POSTGRES postgres --single postgres >/dev/null
    unset LD_PRELOAD NSS_WRAPPER_PASSWD NSS_WRAPPER_GROUP
  fi

  chmod 700 "$PGDATA"

  PG_HOST=127.0.0.1
  $AS_POSTGRES postgres -p "$PG_PORT" \
    -c listen_addresses="$PG_HOST" \
    -c unix_socket_directories= &
  POSTGRES_PID=$!
  wait_until_ready "Postgres" "$POSTGRES_PID" pg_isready -h "$PG_HOST" -p "$PG_PORT" -U "$PG_USER" -d postgres
else
  log "Using external Postgres: $PG_HOST:$PG_PORT"
fi

export PG_HOST PG_PORT PG_USER PG_PASSWORD PG_DATABASE
# Escapes special characters and keeps existing %XX escapes
DATABASE_URL=$(node -p '
  const encoded = (name) =>
    process.env[name].replace(/%(?![0-9a-f]{2})|[^\w.~%-]/giu, encodeURIComponent);
  const { PG_HOST, PG_PORT } = process.env;
  `postgresql://${encoded("PG_USER")}:${encoded("PG_PASSWORD")}@${PG_HOST}:${PG_PORT}/${encoded("PG_DATABASE")}`
')
export DATABASE_URL

log "Running migrations..."
cd /app/server
./node_modules/.bin/prisma migrate deploy

# -----------------------------------------------------------------------------
# API and web app
# -----------------------------------------------------------------------------
PORT=3001 node /app/server/dist/src/main &
API_PID=$!
wait_until_ready "API" "$API_PID" wget -q -Y off -O /dev/null http://127.0.0.1:3001/api/health

PORT=3000 HOSTNAME=0.0.0.0 node /app/web/server.js &
WEB_PID=$!

while running "$API_PID" && running "$WEB_PID" && { [ -z "$POSTGRES_PID" ] || running "$POSTGRES_PID"; }; do
  sleep 1 &
  wait $!
done
log "ERROR: a service stopped"
exit 1
