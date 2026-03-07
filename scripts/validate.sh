#!/bin/bash
set -Eeuo pipefail

project_name="ai-dev-validate"
host_port="${HOST_TTYD_PORT:-18761}"
build_platform="${DOCKER_BUILD_PLATFORM:-}"
expected_bind_host="${TTYD_BIND_HOST:-0.0.0.0}"

cleanup() {
  docker compose -p "${project_name}" down -v --remove-orphans >/dev/null 2>&1 || true
}

trap cleanup EXIT

echo "[validate] Checking compose configuration"
docker compose config >/dev/null

echo "[validate] Building image"
if [ -n "${build_platform}" ]; then
  docker buildx build --platform "${build_platform}" --load -t ai-dev-environment:latest .
else
  docker build -t ai-dev-environment:latest .
fi

echo "[validate] Starting stack"
HOST_TTYD_PORT="${host_port}" docker compose -p "${project_name}" up -d --no-build

container_id="$(docker compose -p "${project_name}" ps -q ai-dev)"

if [ -z "${container_id}" ]; then
  echo "[validate] Failed to resolve container ID" >&2
  exit 1
fi

echo "[validate] Waiting for healthy container"
for _ in $(seq 1 30); do
  health_status="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "${container_id}")"
  if [ "${health_status}" = "healthy" ]; then
    break
  fi
  sleep 2
done

final_health="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "${container_id}")"
if [ "${final_health}" != "healthy" ]; then
  echo "[validate] Container did not become healthy. Final status: ${final_health}" >&2
  docker compose -p "${project_name}" logs --no-color
  exit 1
fi

echo "[validate] Verifying non-root runtime"
runtime_uid="$(docker exec "${container_id}" id -u)"
if [ "${runtime_uid}" = "0" ]; then
  echo "[validate] Container is running as root" >&2
  exit 1
fi

echo "[validate] Verifying shell path for ttyd"
docker exec "${container_id}" test -x /bin/bash

echo "[validate] Verifying CLI availability"
docker exec "${container_id}" gh --version >/dev/null
docker exec "${container_id}" nvim --version >/dev/null
docker exec "${container_id}" ranger --version >/dev/null
docker exec "${container_id}" tmux -V >/dev/null

echo "[validate] Verifying configured port binding"
host_ip="$(docker inspect -f '{{(index (index .NetworkSettings.Ports "7681/tcp") 0).HostIp}}' "${container_id}")"
if [ "${host_ip}" != "${expected_bind_host}" ]; then
  echo "[validate] Expected ${expected_bind_host} binding, got ${host_ip}" >&2
  exit 1
fi

echo "[validate] Verifying terminal endpoint"
curl -fsS "http://127.0.0.1:${host_port}/" >/dev/null

echo "[validate] Validation completed successfully"
