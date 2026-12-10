#!/bin/bash
##################################################
#  Splunk SIEM and SOAR Incident Response Lab
#  verify-splunk.sh - check the Splunk deployment
#  Written by: Avraham Abel
##################################################
# Usage:
#   ./verify-splunk.sh controller                    run on the Controller
#   ./verify-splunk.sh agent <controller-ip>         run on an agent
# For the Controller search check, export SPLUNK_PASSWORD first.

PASS=0; FAIL=0
check() {
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "[ OK ]  $name"; PASS=$((PASS+1))
  else echo "[FAIL]  $name"; FAIL=$((FAIL+1)); fi
}

ROLE="${1:-}"
echo "=================================================="
echo " Splunk verification: ${ROLE:-unknown}"
echo "=================================================="

case "$ROLE" in
  controller)
    SPLUNK_HOME="$HOME/splunk"
    check "Splunk is running"            "$SPLUNK_HOME/bin/splunk" status
    check "Web port 8000 is listening"   bash -c "ss -ltn | grep -q ':8000 '"
    check "Receiving port 9997 listening" bash -c "ss -ltn | grep -q ':9997 '"
    check "Management port 8089 listening" bash -c "ss -ltn | grep -q ':8089 '"
    if [ -n "${SPLUNK_PASSWORD:-}" ]; then
      HOSTS=$(curl -sk -u "admin:$SPLUNK_PASSWORD" https://localhost:8089/services/search/jobs/export \
        --data-urlencode 'search=search index=main host=* | stats dc(host) as hosts' -d output_mode=csv -d earliest_time=-24h | tail -n1 | tr -d '"')
      echo "        distinct hosts in index=main (24 h): ${HOSTS:-n/a}"
      check "At least 4 hosts reporting"  bash -c "[ \"${HOSTS:-0}\" -ge 4 ]"
    fi
    ;;
  agent)
    CONTROLLER_IP="${2:-}"
    SPLUNK_HOME="$HOME/splunkforwarder"
    [ -n "$CONTROLLER_IP" ] || { echo "Usage: $0 agent <controller-ip>"; exit 1; }
    check "Forwarder is running"         "$SPLUNK_HOME/bin/splunk" status
    check "Hostname is not the default"  bash -c "[ \"\$(hostname)\" != localhost.localdomain ]"
    check "Controller reachable (ping)"  ping -c 1 -W 2 "$CONTROLLER_IP"
    check "Controller port 9997 open"    bash -c "timeout 3 bash -c '</dev/tcp/$CONTROLLER_IP/9997'"
    ;;
  *)
    echo "Usage: $0 controller | agent <controller-ip>"; exit 1 ;;
esac

echo "--------------------------------------------------"
echo "Result: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
