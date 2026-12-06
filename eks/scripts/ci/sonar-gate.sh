#!/bin/bash
# SonarQube gate for eks/Jenkinsfile. Runs on the Jenkins host after "dotnet sonarscanner end".
# Fails the build (exit 1) when:
#   - the project's quality gate is ERROR, or
#   - the analysis has any open issue of HIGH or BLOCKER severity (CRITICAL/BLOCKER in the legacy
#     severity model) anywhere in the code - not only in "new code", which is all the default
#     quality gate looks at (on a first analysis it checks nothing at all).
# No SonarQube -> Jenkins webhook is needed: the script polls the analysis task itself.
#
# Usage: sonar-gate.sh <report-task.txt>
#   report-task.txt is written by the scanner (app/.sonarqube/out/.sonar/report-task.txt for .NET)
# Env: SONAR_HOST_URL, SONAR_AUTH_TOKEN (both set by withSonarQubeEnv)
#      SONAR_FAIL_SEVERITIES (optional, default HIGH,BLOCKER)
set -euo pipefail

REPORT=${1:?usage: sonar-gate.sh <report-task.txt>}
: "${SONAR_HOST_URL:?not set - run inside withSonarQubeEnv}"
: "${SONAR_AUTH_TOKEN:?not set - run inside withSonarQubeEnv}"
FAIL_SEVERITIES=${SONAR_FAIL_SEVERITIES:-HIGH,BLOCKER}
LEGACY_SEVERITIES=CRITICAL,BLOCKER # same meaning for servers in the "standard experience" mode
TIMEOUT_SECONDS=600

[ -f "$REPORT" ] || { echo "ERROR: $REPORT not found - did the SonarQube analysis run?" >&2; exit 1; }

prop() { sed -n "s/^$1=//p" "$REPORT" | head -1; }
PROJECT=$(prop projectKey)
CE_TASK_URL=$(prop ceTaskUrl)
DASHBOARD=$(prop dashboardUrl)
HOST=${SONAR_HOST_URL%/}

api() { curl -fsS -u "$SONAR_AUTH_TOKEN:" "$@"; }

echo "==> Waiting for SonarQube to process the analysis of $PROJECT"
deadline=$((SECONDS + TIMEOUT_SECONDS))
while :; do
  TASK=$(api "$CE_TASK_URL")
  STATUS=$(jq -r .task.status <<<"$TASK")
  case "$STATUS" in
    SUCCESS) break ;;
    PENDING | IN_PROGRESS) ;;
    *) echo "ERROR: analysis task ended with status $STATUS: $(jq -r '.task.errorMessage // ""' <<<"$TASK")" >&2; exit 1 ;;
  esac
  [ "$SECONDS" -lt "$deadline" ] || { echo "ERROR: analysis not processed after ${TIMEOUT_SECONDS}s" >&2; exit 1; }
  sleep 5
done
ANALYSIS_ID=$(jq -r .task.analysisId <<<"$TASK")

echo "==> Quality gate"
GATE=$(api "$HOST/api/qualitygates/project_status?analysisId=$ANALYSIS_ID")
GATE_STATUS=$(jq -r .projectStatus.status <<<"$GATE")
echo "Quality gate: $GATE_STATUS"
jq -r '.projectStatus.conditions[]? | select(.status == "ERROR")
  | "  FAILED: \(.metricKey) = \(.actualValue) (threshold \(.comparator) \(.errorThreshold))"' <<<"$GATE"

echo "==> Open issues with severity $FAIL_SEVERITIES"
BASE="$HOST/api/issues/search?components=$PROJECT&resolved=false&ps=50&s=SEVERITY"
# Current servers rate issues by software-quality impact (BLOCKER/HIGH/MEDIUM/LOW/INFO);
# fall back to the legacy severities (BLOCKER/CRITICAL/...) for older servers
if ! ISSUES=$(api "$BASE&impactSeverities=$FAIL_SEVERITIES" 2>/dev/null); then
  ISSUES=$(api "$BASE&severities=$LEGACY_SEVERITIES")
fi
COUNT=$(jq -r '.paging.total // .total' <<<"$ISSUES")
echo "Found: $COUNT"
jq -r '.issues[] | "  [\([.impacts[]?.severity] | if length > 0 then join(",") else null end // .severity)] \(.type // "") \(.component | sub("^[^:]*:"; "")):\(.line // "-") \(.message) (\(.rule))"' <<<"$ISSUES"
[ "$COUNT" -le 50 ] || echo "  ... and $((COUNT - 50)) more"

echo "Details: $DASHBOARD"
FAILED=0
[ "$GATE_STATUS" = "ERROR" ] && { echo "FAILED: quality gate is ERROR"; FAILED=1; }
[ "$COUNT" -gt 0 ] && { echo "FAILED: $COUNT open $FAIL_SEVERITIES issue(s) - fix them (or mark them as false positive/accepted in SonarQube)"; FAILED=1; }
[ "$FAILED" = 0 ] && echo "PASSED: quality gate OK and no $FAIL_SEVERITIES issues"
exit "$FAILED"
