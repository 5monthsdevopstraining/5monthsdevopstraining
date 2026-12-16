#!/bin/bash
# Usage: bash ci/deploy.sh <public|private>
# Needs (provided by Jenkins): DEPLOY_ENV, SSH_KEY, SSH_USER
set -euo pipefail

ROLE="${1:?Usage: deploy.sh <public|private>}"

# Load server IPs from the env file (Jenkins Secret file credential)
source "$DEPLOY_ENV"

case "$ROLE" in
  public)  HOST="$PUBLIC_APP_IP" ;;
  private) HOST="$PRIVATE_APP_IP" ;;
  *) echo "Unknown role: $ROLE"; exit 1 ;;
esac

ARTIFACT="dotnetapp.tar.gz"
REMOTE_APP_DIR="/opt/dotnetapp"
SSH_OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $SSH_KEY"

echo "Deploying to $ROLE server ($HOST)..."

scp $SSH_OPTS "$ARTIFACT" "$SSH_USER@$HOST:/tmp/$ARTIFACT"

ssh $SSH_OPTS "$SSH_USER@$HOST" "
  set -e
  sudo systemctl stop dotnetapp || true
  sudo rm -rf $REMOTE_APP_DIR/*
  sudo tar -xzf /tmp/$ARTIFACT -C $REMOTE_APP_DIR
  sudo chown -R ubuntu:ubuntu $REMOTE_APP_DIR
  sudo chmod +x $REMOTE_APP_DIR/dotnet
  sudo systemctl start dotnetapp
  rm -f /tmp/$ARTIFACT
  sleep 5
  sudo systemctl is-active dotnetapp
"

echo "Deployed to $ROLE server ($HOST) successfully"