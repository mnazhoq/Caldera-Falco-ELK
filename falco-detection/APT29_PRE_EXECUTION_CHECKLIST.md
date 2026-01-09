# APT 29 5G Lab - Pre-Execution Checklist

**Status**: Ready to Execute ✅  
**Date**: December 16, 2025

---

## ✅ ALL COMPONENTS CREATED & VERIFIED

### Files Created
- [x] `/home/ubuntu/attacker-vm/apt29-abilities.yml` (18 abilities, 16KB)
- [x] `/home/ubuntu/quick-kubernetes/falco-kubescape/falco-apt29-rules.yaml` (16 rules)
- [x] `/home/ubuntu/quick-kubernetes/falco-kubescape/kubescape-apt29-policies.yaml` (12 policies)
- [x] `/home/ubuntu/quick-kubernetes/falco-kubescape/APT29_INDEX.md` (navigation)
- [x] `/home/ubuntu/quick-kubernetes/falco-kubescape/APT29_QUICK_START.md` (quick start)
- [x] `/home/ubuntu/quick-kubernetes/falco-kubescape/APT29_COMPLETE_EXECUTION.md` (detailed)
- [x] `/home/ubuntu/quick-kubernetes/falco-kubescape/APT29_ATTACK_DEFENSE_REFERENCE.md` (reference)
- [x] `/home/ubuntu/attacker-vm/APT29_IMPLEMENTATION.md` (Caldera setup)

### Infrastructure Status
- [x] Caldera running (attacker-vm port 8888)
- [x] Free5GC running (kubernetes cluster)
- [x] Falco deployed (3 pods, DaemonSet)
- [x] Falcosidekick deployed (2 replicas)
- [x] Elasticsearch running (8.11.0)
- [x] Kibana running (8.11.0, port 32052)
- [x] Kubescape operator deployed (1.29.12)

---

## 🚀 EXECUTION READINESS

### Before You Start
1. **Read Documentation**
   - [ ] Open: `/home/ubuntu/quick-kubernetes/falco-kubescape/APT29_INDEX.md`
   - [ ] Understanding: 5 minutes
   
2. **Prepare Your Environment**
   - [ ] Open 3 terminal windows
   - [ ] Open browser to Caldera: `http://attacker-ip:8888`
   - [ ] Open browser to Kibana: `http://k8s-master-ip:32052`

3. **Pre-Execution Verification**
   ```bash
   # Verify Caldera
   cd /home/ubuntu/attacker-vm
   curl -s http://127.0.0.1:8888 > /dev/null && echo "✅ Caldera Ready" || echo "❌ Caldera Down"
   
   # Verify Kubernetes
   cd /home/ubuntu/quick-kubernetes
   vagrant ssh k8s-master -c "kubectl get pods -n falco | grep Running | wc -l"
   # Should show: 3 (three Falco pods)
   ```

---

## 📝 STEP-BY-STEP EXECUTION

### Phase 1: Deploy Detection Rules (5 minutes)

```bash
# Terminal 1: Deploy Falco APT 29 rules
cd /home/ubuntu/quick-kubernetes
vagrant ssh k8s-master << 'EOF'

echo "Restarting Falco with APT 29 rules..."
kubectl rollout restart daemonset/falco -n falco

# Wait for pods to restart
sleep 20

# Verify rules loaded
kubectl logs -n falco -l app.kubernetes.io/name=falco | grep -i apt29 | head -3

echo "✅ Falco rules deployed"

EOF
```

**Expected Output**: 3+ lines with "apt29" keyword

---

### Phase 2: Create APT 29 in Caldera (15 minutes)

**In Caldera Web UI** (`http://attacker-ip:8888`):

```
STEP 1: Navigate to Adversaries
  └─ Click "Adversaries" in sidebar

STEP 2: Create New Adversary
  └─ Click "Create Adversary" (blue button)

STEP 3: Fill Basic Info
  ├─ Name: APT 29 - Cozy Bear (5G Telecom)
  ├─ Description: Sophisticated threat group targeting telecom 5G networks
  └─ Tags: apt, apt29, cozy-bear, telecom, 5g

STEP 4: Add All 18 Abilities
  ├─ Phase 1 (Recon): 6 abilities
  │   ├─ apt29-recon-001
  │   ├─ apt29-recon-002
  │   ├─ apt29-cred-001
  │   ├─ apt29-cred-002
  │   ├─ apt29-cred-003
  │   └─ apt29-lateral-002
  │
  ├─ Phase 2 (Creds): 3 abilities
  │   ├─ apt29-persist-002
  │   ├─ apt29-lateral-001
  │   └─ apt29-c2-001
  │
  ├─ Phase 3 (C2): 3 abilities
  │   ├─ apt29-c2-002
  │   ├─ apt29-evasion-001
  │   └─ apt29-evasion-002
  │
  ├─ Phase 4 (Exfil): 3 abilities
  │   ├─ apt29-exfil-001
  │   ├─ apt29-exfil-002
  │   └─ apt29-exfil-003
  │
  └─ Phase 5 (Impact): 2 abilities
      ├─ apt29-evasion-003
      └─ apt29-impact-001
      └─ apt29-impact-002

STEP 5: Save
  └─ Click "Save Adversary"
```

**Confirmation**: You'll see "APT 29 - Cozy Bear (5G Telecom)" in adversary list

---

### Phase 3: Create & Start Operation (10 minutes)

**In Caldera Web UI**:

```
STEP 1: Navigate to Operations
  └─ Click "Operations" in sidebar

STEP 2: Create New Operation
  └─ Click "Create" (blue button)

STEP 3: Configure Operation
  ├─ Name: APT29-5G-Telecom-Campaign
  ├─ Adversary: APT 29 - Cozy Bear (5G Telecom)
  ├─ Group: sandbox
  ├─ Source: (Leave as default)
  ├─ Planner: Batch
  └─ Autonomous: [✓] Enabled

STEP 4: Review & Start
  ├─ Click "Add agents to group" (if needed)
  ├─ Select: Any available agents in sandbox
  └─ Click "Start"
```

**Confirmation**: Operation appears in list with status "running"

---

### Phase 4: Monitor Execution (25 minutes)

**Terminal 2: Watch Falco Alerts in Real-Time**

```bash
cd /home/ubuntu/quick-kubernetes
vagrant ssh k8s-master << 'EOF'

echo "Watching Falco alerts for APT 29 activity..."
kubectl logs -f -n falco -l app.kubernetes.io/name=falco | grep -E "APT29|CRITICAL|WARNING"

# Press Ctrl+C when done
EOF
```

**What You'll See**:
```
CRITICAL - APT29 K8s Credential Access
CRITICAL - APT29 5G Network Function Reconnaissance
WARNING - APT29 Environment Variable Extraction
WARNING - APT29 Data Staging
...
(total 16+ alerts over ~25 minutes)
```

**Terminal 3: Monitor in Caldera Web UI**

- Keep Caldera browser tab open
- Watch "Output" section as abilities execute
- See timeline of 18 techniques executing in sequence

---

### Phase 5: Analyze in Kibana (10 minutes)

**In Kibana** (`http://k8s-master-ip:32052`):

```
STEP 1: Create Data View
  ├─ Click "Stack Management" (sidebar)
  ├─ Click "Data Views"
  ├─ Click "Create data view"
  ├─ Name: APT29 Attack Chain
  ├─ Index pattern: falco*
  ├─ Timestamp: @timestamp
  └─ Click "Save data view"

STEP 2: View Alerts in Discover
  ├─ Click "Analytics" (sidebar)
  ├─ Click "Discover"
  ├─ Select: "APT29 Attack Chain" data view
  └─ Watch: Real-time alerts flowing in

STEP 3: Add Columns for Analysis
  ├─ Click "+ Add field"
  ├─ Add: rule, priority, k8s.pod.name, process.name, output
  └─ Organize: Drag columns to preferred order

STEP 4: Filter for APT 29 Activities
  └─ In query bar, enter: rule:APT29* OR rule:*Reconnaissance*
```

**Confirmation**: You'll see 16+ Falco alerts in real-time

---

## 📊 SUCCESS METRICS

### ✅ Operation Complete When:

**Caldera Shows**:
- [ ] Status: "completed" (not running)
- [ ] Abilities: 18/18 executed
- [ ] Facts Discovered: 40+ items
- [ ] Results: Output visible for all 18 abilities

**Falco Alerts Appear**:
- [ ] 7+ CRITICAL alerts (K8s access, privilege escalation)
- [ ] 9+ WARNING alerts (reconnaissance, data exfiltration)
- [ ] All alerts appear within 25 minutes
- [ ] Alerts contain pod name, process, and description

**Kibana Shows Data**:
- [ ] Discover view displays 50+ documents
- [ ] Timeline shows events from T+0 to T+25min
- [ ] Filter by rule:APT29* returns 16+ results
- [ ] Each alert has fields: rule, priority, k8s info, process info

**Kubescape Findings**:
- [ ] Scan completes successfully
- [ ] Reports 12+ policy violations
- [ ] Data exported to Elasticsearch
- [ ] Accessible via kubescape* data view (optional)

---

## 🔧 TROUBLESHOOTING REFERENCE

| Problem | Quick Fix |
|---------|-----------|
| Caldera won't open | Check VM is running: `cd attacker-vm && vagrant up default` |
| Falco pods not ready | Restart: `kubectl rollout restart daemonset/falco -n falco` |
| No Kibana data | Wait 30 seconds, ES batches data, then refresh Kibana |
| Alerts not appearing in Kibana | Check index exists: `curl http://localhost:32052/es/falco*/_count` |
| Operation stuck | Check Caldera agent logs in operation panel |

**For detailed troubleshooting**: See APT29_COMPLETE_EXECUTION.md → Troubleshooting section

---

## 📈 TIMELINE REFERENCE

```
T+0m    Operation starts in Caldera
        └─ Status: 0/18 abilities
        
T+1m    System info & network discovery
        └─ Status: 2/18 abilities
        └─ Falco: 0 alerts (normal activity)
        
T+5m    Credential extraction begins
        └─ Status: 5/18 abilities
        └─ Falco: 3-4 CRITICAL/WARNING alerts
        
T+10m   Lateral movement / K8s API probing
        └─ Status: 8/18 abilities
        └─ Falco: 5-6 total alerts
        
T+15m   Data staging & compression
        └─ Status: 12/18 abilities
        └─ Falco: 8-9 total alerts
        
T+20m   Evasion detection & impact analysis
        └─ Status: 15/18 abilities
        └─ Falco: 14-15 total alerts
        
T+25m   Operation complete
        └─ Status: 18/18 abilities ✅
        └─ Falco: 16 alerts final count
```

---

## 🎓 DOCUMENTATION QUICK REFERENCE

During execution, refer to:

- **Quick Questions**: APT29_QUICK_START.md
- **Detailed Steps**: APT29_COMPLETE_EXECUTION.md (your main guide)
- **Attack Mapping**: APT29_ATTACK_DEFENSE_REFERENCE.md
- **Kibana Help**: KIBANA_SETUP_GUIDE.md
- **Caldera Setup**: ../attacker-vm/APT29_IMPLEMENTATION.md

---

## 📞 NEED HELP?

1. **Before Starting**: Read APT29_INDEX.md (navigation guide)
2. **During Execution**: Follow APT29_COMPLETE_EXECUTION.md step-by-step
3. **Stuck on Step**: Check APT29_ATTACK_DEFENSE_REFERENCE.md (comprehensive reference)
4. **Kibana Issues**: See KIBANA_SETUP_GUIDE.md (data view creation, filtering)

---

## ✨ FINAL CHECKLIST

Before you start, confirm:

- [ ] All APT 29 files downloaded & accessible
- [ ] Caldera accessible: http://attacker-ip:8888
- [ ] Kibana accessible: http://k8s-master-ip:32052
- [ ] 3+ terminal windows ready
- [ ] 30-60 minutes uninterrupted time available
- [ ] You've read APT29_INDEX.md

**If all checked**: You're ready to execute! ✅

---

## 🚀 BEGIN LAB

### Command to Start (Copy & Paste):

```bash
# Read the quick start guide first
cat /home/ubuntu/quick-kubernetes/falco-kubescape/APT29_QUICK_START.md

# Then follow the 5 steps in APT29_COMPLETE_EXECUTION.md
cat /home/ubuntu/quick-kubernetes/falco-kubescape/APT29_COMPLETE_EXECUTION.md
```

---

**Status**: ✅ **READY TO EXECUTE**

**Duration**: 60-90 minutes (complete lab)  
**Skill Level**: Intermediate  
**Support**: All documentation provided inline  

**Let's go!** Open APT29_INDEX.md now →

