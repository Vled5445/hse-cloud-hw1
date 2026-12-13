#!/usr/bin/env bash
set -euo pipefail
export HOME=/root
installer=$(mktemp)
trap 'rm -f "$installer"' EXIT
curl --fail --silent --show-error --location --retry 3 -o "$installer" https://code-server.dev/install.sh
sh "$installer"
systemctl enable --now code-server@ubuntu.service
systemctl is-enabled code-server@ubuntu.service
systemctl is-active code-server@ubuntu.service
for ((attempt=0; attempt<30; attempt++)); do
  if curl --silent --fail --max-time 2 http://127.0.0.1:8080/healthz >/dev/null; then
    exit 0
  fi
  sleep 2
done
echo 'code-server did not become ready' >&2
exit 1
