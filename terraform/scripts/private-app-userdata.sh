#!/bin/bash
exec > /var/log/user-data.log 2>&1
set -eux

# No internet here (private subnet, no NAT) - only prepare folder + service.
# Jenkins deploys a self-contained build, so no .NET runtime is needed.

mkdir -p /opt/dotnetapp
chown ubuntu:ubuntu /opt/dotnetapp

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

echo "USER DATA COMPLETE"