#!/bin/bash
# Security Alert Collection Script for 5G Attack Simulation

TIMESTAMP=$(date +%Y%m%d-%H%M%S)
OUTPUT_DIR="/tmp/security-alerts-${TIMESTAMP}"
mkdir -p "${OUTPUT_DIR}"

echo "=== Security Alert Collection Started at $(date) ==="

# 1. Collect Falco Alerts
echo "[*] Collecting Falco alerts..."
kubectl logs -n falco -l app.kubernetes.io/name=falco \
  --since=1h \
  --tail=-1 > "${OUTPUT_DIR}/falco-alerts.log"

# Filter only alerts (Priority WARNING and above)
grep -E '"priority":"(CRITICAL|ERROR|WARNING)"' \
  "${OUTPUT_DIR}/falco-alerts.log" > "${OUTPUT_DIR}/falco-critical-alerts.json" || true

# Count alerts by priority
echo "Falco Alert Summary:" > "${OUTPUT_DIR}/alert-summary.txt"
echo "-------------------" >> "${OUTPUT_DIR}/alert-summary.txt"
grep -o '"priority":"[^"]*"' "${OUTPUT_DIR}/falco-alerts.log" | sort | uniq -c >> "${OUTPUT_DIR}/alert-summary.txt"

# 2. Collect Kubescape Scan Results
echo "[*] Running fresh Kubescape scan..."
kubescape scan framework nsa,mitre \
  --namespace free5gc \
  --format json \
  --output "${OUTPUT_DIR}/kubescape-scan.json"

# Extract critical findings
jq '.results[] | select(.severity == "Critical" or .severity == "High")' \
  "${OUTPUT_DIR}/kubescape-scan.json" > "${OUTPUT_DIR}/kubescape-critical.json" || true

# 3. Collect Kubernetes Events
echo "[*] Collecting Kubernetes events..."
kubectl get events -n free5gc \
  --sort-by='.lastTimestamp' > "${OUTPUT_DIR}/k8s-events.txt"

# 4. Collect Pod Status
echo "[*] Collecting pod status..."
kubectl get pods -n free5gc -o json > "${OUTPUT_DIR}/pod-status.json"

# 5. Collect Network Policies
echo "[*] Collecting network policies..."
kubectl get networkpolicies -n free5gc -o yaml > "${OUTPUT_DIR}/network-policies.yaml"

# 6. Check for Caldera Agent Activity
echo "[*] Checking for Caldera agent activity..."
for pod in $(kubectl get pods -n free5gc -o jsonpath='{.items[*].metadata.name}'); do
  echo "Checking pod: ${pod}"
  kubectl exec -n free5gc ${pod} -- ps aux | grep -E "sandcat|splunkd|manx" > "${OUTPUT_DIR}/caldera-processes-${pod}.txt" 2>/dev/null || true
  kubectl exec -n free5gc ${pod} -- netstat -tupn 2>/dev/null > "${OUTPUT_DIR}/network-connections-${pod}.txt" 2>/dev/null || true
done

# 7. Generate Summary Report
echo "[*] Generating summary report..."
cat > "${OUTPUT_DIR}/REPORT.md" <<REPORT_EOF
# Security Alert Report
**Generated**: $(date)
**Environment**: 5G Core Network (free5gc)
**Monitoring Period**: Last 1 hour

## Falco Runtime Alerts
\`\`\`
$(cat "${OUTPUT_DIR}/alert-summary.txt")
\`\`\`

## Critical Falco Events
\`\`\`json
$(head -20 "${OUTPUT_DIR}/falco-critical-alerts.json")
\`\`\`

## Kubescape Critical Findings
\`\`\`
$(jq -r 'select(.severity == "Critical") | "\(.name): \(.description)"' "${OUTPUT_DIR}/kubescape-critical.json" | head -10)
\`\`\`

## Recent Kubernetes Events
\`\`\`
$(tail -20 "${OUTPUT_DIR}/k8s-events.txt")
\`\`\`

## Caldera Agent Detection
$(grep -l "sandcat\|splunkd\|manx" "${OUTPUT_DIR}"/caldera-processes-*.txt 2>/dev/null | wc -l) pods with detected Caldera agents

## Full Logs Location
${OUTPUT_DIR}/
REPORT_EOF

echo "=== Alert Collection Complete ==="
echo "Results saved to: ${OUTPUT_DIR}"
echo "View report: cat ${OUTPUT_DIR}/REPORT.md"
