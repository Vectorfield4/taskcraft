#!/bin/sh
set -eu
umask 077

: "${TASKCRAFT_RUNNER_CONFIG:=/var/lib/taskcraft-runner/config.json}"
: "${OPENCODE_RUNTIME_DIR:=/run/opencode}"
: "${XDG_CONFIG_HOME:=${OPENCODE_RUNTIME_DIR}/config}"
: "${XDG_DATA_HOME:=${OPENCODE_RUNTIME_DIR}/data}"
: "${XDG_STATE_HOME:=${OPENCODE_RUNTIME_DIR}/state}"
: "${XDG_CACHE_HOME:=${OPENCODE_RUNTIME_DIR}/cache}"
export TASKCRAFT_RUNNER_CONFIG OPENCODE_RUNTIME_DIR XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME

# Keep the persistent runner credential volume private from the separate OpenCode UID.
runner_config_dir=$(dirname "$TASKCRAFT_RUNNER_CONFIG")
install -d -o root -g root -m 0700 "$runner_config_dir"
chmod 0700 "$runner_config_dir"

# All OpenCode state lives on the Compose tmpfs mount and is recreated on container restart.
install -d -o opencode -g opencode -m 0700 \
  "$OPENCODE_RUNTIME_DIR" \
  "$HOME" \
  "$XDG_DATA_HOME/opencode" \
  "$XDG_STATE_HOME" \
  "$XDG_CACHE_HOME"

# OpenCode v2 imports a legacy auth.json into its local data store. The host seed is mounted read-only.
if [ ! -r /run/opencode-auth/auth.json ]; then
  echo "OpenCode auth seed missing: mount an auth.json at /run/opencode-auth/auth.json" >&2
  exit 64
fi
install -o opencode -g opencode -m 0600 \
  /run/opencode-auth/auth.json \
  "$XDG_DATA_HOME/opencode/auth.json"

exec /usr/local/bin/taskcraft-runner "$@"
