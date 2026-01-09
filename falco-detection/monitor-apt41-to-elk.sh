#!/bin/bash
# APT41 Real-time Monitoring to ELK Stack

set -euo pipefail

# Configuration
ELASTIC_URL="${ELASTIC_URL:-http://localhost:9200}"
INDEX_PREFIX="apt41-realtime"

echo "=========================================="
echo "  APT41 Detection → ELK Monitoring"
echo "=========================================="
echo "Elasticsearch: $ELASTIC_URL"
echo "Index prefix: $INDEX_PREFIX"
echo ""

# Check if Elasticsearch is reachable
if ! curl -s -f "${ELASTIC_URL}/_cluster/health" > /dev/null; then
  echo "ERROR: Cannot reach Elasticsearch at $ELASTIC_URL" >&2
  exit 1
fi

echo "✓ Elasticsearch is reachable"
echo ""
echo "Starting monitoring streams..."
echo "Press Ctrl+C to stop."
echo ""

# Function to send log to Elasticsearch
send_to_elk() {
  local source=$1
  local message=$2
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")
  
  curl -s -X POST "${ELASTIC_URL}/${INDEX_PREFIX}-${source}/_doc" \
    -H 'Content-Type: application/json' \
    -d "{
      \"@timestamp\": \"${timestamp}\",
      \"message\": $(echo "$message" | jq -Rs .),
      \"source\": \"${source}\",
      \"apt_campaign\": \"apt41\",
      \"host\": \"$(hostname)\"
    }" > /dev/null 2>&1
}

# Monitor Falco logs
(
  echo "[Falco Monitor] Starting..."
  kubectl logs -n falco -l app.kubernetes.io/name=falco -f 2>/dev/null | \
    grep --line-buffered -E "APT41|apt41|UMI5G_APT41" | \
    while IFS= read -r line; do
      echo "[Falco] $line"
      send_to_elk "falco" "$line"
    done
) &
FALCO_PID=$!

# Monitor Calico logs
(
  echo "[Calico Monitor] Starting..."
  kubectl logs -n kube-system -l k8s-app=calico-node -f 2>/dev/null | \
    grep --line-buffered -i "policy" | \
    while IFS= read -r line; do
      echo "[Calico] $line"
      send_to_elk "calico" "$line"
    done
) &
CALICO_PID=$!

# Monitor K8s audit logs (if accessible)
if [ -f /var/log/kubernetes/audit-apt41.log ]; then
  (
    echo "[K8s Audit Monitor] Starting..."
    tail -f /var/log/kubernetes/audit-apt41.log | \
      grep --line-buffered "apt41" | \
      while IFS= read -r line; do
        echo "[Audit] $line"
        send_to_elk "k8s-audit" "$line"
      done
  ) &
  AUDIT_PID=$!
else
  echo "[K8s Audit Monitor] Skipped (audit log not found)"
fi

# Cleanup on exit
cleanup() {
  echo ""
  echo "Stopping monitors..."
  kill $FALCO_PID $CALICO_PID ${AUDIT_PID:-} 2>/dev/null || true
  echo "✓ Monitoring stopped"
  exit 0
}

trap cleanup SIGINT SIGTERM

# Show stats every 30 seconds
while true; do
  sleep 30
  count=$(curl -s "${ELASTIC_URL}/${INDEX_PREFIX}-*/_count" 2>/dev/null | jq -r '.count // 0')
  echo ""
  echo "Stats: $count APT41 events indexed so far"
done

wait
