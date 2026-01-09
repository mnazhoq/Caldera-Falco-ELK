# Implementation Complete: Falco & Kubescape for 5G Security Monitoring

## Overview

This implementation provides comprehensive security monitoring for your 5G core network infrastructure using:
- **Falco**: Runtime security monitoring with custom rules for 5G-specific threats
- **Kubescape**: Kubernetes security compliance and vulnerability scanning
- **Automated collection**: Scripts for gathering and analyzing security alerts

## Files Created

### 1. Main Implementation Guide
**File**: [FALCO_KUBESCAPE_IMPLEMENTATION.md](FALCO_KUBESCAPE_IMPLEMENTATION.md)
- Complete step-by-step installation instructions
- Detailed configuration for both tools
- Integration with Caldera attack simulation
- Testing and validation procedures
- Troubleshooting guidance

### 2. Quick Start Guide
**File**: [QUICKSTART_FALCO_KUBESCAPE.md](QUICKSTART_FALCO_KUBESCAPE.md)
- Essential commands for rapid deployment
- Quick verification steps
- Common usage patterns
- Useful management commands

### 3. Detection Workflow
**File**: [DETECTION_WORKFLOW.md](DETECTION_WORKFLOW.md)
- Visual architecture diagrams
- Attack detection flow
- MITRE ATT&CK mapping
- Timeline analysis
- Sample alerts and queries

### 4. Configuration Files

**File**: [falco-custom-rules.yaml](falco-custom-rules.yaml)
- 15+ custom Falco rules for 5G security
- Detects: C2 agents, credential access, lateral movement, persistence, etc.
- Mapped to MITRE ATT&CK techniques
- Priority-based alerting (CRITICAL, HIGH, WARNING)

**File**: [falco-values.yaml](falco-values.yaml)
- Helm chart values for Falco deployment
- Optimized for 5G environment
- JSON output enabled
- Resource limits configured

### 5. Automation Scripts

**File**: [collect-security-alerts.sh](collect-security-alerts.sh) ✅ Executable
- Comprehensive alert collection
- Aggregates Falco logs, Kubescape scans, K8s events
- Detects Caldera agent activity
- Generates summary reports

**File**: [monitor-alerts.sh](monitor-alerts.sh) ✅ Executable
- Real-time alert monitoring
- Filters critical/high-priority events
- JSON formatted output
- Easy-to-read display

## Quick Start Commands

### 1. Deploy Falco
```bash
# Add repository and install
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update
kubectl create namespace falco
helm install falco falcosecurity/falco --namespace falco --values /home/ubuntu/falco-values.yaml

# Apply custom rules
kubectl create configmap falco-custom-rules --from-file=5g-security-rules.yaml=/home/ubuntu/falco-custom-rules.yaml -n falco
kubectl rollout restart deployment falco -n falco
```

### 2. Deploy Kubescape
```bash
# Install CLI
curl -s https://raw.githubusercontent.com/kubescape/kubescape/master/install.sh | /bin/bash

# Install operator
helm repo add kubescape https://kubescape.github.io/helm-charts/
kubectl create namespace kubescape
helm install kubescape kubescape/kubescape-operator --namespace kubescape --set clusterName="5g-core-cluster"
```

### 3. Start Monitoring
```bash
# Real-time alerts
/home/ubuntu/monitor-alerts.sh

# Collect baseline
/home/ubuntu/collect-security-alerts.sh
```

## What Gets Detected

### Caldera-Specific Detection
- ✅ **Sandcat agent execution** (CRITICAL)
- ✅ **C2 beacon callbacks** (HIGH)
- ✅ **Command execution** (WARNING)

### Attack Techniques
- ✅ **Reconnaissance**: System info, network scanning
- ✅ **Credential Access**: Secret reading, environment dumping
- ✅ **Lateral Movement**: SSH, kubectl, service discovery
- ✅ **Persistence**: Cron jobs, startup scripts
- ✅ **Privilege Escalation**: Sudo, privileged containers
- ✅ **Defense Evasion**: Log tampering, config modification
- ✅ **Exfiltration**: File downloads, data uploads
- ✅ **Impact**: Crypto mining, resource abuse

### 5G-Specific Monitoring
- ✅ **Configuration tampering** (amfcfg.yaml, smfcfg.yaml, etc.)
- ✅ **Suspicious connections** from NFs
- ✅ **Shell access** to network functions
- ✅ **Service discovery** attempts

## Expected Results

### Before Attack (Baseline)
```
Alerts per hour: 10-20
Priority breakdown:
  - DEBUG/INFO: 80%
  - WARNING: 15%
  - HIGH: 4%
  - CRITICAL: 1%
```

### During Attack
```
Alerts per hour: 50-100+
Priority breakdown:
  - CRITICAL: 5-10% (Agent execution, persistence)
  - HIGH: 10-15% (Credential access, lateral movement)
  - WARNING: 30-40% (Reconnaissance, shells)
  - INFO: 35-45%
```

### Key Detection Milestones
1. **T+0**: Caldera agent execution detected (CRITICAL)
2. **T+5min**: Shell spawning and reconnaissance (WARNING)
3. **T+10min**: Credential access attempts (HIGH)
4. **T+15min**: Lateral movement to other pods (HIGH)
5. **T+20min**: Persistence mechanism creation (CRITICAL)

## Integration with Your Environment

### Current Setup
```
✅ Kubernetes Cluster (k8s-master: 192.168.61.10)
✅ free5gc deployed (AMF, SMF, UPF, NRF, etc.)
✅ Caldera C2 (192.168.61.50:8888)
✅ Sandcat agents (punerj, ggefso, kmlqnq)

NEW additions:
→ Falco (falco namespace)
→ Kubescape (kubescape namespace)
→ Alert collection (/tmp/security-alerts-*)
→ Real-time monitoring
```

### Network Flow
```
Caldera (192.168.61.50)
    ↓ C2 Commands
Sandcat Agents (in free5gc pods)
    ↓ Malicious Actions
Falco (monitoring syscalls/processes/network)
    ↓ Alerts
Collection Scripts
    ↓ Analysis
Security Reports
```

## Next Steps - Attack Simulation Workflow

### Step 1: Pre-Attack Preparation
```bash
# Start real-time monitoring in Terminal 1
/home/ubuntu/monitor-alerts.sh

# Collect baseline in Terminal 2
/home/ubuntu/collect-security-alerts.sh
BASELINE=$(ls -td /tmp/security-alerts-* | head -1)
echo "Baseline: $BASELINE"
```

### Step 2: Execute Caldera Operations
1. Access Caldera UI: `http://localhost:8888`
2. Select your adversary profile (e.g., APT29, Red Team)
3. Choose agents: punerj (AMF), ggefso (SMF), kmlqnq (UPF)
4. Execute abilities:
   - **Discovery**: Host info, network config, container environment
   - **Credential Access**: Environment variables, secrets, tokens
   - **Lateral Movement**: Network scanning, service discovery
   - **Persistence**: Cron jobs, startup scripts
   - **Execution**: File downloads, shell commands

### Step 3: Monitor Detection
Watch Terminal 1 for alerts:
```
2025-12-15T10:30:45 | Critical | Caldera Agent Execution Detected | free5gc-amf-amf-xxx
2025-12-15T10:31:12 | Warning  | Shell Spawned in 5G Container | free5gc-amf-amf-xxx
2025-12-15T10:32:03 | High     | Credential Access in 5G Environment | free5gc-amf-amf-xxx
2025-12-15T10:33:45 | High     | Lateral Movement from 5G Pod | free5gc-smf-smf-xxx
```

### Step 4: Post-Attack Analysis
```bash
# Collect all alerts
/home/ubuntu/collect-security-alerts.sh
ATTACK=$(ls -td /tmp/security-alerts-* | head -1)

# View summary
cat ${ATTACK}/REPORT.md

# Compare with baseline
echo "Baseline alerts: $(grep -c priority ${BASELINE}/falco-alerts.log)"
echo "Attack alerts: $(grep -c priority ${ATTACK}/falco-alerts.log)"

# Analyze by rule
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r '.rule' | sort | uniq -c | sort -rn

# Check MITRE ATT&CK coverage
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r '.tags[]?' | sort | uniq -c
```

## Troubleshooting Common Issues

### Issue: Falco not starting
```bash
# Check driver
kubectl logs -n falco -l app.kubernetes.io/name=falco | grep -i driver

# Verify kernel version (needs >= 5.0)
uname -r

# Check eBPF support
ls -la /sys/kernel/btf/vmlinux
```

### Issue: No alerts appearing
```bash
# Verify Falco is monitoring free5gc
kubectl logs -n falco -l app.kubernetes.io/name=falco | grep free5gc

# Check rules are loaded
kubectl exec -n falco $(kubectl get pod -n falco -l app.kubernetes.io/name=falco -o jsonpath='{.items[0].metadata.name}') -- falco --list | grep "5G"

# Test with manual trigger
kubectl exec -n free5gc deployment/free5gc-amf-amf -- /bin/sh -c "echo test"
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=20
```

### Issue: Kubescape errors
```bash
# Update to latest
kubescape update

# Check permissions
kubectl auth can-i list pods -n free5gc

# Clear cache
rm -rf ~/.kubescape
```

## Research Deliverables

This implementation enables you to generate:

1. **Alert Dataset**: Complete JSON logs of all detected events
2. **Detection Coverage**: Percentage of MITRE ATT&CK techniques detected
3. **Timeline Analysis**: Attack progression from initial access to impact
4. **False Positive Rate**: Baseline vs attack alert comparison
5. **Detection Latency**: Time from attack action to alert
6. **Compliance Report**: Kubescape security posture assessment
7. **Gap Analysis**: Techniques that evaded detection
8. **Rule Effectiveness**: Which rules triggered most frequently

## Performance Considerations

### Falco Resource Usage
- CPU: ~100m (idle) to 1000m (peak)
- Memory: ~512Mi to 1Gi
- Disk: ~100MB logs per hour of high activity

### Kubescape Resource Usage
- Scan time: ~30-60 seconds for free5gc namespace
- Storage: ~50MB per scan result
- Minimal runtime overhead (only during scans)

### Network Impact
- Falco: No network overhead (local monitoring)
- Kubescape: Minimal (only API calls to K8s)

## Security Considerations

### Falco Security
- ✅ Runs in dedicated namespace
- ✅ Read-only access to most resources
- ✅ Requires privileged access for eBPF (isolated)
- ✅ No data exfiltration (logs stay local)

### Alert Data Protection
- 🔒 Alerts may contain sensitive information
- 🔒 Stored in /tmp (cleared on reboot)
- 🔒 Consider encryption for long-term storage
- 🔒 Sanitize before sharing publicly

## Support and Documentation

### Official Documentation
- Falco: https://falco.org/docs/
- Kubescape: https://kubescape.io/docs/
- Caldera: https://caldera.readthedocs.io/

### Custom Rules Reference
- All rules in: [falco-custom-rules.yaml](falco-custom-rules.yaml)
- 15 custom rules for 5G-specific threats
- Mapped to MITRE ATT&CK framework
- Tunable priorities and conditions

### Useful Links
- MITRE ATT&CK for Containers: https://attack.mitre.org/matrices/enterprise/containers/
- NSA Kubernetes Hardening Guide: https://www.nsa.gov/Press-Room/News-Highlights/Article/Article/2716980/
- CIS Kubernetes Benchmark: https://www.cisecurity.org/benchmark/kubernetes

## Summary

You now have a complete security monitoring stack for your 5G core network that will:

✅ **Detect** Caldera agent activity in real-time  
✅ **Monitor** all pods in the free5gc namespace  
✅ **Alert** on 15+ types of suspicious activities  
✅ **Collect** comprehensive security event data  
✅ **Analyze** attack patterns and techniques  
✅ **Report** findings in structured formats  
✅ **Comply** with security best practices  

The implementation is production-ready and optimized for security research in 5G environments.

---

**Ready to deploy?** Start with the [QUICKSTART_FALCO_KUBESCAPE.md](QUICKSTART_FALCO_KUBESCAPE.md) guide!

**Need details?** See [FALCO_KUBESCAPE_IMPLEMENTATION.md](FALCO_KUBESCAPE_IMPLEMENTATION.md) for comprehensive instructions.

**Want to understand the workflow?** Check [DETECTION_WORKFLOW.md](DETECTION_WORKFLOW.md) for architecture and analysis.
