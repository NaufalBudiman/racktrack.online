#!/usr/bin/env bash
# One-time server setup (Ubuntu 24.04), run as root from the repo's deploy/ folder:
#   scp -r deploy root@HOST:/root/ && ssh root@HOST 'bash /root/deploy/setup-server.sh'
# Then put the env in /etc/racktrack.env (see .env.example) and run the first deploy.
set -euo pipefail
cd "$(dirname "$0")"
export DEBIAN_FRONTEND=noninteractive

# Node 20 (NodeSource), nginx, certbot
if ! command -v node >/dev/null || [ "$(node -v | cut -d. -f1)" != "v20" ]; then
  curl -fsSL https://deb.nodesource.com/setup_20.x | bash - >/dev/null
fi
apt-get install -y -qq nodejs nginx certbot python3-certbot-nginx >/dev/null

# app user + folders
id racktrack >/dev/null 2>&1 || useradd --system --home /srv/racktrack --shell /usr/sbin/nologin racktrack
install -d -o racktrack -g racktrack /srv/racktrack /srv/racktrack/releases
[ -f /etc/racktrack.env ] || install -m 600 /dev/null /etc/racktrack.env

# deploy script; the deploy user may run only that as root (GitHub Actions logs in as deploy)
install -m 755 deploy-racktrack.sh /usr/local/bin/deploy-racktrack
echo 'deploy ALL=(root) NOPASSWD: /usr/local/bin/deploy-racktrack' > /etc/sudoers.d/racktrack-deploy
chmod 440 /etc/sudoers.d/racktrack-deploy && visudo -cq

# systemd units
install -m 644 racktrack.service racktrack-digest.service racktrack-digest.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable racktrack >/dev/null 2>&1
systemctl enable --now racktrack-digest.timer >/dev/null 2>&1

# nginx site
install -m 644 nginx.conf /etc/nginx/sites-available/racktrack
ln -sfn /etc/nginx/sites-available/racktrack /etc/nginx/sites-enabled/racktrack
rm -f /etc/nginx/sites-enabled/default
nginx -t && systemctl reload nginx

echo "Server ready. Next: fill /etc/racktrack.env, deploy a build, point DNS here, then:"
echo "  certbot --nginx -d racktrack.online -d www.racktrack.online"
