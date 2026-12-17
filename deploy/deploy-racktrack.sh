#!/usr/bin/env bash
# /usr/local/bin/deploy-racktrack <release.tgz> — unpack a build, switch to it, roll back if it doesn't answer.
# The tarball is the Next.js standalone output (server.js, .next/, node_modules) built by GitHub Actions.
set -euo pipefail
TGZ="${1:?usage: deploy-racktrack <release.tgz>}"
ROOT=/srv/racktrack
REL="$ROOT/releases/$(date +%Y%m%d-%H%M%S)"
PREV="$(readlink -f "$ROOT/current" 2>/dev/null || true)"

mkdir -p "$REL"
tar -xzf "$TGZ" -C "$REL"
rm -f "$TGZ"
chown -R racktrack:racktrack "$REL"
ln -sfn "$REL" "$ROOT/current"
systemctl restart racktrack

for _ in $(seq 1 20); do
  if curl -fsS -o /dev/null --max-time 5 http://127.0.0.1:3000/; then
    echo "Deployed $(basename "$REL")"
    ls -1dt "$ROOT"/releases/* | tail -n +4 | xargs -r rm -rf   # keep the last 3
    exit 0
  fi
  sleep 2
done

echo "New release did not answer on :3000, rolling back." >&2
journalctl -u racktrack -n 30 --no-pager >&2 || true
if [ -n "$PREV" ] && [ -d "$PREV" ]; then
  ln -sfn "$PREV" "$ROOT/current"
  systemctl restart racktrack
fi
rm -rf "$REL"
exit 1
