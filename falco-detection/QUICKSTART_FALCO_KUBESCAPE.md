# Quick Start Guide: Falco & Kubescape Deployment

This guide provides the essential commands to deploy Falco and Kubescape for monitoring your 5G core network.

## Prerequisites Verification

```bash
# Verify kubectl access to k8s-master
kubectl get nodes

# Check free5gc is running
kubectl get pods -n free5gc

# Verify Helm is installed
helm version
```

## Step 1: Deploy Falco (Runtime Security)

```bash
# Add Falco repository
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update

# Create namespace
kubectl create namespace falco

# Install Falco with custom configuration
helm install falco falcosecurity/falco \
  --namespace falco \
  --values /home/ubuntu/falco-values.yaml

# Wait for Falco to be ready
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=falco -n falco --timeout=300s

# Verify installation
kubectl get pods -n falco
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=20
```

## Step 2: Apply Custom 5G Security Rules

```bash
# Create ConfigMap with custom rules
kubectl create configmap falco-custom-rules \
  --from-file=5g-security-rules.yaml=/home/ubuntu/falco-custom-rules.yaml \
  -n falco

# Update Falco to load custom rules
kubectl patch deployment falco -n falco --type=json -p='[
  {
    "op": "add",
    "path": "/spec/template/spec/volumes/-",
    "value": {
      "name": "custom-rules",
      "configMap": {"name": "falco-custom-rules"}
    }
  },
  {
    "op": "add",
    "path": "/spec/template/spec/containers/0/volumeMounts/-",
    "value": {
      "name": "custom-rules",
      "mountPath": "/etc/falco/rules.d/5g-security-rules.yaml",
      "subPath": "5g-security-rules.yaml"
    }
  }
]'

# Restart Falco to load new rules
kubectl rollout restart deployment falco -n falco
kubectl rollout status deployment falco -n falco

# Verify custom rules are loaded
kubectl logs -n falco -l app.kubernetes.io/name=falco | grep -i "5g-security-rules"
```

## Step 3: Deploy Kubescape (Compliance Scanning)

```bash
# Install Kubescape CLI
curl -s https://raw.githubusercontent.com/kubescape/kubescape/master/install.sh | /bin/bash

# Verify installation
kubescape version

# Run initial security scan on free5gc
kubescape scan framework nsa --namespace free5gc

# Install Kubescape operator for continuous monitoring
helm repo add kubescape https://kubescape.github.io/helm-charts/
helm repo update

kubectl create namespace kubescape

helm install kubescape kubescape/kubescape-operator \
  --namespace kubescape \
  --create-namespace \
  --set clusterName="5g-core-cluster" \
  --set capabilities.continuousScan=enable

# Verify installation
kubectl get pods -n kubescape
```

## Step 4: Test Detection Capabilities

```bash
# Test 1: Trigger shell spawn detection
kubectl exec -n free5gc deployment/free5gc-amf-amf -- /bin/sh -c "echo test"

# Check for alert
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=20 | grep -i shell

# Test 2: Trigger credential access detection
kubectl exec -n free5gc deployment/free5gc-amf-amf -- cat /run/secrets/kubernetes.io/serviceaccount/token

# Check for alert
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=20 | grep -i credential

# Test 3: Trigger network scanning detection
kubectl exec -n free5gc deployment/free5gc-amf-amf -- which ping && kubectl exec -n free5gc deployment/free5gc-amf-amf -- ping -c 1 8.8.8.8

# Check for alert
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=20 | grep -i reconnaissance
```

## Step 5: Start Real-Time Monitoring

```bash
# Open a new terminal and start real-time alert monitoring
/home/ubuntu/monitor-alerts.sh

# This will display alerts as they occur
```

## Step 6: Collect Baseline (Before Attack)

```bash
# Collect baseline security state
/home/ubuntu/collect-security-alerts.sh

# Save baseline location
BASELINE_DIR=$(ls -td /tmp/security-alerts-* | head -1)
echo "Baseline saved to: $BASELINE_DIR"
```

## Step 7: Execute Caldera Attack Simulation

1. Access Caldera UI: `http://localhost:8888` (via SSH tunnel)
2. Login with your credentials
3. Navigate to "Campaigns" or "Operations"
4. Select agents in free5gc pods (AMF, SMF, UPF)
5. Execute attack abilities:
   - Discovery (System Information, Network Configuration)
   - Credential Access (Environment Variables, Secrets)
   - Lateral Movement (Network Scanning, Service Discovery)
   - Persistence (Cron Jobs, RC Scripts)
   - Execution (Shell Commands, Downloads)

## Step 8: Monitor Alerts During Attack

```bash
# In your monitoring terminal, observe alerts in real-time
# Alerts will show:
# - Timestamp
# - Priority (Critical/Warning/Error)
# - Rule triggered
# - Details (pod, command, etc.)
```

## Step 9: Collect Post-Attack Data

```bash
# After attack completes, collect comprehensive alerts
/home/ubuntu/collect-security-alerts.sh

# View the generated report
ATTACK_DIR=$(ls -td /tmp/security-alerts-* | head -1)
cat ${ATTACK_DIR}/REPORT.md

# Compare with baseline
echo "=== Detection Summary ==="
echo "Baseline alerts: $(grep -c priority ${BASELINE_DIR}/falco-alerts.log 2>/dev/null || echo 0)"
echo "Attack alerts: $(grep -c priority ${ATTACK_DIR}/falco-alerts.log 2>/dev/null || echo 0)"
```

## Step 10: Analyze Results

```bash
# Count alerts by rule
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r '.rule' | sort | uniq -c | sort -rn

# Count alerts by pod
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r '."k8s.pod.name"' | sort | uniq -c | sort -rn

# Show Caldera-specific detections
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq 'select(.tags[]? == "caldera")'

# View Kubescape critical findings
kubescape scan framework nsa --namespace free5gc --format json | \
  jq '.results[] | select(.severity == "Critical")'
```

## Useful Commands

### Falco Management
```bash
# View live Falco logs
kubectl logs -n falco -l app.kubernetes.io/name=falco -f

# Check Falco status
kubectl get pods -n falco
kubectl describe pod -n falco -l app.kubernetes.io/name=falco

# Restart Falco
kubectl rollout restart deployment falco -n falco

# View Falco configuration
kubectl get configmap -n falco
```

### Kubescape Management
```bash
# Run specific framework scan
kubescape scan framework mitre --namespace free5gc

# Scan specific control
kubescape scan control "Privileged container" --namespace free5gc

# Export results
kubescape scan framework nsa --namespace free5gc --format json --output results.json

# Update Kubescape
kubescape update
```

### Alert Analysis
```bash
# Filter by priority
kubectl logs -n falco -l app.kubernetes.io/name=falco | jq 'select(.priority == "Critical")'

# Filter by time window
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=30m

# Extract specific fields
kubectl logs -n falco -l app.kubernetes.io/name=falco | \
  jq -r '"\(.time) | \(.priority) | \(.rule) | .\["k8s.pod.name"\]"'

# Count by tag
kubectl logs -n falco -l app.kubernetes.io/name=falco | \
  jq -r '.tags[]?' | sort | uniq -c | sort -rn
```

## Access Dashboards

```bash
# Falco Sidekick UI (if enabled)
# Get NodePort
kubectl get svc -n falco falco-falcosidekick-ui

# Access via: http://<k8s-master-ip>:<nodeport>

# Kubescape results
# View in terminal or export to HTML
kubescape scan framework nsa --namespace free5gc --format html --output report.html
```

## Troubleshooting

### Falco Not Detecting Events
```bash
# Check if Falco is running
kubectl get pods -n falco

# Check driver status
kubectl logs -n falco -l app.kubernetes.io/name=falco | grep -i driver

# Verify rules are loaded
kubectl exec -n falco $(kubectl get pod -n falco -l app.kubernetes.io/name=falco -o jsonpath='{.items[0].metadata.name}') -- falco --list
```

### Kubescape Errors
```bash
# Check RBAC permissions
kubectl auth can-i list pods --as=system:serviceaccount:kubescape:kubescape -n free5gc

# Update Kubescape
kubescape update

# Clear cache
rm -rf ~/.kubescape
```

### No Alerts Appearing
```bash
# Verify Falco is monitoring free5gc namespace
kubectl logs -n falco -l app.kubernetes.io/name=falco | grep -i free5gc

# Check if events are being generated
kubectl get events -n free5gc --sort-by='.lastTimestamp'

# Increase Falco verbosity
kubectl set env deployment/falco -n falco FALCO_PRIORITY=debug -n falco
```

## Expected Detection Coverage

Based on MITRE ATT&CK for Containers:

- ✅ **Initial Access**: Caldera agent deployment
- ✅ **Execution**: Shell spawning, command execution
- ✅ **Persistence**: Cron jobs, startup scripts
- ✅ **Privilege Escalation**: Privileged containers, sudo usage
- ✅ **Defense Evasion**: Log tampering, config modification
- ✅ **Credential Access**: Secret reading, env dumping
- ✅ **Discovery**: Network scanning, system enumeration
- ✅ **Lateral Movement**: SSH, kubectl usage
- ✅ **Collection**: File reading, data staging
- ✅ **Exfiltration**: Data uploads, network transfers
- ✅ **Impact**: Resource hijacking, service disruption

## Next Steps

1. ✅ Deploy Falco and Kubescape
2. ✅ Test detection capabilities
3. ✅ Collect baseline data
4. ⏳ Execute Caldera attack operations
5. ⏳ Collect and analyze alerts
6. ⏳ Document detection gaps
7. ⏳ Tune rules for improved detection
8. ⏳ Generate research findings report

---

**Note**: All generated alert data is saved to `/tmp/security-alerts-*` directories. Make sure to backup important results before they are cleaned up.
