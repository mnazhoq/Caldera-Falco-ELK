# Attack Detection Workflow: 5G Core Network Security Monitoring

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                      Security Monitoring Stack                       │
├─────────────────────────────────────────────────────────────────────┤
│                                                                       │
│  ┌────────────────┐         ┌────────────────┐                     │
│  │     Falco      │         │   Kubescape    │                     │
│  │ Runtime Monitor│         │ Compliance Scan│                     │
│  └────────┬───────┘         └────────┬───────┘                     │
│           │                          │                              │
│           └──────────┬───────────────┘                              │
│                      │                                              │
│              ┌───────▼────────┐                                     │
│              │ Alert Collector│                                     │
│              └───────┬────────┘                                     │
│                      │                                              │
│              ┌───────▼────────┐                                     │
│              │ Analysis Tools │                                     │
│              └────────────────┘                                     │
└─────────────────────────────────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    Kubernetes Cluster (Target)                       │
├─────────────────────────────────────────────────────────────────────┤
│                                                                       │
│  ┌──────────────────────────────────────────────────────────┐      │
│  │                    Namespace: free5gc                     │      │
│  │                                                            │      │
│  │  ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐    │      │
│  │  │   AMF   │  │   SMF   │  │   UPF   │  │   NRF   │    │      │
│  │  │ + Agent │  │ + Agent │  │ + Agent │  │         │    │      │
│  │  └────▲────┘  └────▲────┘  └────▲────┘  └─────────┘    │      │
│  │       │            │            │                         │      │
│  │       └────────────┴────────────┘                         │      │
│  │                    │                                       │      │
│  └────────────────────┼───────────────────────────────────────┘      │
└───────────────────────┼────────────────────────────────────────────┘
                        │
                        ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    Caldera C2 Server (Attacker)                      │
│                        192.168.61.50:8888                            │
└─────────────────────────────────────────────────────────────────────┘
```

## Detection Workflow

### Phase 1: Preparation
```
1. Deploy Falco → Monitor syscalls, processes, network, files
2. Deploy Kubescape → Scan configurations, vulnerabilities
3. Collect Baseline → Normal behavior profile
4. Start Monitoring → Real-time alert stream
```

### Phase 2: Attack Execution
```
┌─────────────────┐
│ Caldera Server  │
│  (Attacker)     │
└────────┬────────┘
         │
         │ 1. Send Command
         ▼
┌─────────────────┐
│ Sandcat Agent   │◄─────── Falco Rule: "Caldera Agent Execution"
│ (in AMF Pod)    │         Priority: CRITICAL
└────────┬────────┘
         │
         │ 2. Execute Ability
         ▼
┌─────────────────┐
│  Recon/Attack   │◄─────── Falco Rule: "Reconnaissance in 5G"
│   Activities    │         Priority: WARNING
└────────┬────────┘
         │
         │ 3. Lateral Move
         ▼
┌─────────────────┐
│   SMF/UPF Pod   │◄─────── Falco Rule: "Lateral Movement"
│                 │         Priority: HIGH
└─────────────────┘
```

### Phase 3: Detection & Alerting

```
Attack Activity              Falco Detection                Alert
─────────────────           ─────────────────             ─────────
Agent Execution      ──────► Caldera Agent Detected  ────► CRITICAL
Shell Spawned        ──────► Shell in 5G Container  ────► WARNING
Config Read          ──────► File Access            ────► INFO
Credential Access    ──────► Secret Reading         ────► HIGH
Network Scan         ──────► Reconnaissance         ────► WARNING
File Download        ──────► Download Detected      ────► HIGH
Persistence Setup    ──────► Cron Job Created       ────► CRITICAL
Privilege Escalation ──────► Sudo/Su Execution      ────► CRITICAL
```

### Phase 4: Collection & Analysis

```
┌──────────────────────────────────────────────────────────┐
│           Alert Collection Script                         │
│                                                            │
│  1. Falco Logs     → JSON events, priority filtering     │
│  2. Kubescape      → Compliance violations                │
│  3. K8s Events     → Pod/container changes                │
│  4. Process List   → Active Caldera agents                │
│  5. Network Conns  → Suspicious connections               │
│  6. Summary Report → Markdown report                      │
└──────────────────────────────────────────────────────────┘
                           │
                           ▼
                    ┌──────────────┐
                    │ Analysis     │
                    │              │
                    │ • Timeline   │
                    │ • Coverage   │
                    │ • Gaps       │
                    │ • Metrics    │
                    └──────────────┘
```

## MITRE ATT&CK Coverage Mapping

| Tactic              | Technique                    | Falco Rule                         | Priority |
|---------------------|-----------------------------|------------------------------------|----------|
| Initial Access      | Valid Accounts              | N/A (Pre-deployed agent)          | -        |
| Execution           | Command and Scripting       | Shell Spawned in 5G Container     | WARNING  |
| Execution           | Container Administration    | Caldera Agent Execution           | CRITICAL |
| Persistence         | Cron                        | Persistence Mechanism             | CRITICAL |
| Privilege Escalation| Sudo/Su                     | Privilege Escalation              | CRITICAL |
| Privilege Escalation| Privileged Container        | (Kubescape Control C-0057)        | HIGH     |
| Defense Evasion     | Log Tampering               | Log Tampering in 5G Pod           | HIGH     |
| Credential Access   | Container API               | Credential Access in 5G           | HIGH     |
| Discovery           | System Info Discovery       | Reconnaissance in 5G              | WARNING  |
| Discovery           | Network Service Scanning    | Reconnaissance in 5G              | WARNING  |
| Lateral Movement    | Remote Services             | Lateral Movement from 5G Pod      | HIGH     |
| Collection          | Data from Container         | File Download in 5G Pod           | HIGH     |
| Exfiltration        | Exfiltration Over C2        | Data Exfiltration from 5G Pod     | HIGH     |
| Impact              | Resource Hijacking          | Crypto Mining in 5G Pod           | CRITICAL |

## Alert Priority Matrix

```
┌──────────────────────────────────────────────────────────────┐
│ CRITICAL (Immediate Response Required)                        │
├──────────────────────────────────────────────────────────────┤
│ • Caldera Agent Execution Detected                           │
│ • 5G Configuration File Modified                             │
│ • Privilege Escalation in 5G Pod                             │
│ • Persistence Mechanism in 5G Pod                            │
│ • Process Injection in 5G Pod                                │
│ • Container Escape Attempt                                   │
│ • Crypto Mining in 5G Pod                                    │
└──────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│ HIGH (Investigation Required)                                 │
├──────────────────────────────────────────────────────────────┤
│ • Credential Access in 5G Environment                        │
│ • File Download in 5G Pod                                    │
│ • Data Exfiltration from 5G Pod                              │
│ • Lateral Movement from 5G Pod                               │
│ • Log Tampering in 5G Pod                                    │
└──────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│ WARNING (Monitoring Required)                                 │
├──────────────────────────────────────────────────────────────┤
│ • Shell Spawned in 5G Container                              │
│ • 5G Network Function Suspicious Connection                  │
│ • Reconnaissance in 5G Environment                           │
└──────────────────────────────────────────────────────────────┘
```

## Timeline of Typical Attack Detection

```
T+0:00  ┌─────────────────────────────────────────────────┐
        │ Baseline Collection                             │
        │ • Normal operation alerts: ~10-20 per hour      │
        │ • Mostly INFO/DEBUG priority                    │
        └─────────────────────────────────────────────────┘

T+0:05  ┌─────────────────────────────────────────────────┐
        │ Attack Begins: Agent Callback                   │
        │ ✓ CRITICAL: Caldera Agent Execution Detected    │
        └─────────────────────────────────────────────────┘

T+0:10  ┌─────────────────────────────────────────────────┐
        │ Discovery Phase                                 │
        │ ✓ WARNING: Shell Spawned (whoami, hostname)     │
        │ ✓ WARNING: Reconnaissance (ifconfig, ps aux)    │
        │ ✓ INFO: Network connections established         │
        └─────────────────────────────────────────────────┘

T+0:15  ┌─────────────────────────────────────────────────┐
        │ Credential Access                               │
        │ ✓ HIGH: Credential Access (env, /run/secrets)   │
        │ ✓ WARNING: File read attempts                   │
        └─────────────────────────────────────────────────┘

T+0:20  ┌─────────────────────────────────────────────────┐
        │ Lateral Movement Attempt                        │
        │ ✓ HIGH: Lateral Movement (curl to other pods)   │
        │ ✓ WARNING: Suspicious network connections       │
        └─────────────────────────────────────────────────┘

T+0:25  ┌─────────────────────────────────────────────────┐
        │ Persistence Establishment                       │
        │ ✓ CRITICAL: Persistence Mechanism (cron job)    │
        │ ✓ WARNING: File modifications                   │
        └─────────────────────────────────────────────────┘

T+0:30  ┌─────────────────────────────────────────────────┐
        │ Post-Attack Collection                          │
        │ • Total alerts: ~50-100 during attack           │
        │ • CRITICAL: 2-5                                 │
        │ • HIGH: 5-10                                    │
        │ • WARNING: 20-40                                │
        └─────────────────────────────────────────────────┘
```

## Key Metrics to Track

### Detection Metrics
- **True Positive Rate**: Attacks correctly identified
- **False Positive Rate**: Benign activities flagged as attacks
- **Detection Latency**: Time from attack to alert
- **Coverage**: % of MITRE ATT&CK techniques detected

### Performance Metrics
- **Alert Volume**: Alerts per hour (baseline vs attack)
- **Alert Priority Distribution**: CRITICAL/HIGH/WARNING counts
- **Response Time**: Time to investigate alert
- **Resource Usage**: CPU/Memory overhead of monitoring

### Compliance Metrics (Kubescape)
- **Critical Findings**: Count of critical security issues
- **High Findings**: Count of high-severity issues
- **Compliance Score**: Overall security posture (0-100%)
- **Remediation Rate**: Issues fixed over time

## Sample Alert JSON Structure

```json
{
  "output": "Caldera agent detected in 5G pod (user=root command=./sandcat -server http://192.168.61.50:8888 container=free5gc-amf pod=free5gc-amf-amf-66c9bd568-lg8kc namespace=free5gc image=free5gc/amf:v3.2.1)",
  "priority": "Critical",
  "rule": "Caldera Agent Execution Detected",
  "time": "2025-12-15T10:30:45.123456789Z",
  "output_fields": {
    "container.id": "abc123def456",
    "container.image.repository": "free5gc/amf",
    "container.name": "free5gc-amf",
    "evt.time": 1702641045123456789,
    "k8s.ns.name": "free5gc",
    "k8s.pod.name": "free5gc-amf-amf-66c9bd568-lg8kc",
    "proc.cmdline": "./sandcat -server http://192.168.61.50:8888",
    "proc.name": "sandcat",
    "user.name": "root"
  },
  "priority_num": 1,
  "rule": "Caldera Agent Execution Detected",
  "source": "syscall",
  "tags": ["5g", "caldera", "c2", "intrusion"],
  "time": "2025-12-15T10:30:45.123456789Z"
}
```

## Analysis Queries

### Timeline Analysis
```bash
# Create timeline of attack
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r 'select(.priority == "Critical" or .priority == "High") | 
  "\(.time)\t\(.priority)\t\(.rule)\t.\["k8s.pod.name"\]"' | 
  sort
```

### Attack Chain Reconstruction
```bash
# Group by pod to see attack progression
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r '.\["k8s.pod.name"\] + " -> " + .rule' | 
  sort | uniq -c
```

### Technique Coverage
```bash
# Map alerts to MITRE ATT&CK
kubectl logs -n falco -l app.kubernetes.io/name=falco --since=1h | \
  jq -r '.tags[]?' | 
  sort | uniq -c | 
  sort -rn
```

## Validation Checklist

- [ ] Falco deployed and running
- [ ] Custom 5G rules loaded
- [ ] Kubescape installed and scanning
- [ ] Baseline data collected
- [ ] Real-time monitoring active
- [ ] Caldera agents deployed
- [ ] Test detections verified
- [ ] Collection scripts working
- [ ] Alert priorities appropriate
- [ ] Reports generating correctly

## Expected Deliverables

1. **Alert Dataset**: JSON files with all detected events
2. **Detection Report**: Markdown summary with metrics
3. **Timeline**: Chronological attack progression
4. **Coverage Analysis**: MITRE ATT&CK heatmap
5. **Gap Analysis**: Undetected techniques
6. **Tuning Recommendations**: Rule improvements
7. **Performance Data**: Resource usage, latency
8. **Research Paper Inputs**: Findings and insights
