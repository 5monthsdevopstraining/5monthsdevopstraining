#!/bin/bash
# Trivy gate for eks/Jenkinsfile. Exits 1 (fails the build) on any HIGH or CRITICAL finding.
#   trivy-scan.sh source          # app/ and eks/: dependency CVEs, hardcoded secrets,
#                                 # Dockerfile / Terraform / Kubernetes misconfigurations
#   trivy-scan.sh image <image>   # OS + .NET package CVEs in the built image
# Run from anywhere; it scans relative to the repo root.
# Accepted findings: <repo>/.trivyignore (one ID per line, with the reason as a comment).
# Image CVEs without a released fix are not counted (--ignore-unfixed): nothing can be upgraded yet.
set -euo pipefail

SEVERITY=${TRIVY_SEVERITY:-HIGH,CRITICAL}
REPO_ROOT=$(cd "$(dirname "$0")/../../.." && pwd)
cd "$REPO_ROOT"

COMMON=(--severity "$SEVERITY" --exit-code 1 --ignorefile .trivyignore --format table --no-progress)

case "${1:-}" in
  source)
    rc=0
    for dir in app eks; do
      echo "==> trivy fs $dir ($SEVERITY)"
      trivy fs "${COMMON[@]}" --scanners vuln,secret,misconfig \
        --skip-dirs '**/.terraform' --skip-dirs '**/bin' --skip-dirs '**/obj' --skip-dirs '**/.sonarqube' \
        "$dir" || rc=1 # scan every folder before failing, so the log shows all findings
    done
    [ "$rc" = 0 ] && echo "PASSED: no $SEVERITY findings in app/ and eks/" || echo "FAILED: $SEVERITY findings above"
    exit "$rc"
    ;;
  image)
    IMAGE=${2:?usage: trivy-scan.sh image <image>}
    echo "==> trivy image $IMAGE ($SEVERITY, fixable only)"
    if trivy image "${COMMON[@]}" --ignore-unfixed "$IMAGE"; then
      echo "PASSED: no fixable $SEVERITY vulnerabilities in $IMAGE"
    else
      echo "FAILED: fixable $SEVERITY vulnerabilities in $IMAGE (update the base image or the NuGet packages)"
      exit 1
    fi
    ;;
  *)
    echo "usage: $0 source | image <image>" >&2
    exit 2
    ;;
esac
