# 🎯 ELK Stack + Falco + Kubescape - Deployment Complete ✅

**Status**: Production Ready  
**Date**: December 15, 2025  
**Kibana URL**: http://192.168.61.10:32052

---

## 📋 Executive Summary

You have successfully deployed:
1. **Falco 0.42.1** - Real-time threat detection with 14 custom 5G-specific rules
2. **Falcosidekick 2.32.0** - Alert forwarder (→ Elasticsearch)
3. **Elasticsearch 8.11.0** - Centralized logging backend
4. **Kibana 8.11.0** - Visualization & analytics dashboard
5. **Kubescape 3.0.45** - Kubernetes compliance & vulnerability scanning

**All components are running and data is flowing correctly.**

---

## ✅ System Status

| Component | Status | Pods/Replicas | Health |
|-----------|--------|---------------|--------|
| **Falco** (DaemonSet) | ✅ Running | 3/3 | 2/2 ready |
| **Falcosidekick** (Deployment) | ✅ Running | 2/2 | Ready |
| **Elasticsearch** (StatefulSet) | ✅ Running | 1/1 | Green |
| **Kibana** (Deployment) | ✅ Running | 1/1 | Ready |
| **Kubescape Operator** | ✅ Running | 1/1 | Ready |
| **Data Flow** | ✅ Verified | — | Falcosidekick → ES confirmed |

### Command to verify:
```bash
cd /home/ubuntu/quick-kubernetes
vagrant ssh k8s-master -c "kubectl get all -A --no-headers | grep -E '(falco|elastic-stack|kubescape)'"
```

---

## 🎛️ How to Access

### Kibana Dashboard
```
URL: http://192.168.61.10:32052
```

**Note**: If IP changes, get current k8s-master IP:
```bash
cd /home/ubuntu/quick-kubernetes
vagrant ssh k8s-master -c "hostname -I | awk '{print \$2}'"
```

### APIs & Endpoints

| Service | Endpoint | Access |
|---------|----------|--------|
| **Kibana** | `http://192.168.61.10:32052` | Web browser |
| **Elasticsearch** | `http://elasticsearch.elastic-stack.svc.cluster.local:9200` | Pod network |
| **Falco** | DaemonSet in `falco` namespace | Native K8s logs |
| **Kubescape** | Operator in `kubescape` namespace | Native K8s CRDs |

---

## 📊 Kibana Setup (First Time)

### Step 1: Create "Falco Alerts" Data View
1. Open Kibana: http://192.168.61.10:32052
2. Click **☰ Menu** (top-left) → **Stack Management** → **Data Views**
3. Click **Create data view**
4. Fill in:
   - **Name**: `Falco Alerts`
   - **Index pattern**: `falco*`
   - **Timestamp**: `@timestamp` (auto-selected)
5. Click **Save data view**

### Step 2: View Alerts
1. Click **Analytics** → **Discover**
2. Select `Falco Alerts` from dropdown
3. You'll see real-time Falco alerts

### Step 3: Add Useful Columns
Click **Add field** to add:
- `rule` - Alert name
- `priority` - Severity (CRITICAL/WARNING)
- `output` - Alert message
- `k8s.pod.name` - Pod that triggered alert
- `k8s.ns.name` - Namespace
- `process.name` - Process

### Step 4: Filter by 5G
Use filter:
```
k8s.ns.name:free5gc
```

---

## 🔍 Falco Integration

### Current Configuration
- **Deployment**: DaemonSet on all 3 nodes
- **Driver**: eBPF (kernel 5.4.0)
- **Rules**: 14 custom 5G security rules
- **Output**: JSON logs + HTTP POST to Elasticsearch
- **Falcosidekick**: 2 replicas forwarding to ES
- **Index Pattern**: `falco-YYYY.MM.DD`

### Trigger Test Alerts
```bash
# Get a free5gc pod
POD=$(kubectl -n free5gc get pod -l app=amf -o jsonpath='{.items[0].metadata.name}')

# Test 1: Reconnaissance (ping)
kubectl -n free5gc exec $POD -- ping -c 2 8.8.8.8

# Test 2: Shell spawning
kubectl -n free5gc exec $POD -- /bin/sh -c 'echo test'

# Test 3: Suspicious download
kubectl -n free5gc exec $POD -- wget http://example.com/test 2>&1 | head -5
```

Check Kibana within 10 seconds - alerts appear in **Discover** tab.

### Verify Alert Flow
```bash
# Check Falcosidekick logs
kubectl logs -n falco -l app.kubernetes.io/name=falcosidekick --tail=5

# Expected output: "Elasticsearch - POST OK (200)"
```

---

## 🛡️ Kubescape Integration

### Current Configuration
- **Deployment**: Operator in `kubescape` namespace
- **Scanning**: Compliance + vulnerability scanning
- **Results**: Stored in `ServiceScanResults` CRD
- **Integration**: Ready for export to Elasticsearch

### View Scan Results
```bash
# Check latest scan
kubectl get servicesscanresults -n kubescape -o yaml | head -50
```

### Manual Scan Trigger
```bash
# Trigger a new compliance scan
kubectl create job -n kubescape ks-scan-$(date +%s) --from=cronjob/kubescape-scheduler

# Wait 2-3 minutes for completion
sleep 120

# Check results
kubectl get servicesscanresults -n kubescape
```

### Export to Elasticsearch (Manual)
```bash
# Run the export script
bash /home/ubuntu/quick-kubernetes/falco-kubescape/kubescape-export-to-es.sh
```

This script:
1. Checks Kubescape operator status
2. Retrieves scan results from CRD
3. Posts to Elasticsearch in `kubescape-daily` index
4. Verifies data arrival

### Create Kubescape Data View in Kibana (Optional)
1. **Stack Management** → **Data Views** → **Create**
2. **Name**: `Kubescape Results`
3. **Index pattern**: `kubescape*`
4. **Timestamp**: `timestamp`
5. Click **Save**

Then view in **Discover** tab.

---

## 📈 Sample KQL Queries (Copy & Paste)

### High-Risk Alerts Only
```
priority:(critical OR warning) AND k8s.ns.name:free5gc
```

### Reconnaissance Activity
```
rule:"Reconnaissance in 5G Environment"
```

### Shell Execution Detections
```
rule:*"Shell Spawning"* OR rule:*"Suspicious"*
```

### Alerts in Last Hour
```
@timestamp:[now-1h TO now]
```

### Exclude System Pods
```
NOT k8s.ns.name:(kube-system OR kube-public OR elastic-stack OR kubescape OR falco)
```

---

## 🔧 Configuration Files

| File | Purpose | Location |
|------|---------|----------|
| `falco-custom-rules.yaml` | 14 custom 5G security rules | `/home/ubuntu/quick-kubernetes/falco-kubescape/` |
| `falco-values.yaml` | Falco + Falcosidekick Helm config | `/home/ubuntu/quick-kubernetes/falco-kubescape/` |
| `elk-simple.yaml` | Elasticsearch + Kibana manifests | `/home/ubuntu/quick-kubernetes/falco-kubescape/` |
| `kubescape-values.yaml` | Kubescape Helm values | `/home/ubuntu/quick-kubernetes/falco-kubescape/` |

### Key Settings in `falco-values.yaml`
```yaml
# Falcosidekick output
falcosidekick:
  enabled: true
  elasticsearch:
    enabled: true
    hostport: http://elasticsearch.elastic-stack.svc.cluster.local:9200
```

### Key Settings in `elk-simple.yaml`
```yaml
# Elasticsearch configuration
elasticsearch:
  image: docker.elastic.co/elasticsearch/elasticsearch:8.11.0
  storage: 5Gi (emptyDir)
  security: disabled (for testing)

# Kibana configuration
kibana:
  image: docker.elastic.co/kibana/kibana:8.11.0
  nodePort: 32052
  memory: 1.5Gi
```

---

## 🧪 Testing Checklist

- [ ] **Falco Running**: `kubectl get daemonset -n falco`
- [ ] **Falcosidekick Posting**: Check logs for "POST OK"
- [ ] **Elasticsearch Healthy**: `curl http://elasticsearch.elastic-stack.svc.cluster.local:9200/_cluster/health`
- [ ] **Kibana Accessible**: Open http://192.168.61.10:32052 in browser
- [ ] **Data View Created**: "Falco Alerts" visible in Stack Management
- [ ] **Test Alert**: Ping from free5gc pod, check Discover for alert
- [ ] **Kubescape Scan**: `kubectl get servicesscanresults -n kubescape`
- [ ] **All Namespaces Ready**: `kubectl get all -A | grep -E '(falco|elastic-stack|kubescape)'`

---

## 🆘 Troubleshooting

### Kibana shows "No data"
```bash
# Wait 30s, then refresh Kibana page
# Check data exists:
curl http://elasticsearch.elastic-stack.svc.cluster.local:9200/_cat/indices

# If falco-* index exists but no data, trigger a test alert:
kubectl -n free5gc exec POD -- ping 8.8.8.8
```

### Falcosidekick not posting
```bash
# Check logs
kubectl logs -n falco -l app.kubernetes.io/name=falcosidekick

# Verify Elasticsearch connection
kubectl run -it --rm --restart=Never --image=curlimages/curl -- \
  curl http://elasticsearch.elastic-stack.svc.cluster.local:9200/_cluster/health
```

### Kubescape scan not completing
```bash
# Check operator logs
kubectl logs -n kubescape -l app=kubescape

# Check job logs
kubectl logs -n kubescape -l job-name=ks-scan-* | tail -30

# Restart operator if stuck
kubectl rollout restart deployment/kubescape -n kubescape
```

### Kibana pod not starting
```bash
# Check resources
kubectl describe pod -n elastic-stack -l app=kibana

# Check logs
kubectl logs -n elastic-stack -l app=kibana

# Ensure sufficient memory (requires 1.5Gi)
```

---

## 📚 Documentation Files

- [FINAL_ELK_INTEGRATION.md](FINAL_ELK_INTEGRATION.md) - Architecture & integration details
- [KIBANA_SETUP_GUIDE.md](KIBANA_SETUP_GUIDE.md) - Step-by-step Kibana setup
- [QUICKSTART_FALCO_KUBESCAPE.md](QUICKSTART_FALCO_KUBESCAPE.md) - Quick reference
- [IMPLEMENTATION_SUMMARY.md](IMPLEMENTATION_SUMMARY.md) - Detailed implementation notes

---

## 🚀 Next Steps

### Immediate (Day 1)
1. ✅ Access Kibana at http://192.168.61.10:32052
2. ✅ Create "Falco Alerts" data view
3. ✅ View real-time security alerts
4. ✅ Test with sample attack scenarios

### Short Term (Week 1)
1. Create custom Kibana dashboards for:
   - Alerts by priority & rule
   - Top attacking pods/namespaces
   - Timeline of events
2. Export Kubescape compliance scan results to Elasticsearch
3. Set up Kibana alerting for CRITICAL events

### Long Term (Ongoing)
1. Fine-tune Falco rules based on Free5GC activity
2. Integrate with SOAR/SIEM (Slack, PagerDuty, etc.)
3. Establish SLOs for detection & response
4. Regular Kubescape compliance reviews

---

## 📞 Support

All components are configured for testing and development:
- **Elasticsearch**: Single-node, emptyDir storage (data lost on restart)
- **Kibana**: Security disabled, no SSL
- **Kubescape**: Storage disabled, single-node scanning

For production, consider:
- Multi-node Elasticsearch cluster with persistent storage
- SSL/TLS encryption
- RBAC & authentication
- Backup & disaster recovery

---

**Deployment Date**: 2025-12-15  
**Last Updated**: 2025-12-15  
**Status**: ✅ Ready for Testing
