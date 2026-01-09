# Quick Reference Card: Falco & Kubescape Commands

## 🚀 Installation (One-Time Setup)

```bash
# 1. Install Falco
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update
kubectl create namespace falco
helm install falco falcosecurity/falco -n falco --values ~/falco-values.yaml

# 2. Apply custom 5G rules
kubectl create configmap falco-custom-rules \
  --from-file=5g-security-rules.yaml=~/falco-custom-rules.yaml -n falco

# 3. Install Kubescape
curl -s https://raw.githubusercontent.com/kubescape/kubescape/master/install.sh | /bin/bash
```

## 📊 Daily Operations

### Real-Time Monitoring
```bash
# Start live alert feed (keep running in separate terminal)
~/monitor-alerts.sh
```

### Collect Alerts
```bash
# Comprehensive data collection
~/collect-security-alerts.sh

# View latest report
cat $(ls -td /tmp/security-alerts-* | head -1)/REPORT.md
```

### Quick Checks
```bash
# Check Falco status
kubectl get pods -n falco

# View recent alerts
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=50

# Run Kubescape scan
kubescape scan framework nsa -n free5gc
```

## 🔍 Analysis Queries

### Alert Statistics
```bash
# Count by priority
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  grep -o '"priority":"[^"]*"' | sort | uniq -c

# Count by rule
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r '.rule' | sort | uniq -c | sort -rn

# Count by pod
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r '."k8s.pod.name"' | sort | uniq -c | sort -rn
```

### Filter Alerts
```bash
# Only CRITICAL
kubectl logs -n falco -l app.kubernetes.io/name=falco | \
  jq 'select(.priority == "Critical")'

# Caldera-related
kubectl logs -n falco -l app.kubernetes.io/name=falco | \
  jq 'select(.tags[]? == "caldera")'

# Specific pod
kubectl logs -n falco -l app.kubernetes.io/name=falco | \
  jq 'select(."k8s.pod.name" | contains("amf"))'
```

### Timeline
```bash
# Create attack timeline
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r 'select(.priority == "Critical" or .priority == "High") | 
  "\(.time) | \(.priority) | \(.rule)"' | sort
```

## 🧪 Testing

### Trigger Test Alerts
```bash
# Shell spawn (WARNING)
kubectl exec -n free5gc deployment/free5gc-amf-amf -- /bin/sh -c "whoami"

# Credential access (HIGH)
kubectl exec -n free5gc deployment/free5gc-amf-amf -- \
  cat /run/secrets/kubernetes.io/serviceaccount/token

# Network scan (WARNING)
kubectl exec -n free5gc deployment/free5gc-amf-amf -- ping -c 1 8.8.8.8
```

### Verify Detection
```bash
# Check last 20 alerts
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=20 | jq .
```

## 🔧 Troubleshooting

### Falco Not Working
```bash
# Check pod status
kubectl get pods -n falco
kubectl describe pod -n falco -l app.kubernetes.io/name=falco

# Check logs for errors
kubectl logs -n falco -l app.kubernetes.io/name=falco | grep -i error

# Verify rules loaded
kubectl exec -n falco $(kubectl get pod -n falco -l app.kubernetes.io/name=falco -o jsonpath='{.items[0].metadata.name}') -- falco --list | grep "5G"

# Restart Falco
kubectl rollout restart deployment falco -n falco
```

### No Alerts
```bash
# Test detection
kubectl exec -n free5gc deployment/free5gc-amf-amf -- /bin/sh -c "echo test"

# Check if Falco sees the namespace
kubectl logs -n falco -l app.kubernetes.io/name=falco | grep free5gc

# Increase log level
kubectl set env deployment/falco FALCO_PRIORITY=debug -n falco
```

### Kubescape Issues
```bash
# Update
kubescape update

# Clear cache
rm -rf ~/.kubescape

# Check permissions
kubectl auth can-i list pods -n free5gc
```

## 📈 Attack Simulation Workflow

### 1. Pre-Attack
```bash
# Start monitoring (Terminal 1)
~/monitor-alerts.sh

# Collect baseline (Terminal 2)
~/collect-security-alerts.sh
export BASELINE=$(ls -td /tmp/security-alerts-* | head -1)
```

### 2. Execute Attack
```
→ Access Caldera: http://localhost:8888
→ Select agents: punerj (AMF), ggefso (SMF), kmlqnq (UPF)
→ Run abilities: Discovery, Credential Access, Lateral Movement, Persistence
```

### 3. Post-Attack
```bash
# Collect attack data
~/collect-security-alerts.sh
export ATTACK=$(ls -td /tmp/security-alerts-* | head -1)

# Compare
echo "Baseline: $(grep -c priority $BASELINE/falco-alerts.log)"
echo "Attack:   $(grep -c priority $ATTACK/falco-alerts.log)"

# View report
cat $ATTACK/REPORT.md
```

## 📋 Common Filters

### By Time
```bash
--since=5m   # Last 5 minutes
--since=1h   # Last hour
--since=24h  # Last 24 hours
```

### By Priority
```bash
Critical | High | Warning | Error | Debug | Info
```

### By Tag
```bash
5g | caldera | c2 | intrusion | credentials | lateral_movement | persistence
```

## 🎯 Expected Detection Patterns

```
Attack Phase          Alert Rule                    Priority
────────────────────  ────────────────────────────  ────────
Agent Callback        Caldera Agent Execution       CRITICAL
System Recon          Reconnaissance in 5G          WARNING
Shell Access          Shell Spawned in Container    WARNING
Secret Access         Credential Access             HIGH
Pod Discovery         Lateral Movement              HIGH
Cron Job Created      Persistence Mechanism         CRITICAL
Config Modified       Configuration File Modified   CRITICAL
```

## 💾 Data Export

### Export to JSON
```bash
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h > alerts.log
```

### Export Kubescape
```bash
kubescape scan framework nsa -n free5gc -f json -o results.json
kubescape scan framework nsa -n free5gc -f html -o report.html
```

### Create CSV
```bash
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r '[.time, .priority, .rule, ."k8s.pod.name"] | @csv' > alerts.csv
```

## 🔗 Quick Links

- **Main Guide**: `cat ~/FALCO_KUBESCAPE_IMPLEMENTATION.md`
- **Quick Start**: `cat ~/QUICKSTART_FALCO_KUBESCAPE.md`
- **Workflow**: `cat ~/DETECTION_WORKFLOW.md`
- **Summary**: `cat ~/IMPLEMENTATION_SUMMARY.md`

## 📞 Support

- Falco Docs: https://falco.org/docs/
- Kubescape Docs: https://kubescape.io/docs/
- MITRE ATT&CK: https://attack.mitre.org/matrices/enterprise/containers/

---
**Pro Tip**: Keep `monitor-alerts.sh` running in a dedicated terminal during all attack simulations!
