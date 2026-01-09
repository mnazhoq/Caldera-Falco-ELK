# APT 29 Attack Implementation Guide
## Targeting Free5GC in Kubernetes

**Date Created**: December 16, 2025  
**Threat Group**: APT 29 (Cozy Bear)  
**Target**: Free5GC 5G Core Network in Kubernetes  
**Detection Tools**: Falco + Kubescape + ELK Stack  

---

## Step 1: Access Caldera Web Interface

### From Your Local Machine:

1. **Get attacker-vm IP:**
   ```bash
   cd /home/ubuntu/attacker-vm
   vagrant ssh default -c "hostname -I | awk '{print \$1}'"
   # Output example: 192.168.1.100
   ```

2. **Open Caldera in Browser:**
   ```
   http://<attacker-vm-ip>:8888
   ```

3. **Login Credentials:**
   - Username: `admin`
   - Password: `admin` (default, change if prompted)

### Via SSH Tunnel (if network restricted):
```bash
cd /home/ubuntu/attacker-vm
vagrant ssh default -- -L 8888:localhost:8888
# Then open: http://localhost:8888
```

---

## Step 2: Create APT 29 Adversary Profile

In Caldera UI, follow these steps:

### Navigate to Adversaries
1. Click **Adversaries** (left sidebar)
2. Click **Create Adversary** (blue button)

### Configure Adversary

| Field | Value |
|-------|-------|
| **Name** | APT 29 - Cozy Bear (5G/Telecom) |
| **Description** | Sophisticated threat group targeting telecom infrastructure. Focus on 5G core network reconnaissance, credential theft, and lateral movement. |
| **Tags** | apt, apt29, cozy-bear, telecom, 5g, sophisticated |

### Add Abilities to Adversary

Search and add the following abilities in order (Phase 1-6):

#### PHASE 1: RECONNAISSANCE (6 abilities)
1. **apt29-recon-001** - System Information Discovery
2. **apt29-recon-002** - Network Service Discovery  
3. **apt29-cred-001** - Extract Kubernetes Credentials
4. **apt29-cred-002** - Environment Variable Harvesting
5. **apt29-cred-003** - Configuration File Exfiltration
6. **apt29-lateral-002** - SSH Credential Harvesting

#### PHASE 2: CREDENTIAL ACCESS (3 abilities)
7. **apt29-persist-002** - Account Manipulation Detection Test
8. **apt29-lateral-001** - Lateral Movement via Service Account
9. **apt29-c2-001** - DNS Resolution Enumeration

#### PHASE 3: COMMAND & CONTROL (2 abilities)
10. **apt29-c2-002** - HTTP Tunnel Test
11. **apt29-evasion-001** - Process Masquerading

#### PHASE 4: EXFILTRATION (3 abilities)
12. **apt29-exfil-001** - Data Staging
13. **apt29-exfil-002** - Sensitive Data Discovery
14. **apt29-exfil-003** - Archive Creation

#### PHASE 5: EVASION (2 abilities)
15. **apt29-evasion-002** - Log Tampering Enumeration
16. **apt29-evasion-003** - Anti-Analysis & Detection Enumeration

#### PHASE 6: IMPACT (2 abilities)
17. **apt29-impact-001** - Service Disruption Enumeration
18. **apt29-impact-002** - Resource Consumption Simulation

### Save Adversary
Click **Save** button - your APT 29 adversary is now ready!

---

## Step 3: Create Caldera Operation

### Create Operation
1. Click **Operations** (left sidebar)
2. Click **Create** (blue button)

### Configure Operation

| Field | Value |
|-------|-------|
| **Name** | APT29-5G-Telecom-Campaign |
| **Adversary** | APT 29 - Cozy Bear (5G/Telecom) |
| **Group** | sandbox (or your target group) |
| **Source** | Create from file: `apt29-abilities.yml` (upload if needed) |
| **Planner** | Batch (default) |
| **Autonomous** | Checked (auto-execute all abilities) |

### Add Agents
This operation will execute against agents running in free5gc pods:
- You can add specific agents later, or let it auto-discover

### Save & Start Operation
Click **Start** to launch the campaign

---

## Step 4: Monitor Operation Execution

### Real-time Monitoring
1. **Operation Dashboard**: Watch abilities execute in real-time
2. **Output**: Each ability shows results/output
3. **Timeline**: See execution timeline and results

### Abilities Execution Order
```
Phase 1: Reconnaissance (systems, networks, services discovered)
    ↓
Phase 2: Credential Access (creds extracted, accounts enumerated)
    ↓
Phase 3: C&C (DNS/HTTP egress probed, masquerading prepared)
    ↓
Phase 4: Exfiltration (data staged, archives prepared)
    ↓
Phase 5: Evasion (logs analyzed, security tools detected)
    ↓
Phase 6: Impact (disruption targets identified, resources measured)
```

### Key Metrics to Track
- **Abilities Executed**: Should be 18/18
- **Facts Discovered**: Credentials, hosts, services, network routes
- **Links**: Command execution chains and dependencies

---

## Step 5: View Caldera Results

### Access Results Dashboard
1. In Operation view, click **Results**
2. See all commands executed and their output
3. Filter by agent, ability, or tactic

### Export Results
```bash
# From attacker-vm terminal
cd ~/caldera
# Results are stored in: ./data/results/

# View operation report
python3 -m http.server 8000 -d ./data/results/
# Then open: http://localhost:8000
```

---

## Step 6: Next - Update Detection Rules (See Next Steps)

Once operation completes successfully:
1. ✅ **Falco Rules** - Detect reconnaissance, cred access, C2 (see FALCO_RULES.md)
2. ✅ **Kubescape Rules** - Detect lateral movement, privilege escalation (see KUBESCAPE_RULES.md)
3. ✅ **Kibana Dashboards** - Visualize APT 29 attack chain (see KIBANA_DASHBOARD.md)

---

## Troubleshooting

### Abilities Not Executing
- **Issue**: Agents not running in pods
- **Solution**: Ensure sandcat agents deployed (see attacker-vm/IMPLEMENTATION_GUIDE.md Phase 4)

### No Output from Abilities
- **Issue**: Abilities fail silently
- **Solution**: Check agent logs, ensure /bin/sh available in container

### Caldera Won't Start
- **Issue**: Port 8888 already in use
- **Solution**: 
  ```bash
  vagrant ssh default
  docker ps
  docker logs caldera-caldera-1  # Check errors
  ```

### Connection to Free5GC Fails
- **Issue**: Cannot reach K8s from attacker-vm
- **Solution**: Ensure socat proxy is running (see IMPLEMENTATION_GUIDE.md Phase 3)

---

## Security Notes

⚠️ **Important**: This is a controlled test environment. APT 29 techniques demonstrated:
- ✅ Safely contained in VMs
- ✅ No actual network exfiltration
- ✅ Detection-focused (not exploitation)
- ✅ Educational purposes only

---

## Next Documents

1. **FALCO_APT29_RULES.md** - Detection rules for Falco
2. **KUBESCAPE_APT29_RULES.md** - Policy violations for Kubescape
3. **KIBANA_APT29_DASHBOARD.md** - Visualization and alerting
4. **APT29_ATTACK_CHAIN.md** - Complete TTPs reference

