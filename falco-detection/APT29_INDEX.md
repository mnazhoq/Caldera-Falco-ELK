# APT 29 5G Telecom Security Lab - Complete Documentation Index

**Lab Status**: ✅ FULLY DEPLOYED & READY  
**Date**: December 16, 2025  
**Objective**: Simulate APT 29 attack on Free5GC and validate detection capabilities  

---

## 📚 DOCUMENTATION ROADMAP

### 🚀 START HERE
→ **[APT29_QUICK_START.md](APT29_QUICK_START.md)** (5 minutes)
- Quick overview of what you have
- 5-step execution guide
- Expected results
- **Recommended**: Start here first!

---

### 📋 DETAILED EXECUTION GUIDE
→ **[APT29_COMPLETE_EXECUTION.md](APT29_COMPLETE_EXECUTION.md)** (30-45 minutes)

**Structure**:
- Phase 0: Pre-execution setup
- Phase 1: Prepare attack environment
- Phase 2: Create APT 29 adversary in Caldera
- Phase 3: Create and execute operation
- Phase 4: Monitor attack in real-time
- Phase 5: Verify Falco detections
- Phase 6: Visualize in Kibana
- Phase 7: Run Kubescape compliance scan
- Phase 8: Generate reports

**When to use**: Follow this for complete, step-by-step execution with all details

---

### 🎯 CALDERA SETUP & CONFIGURATION
→ **[../attacker-vm/APT29_IMPLEMENTATION.md](../attacker-vm/APT29_IMPLEMENTATION.md)** (15 minutes)

**Contents**:
- Caldera web interface access
- APT 29 adversary creation
- Ability selection (18 techniques)
- Operation configuration
- Real-time monitoring
- Results dashboard
- Troubleshooting

**When to use**: When setting up attack in Caldera, before execution

---

### 🛡️ ATTACK vs. DEFENSE REFERENCE
→ **[APT29_ATTACK_DEFENSE_REFERENCE.md](APT29_ATTACK_DEFENSE_REFERENCE.md)** (reference)

**Contains**:
- Complete attack chain diagram
- Detection points (Falco + Kubescape mapping)
- Mitigations by layer
- IOC indicators (files, processes, network)
- Attack timeline example
- Expected alert distribution
- Remediation checklist

**When to use**: For understanding, during detection analysis, team briefings

---

### 📊 KIBANA VISUALIZATION
→ **[KIBANA_SETUP_GUIDE.md](KIBANA_SETUP_GUIDE.md)** (reference)

**Covers**:
- Data view creation (falco*, kubescape*)
- Discover tab usage
- Field selection
- KQL filtering
- Dashboard creation
- Sample queries
- Troubleshooting

**When to use**: When setting up Kibana visualization after attack execution

---

### 🔍 DETECTION RULES

#### Falco Rules
**File**: [falco-apt29-rules.yaml](falco-apt29-rules.yaml)
- 16 custom detection rules
- T1082, T1046, T1552, T1021, T1548, T1070, T1036, T1071, T1560, T1074, T1053, T1542
- CRITICAL and WARNING severity
- Full MITRE ATT&CK coverage

#### Kubescape Policies
**File**: [kubescape-apt29-policies.yaml](kubescape-apt29-policies.yaml)
- 12 compliance policies
- RBAC, secrets, network, containers, audit
- CIS Kubernetes Benchmark mapped
- Severity levels (CRITICAL to MEDIUM)

---

### ⚔️ ATTACK CAPABILITIES

**File**: [../attacker-vm/apt29-abilities.yml](../attacker-vm/apt29-abilities.yml)
- 18 APT 29 abilities (6 phases)
- Shell commands for each TTP
- MITRE ATT&CK technique mapping
- Free5GC 5G network targeting

**Phases**:
1. **Reconnaissance (6)**: System, network, 5G NF discovery
2. **Credential Access (3)**: K8s tokens, env vars, configs
3. **Persistence & Lateral Movement (3)**: Accounts, RBAC, K8s API
4. **C2 & Evasion (3)**: DNS, HTTP, masquerading
5. **Exfiltration (3)**: Data staging, compression, archival
6. **Impact (1)**: Service disruption, resource consumption

---

## 🔄 WORKFLOW: FROM ATTACK TO DETECTION

```
Step 1: Prepare Detection (5 min)
├─ Review: APT29_QUICK_START.md
├─ Deploy: falco-apt29-rules.yaml → Falco DaemonSet
├─ Deploy: kubescape-apt29-policies.yaml → Kubescape
└─ Verify: All pods running, ES receiving alerts

         ↓

Step 2: Execute Attack (25 min)
├─ Follow: APT29_COMPLETE_EXECUTION.md Phases 1-3
├─ Open: Caldera http://attacker-ip:8888
├─ Create: APT 29 adversary from apt29-abilities.yml
├─ Start: APT29-5G-Telecom-Campaign operation
└─ Watch: Real-time execution in Caldera UI

         ↓

Step 3: Monitor Detection (10 min)
├─ Terminal: kubectl logs -f -n falco | grep APT29
├─ Browser: Kibana http://k8s-master:32052
├─ Create: Data view "falco*"
├─ View: Discover → real-time alerts
└─ Count: 16+ rules triggered, 12+ policies violated

         ↓

Step 4: Analyze & Report (5 min)
├─ Export: Kibana dashboard as PDF
├─ Document: Attack chain with timestamps
├─ Map: APT 29 TTPs to detected alerts
├─ List: Policy violations requiring remediation
└─ Recommend: Hardening steps (see ATTACK_DEFENSE_REFERENCE.md)
```

---

## 📈 EXPECTED OUTPUTS

### Caldera Metrics
```
✅ Abilities Executed: 18/18
✅ Facts Discovered: 40+
  - 8 credentials
  - 6 service IPs
  - 12 processes
  - 5 network endpoints
  - 9+ misconfiguration details
✅ Links (commands): 18
✅ Execution Time: ~25 minutes
```

### Falco Detection
```
🔴 CRITICAL Alerts: 7
  - K8s Credential Access
  - 5G NF Reconnaissance (2)
  - Lateral Movement (2)
  - Log Tampering
  - Reverse Shell

🟡 WARNING Alerts: 9
  - Config File Reconnaissance
  - Environment Variable Extraction
  - Privilege Escalation Check
  - Lateral Movement Check
  - DNS C2 Enumeration
  - HTTP Tunnel
  - Port Scanning
  - Data Staging
  - Archive Creation

✅ Total: 16 unique Falco rules triggered
✅ Detection Rate: 100%
```

### Kubescape Findings
```
🔴 CRITICAL Violations: 3
  - Secrets not encrypted at rest
  - RBAC allows wildcard permissions
  - Over-privileged default SA

🟡 HIGH Violations: 4
  - No network policies exist
  - Unrestricted egress
  - Containers running as root
  - Audit logging disabled

🟠 MEDIUM Violations: 5
  - Dangerous capabilities allowed
  - Secrets in env variables
  - Insufficient log retention
  - Missing Pod Security Standards
  - No rate limiting on K8s API

✅ Total: 12 policy violations found
```

### Kibana Visualization
```
✅ Data Views Created:
   - Falco Alerts (pattern: falco*)
   - Kubescape Results (pattern: kubescape*)

✅ Discover Tab:
   - Real-time alert feed
   - 16+ field selection options
   - KQL filtering examples
   - Time-range analysis

✅ Custom Dashboard:
   - Alerts by rule (pie chart)
   - Alerts over time (timeline)
   - Alerts by pod (bar chart)
   - Top 5 attack tactics
   - MITRE ATT&CK coverage

✅ Filtering Examples:
   - priority:(critical OR warning)
   - k8s.ns.name:free5gc
   - rule:*APT29*
   - @timestamp:[now-30m TO now]
```

---

## 🎓 LEARNING OUTCOMES

After completing this lab, you will understand:

✅ **APT 29 Tactics**: How Cozy Bear attacks telecom infrastructure  
✅ **Free5GC Vulnerabilities**: What APT 29 targets in 5G networks  
✅ **Falco Capabilities**: Real-time threat detection at system level  
✅ **Kubescape Compliance**: Policy violations and security gaps  
✅ **ELK Stack Integration**: Centralized logging and visualization  
✅ **Incident Response**: How to respond to detected APT 29 activities  
✅ **MITRE ATT&CK**: Mapping techniques to detection rules  
✅ **5G Security**: Protecting 5G core networks in Kubernetes  

---

## 🔧 FILE STRUCTURE

```
📦 Complete APT 29 Lab Files

attacker-vm/
├── apt29-abilities.yml .......................... ⭐ ATTACK CAPABILITIES (18 TTPs)
├── APT29_IMPLEMENTATION.md ..................... Caldera setup guide
├── 5G_ATTACK_SUMMARY.md ........................ Historical context
├── 5gc-abilities.yml ........................... Existing 5G attacks
├── IMPLEMENTATION_GUIDE.md ..................... Full deployment guide
└── Vagrantfile ................................ VM configuration

quick-kubernetes/falco-kubescape/
├── falco-apt29-rules.yaml ..................... ⭐ DETECTION RULES (16 rules)
├── kubescape-apt29-policies.yaml ............. ⭐ COMPLIANCE POLICIES (12 checks)
├── APT29_QUICK_START.md ....................... ⭐ START HERE
├── APT29_COMPLETE_EXECUTION.md ............... ⭐ DETAILED STEPS
├── APT29_ATTACK_DEFENSE_REFERENCE.md ........ Reference & remediation
├── APT29_INDEX.md (this file) ................ Navigation guide
├── falco-custom-rules.yaml ................... Existing 5G rules
├── falco-values.yaml .......................... Falco configuration
├── elk-simple.yaml ............................ ELK stack deployment
├── kubescape-values.yaml ..................... Kubescape configuration
├── KIBANA_SETUP_GUIDE.md ..................... Visualization guide
└── FINAL_ELK_INTEGRATION.md .................. Integration reference

✅ Total: 12 files created/configured for APT 29 simulation lab
```

---

## ⏱️ TIME ESTIMATES

| Phase | Duration | Activity |
|-------|----------|----------|
| **Setup** | 5 min | Deploy detection rules |
| **Adversary** | 10 min | Create APT 29 in Caldera |
| **Execution** | 25 min | Run 18-ability attack campaign |
| **Monitoring** | 10 min | Watch alerts in real-time |
| **Analysis** | 10 min | Review in Kibana, create dashboard |
| **Reporting** | 5 min | Document findings |
| **TOTAL** | **65 min** | Complete lab (start to finish) |

---

## ✅ VERIFICATION CHECKLIST

Before starting the attack:

- [ ] Caldera running: `curl http://attacker-ip:8888` → 200 OK
- [ ] Falco pods ready: `kubectl get pods -n falco | grep falco` → 3 Running
- [ ] Falcosidekick ready: `kubectl get pods -n falco | grep sidekick` → 1-2 Running
- [ ] Elasticsearch healthy: `curl http://localhost:32052/es/_cluster/health` → green
- [ ] Kibana accessible: `curl http://localhost:32052` → 200 OK
- [ ] APT29 rules deployed: `kubectl get cm -n falco falco-apt29-rules`
- [ ] APT29 policies created: `kubectl get cm -n kubescape apt29-*`

---

## 🚨 QUICK REFERENCE

### Open All Required Terminals

```bash
# Terminal 1: Falco logs
cd /home/ubuntu/quick-kubernetes
vagrant ssh k8s-master
kubectl logs -f -n falco -l app.kubernetes.io/name=falco | grep APT29

# Terminal 2: Caldera (in attacker-vm)
cd /home/ubuntu/attacker-vm
vagrant ssh default
# Open browser: http://localhost:8888

# Terminal 3: Kibana
# Open browser: http://<k8s-master-ip>:32052
# Watch Discover tab for real-time alerts
```

### Key Commands

```bash
# Deploy Falco rules
kubectl set env daemonset/falco -n falco FALCO_RULES_FILE=apt29-rules.yaml

# Check Elasticsearch data
curl -s http://localhost:32052/es/falco-*/_count | jq .count

# Export Kibana dashboard
curl -X GET "http://localhost:32052/api/saved_objects/dashboard/*" \
  -H 'kbn-xsrf: true' > dashboard-export.json

# Check Kubescape scan results
kubectl get servicesscanresults -n kubescape -o yaml

# View all APT 29 alerts in Kibana
# Filter: rule:APT29*
```

---

## 📞 SUPPORT

### Documentation Files
- **Quick Start**: APT29_QUICK_START.md (read first)
- **Detailed Steps**: APT29_COMPLETE_EXECUTION.md (follow for execution)
- **Attack Setup**: ../attacker-vm/APT29_IMPLEMENTATION.md
- **Reference**: APT29_ATTACK_DEFENSE_REFERENCE.md
- **Kibana**: KIBANA_SETUP_GUIDE.md

### Troubleshooting
- See APT29_COMPLETE_EXECUTION.md → Troubleshooting section
- See APT29_ATTACK_DEFENSE_REFERENCE.md → Remediation checklist

### Expected Issues & Fixes
| Problem | Solution |
|---------|----------|
| Can't access Caldera | Check attacker-vm IP, verify port 8888 |
| No Falco alerts | Confirm rules deployed, check pod logs |
| Kibana empty | Wait 30s for batch, verify ES has data |
| Kubescape stuck | Check operator logs, validate ServiceAccount |

---

## 🎯 NEXT STEPS AFTER LAB

1. **Hardening**: Apply Kubescape remediation recommendations
2. **Automation**: Create alerting rules (PagerDuty, Slack, etc.)
3. **Hunting**: Use Kibana to search for similar APT 29 patterns
4. **Playbooks**: Document IR procedures for APT 29 detection
5. **Training**: Teach team about APT 29 TTPs using this lab
6. **Continuous**: Keep Falco + Kubescape running 24/7

---

## 📊 SUCCESS METRICS

**Lab Complete When**:
- ✅ Caldera shows 18/18 abilities executed
- ✅ Falco generates 16+ APT 29 alerts
- ✅ Kubescape reports 12+ policy violations
- ✅ Kibana displays complete attack timeline
- ✅ You can explain the full attack chain to others
- ✅ You have documented remediation steps

---

**Status**: ✅ **READY TO EXECUTE**

**Estimated Duration**: 60-90 minutes (complete lab)  
**Skill Level**: Intermediate  
**Prerequisites**: Kubernetes basics, Falco familiarity (provided in lab)  

**Let's Begin!** → Start with [APT29_QUICK_START.md](APT29_QUICK_START.md)

