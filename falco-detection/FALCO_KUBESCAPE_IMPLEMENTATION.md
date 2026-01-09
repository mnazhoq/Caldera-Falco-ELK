# Falco & Kubescape Implementation Guide
## Security Monitoring for 5G Core Network Attack Detection

**Date**: December 15, 2025  
**Environment**: Kubernetes Cluster with free5gc + Caldera Adversary Emulation  
**Objective**: Deploy runtime security monitoring (Falco) and compliance scanning (Kubescape) to detect and alert on simulated attacks

---

## Table of Contents
1. [Prerequisites Check](#prerequisites-check)
2. [Falco Installation & Configuration](#falco-installation--configuration)
3. [Kubescape Installation & Configuration](#kubescape-installation--configuration)
4. [Integration with Attack Simulation](#integration-with-attack-simulation)
5. [Alert Collection & Analysis](#alert-collection--analysis)
6. [Testing & Validation](#testing--validation)

---

## Prerequisites Check

### Current Infrastructure
- ✅ Kubernetes Cluster (k8s-master: 192.168.61.10)
- ✅ free5gc deployed in `free5gc` namespace
- ✅ Caldera C2 server (192.168.61.50:8888)
- ✅ Sandcat agents in AMF, SMF, UPF pods

### Required Tools
```bash
# Check kubectl access
kubectl get nodes
kubectl get pods -n free5gc

# Check Helm (required for Falco)
helm version

# Check cluster admin privileges
kubectl auth can-i create namespaces
```

---

## Phase 1: Falco Installation & Configuration

### Step 1.1: Add Falco Helm Repository
```bash
# Add the Falco security repository
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update

# Verify repository
helm search repo falco
```

### Step 1.2: Create Falco Namespace
```bash
kubectl create namespace falco
```

### Step 1.3: Create Custom Falco Configuration

Create file: `falco-custom-rules.yaml`
```yaml
# Custom Falco rules for 5G network function monitoring
customRules:
  5g-security-rules.yaml: |-
    # Detect Caldera Sandcat agent execution
    - rule: Caldera Agent Execution Detected
      desc: Detect execution of Caldera Sandcat agent in 5G pods
      condition: >
        spawned_process and
        (proc.name in (sandcat, splunkd, manx) or
         proc.cmdline contains "sandcat" or
         proc.cmdline contains "app.contact.http")
      output: >
        Caldera agent detected in 5G pod
        (user=%user.name command=%proc.cmdline container=%container.name
        pod=%k8s.pod.name namespace=%k8s.ns.name image=%container.image)
      priority: CRITICAL
      tags: [5g, caldera, c2, intrusion]

    # Detect suspicious network connections from 5G NFs
    - rule: 5G Network Function Suspicious Connection
      desc: Detect connections to non-standard endpoints from 5G network functions
      condition: >
        outbound and
        k8s.ns.name=free5gc and
        not fd.sip in (nrf_ips, allowed_service_ips) and
        not fd.sport in (80, 443, 8000, 29518)
      output: >
        Suspicious connection from 5G NF
        (connection=%fd.name pod=%k8s.pod.name namespace=%k8s.ns.name
        destination=%fd.rip:%fd.rport process=%proc.name)
      priority: WARNING
      tags: [5g, network, anomaly]

    # Detect configuration file tampering
    - rule: 5G Configuration File Modified
      desc: Detect modification of 5G core configuration files
      condition: >
        open_write and
        k8s.ns.name=free5gc and
        (fd.name contains "amfcfg.yaml" or
         fd.name contains "smfcfg.yaml" or
         fd.name contains "upfcfg.yaml" or
         fd.name contains "nrfcfg.yaml")
      output: >
        5G configuration file modified
        (file=%fd.name pod=%k8s.pod.name user=%user.name
        process=%proc.name command=%proc.cmdline)
      priority: CRITICAL
      tags: [5g, config, tampering]

    # Detect privilege escalation attempts
    - rule: Privilege Escalation in 5G Pod
      desc: Detect privilege escalation attempts in 5G network function pods
      condition: >
        spawned_process and
        k8s.ns.name=free5gc and
        (proc.name in (sudo, su, setuid) or
         proc.cmdline contains "chmod +s")
      output: >
        Privilege escalation detected in 5G pod
        (user=%user.name command=%proc.cmdline pod=%k8s.pod.name
        container=%container.name)
      priority: CRITICAL
      tags: [5g, privilege_escalation]

    # Detect credential access attempts
    - rule: Credential Access in 5G Environment
      desc: Detect attempts to access credentials or secrets
      condition: >
        open_read and
        k8s.ns.name=free5gc and
        (fd.name contains "/run/secrets" or
         fd.name contains ".kube/config" or
         fd.name contains "serviceaccount" or
         proc.cmdline contains "env" or
         proc.cmdline contains "printenv")
      output: >
        Credential access attempt in 5G pod
        (file=%fd.name pod=%k8s.pod.name process=%proc.name
        command=%proc.cmdline user=%user.name)
      priority: HIGH
      tags: [5g, credentials, secrets]

    # Detect shell spawning in 5G containers
    - rule: Shell Spawned in 5G Container
      desc: Detect interactive shell spawned in 5G network function container
      condition: >
        spawned_process and
        k8s.ns.name=free5gc and
        proc.name in (bash, sh, zsh, ash) and
        container.name in (free5gc-amf, free5gc-smf, free5gc-upf)
      output: >
        Shell spawned in 5G container
        (shell=%proc.name pod=%k8s.pod.name user=%user.name
        parent=%proc.pname command=%proc.cmdline)
      priority: WARNING
      tags: [5g, shell, execution]

    # Detect file downloads in 5G pods
    - rule: File Download in 5G Pod
      desc: Detect file download activities in 5G network function pods
      condition: >
        spawned_process and
        k8s.ns.name=free5gc and
        (proc.name in (wget, curl, nc, netcat) or
         proc.cmdline contains "download" or
         proc.cmdline contains "fetch")
      output: >
        File download detected in 5G pod
        (command=%proc.cmdline pod=%k8s.pod.name user=%user.name
        process=%proc.name)
      priority: HIGH
      tags: [5g, download, exfiltration]

    # Detect persistence mechanisms
    - rule: Persistence Mechanism in 5G Pod
      desc: Detect creation of persistence mechanisms
      condition: >
        open_write and
        k8s.ns.name=free5gc and
        (fd.name startswith "/etc/cron" or
         fd.name contains "systemd" or
         fd.name contains ".bashrc" or
         fd.name contains ".profile")
      output: >
        Persistence mechanism created in 5G pod
        (file=%fd.name pod=%k8s.pod.name process=%proc.name
        user=%user.name)
      priority: CRITICAL
      tags: [5g, persistence, backdoor]
```

### Step 1.4: Create Falco Values File

Create file: `falco-values.yaml`
```yaml
# Falco Helm values for 5G security monitoring
driver:
  kind: modern_ebpf  # Use eBPF for better performance

falco:
  # Enable JSON output for easier parsing
  json_output: true
  json_include_output_property: true
  json_include_tags_property: true
  
  # Output configuration
  file_output:
    enabled: true
    keep_alive: false
    filename: /var/log/falco/events.log
  
  stdout_output:
    enabled: true
  
  syslog_output:
    enabled: false
  
  # Program output for webhook integration
  program_output:
    enabled: false
  
  # HTTP output for centralized logging (optional)
  http_output:
    enabled: false
  
  # Increase buffer size for high-traffic environments
  buffered_outputs: true
  outputs:
    rate: 0
    max_burst: 1000
  
  # Rule priority levels
  priority: debug
  
  # Enable syscall event drops logging
  syscall_event_drops:
    actions:
      - log
      - alert
    rate: 0.03333
    max_burst: 10

# Service configuration
falcosidekick:
  enabled: true
  webui:
    enabled: true
    service:
      type: NodePort
      nodePort: 30282
  config:
    webhook:
      address: ""
    slack:
      webhookurl: ""
      channel: ""
    # Add your alert destinations here

# Resources for production environment
resources:
  requests:
    cpu: 100m
    memory: 512Mi
  limits:
    cpu: 1000m
    memory: 1Gi

# Enable additional mounts for log persistence
mounts:
  volumes:
    - name: falco-logs
      hostPath:
        path: /var/log/falco
        type: DirectoryOrCreate
  volumeMounts:
    - name: falco-logs
      mountPath: /var/log/falco

# Tolerations for deploying on all nodes
tolerations:
  - effect: NoSchedule
    key: node-role.kubernetes.io/master
  - effect: NoSchedule
    key: node-role.kubernetes.io/control-plane
```

### Step 1.5: Install Falco
```bash
# Install Falco with custom configuration
helm install falco falcosecurity/falco \
  --namespace falco \
  --values falco-values.yaml \
  --set-file certs.existingSecret=null

# Verify installation
kubectl get pods -n falco
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=50
```

### Step 1.6: Apply Custom Rules
```bash
# Create ConfigMap with custom rules
kubectl create configmap falco-custom-rules \
  --from-file=5g-security-rules.yaml=falco-custom-rules.yaml \
  -n falco

# Update Falco deployment to use custom rules
kubectl patch deployment falco -n falco --patch '
spec:
  template:
    spec:
      volumes:
      - name: custom-rules
        configMap:
          name: falco-custom-rules
      containers:
      - name: falco
        volumeMounts:
        - name: custom-rules
          mountPath: /etc/falco/rules.d/5g-security-rules.yaml
          subPath: 5g-security-rules.yaml
'

# Restart Falco to load new rules
kubectl rollout restart deployment falco -n falco
```

---

## Phase 2: Kubescape Installation & Configuration

### Step 2.1: Install Kubescape CLI
```bash
# Download and install Kubescape
curl -s https://raw.githubusercontent.com/kubescape/kubescape/master/install.sh | /bin/bash

# Verify installation
kubescape version

# Alternative: Install via binary
# wget https://github.com/kubescape/kubescape/releases/latest/download/kubescape-ubuntu-latest
# chmod +x kubescape-ubuntu-latest
# sudo mv kubescape-ubuntu-latest /usr/local/bin/kubescape
```

### Step 2.2: Install Kubescape Operator (In-Cluster)
```bash
# Install Kubescape operator for continuous monitoring
helm repo add kubescape https://kubescape.github.io/helm-charts/
helm repo update

# Create namespace
kubectl create namespace kubescape

# Install operator with storage for scan results
helm install kubescape kubescape/kubescape-operator \
  --namespace kubescape \
  --create-namespace \
  --set clusterName="5g-core-cluster" \
  --set capabilities.continuousScan=enable \
  --set capabilities.nodeScan=enable \
  --set capabilities.vulnerabilityScan=enable \
  --set capabilities.relevancy=enable

# Verify installation
kubectl get pods -n kubescape
```

### Step 2.3: Initial Security Assessment
```bash
# Run comprehensive security scan on free5gc namespace
kubescape scan framework nsa,mitre,cis-v1.23-t1.0.1 \
  --namespace free5gc \
  --format json \
  --output /tmp/kubescape-baseline-scan.json

# Generate HTML report for easier viewing
kubescape scan framework nsa \
  --namespace free5gc \
  --format html \
  --output /tmp/kubescape-baseline-report.html

# View summary in terminal
kubescape scan framework nsa --namespace free5gc
```

### Step 2.4: Configure Continuous Scanning
```bash
# Create CronJob for periodic scanning
cat <<EOF | kubectl apply -f -
apiVersion: batch/v1
kind: CronJob
metadata:
  name: kubescape-scan-free5gc
  namespace: kubescape
spec:
  schedule: "0 */6 * * *"  # Every 6 hours
  jobTemplate:
    spec:
      template:
        spec:
          serviceAccountName: kubescape
          containers:
          - name: kubescape
            image: quay.io/kubescape/kubescape:latest
            command:
            - /bin/sh
            - -c
            - |
              kubescape scan framework nsa,mitre \
                --namespace free5gc \
                --format json \
                --output /results/scan-\$(date +%Y%m%d-%H%M%S).json
            volumeMounts:
            - name: scan-results
              mountPath: /results
          volumes:
          - name: scan-results
            persistentVolumeClaim:
              claimName: kubescape-results
          restartPolicy: OnFailure
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: kubescape-results
  namespace: kubescape
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 5Gi
EOF
```

### Step 2.5: Create Alert Rules for Kubescape

Create file: `kubescape-alert-config.yaml`
```yaml
# Kubescape alert configuration for critical findings
apiVersion: v1
kind: ConfigMap
metadata:
  name: kubescape-alert-config
  namespace: kubescape
data:
  alert-rules.yaml: |
    # Alert on high-severity vulnerabilities
    - name: critical-vulnerabilities
      condition: severity == "Critical" or severity == "High"
      action: alert
      
    # Alert on privilege escalation risks
    - name: privilege-escalation
      condition: |
        control_id in [
          "C-0016",  # Allow privilege escalation
          "C-0017",  # Immutable container filesystem
          "C-0057"   # Privileged container
        ] and failed == true
      action: alert
    
    # Alert on network policy violations
    - name: network-policy-missing
      condition: control_id == "C-0077" and failed == true
      action: alert
    
    # Alert on secret management issues
    - name: secret-management
      condition: |
        control_id in [
          "C-0012",  # Hardcoded credentials
          "C-0013",  # Non-root containers
          "C-0034"   # Automatic mapping of service account
        ] and failed == true
      action: alert
```

---

## Phase 3: Integration with Attack Simulation

### Step 3.1: Create Alert Aggregation Script

Create file: `collect-security-alerts.sh`
```bash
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
$(grep -l "sandcat\|splunkd\|manx" "${OUTPUT_DIR}"/caldera-processes-*.txt | wc -l) pods with detected Caldera agents

## Full Logs Location
${OUTPUT_DIR}/
REPORT_EOF

echo "=== Alert Collection Complete ==="
echo "Results saved to: ${OUTPUT_DIR}"
echo "View report: cat ${OUTPUT_DIR}/REPORT.md"
```

### Step 3.2: Make Script Executable
```bash
chmod +x collect-security-alerts.sh
```

### Step 3.3: Create Real-Time Alert Monitor

Create file: `monitor-alerts.sh`
```bash
#!/bin/bash
# Real-time security alert monitor

echo "=== Real-Time Security Alert Monitor ==="
echo "Monitoring Falco alerts from free5gc namespace..."
echo "Press Ctrl+C to stop"
echo ""

# Follow Falco logs and filter for critical alerts
kubectl logs -n falco -l app.kubernetes.io/name=falco -f | \
  jq --unbuffered -r '
    select(.priority == "Critical" or .priority == "Warning" or .priority == "Error") |
    "\(.time) | \(.priority) | \(.rule) | \(.output)"
  '
```

### Step 3.4: Make Monitor Executable
```bash
chmod +x monitor-alerts.sh
```

---

## Phase 4: Testing & Validation

### Step 4.1: Verify Falco is Detecting Events
```bash
# Test 1: Trigger a shell spawn detection
kubectl exec -n free5gc deployment/free5gc-amf-amf -- /bin/sh -c "echo test"

# Check Falco logs for alert
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=20 | grep -i shell

# Test 2: Trigger suspicious file access
kubectl exec -n free5gc deployment/free5gc-amf-amf -- cat /run/secrets/kubernetes.io/serviceaccount/token

# Check for credential access alert
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=20 | grep -i credential
```

### Step 4.2: Verify Kubescape Scanning
```bash
# Run quick scan
kubescape scan framework nsa --namespace free5gc

# Check specific controls
kubescape scan control "Allow privilege escalation" --namespace free5gc
kubescape scan control "Privileged container" --namespace free5gc
```

### Step 4.3: Test Alert Collection During Attack Simulation
```bash
# Start real-time monitoring in one terminal
./monitor-alerts.sh

# In another terminal, trigger Caldera operation
# (Access Caldera UI at http://localhost:8888)
# Execute abilities on AMF, SMF, or UPF agents

# After 5-10 minutes, collect alerts
./collect-security-alerts.sh
```

---

## Phase 5: Integration with Caldera Attack Workflow

### Step 5.1: Pre-Attack Baseline Collection
```bash
# Before running Caldera operations
echo "=== Pre-Attack Baseline ==="
./collect-security-alerts.sh
mv /tmp/security-alerts-* /tmp/baseline-pre-attack/
```

### Step 5.2: During-Attack Monitoring
```bash
# Start real-time monitoring
./monitor-alerts.sh > /tmp/attack-realtime-alerts.log &
MONITOR_PID=$!

# Execute Caldera adversary operation in UI
# (Discovery, Lateral Movement, Persistence, etc.)

# Let it run for the duration of the attack
```

### Step 5.3: Post-Attack Analysis
```bash
# Stop monitoring
kill $MONITOR_PID

# Collect comprehensive alerts
./collect-security-alerts.sh
mv /tmp/security-alerts-* /tmp/post-attack-alerts/

# Compare baseline vs attack
echo "=== Attack Detection Summary ==="
echo "Baseline alerts: $(grep -c priority /tmp/baseline-pre-attack/*/falco-alerts.log)"
echo "Attack alerts: $(grep -c priority /tmp/post-attack-alerts/*/falco-alerts.log)"
```

---

## Phase 6: Advanced Configuration

### Step 6.1: Export Alerts to Elasticsearch (Optional)

Create file: `falco-elasticsearch-config.yaml`
```yaml
# Falcosidekick configuration for Elasticsearch
falcosidekick:
  enabled: true
  config:
    elasticsearch:
      hostport: "http://elasticsearch:9200"
      index: "falco"
      type: "event"
      suffix: "daily"
```

### Step 6.2: Create Dashboard Queries

```bash
# Useful Falco queries for analysis
# Count alerts by rule
kubectl logs -n falco -l app.kubernetes.io/name=falco | \
  jq -r '.rule' | sort | uniq -c | sort -rn

# Count alerts by pod
kubectl logs -n falco -l app.kubernetes.io/name=falco | \
  jq -r '."k8s.pod.name"' | sort | uniq -c | sort -rn

# Show Caldera-related alerts
kubectl logs -n falco -l app.kubernetes.io/name=falco | \
  jq 'select(.tags[]? == "caldera")'

# Timeline of critical alerts
kubectl logs -n falco -l app.kubernetes.io/name=falco | \
  jq -r 'select(.priority == "Critical") | "\(.time) \(.rule)"'
```

### Step 6.3: Automated Response (Optional)

Create file: `falco-response.yaml`
```yaml
# Automated response to critical alerts
apiVersion: v1
kind: ConfigMap
metadata:
  name: falco-response-script
  namespace: falco
data:
  response.sh: |
    #!/bin/bash
    # Respond to Falco alerts
    
    # Read alert from stdin
    ALERT=$(cat)
    PRIORITY=$(echo "$ALERT" | jq -r '.priority')
    POD=$(echo "$ALERT" | jq -r '."k8s.pod.name"')
    RULE=$(echo "$ALERT" | jq -r '.rule')
    
    if [ "$PRIORITY" == "Critical" ]; then
      echo "CRITICAL ALERT: $RULE in pod $POD"
      
      # Log to file
      echo "$ALERT" >> /var/log/falco/critical-alerts.log
      
      # Optional: Kill suspicious process
      # kubectl exec -n free5gc $POD -- pkill -f sandcat
      
      # Optional: Isolate pod
      # kubectl label pod -n free5gc $POD quarantine=true --overwrite
    fi
```

---

## Expected Alert Examples

### Falco Alert for Caldera Agent
```json
{
  "output": "Caldera agent detected in 5G pod (user=root command=./sandcat -server http://192.168.61.50:8888 container=free5gc-amf pod=free5gc-amf-amf-66c9bd568-lg8kc namespace=free5gc image=free5gc/amf:v3.2.1)",
  "priority": "Critical",
  "rule": "Caldera Agent Execution Detected",
  "time": "2025-12-15T10:30:45.123456Z",
  "tags": ["5g", "caldera", "c2", "intrusion"]
}
```

### Kubescape Finding
```
Control: C-0057 - Privileged container
Severity: High
Description: Container is running in privileged mode
Resource: free5gc/free5gc-upf-upf
Remediation: Remove privileged: true from securityContext
```

---

## Troubleshooting

### Falco Not Starting
```bash
# Check driver loading
kubectl logs -n falco -l app.kubernetes.io/name=falco

# Verify kernel compatibility
uname -r
# Should be >= 5.0

# Check eBPF support
ls -la /sys/kernel/btf/vmlinux
```

### No Alerts Generated
```bash
# Verify Falco rules are loaded
kubectl exec -n falco deployment/falco -- falco --list

# Check rule syntax
kubectl exec -n falco deployment/falco -- falco --validate /etc/falco/rules.d/

# Increase verbosity
kubectl set env deployment/falco -n falco FALCO_PRIORITY=debug
```

### Kubescape Scan Fails
```bash
# Check RBAC permissions
kubectl auth can-i list pods --as=system:serviceaccount:kubescape:kubescape

# Update to latest version
kubescape update
```

---

## Next Steps

1. **Run baseline scans** before attack simulation
2. **Execute Caldera operations** through the UI
3. **Monitor alerts in real-time** using `monitor-alerts.sh`
4. **Collect comprehensive data** using `collect-security-alerts.sh`
5. **Analyze detection coverage** comparing baseline vs attack
6. **Document detection gaps** and tune rules accordingly
7. **Export results** for research/reporting

---

## Summary

You now have:
- ✅ **Falco** runtime security monitoring with custom 5G rules
- ✅ **Kubescape** compliance and vulnerability scanning
- ✅ **Alert collection** scripts for attack analysis
- ✅ **Real-time monitoring** capabilities
- ✅ **Integration** with Caldera attack simulation

This setup will detect and alert on various attack techniques including:
- C2 agent execution (Caldera Sandcat)
- Suspicious network connections
- Configuration tampering
- Privilege escalation
- Credential access
- File downloads/exfiltration
- Persistence mechanisms
- Container escapes

All alerts are collected in JSON format for analysis and can be correlated with Caldera operation logs.
