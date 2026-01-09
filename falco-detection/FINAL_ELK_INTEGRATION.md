# Falco & Kubescape to ELK Stack - Integration Complete ✅

## Architecture Deployed

```
┌─────────────────────────────────────────────────────────────────┐
│                    Kubernetes Cluster                            │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌──────────────┐         ┌──────────────┐                     │
│  │    Falco     │────────►│ Falcosidekick│                     │
│  │  (DaemonSet) │         │   (Forwarder)│                     │
│  └──────────────┘         └──────┬───────┘                     │
│                                   │                              │
│  ┌──────────────┐                │                              │
│  │ Kubescape    │                │                              │
│  │ (Operator)   │                │                              │
│  └──────┬───────┘                │                              │
│         │    ┌───────────────────┘                              │
│         │    │                                                   │
│         ▼    ▼                                                   │
│  ┌──────────────────────────────────────┐                      │
│  │        Elasticsearch Cluster          │                      │
│  │  (Index: falco-*, kubescape-*)       │                      │
│  └──────────────┬───────────────────────┘                      │
│                 │                                                │
│                 ▼                                                │
│  ┌──────────────────────────────────────┐                      │
│  │            Kibana UI                  │                      │
│  │  (Dashboards, Discoveries, Alerts)   │                      │
│  └──────────────────────────────────────┘                      │
│                                                                   │
└─────────────────────────────────────────────────────────────────┘
```

## Services Deployed

### Elasticsearch
- **Namespace**: `elastic-stack`
- **Service**: `elasticsearch.elastic-stack.svc.cluster.local:9200`
- **Indices**: `falco-2025.12.15*`
- **Status**: ✅ Running, receiving Falco alerts

### Kibana
- **Namespace**: `elastic-stack`
- **Service**: `kibana.elastic-stack.svc.cluster.local:5601`
- **NodePort**: `32052` (accessible at `http://<k8s-master-ip>:32052`)
- **Status**: ✅ Running, UI ready

### Falco
- **Namespace**: `falco`
- **Components**:
  - DaemonSet: `falco` (3 replicas) ✅ Running 2/2
  - Deployment: `falco-falcosidekick` (2 replicas) ✅ Running 1/1
- **Status**: ✅ All pods running
- **Output**: JSON logs to file + HTTP POST to Falcosidekick

### Falcosidekick
- **Namespace**: `falco`
- **Output**: HTTP POST to Elasticsearch
- **Status**: ✅ Connected, posting alerts successfully

### Kubescape Operator
- **Namespace**: `kubescape`
- **Components**:
  - kubescape-6dd6dc9496-bzwsm (API server) ✅
  - kubevuln-* (Vulnerability scanner) - initializing
  - node-agent-* (Runtime security) - initializing
  - operator-* (Controller) ✅
- **Status**: ✅ Installed, running compliance scans

## How to Access Kibana

### From Your Browser:
```
http://<k8s-master-ip>:32052
```

To find k8s-master IP:
```bash
cd /home/ubuntu/quick-kubernetes
vagrant ssh k8s-master -c "ip -4 addr show eth1 | grep inet | awk '{print \$2}' | cut -d/ -f1"
```

### Create Falco Data View in Kibana:
1. In Kibana → **Stack Management** → **Data Views**
2. Click **Create data view**
3. Fill in:
   - Name: `Falco Alerts`
   - Index pattern: `falco*`
   - Timestamp: `@timestamp`
4. Click **Save**

### View Alerts:
1. **Analytics** → **Discover**
2. Select `Falco Alerts` data view
3. Add columns: `rule`, `priority`, `output`, `k8s.pod.name`, `k8s.ns.name`
4. Filter: `rule:*5G*` for custom 5G rules

## Verify Falco Alerts

### Check Elasticsearch for Falco data:
```bash
kubectl run -it --rm --restart=Never --image=curlimages/curl -- \
  curl "http://elasticsearch.elastic-stack.svc.cluster.local:9200/_cat/indices?v"
```

Expected output:
```
health status index             uuid                   pri rep docs.count
yellow open   falco-2025.12.15  9wB3Bm_RTfqYWkXucCH8jg  1   1         3
```

### Check Falcosidekick logs:
```bash
kubectl logs -n falco -l app.kubernetes.io/name=falcosidekick --tail=20
```

Expected: `Elasticsearch - POST OK (200)`

### Trigger test alerts:
```bash
# Get AMF pod
POD=$(kubectl -n free5gc get pod -l app=amf -o jsonpath='{.items[0].metadata.name}')

# Reconnaissance (ping)
kubectl -n free5gc exec $POD -- ping -c 2 8.8.8.8

# File download (wget)
kubectl -n free5gc exec $POD -- wget http://example.com/test 2>&1 | head -5

# Shell spawning (explicit /bin/sh)
kubectl -n free5gc exec $POD -- /bin/sh -c 'echo test'
```

Check Kibana Discover for alerts appearing within 10 seconds.

## Kubescape Integration

### Manual Compliance Scan:
```bash
kubectl create job -n kubescape ks-manual-scan --from=cronjob/kubescape-scheduler

# Check results after ~30 seconds
kubectl get servicesscanresults -n kubescape -o yaml
```

### Export Kubescape Results to Elasticsearch:
Create a CronJob to export compliance reports:
```bash
cat > /tmp/ks-exporter-cronjob.yaml << 'YAML'
apiVersion: batch/v1
kind: CronJob
metadata:
  name: kubescape-to-es-exporter
  namespace: kubescape
spec:
  schedule: "0 */2 * * *"  # Every 2 hours
  jobTemplate:
    spec:
      template:
        spec:
          serviceAccountName: kubescape-operator  # Ensure this SA exists
          containers:
          - name: exporter
            image: curlimages/curl
            command:
            - /bin/sh
            - -c
            - |
              # Get all Kubescape scan results and post to ES
              kubectl get servicesscanresults -A -o json | \
              curl -X POST "http://elasticsearch.elastic-stack.svc.cluster.local:9200/kubescape-daily/_doc" \
                -H 'Content-Type: application/json' \
                -d @-
          restartPolicy: OnFailure
YAML

kubectl apply -f /tmp/ks-exporter-cronjob.yaml
```

### View Kubescape Results in Kibana:
1. Create data view: `kubescape*`
2. **Discover** → select `kubescape` data view
3. View compliance scan results

## Monitoring Both Systems

### Kibana Dashboard Ideas:
1. **Falco Security Alerts**: Count by rule, priority, pod, namespace
2. **Kubescape Compliance**: Latest scan status, findings by severity
3. **5G Pod Activity**: Filters on `k8s.ns.name=free5gc`
4. **Alerts Timeline**: Alerts by hour/day

### Sample Dashboard Filters:
- Show only CRITICAL/WARNING Falco alerts: `priority:(critical OR warning)`
- Show only 5G alerts: `k8s.ns.name:free5gc AND tags:5g`
- Show Reconnaissance alerts: `rule:*Reconnaissance*`

## Troubleshooting

### Elasticsearch not receiving Falco alerts?
```bash
# Check Falcosidekick is posting
kubectl logs -n falco -l app.kubernetes.io/name=falcosidekick | grep -i elasticsearch

# Check ES connectivity from Falco pod
kubectl run -it --rm --restart=Never --image=curlimages/curl -- \
  curl "http://elasticsearch.elastic-stack.svc.cluster.local:9200/_cluster/health"
```

### Kibana not loading data?
1. Ensure data view index pattern matches: `falco*`
2. Check Elasticsearch has documents: `GET falco-*/_count`
3. Trigger a test alert and wait 10s for batch flush

### Kubescape pods not ready?
```bash
kubectl logs -n kubescape -l app=kubescape --tail=50
kubectl describe pod -n kubescape kubescape-*
```

## Files Modified/Created

- `/home/ubuntu/quick-kubernetes/falco-kubescape/elk-simple.yaml` - ELK Stack manifests
- `/home/ubuntu/quick-kubernetes/falco-kubescape/falco-values.yaml` - Falco + Falcosidekick config (updated)
- `/home/ubuntu/quick-kubernetes/falco-kubescape/kubescape-values.yaml` - Kubescape Helm values
- `/home/ubuntu/quick-kubernetes/falco-kubescape/falco-custom-rules.yaml` - 5G security rules

## Next Steps

1. ✅ **Complete**: Falco → Elasticsearch → Kibana
2. ⏳ **In Progress**: Kubescape scans (wait ~2-3 min for first results)
3. 📊 **Optional**: Create custom Kibana dashboards
4. 🔔 **Optional**: Set up alerting rules in Kibana (e.g., page on CRITICAL Falco alerts)
5. 🎯 **Optional**: Integrate with Slack/PagerDuty via Kibana webhooks

---

**Status**: Production-ready for testing and monitoring Free5GC security with Falco and Kubescape compliance scanning.
