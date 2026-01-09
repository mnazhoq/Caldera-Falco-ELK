# APT10 (Stone Panda) - Execution Guide for Free5GC (5G)

## Overview
Implements a safe APT10 simulation focusing on supply chain, persistence, database targeting, C2, and exfiltration within Free5GC pods. Designed to trigger Falco detections and Kubescape policy findings without disrupting services.

---

## 1) Import APT10 Abilities into Caldera

Run from your host (these commands copy the YAML to the Caldera container and restart it):

```bash
cd /home/ubuntu/attacker-vm
# Copy abilities into the VM and Caldera container
vagrant ssh default -- 'cat > /tmp/apt10-abilities.yml' < apt10-abilities.yml
vagrant ssh default -c 'docker cp /tmp/apt10-abilities.yml caldera-caldera-1:/usr/src/app/data/abilities/apt10-abilities.yml && docker restart caldera-caldera-1'
```

Verify in UI:
- Open http://192.168.61.50:8888 → Abilities → search "apt10"
- You should see ~20 abilities

---

## 2) Deploy Falco APT10 Rules to Cluster

```bash
cd /home/ubuntu/quick-kubernetes
# Create/Update ConfigMap and restart Falco
vagrant ssh k8s-master -c "kubectl -n falco create configmap falco-apt10-rules --from-file=falco-kubescape/falco-apt10-rules.yaml --dry-run=client -o yaml | kubectl apply -f - && kubectl -n falco rollout restart daemonset/falco && kubectl -n falco get pods -w"
```

---

## 3) (Optional) Apply Kubescape APT10 Policies

```bash
cd /home/ubuntu/quick-kubernetes
vagrant ssh k8s-master -c "kubectl apply -f falco-kubescape/kubescape-apt10-policies.yaml"
```

These create a ConfigMap consumed by your Kubescape operator/pipeline.

---

## 4) Create APT10 Adversary & Operation in Caldera

- Adversary name: `APT10 - Stone Panda (5G Telecom)`
- Add abilities: search "apt10" and add all listed (IDs apt10-...)
- Save profile

Create operation:
- Name: `APT10-5G-Telecom-Campaign`
- Group: `free5gc-upf` (or another running NF with agent)
- Planner: `batch`
- Autonomous: enabled
- START

---

## 5) Monitor Detections

- Caldera UI → Operations → watch steps complete (~30 min)
- Falco logs (background or ad-hoc):
```bash
vagrant ssh k8s-master -c "kubectl -n falco logs -l app=falco --tail=200 | grep -E 'APT10'"
```
- Kibana (if configured): http://k8s-master:32052 → Discover → index: falco-*

Expected alerts:
- APT10 SA token read (CRITICAL)
- APT10 ENV secrets enumeration (WARNING)
- APT10 MongoDB probe (WARNING)
- APT10 archive utility executed (WARNING)
- APT10 base64 usage (NOTICE)
- APT10 DNS tool executed (WARNING)
- APT10 HTTP(S) egress probe (WARNING)

---

## 6) Safety & Cleanup

All abilities are non-destructive. Small temp artifacts may exist:
- /tmp/apt10-stage-marker
- /tmp/apt10-sample-*.tar.gz

Cleanup:
```bash
vagrant ssh k8s-master -c "for p in $(kubectl get pods -o name | grep free5gc); do kubectl exec -i $p -- sh -c 'rm -f /tmp/apt10-stage-marker /tmp/apt10-sample-*.tar.gz 2>/dev/null || true'; done"
```

---

## 7) Ability Index (IDs → Titles → TTPs)

Recon & Supply Chain
- apt10-recon-001 - APT10 - Container & Host Discovery (T1082)
- apt10-recon-002 - APT10 - Network & Service Enumeration (T1046)
- apt10-supply-001 - APT10 - Image & Registry Clues Enumeration (T1195.001)

Credential Access & DB Targeting
- apt10-cred-001 - APT10 - MongoDB Credential Hunt (T1552.001)
- apt10-cred-002 - APT10 - Environment Secrets Discovery (T1542)
- apt10-db-001 - APT10 - MongoDB Connectivity Probe (T1046)

Persistence (Enumeration)
- apt10-persist-001 - APT10 - Webshell Drop Paths Enumeration (T1505.003)
- apt10-persist-002 - APT10 - Cron Persistence Enumeration (T1053.006)
- apt10-persist-003 - APT10 - Systemd Persistence Enumeration (T1543.002)

Lateral Movement
- apt10-lateral-001 - APT10 - K8s API Probe via SA Token (T1021.006)

Command & Control (Simulated)
- apt10-c2-001 - APT10 - DNS Tunneling Simulation (T1071.004)
- apt10-c2-002 - APT10 - HTTPS Beacon Probe (T1071.001)

Collection & Exfiltration (Safe)
- apt10-exfil-001 - APT10 - Stage Data to /tmp (T1074)
- apt10-exfil-002 - APT10 - Create Archive in /tmp (T1560.001)
- apt10-exfil-003 - APT10 - Base64 Chunking Simulation (T1020)

Defense Evasion & Privilege (Enumeration)
- apt10-evasion-001 - APT10 - Monitoring & EDR Enumeration (T1562.001)
- apt10-priv-001 - APT10 - Privileged Container Indicators (T1548)

Impact (Safeguard)
- apt10-impact-001 - APT10 - Destructive Action Safeguard (T1490)

---

## Notes
- All activity is designed to be safe in production-like labs
- Focus is on detection readiness rather than exploitation
- You can extend with more DB/UPF-specific probes as needed
