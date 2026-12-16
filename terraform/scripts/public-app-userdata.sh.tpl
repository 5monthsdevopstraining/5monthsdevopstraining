#!/bin/bash
exec > /var/log/user-data.log 2>&1
set -eux
export DEBIAN_FRONTEND=noninteractive

# 1. App folder - Jenkins copies the published app here
mkdir -p /opt/dotnetapp
chown ubuntu:ubuntu /opt/dotnetapp

# 2. systemd service for the .NET app (port 5000)
cat > /etc/systemd/system/dotnetapp.service <<'EOF'
[Unit]
Description=Sample .NET 10 API
After=network.target

[Service]
WorkingDirectory=/opt/dotnetapp
ExecStart=/opt/dotnetapp/dotnet
Restart=always
RestartSec=5
User=ubuntu
Environment=ASPNETCORE_URLS=http://0.0.0.0:5000
Environment=ASPNETCORE_ENVIRONMENT=Development
Environment=DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable dotnetapp

# 3. Nginx reverse proxy
#    port 80   -> this server's app
#    port 8080 -> private server's app
apt-get update -y
apt-get install -y nginx

cat > /etc/nginx/sites-available/dotnetapp <<'EOF'
server {
    listen 80 default_server;
    location / {
        proxy_pass         http://127.0.0.1:5000;
        proxy_set_header   Host $host;
        proxy_set_header   X-Real-IP $remote_addr;
        proxy_set_header   X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}

server {
    listen 8080;
    location / {
        proxy_pass         http://${private_app_ip}:5000;
        proxy_set_header   Host $host;
        proxy_set_header   X-Real-IP $remote_addr;
        proxy_set_header   X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
EOF

rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/dotnetapp /etc/nginx/sites-enabled/dotnetapp
nginx -t
systemctl enable nginx
systemctl restart nginx

echo "USER DATA COMPLETE"