#!/bin/bash
DOMAIN="play-bet.in"
FRONTEND_REPO="https://github.com/ashish797982-glitch/play-bet-frontend-full.git"
BACKEND_REPO="https://github.com/ashish797982-glitch/play-bet-backend-full.git"
FRONTEND_DIR="/var/www/play-bet-frontend"
BACKEND_DIR="/var/www/play-bet-backend"

set -e
apt update && apt upgrade -y
apt install -y nginx git curl ufw build-essential
curl -fsSL https://deb.nodesource.com/setup_18.x | bash -; apt install -y nodejs
npm install -g pm2
rm -rf $FRONTEND_DIR; git clone $FRONTEND_REPO $FRONTEND_DIR
cd $FRONTEND_DIR; npm install; npm run build || true
cat > /etc/nginx/sites-available/play-bet <<EOF
server {
  listen 80;
  server_name $DOMAIN www.$DOMAIN;
  root $FRONTEND_DIR/dist;
  index index.html;
  location / { try_files $uri $uri/ /index.html; }
  location /api/ { proxy_pass http://127.0.0.1:4000/; proxy_http_version 1.1; proxy_set_header Upgrade $http_upgrade; proxy_set_header Connection 'upgrade'; proxy_set_header Host $host; proxy_cache_bypass $http_upgrade; }
}
EOF
ln -sf /etc/nginx/sites-available/play-bet /etc/nginx/sites-enabled/
nginx -t && systemctl restart nginx || true
rm -rf $BACKEND_DIR; git clone $BACKEND_REPO $BACKEND_DIR
cd $BACKEND_DIR; npm install || true
if [ ! -f .env ]; then cp .env.example .env; echo 'Please edit .env with MongoDB URI and Firebase service account path'; fi
pm2 start index.js --name playbet-backend || pm2 reload all || true
pm2 save || true
ufw allow OpenSSH; ufw allow 'Nginx Full'; ufw --force enable
apt install -y certbot python3-certbot-nginx || true
certbot --nginx -d $DOMAIN -d www.$DOMAIN --non-interactive --agree-tos -m admin@$DOMAIN || echo 'Certbot failed - run manually'
echo 'Installer finished. Visit https://'${DOMAIN}
