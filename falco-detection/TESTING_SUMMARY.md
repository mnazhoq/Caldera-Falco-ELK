# Falco 5G Security Monitoring - Testing Summary

## ✅ Completed Setup

### 1. Service Discovery
We identified the actual Free5GC network function service IPs:

**NRF (Network Repository Function):**
- Service: `nrf-nnrf`
- ClusterIP: `10.104.44.31:8000`

**Other Key Services (Allowlist):**
- AMF: `10.103.131.138:80`
- SMF: `10.107.157.135:80`
- UDM: `10.106.128.138:80`
- UDR: `10.96.63.83:80`
- NSSF: `10.107.253.196:80`

### 2. Updated Custom Rules
The allowlists in `falco-custom-rules.yaml` have been updated with actual IPs:
```yaml
- list: nrf_ips
  items: [10.104.44.31]

- list: allowed_service_ips
  items: [10.103.131.138, 10.107.157.135, 10.106.128.138, 10.96.63.83, 10.107.253.196]
```

### 3. Falco Deployment Status
✅ All Falco pods running (2/2 Ready on each node):
- `falco-52twb` on k8s-node-2
- `falco-f5nrg` on k8s-node-1 (monitoring AMF pod)
- `falco-nx7xp` on k8s-master

✅ Falcosidekick running (2 replicas)

### 4. Alert Generation Confirmed
**Test Command:**
```bash
kubectl -n free5gc exec free5gc-free5gc-amf-amf-66c9bd568-lg8kc -- ping -c 2 8.8.8.8
```

**Alert Generated:**
```json
{
  "rule": "Reconnaissance in 5G Environment",
  "priority": "Warning",
  "output": "Reconnaissance activity detected (tool=ping command=ping -c 2 8.8.8.8 pod=free5gc-free5gc-amf-amf-66c9bd568-lg8kc user=root)",
  "tags": ["5g", "discovery", "reconnaissance"]
}
```

### 5. Current Alert Flow
```
Free5GC Pod → Falco (eBPF) → /var/log/falco/events.log
                          ↓
                   HTTP Output (enabled)
                          ↓
              Falcosidekick (running)
                          ↓
              Elasticsearch (NOT YET DEPLOYED ❌)
```

## 🧪 How to Trigger and Verify Alerts

### Test 1: Shell Spawning Detection
```bash
kubectl -n free5gc exec -it free5gc-free5gc-amf-amf-66c9bd568-lg8kc -- /bin/sh
```
**Expected Rule:** `Shell Spawned in 5G Container` (WARNING)

### Test 2: Reconnaissance Activity
```bash
kubectl -n free5gc exec free5gc-free5gc-amf-amf-66c9bd568-lg8kc -- ping -c 3 8.8.8.8
kubectl -n free5gc exec free5gc-free5gc-amf-amf-66c9bd568-lg8kc -- nslookup google.com
```
**Expected Rule:** `Reconnaissance in 5G Environment` (WARNING)

### Test 3: File Download
```bash
kubectl -n free5gc exec free5gc-free5gc-amf-amf-66c9bd568-lg8kc -- wget http://example.com/test
```
**Expected Rule:** `File Download in 5G Pod` (WARNING)

### Test 4: Credential Access
```bash
kubectl -n free5gc exec free5gc-free5gc-amf-amf-66c9bd568-lg8kc -- cat /run/secrets/kubernetes.io/serviceaccount/token
```
**Expected Rule:** `Credential Access in 5G Environment` (WARNING)

### Test 5: Configuration Tampering
```bash
kubectl -n free5gc exec free5gc-free5gc-amf-amf-66c9bd568-lg8kc -- touch /free5gc/config/amfcfg.yaml.bak
```
**Expected Rule:** `5G Configuration File Modified` (CRITICAL)

### Test 6: Lateral Movement
```bash
kubectl -n free5gc exec free5gc-free5gc-amf-amf-66c9bd568-lg8kc -- curl -k https://kubernetes.default.svc
```
**Expected Rule:** `Lateral Movement from 5G Pod` (WARNING)

## 📊 How to Check Alerts

### Method 1: Direct Log File (Per Node)
Find which node your pod is on:
```bash
kubectl -n free5gc get pod <POD_NAME> -o jsonpath='{.spec.nodeName}'
```

Find the Falco pod on that node:
```bash
kubectl -n falco get pods -o wide | grep <NODE_NAME>
```

Check alerts:
```bash
kubectl -n falco exec <FALCO_POD> -c falco -- tail -50 /var/log/falco/events.log
```

### Method 2: Filter for 5G Custom Rules
```bash
kubectl -n falco exec falco-f5nrg -c falco -- tail -100 /var/log/falco/events.log | grep -o '"rule":"[^"]*"' | grep 5G
```

### Method 3: Real-time Monitoring
```bash
# Watch logs in real-time
kubectl -n falco logs -f falco-f5nrg -c falco

# In another terminal, trigger test
kubectl -n free5gc exec free5gc-free5gc-amf-amf-66c9bd568-lg8kc -- ping -c 2 8.8.8.8
```

### Method 4: Falcosidekick Logs
```bash
kubectl logs -n falco -l app=falcosidekick
```

## ⚠️ Important Notes

### Alert Destinations
Currently, alerts are being:
1. ✅ Written to `/var/log/falco/events.log` on each node
2. ✅ Sent via HTTP to Falcosidekick
3. ❌ **NOT going to Elasticsearch** (not deployed yet)

### Caldera Agent Detection
The AMF pod already has a Caldera Sandcat agent running:
```bash
# View running Caldera agent
kubectl -n free5gc exec free5gc-free5gc-amf-amf-66c9bd568-lg8kc -- ps aux | grep sandcat
```

**Expected Alert:** `Caldera Agent Execution Detected` (CRITICAL)

The Caldera agent is likely already being detected by Falco. Check logs:
```bash
kubectl -n falco exec falco-f5nrg -c falco -- grep -i caldera /var/log/falco/events.log
```

## 🎯 Next Steps

### Option 1: Deploy ELK Stack
To centralize alerts in Elasticsearch/Kibana:

1. **Deploy ECK Operator and Elasticsearch:**
   ```bash
   cd /home/ubuntu/quick-kubernetes/falco-kubescape
   kubectl create namespace elastic-stack
   # Follow ELK_INTEGRATION_GUIDE.md
   ```

2. **Verify Falcosidekick Connection:**
   ```bash
   kubectl logs -n falco -l app=falcosidekick | grep -i elasticsearch
   ```

3. **Access Kibana:**
   ```bash
   kubectl port-forward -n elastic-stack svc/kibana-kb-http 5601:5601
   ```
   Then browse to: http://localhost:5601

### Option 2: Use File-Based Monitoring (Current)
Continue monitoring alerts via log files:

```bash
# Create a monitoring script
cat > watch_falco.sh << 'EOF'
#!/bin/bash
NODE_NAME=${1:-k8s-node-1}
FALCO_POD=$(kubectl -n falco get pods -o wide | grep $NODE_NAME | grep -v sidekick | awk '{print $1}')

echo "Monitoring Falco pod: $FALCO_POD on $NODE_NAME"
kubectl -n falco exec $FALCO_POD -c falco -- tail -f /var/log/falco/events.log | \
  grep --line-buffered -o '"rule":"[^"]*"' | \
  grep --line-buffered --color=always '5G\|Caldera'
EOF

chmod +x watch_falco.sh
./watch_falco.sh k8s-node-1
```

### Option 3: Add Slack/Webhook Alerts
Configure Falcosidekick to send alerts to Slack or webhook without ELK:

```bash
# Update falco-values.yaml:
falcosidekick:
  config:
    webhook:
      address: "https://your-webhook-url.com/alerts"
    slack:
      webhookurl: "https://hooks.slack.com/services/YOUR/WEBHOOK/URL"
      channel: "#security-alerts"
```

## 📈 Performance Metrics

Current configuration:
- **Driver:** eBPF (compatible with kernel 5.4.0)
- **Buffer size:** 8 MiB per CPU
- **Rule priority:** DEBUG (captures all levels)
- **Output formats:** JSON + File + HTTP
- **Drop rate:** 3.3% threshold with burst allowance

## 🔍 Troubleshooting

### No Alerts Appearing?

1. **Check Falco is running:**
   ```bash
   kubectl get pods -n falco -l app=falco
   ```

2. **Check rule file is mounted:**
   ```bash
   kubectl -n falco exec <FALCO_POD> -c falco -- ls -la /etc/falco/rules.d/
   ```

3. **Verify rule syntax:**
   ```bash
   kubectl -n falco logs <FALCO_POD> -c falco | grep -i "schema validation"
   ```

4. **Check HTTP output:**
   ```bash
   kubectl -n falco exec <FALCO_POD> -c falco -- grep -A15 'http_output:' /etc/falco/falco.yaml
   ```

### Pod Still CrashLooping?
```bash
kubectl -n falco logs <FALCO_POD> -c falco --previous
```

### Caldera Already Compromised?
The AMF pod has Caldera running. This is expected for your attack simulation. Falco should detect:
- Initial Sandcat agent execution
- Download activities
- Lateral movement attempts
- Credential access

Check existing detections:
```bash
kubectl -n falco exec falco-f5nrg -c falco -- cat /var/log/falco/events.log | \
  grep -o '"rule":"[^"]*"' | sort | uniq -c | sort -rn
```

## 📋 Summary

✅ **Working:**
- Falco pods deployed and healthy
- Custom 5G rules loaded and firing
- Alert logging to files
- HTTP output to Falcosidekick enabled
- Service IP allowlists configured

❌ **Pending:**
- Elasticsearch deployment
- Kibana dashboard
- Alert visualization
- Long-term alert retention

🎯 **Verified Rules:**
- ✅ `Reconnaissance in 5G Environment` (ping test passed)
- 🔄 `Shell Spawned in 5G Container` (base Falco rule fired)
- 🔄 Other custom rules (ready to test)

**Recommendation:** Deploy ELK stack next to enable centralized alert management and visualization.
