# APT 29 vs. 5G Core Network - Attack/Defense Reference

## APT 29 ATTACK CHAIN IN 5G CONTEXT

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                        ATTACKER VM (Caldera)                                     │
│                                                                                   │
│  APT 29 Adversary Profile (18 Abilities)  →  [Start Operation]                │
│                                                                                   │
└────────────────────────────────┬────────────────────────────────────────────────┘
                                  │
                    ┌─────────────┴─────────────┐
                    │                           │
              Network Access              Agent Injection
              (socat proxy)              (sandcat shell)
                    │                           │
                    └─────────────┬─────────────┘
                                  │
                    ┌─────────────▼─────────────────────────┐
                    │    KUBERNETES FREE5GC (Target)        │
                    │                                       │
                    │  ┌────────────┐  ┌────────────┐      │
                    │  │   AMF Pod  │  │   SMF Pod  │  ... │
                    │  │  (K8s SA)  │  │  (Secrets) │      │
                    │  └────────────┘  └────────────┘      │
                    │                                       │
                    └───────────────┬───────────────────────┘
                                    │
                ┌───────────────────┼───────────────────────┐
                │                   │                       │
         PHASE 1: RECON      PHASE 2: CREDS         PHASE 3: PIVOT
         ────────────────    ──────────────────      ────────────
         • System info       • K8s tokens           • Lateral move
         • Services          • Env vars             • SSH keys
         • Processes         • Configs              • RBAC abuse
         • Network           • Secrets              • Persistence
                │                   │                       │
                └───────────────────┼───────────────────────┘
                                    │
                    ┌───────────────▼───────────────┐
                    │                               │
              PHASE 4: C2 & EXFIL
              ──────────────────
              • DNS beaconing
              • HTTP tunnel
              • Data staging
              • Archive creation
              • Encryption
                    │
                    ▼
    ┌──────────────────────────────────────────────┐
    │      DATA EXFILTRATION TO C2 SERVER          │
    │  (MongoDB creds, NRF endpoints, configs...)  │
    └──────────────────────────────────────────────┘
```

## DETECTION POINTS (Falco + Kubescape)

### PHASE 1: RECONNAISSANCE
```
APT 29 TTP                          Falco Rule                      Kubescape Check
──────────────────────────────────────────────────────────────────────────────────
System Info Discovery         →  System Information              Audit logging enabled
                                 Discovery (T1082)

Network Service Scanning      →  Network Service                 Network policies
                                 Discovery (T1046)               exist

5G NF Process Discovery       →  5G Network Function             No network policy
                                 Reconnaissance                   gap

K8s API Probing              →  Kubernetes API                  Service account
                                 Lateral Movement               permissions
```

### PHASE 2: CREDENTIAL ACCESS
```
K8s Token Extraction         →  Kubernetes Secret Access        RBAC prevents
                                 (T1552.007)                    secret read

MongoDB Cred Hunt            →  Configuration File              Secrets not in
                                 Exfiltration (T1552.001)       configs

Env Var Harvesting          →  Environment Variable            Env vars not
                                 Extraction (T1542)             containing secrets

SSH Key Theft               →  SSH Key Search (T1552.004)       No SSH keys
                                                                in pods
```

### PHASE 3: PERSISTENCE & LATERAL MOVEMENT
```
Cron Job Creation           →  Cron Persistence                No cron jobs
                                (T1053.006)

RBAC Escalation             →  Privilege Escalation            No wildcard
                                (T1548)                        RBAC rules

Lateral Movement            →  Lateral Movement via K8s         Network policy
                                API (T1021.006)                restricts pods
```

### PHASE 4: EXFILTRATION & C2
```
Data Staging in /tmp        →  Data Staging (T1074)            Only system dirs
                                                                writable

Archive Creation            →  Compression (T1560.001)         tar/gzip blocked

DNS C2 Beaconing           →  DNS C2 Enumeration              DNS blocking
                                (T1071.004)                    for unknown domains

HTTP Tunnel                →  HTTP C2 Tunnel (T1071.001)       Egress filtering
```

### PHASE 5: EVASION
```
Log Tampering              →  Log Tampering Attempt           Immutable audit
                                (T1070.001)                   logs

Process Masquerading       →  Process Masquerading            AppArmor/seccomp
                                (T1036.005)                   enabled
```

## MITIGATIONS BY LAYER

### LAYER 1: KUBERNETES
```
✓ Enable RBAC with least privilege (no cluster-admin for apps)
✓ Use network policies (default-deny ingress/egress)
✓ Enable audit logging (audit-log-path)
✓ Encrypt secrets at rest (encryption-provider-config)
✓ Run as non-root (runAsNonRoot: true)
✓ Drop capabilities (drop: ALL)
✓ Use Pod Security Standards (restricted mode)
✓ Enable seccomp/AppArmor for syscall limiting
```

### LAYER 2: APPLICATION
```
✓ Don't mount service account tokens unless needed
✓ Use mounted secrets, not environment variables
✓ Scan dependencies for vulnerabilities
✓ Implement input validation
✓ Use network policies to restrict pod-to-pod traffic
✓ Disable exec into production pods (or log heavily)
✓ Use admission webhooks to enforce policies
```

### LAYER 3: MONITORING & DETECTION
```
✓ Falco with custom rules for APT 29 TTPs (16+ rules deployed)
✓ Kubescape with compliance policies (12+ policies)
✓ Elasticsearch ingestion for correlation
✓ Kibana dashboards for visualization
✓ Alerting on CRITICAL rules (K8s access, priv escalation)
✓ SIEM integration for threat intelligence
```

## ATTACK INDICATORS (IOCs)

### File System IOCs
```
/var/run/secrets/kubernetes.io/serviceaccount/token
~/.ssh/id_rsa, id_dsa, id_ecdsa
/etc/hostname, /etc/resolv.conf
/var/log/audit.log, /var/log/syslog
```

### Process IOCs
```
grep, find, cat searching for: "mongodb", "password", "secret", "token"
netstat/ss showing: 29518, 8000, 443, 2152
curl/wget to external C2 IPs/domains
bash/sh with /dev/tcp, /dev/udp (reverse shell)
```

### Network IOCs
```
DNS queries to suspicious domains (apt29*, cozy*, threat*)
HTTP POST to non-standard ports (7010, 7012, 8022, 8443)
Egress to IPs not in whitelist
Beaconing patterns (periodic connections to same IP:port)
```

### K8s API IOCs
```
Anonymous requests to /api/v1/secrets
ServiceAccount tokens used from external IPs
Requests to kubernetes.default.svc from non-system pods
RoleBinding/ClusterRoleBinding to cluster-admin
```

## FILES & CONFIGURATIONS

### Deployment Files
```
attacker-vm/
  ├── apt29-abilities.yml                          (18 attack capabilities)
  ├── APT29_IMPLEMENTATION.md                      (Caldera setup guide)
  └── 5gc-abilities.yml                            (existing 5G techniques)

quick-kubernetes/falco-kubescape/
  ├── falco-apt29-rules.yaml                       (16 Falco detection rules)
  ├── kubescape-apt29-policies.yaml                (12 compliance checks)
  ├── APT29_COMPLETE_EXECUTION.md                  (step-by-step execution)
  ├── falco-custom-rules.yaml                      (existing 5G rules)
  ├── elk-simple.yaml                              (ELK stack)
  ├── KIBANA_SETUP_GUIDE.md                        (Kibana data views)
  └── FINAL_ELK_INTEGRATION.md                     (integration reference)
```

## TIMELINE EXAMPLE

```
Time    Event                                          Falco Alert?   Kubescape?
────────────────────────────────────────────────────────────────────────────────
T+0m    Operation starts in Caldera                   N/A            N/A

T+1m    System info collection (apt29-recon-001)     No             No

T+2m    Network service scan (apt29-recon-002)       No             No

T+3m    K8s token extraction (apt29-cred-001)        🔴 CRITICAL    🔴 CRITICAL

T+4m    Env var harvest (apt29-cred-002)             🟡 WARNING     🟡 WARNING

T+5m    Config file search (apt29-cred-003)          🟡 WARNING     🟡 WARNING

T+7m    K8s API lateral move (apt29-lateral-001)     🔴 CRITICAL    🔴 CRITICAL

T+10m   Data staging to /tmp (apt29-exfil-001)       🟡 WARNING     No

T+12m   Sensitive data search (apt29-exfil-002)      🟡 WARNING     No

T+15m   Archive creation (apt29-exfil-003)           🟡 WARNING     No

T+18m   Log tampering check (apt29-evasion-002)      🔴 CRITICAL    No

T+20m   Detection tool enumeration (apt29-evasion-3) 🟡 WARNING     No

T+25m   Operation complete - all 18/18 executed      Alerts logged  Policies checked
```

## EXPECTED ALERT DISTRIBUTION

```
Falco Alerts (by severity):
  🔴 CRITICAL:    7 alerts (K8s access, priv esc, log tampering, reverse shell)
  🟡 WARNING:     9 alerts (reconnaissance, credential access, C2, exfil)
  ✅ Total:      16 unique Falco rules triggered

Kubescape Findings (by category):
  🔴 Critical:    3 findings (RBAC, secrets, audit)
  🟡 High:        4 findings (network, containers, privileges)
  🟠 Medium:      5 findings (configurations, baselines)
  ✅ Total:      12 policy violations detected

Kibana Timeline:
  Alerts per minute: 2-4 during operation
  Peak: T+3-7m (credential access phase)
  Recovery: T+25m (operation complete)
```

## REMEDIATION CHECKLIST

After seeing APT 29 attack simulation:

- [ ] Deploy Falco with APT 29 rules (falco-apt29-rules.yaml)
- [ ] Apply Kubescape APT 29 policies (kubescape-apt29-policies.yaml)
- [ ] Harden RBAC (remove cluster-admin from apps)
- [ ] Implement network policies (default-deny)
- [ ] Enable secret encryption at rest
- [ ] Run containers as non-root
- [ ] Drop all capabilities (add only what needed)
- [ ] Enable audit logging and export to ELK
- [ ] Setup alerting for CRITICAL rules
- [ ] Create IR playbook for APT 29 detection
- [ ] Train SOC team on APT 29 TTPs
- [ ] Conduct monthly threat hunts
- [ ] Review and patch k8s vulnerabilities

---

**APT 29 Implementation Ready** ✅  
All components prepared for attack simulation and detection validation.

