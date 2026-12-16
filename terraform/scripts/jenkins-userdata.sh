#!/bin/bash
exec > /var/log/user-data.log 2>&1
set -eux
export DEBIAN_FRONTEND=noninteractive

# 1. 2 GB swap - t3.micro has only 1 GB RAM; .NET builds need more
fallocate -l 2G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab

# 2. Base packages + Java 21 (required by Jenkins)
apt-get update -y
apt-get install -y fontconfig openjdk-21-jre git curl wget unzip libicu74

# 3. Jenkins (LTS)
mkdir -p /etc/apt/keyrings
wget -q -O /etc/apt/keyrings/jenkins-keyring.asc https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" > /etc/apt/sources.list.d/jenkins.list
apt-get update -y
apt-get install -y jenkins
systemctl enable --now jenkins

# 4. .NET 10 SDK (used by Jenkins to build the app)
curl -sSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh
bash /tmp/dotnet-install.sh --channel 10.0 --install-dir /usr/share/dotnet
ln -sf /usr/share/dotnet/dotnet /usr/bin/dotnet

echo "USER DATA COMPLETE"