#!/bin/bash
# Usage: bash ci/health-check.sh
# Needs (provided by Jenkins): DEPLOY_ENV
set -euo pipefail

source "$DEPLOY_ENV"

URLS=(
  "http://$PUBLIC_APP_EIP/swagger/index.html"        # public app
  "http://$PUBLIC_APP_EIP:8080/swagger/index.html"   # private app via nginx proxy
)

for url in "${URLS[@]}"; do
  echo "Checking $url"
  for i in $(seq 1 12); do
    code=$(curl -s -o /dev/null -w "%{http_code}" "$url" || true)
    if [ "$code" = "200" ]; then
      echo "OK - HTTP $code"
      break
    fi
    if [ "$i" = "12" ]; then
      echo "FAILED - $url returned HTTP $code"
      exit 1
    fi
    echo "Attempt $i: HTTP $code - retrying in 5s..."
    sleep 5
  done
done

echo "Public app : http://$PUBLIC_APP_EIP/swagger"
echo "Private app: http://$PUBLIC_APP_EIP:8080/swagger"