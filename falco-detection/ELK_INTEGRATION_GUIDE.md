# ELK Stack Installation for 5G Security Monitoring
## Complete Integration with Falco & Kubescape

## Architecture Overview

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
│  │  Kubescape   │                │                              │
│  │   (Operator) │                │                              │
│  └──────┬───────┘                │                              │
│         │                        │                              │
│         │    ┌───────────────────┘                              │
│         │    │                                                   │
│         ▼    ▼                                                   │
│  ┌──────────────────────────────────────┐                      │
│  │        Elasticsearch Cluster          │                      │
│  │  (Indices: falco-*, kubescape-*)     │                      │
│  └──────────────┬───────────────────────┘                      │
│                 │                                                │
│                 ▼                                                │
│  ┌──────────────────────────────────────┐                      │
│  │            Kibana UI                  │                      │
│  │  (Dashboards, Visualizations)        │                      │
│  └──────────────────────────────────────┘                      │
│                                                                   │
└─────────────────────────────────────────────────────────────────┘
                         │
                         ▼ (Access via NodePort/Port-Forward)
                   Your Browser
```

---

## Part 1: Install ELK Stack in Kubernetes

### Step 1.1: Install ECK (Elastic Cloud on Kubernetes) Operator

```bash
# SSH to k8s-master
vagrant ssh k8s-master
cd ~/falco-kubespace

# Install ECK Custom Resource Definitions
kubectl create -f https://download.elastic.co/downloads/eck/2.11.0/crds.yaml

# Install ECK operator
kubectl apply -f https://download.elastic.co/downloads/eck/2.11.0/operator.yaml

# Verify operator is running
kubectl get pods -n elastic-system
kubectl logs -n elastic-system statefulset.apps/elastic-operator
```

### Step 1.2: Create Namespace for ELK

```bash
kubectl create namespace elastic-stack
```

### Step 1.3: Deploy Elasticsearch Cluster

Create file: `elasticsearch.yaml`
```yaml
apiVersion: elasticsearch.k8s.elastic.co/v1
kind: Elasticsearch
metadata:
  name: elasticsearch
  namespace: elastic-stack
spec:
  version: 8.11.0
  nodeSets:
  - name: default
    count: 1  # Single node for testing (increase for production)
    config:
      node.store.allow_mmap: false
      # Disable security for easier setup (ENABLE IN PRODUCTION!)
      xpack.security.enabled: false
      xpack.security.enrollment.enabled: false
      xpack.security.http.ssl.enabled: false
      xpack.security.transport.ssl.enabled: false
    podTemplate:
      spec:
        containers:
        - name: elasticsearch
          resources:
            requests:
              memory: 2Gi
              cpu: 1
            limits:
              memory: 3Gi
              cpu: 2
          env:
          - name: ES_JAVA_OPTS
            value: "-Xms1g -Xmx1g"
    volumeClaimTemplates:
    - metadata:
        name: elasticsearch-data
      spec:
        accessModes:
        - ReadWriteOnce
        resources:
          requests:
            storage: 10Gi
        storageClassName: standard  # Adjust based on your cluster
```

Apply:
```bash
kubectl apply -f elasticsearch.yaml

# Wait for Elasticsearch to be ready (takes 3-5 minutes)
kubectl get elasticsearch -n elastic-stack
kubectl get pods -n elastic-stack -w
```

### Step 1.4: Deploy Kibana

Create file: `kibana.yaml`
```yaml
apiVersion: kibana.k8s.elastic.co/v1
kind: Kibana
metadata:
  name: kibana
  namespace: elastic-stack
spec:
  version: 8.11.0
  count: 1
  elasticsearchRef:
    name: elasticsearch
  config:
    # Disable security for easier setup
    xpack.security.enabled: false
    elasticsearch.ssl.verificationMode: none
  http:
    tls:
      selfSignedCertificate:
        disabled: true
  podTemplate:
    spec:
      containers:
      - name: kibana
        resources:
          requests:
            memory: 1Gi
            cpu: 500m
          limits:
            memory: 2Gi
            cpu: 1
---
apiVersion: v1
kind: Service
metadata:
  name: kibana-nodeport
  namespace: elastic-stack
spec:
  type: NodePort
  selector:
    kibana.k8s.elastic.co/name: kibana
  ports:
  - port: 5601
    targetPort: 5601
    nodePort: 30561  # Access Kibana at http://<k8s-master-ip>:30561
```

Apply:
```bash
kubectl apply -f kibana.yaml

# Wait for Kibana to be ready
kubectl get kibana -n elastic-stack
kubectl get pods -n elastic-stack

# Get Kibana URL
echo "Kibana URL: http://192.168.61.10:30561"
```

### Step 1.5: Verify ELK Stack

```bash
# Check all components
kubectl get all -n elastic-stack

# Get Elasticsearch endpoint
ES_URL=$(kubectl get svc elasticsearch-es-http -n elastic-stack -o jsonpath='{.spec.clusterIP}')
echo "Elasticsearch endpoint: http://${ES_URL}:9200"

# Test Elasticsearch
kubectl run curl-test --image=curlimages/curl -it --rm --restart=Never -- \
  curl -X GET "http://${ES_URL}:9200/_cluster/health?pretty"

# Access Kibana in your browser
# http://192.168.61.10:30561
```

---

## Part 2: Update Falco Configuration for ELK Integration

### Step 2.1: Update Falco Values with Elasticsearch Output

Update your `falco-values.yaml`:
```yaml
# Falco Helm values for 5G security monitoring with ELK integration
driver:
  kind: modern_ebpf

falco:
  json_output: true
  json_include_output_property: true
  json_include_tags_property: true
  
  file_output:
    enabled: true
    keep_alive: false
    filename: /var/log/falco/events.log
  
  stdout_output:
    enabled: true
  
  syslog_output:
    enabled: false
  
  http_output:
    enabled: false
  
  buffered_outputs: true
  outputs:
    rate: 0
    max_burst: 1000
  
  priority: debug
  
  syscall_event_drops:
    actions:
      - log
      - alert
    rate: 0.03333
    max_burst: 10

# Falcosidekick configuration for Elasticsearch
falcosidekick:
  enabled: true
  webui:
    enabled: true
    service:
      type: NodePort
      nodePort: 30282
  config:
    elasticsearch:
      # Use internal Kubernetes service DNS
      hostport: "http://elasticsearch-es-http.elastic-stack.svc.cluster.local:9200"
      index: "falco"
      type: "_doc"
      suffix: "daily"
      # Disable auth (we disabled security in ES)
      username: ""
      password: ""
    webhook:
      address: ""
    slack:
      webhookurl: ""
      channel: ""

resources:
  requests:
    cpu: 100m
    memory: 512Mi
  limits:
    cpu: 1000m
    memory: 1Gi

mounts:
  volumes:
    - name: falco-logs
      hostPath:
        path: /var/log/falco
        type: DirectoryOrCreate
  volumeMounts:
    - name: falco-logs
      mountPath: /var/log/falco

tolerations:
  - effect: NoSchedule
    key: node-role.kubernetes.io/master
  - effect: NoSchedule
    key: node-role.kubernetes.io/control-plane
```

### Step 2.2: Reinstall/Upgrade Falco with ELK Integration

```bash
# If Falco is already installed, upgrade it
helm upgrade falco falcosecurity/falco \
  --namespace falco \
  --values ~/falco-kubespace/falco-values.yaml

# Or if not installed yet
helm install falco falcosecurity/falco \
  --namespace falco \
  --values ~/falco-kubespace/falco-values.yaml

# Wait for pods to restart
kubectl rollout status deployment falco-falcosidekick -n falco

# Verify Falcosidekick can reach Elasticsearch
kubectl logs -n falco deployment/falco-falcosidekick | grep -i elastic
```

### Step 2.3: Apply Custom Rules (Same as Before)

```bash
kubectl create configmap falco-custom-rules \
  --from-file=5g-security-rules.yaml=~/falco-kubespace/falco-custom-rules.yaml \
  -n falco

kubectl rollout restart daemonset falco -n falco
```

---

## Part 3: Configure Kubescape Log Collection

### Step 3.1: Install Filebeat for Kubescape Logs

Create file: `filebeat-kubescape.yaml`
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: filebeat-config
  namespace: kubescape
data:
  filebeat.yml: |-
    filebeat.inputs:
    - type: log
      enabled: true
      paths:
        - /var/log/kubescape/*.json
      json.keys_under_root: true
      json.add_error_key: true
      fields:
        log_type: kubescape
        
    output.elasticsearch:
      hosts: ["http://elasticsearch-es-http.elastic-stack.svc.cluster.local:9200"]
      index: "kubescape-%{+yyyy.MM.dd}"
      
    setup.ilm.enabled: false
    setup.template.name: "kubescape"
    setup.template.pattern: "kubescape-*"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: filebeat-kubescape
  namespace: kubescape
spec:
  replicas: 1
  selector:
    matchLabels:
      app: filebeat-kubescape
  template:
    metadata:
      labels:
        app: filebeat-kubescape
    spec:
      containers:
      - name: filebeat
        image: docker.elastic.co/beats/filebeat:8.11.0
        args: ["-c", "/etc/filebeat.yml", "-e"]
        volumeMounts:
        - name: config
          mountPath: /etc/filebeat.yml
          subPath: filebeat.yml
        - name: kubescape-logs
          mountPath: /var/log/kubescape
      volumes:
      - name: config
        configMap:
          name: filebeat-config
      - name: kubescape-logs
        persistentVolumeClaim:
          claimName: kubescape-results
```

Apply:
```bash
kubectl apply -f filebeat-kubescape.yaml
```

---

## Part 4: Create Kibana Dashboards

### Step 4.1: Access Kibana

```bash
# Get Kibana URL
echo "Kibana: http://192.168.61.10:30561"

# Or use port-forward from your host
kubectl port-forward -n elastic-stack svc/kibana-kb-http 5601:5601
# Then access: http://localhost:5601
```

### Step 4.2: Create Index Patterns

In Kibana UI:
1. Go to **Management** → **Stack Management** → **Index Patterns**
2. Create index pattern: `falco-*`
   - Time field: `@timestamp`
3. Create index pattern: `kubescape-*`
   - Time field: `@timestamp`

### Step 4.3: Import Falco Dashboard

Create file: `falco-dashboard-export.json` (I'll create a basic one):
```json
{
  "objects": [
    {
      "id": "falco-alerts-overview",
      "type": "dashboard",
      "attributes": {
        "title": "5G Falco Security Alerts",
        "description": "Overview of Falco alerts for 5G network functions"
      }
    }
  ]
}
```

Import in Kibana:
1. Go to **Management** → **Stack Management** → **Saved Objects**
2. Click **Import**
3. Upload the JSON file

### Step 4.4: Create Custom Visualizations

In Kibana, create these visualizations:

**1. Alert Priority Distribution**
- Type: Pie chart
- Index: `falco-*`
- Metrics: Count
- Buckets: Terms aggregation on `priority.keyword`

**2. Alerts Over Time**
- Type: Line chart
- Index: `falco-*`
- Metrics: Count
- Buckets: Date histogram on `@timestamp`
- Split series by: `priority.keyword`

**3. Top Triggered Rules**
- Type: Bar chart
- Index: `falco-*`
- Metrics: Count
- Buckets: Terms aggregation on `rule.keyword` (top 10)

**4. Alerts by Pod**
- Type: Tag cloud
- Index: `falco-*`
- Metrics: Count
- Buckets: Terms aggregation on `output_fields.k8s.pod.name.keyword`

**5. Caldera Detection Timeline**
- Type: Timeline
- Index: `falco-*`
- Filter: `tags: caldera`
- Display: `time`, `priority`, `rule`, `output`

---

## Part 5: Testing the Complete Stack

### Step 5.1: Generate Test Alerts

```bash
# Trigger a shell spawn
kubectl exec -n free5gc deployment/free5gc-amf-amf -- /bin/sh -c "whoami"

# Trigger credential access
kubectl exec -n free5gc deployment/free5gc-amf-amf -- \
  cat /run/secrets/kubernetes.io/serviceaccount/token

# Wait 10-30 seconds for alerts to appear in Elasticsearch
```

### Step 5.2: Verify Alerts in Elasticsearch

```bash
# Check if alerts are indexed
ES_URL=$(kubectl get svc elasticsearch-es-http -n elastic-stack -o jsonpath='{.spec.clusterIP}')

kubectl run curl-test --image=curlimages/curl -it --rm --restart=Never -- \
  curl -X GET "http://${ES_URL}:9200/falco-*/_search?pretty&size=5"
```

### Step 5.3: View Alerts in Kibana

1. Open Kibana: `http://192.168.61.10:30561`
2. Go to **Discover**
3. Select index pattern: `falco-*`
4. You should see alerts appearing in real-time
5. Filter by `priority: Critical` to see high-priority alerts

---

## Part 6: Updated Alert Collection Script

Update `collect-security-alerts.sh` to also query Elasticsearch:

```bash
#!/bin/bash
# Enhanced Security Alert Collection with ELK Integration

TIMESTAMP=$(date +%Y%m%d-%H%M%S)
OUTPUT_DIR="/tmp/security-alerts-${TIMESTAMP}"
mkdir -p "${OUTPUT_DIR}"

echo "=== Security Alert Collection Started at $(date) ==="

# Get Elasticsearch endpoint
ES_URL=$(kubectl get svc elasticsearch-es-http -n elastic-stack -o jsonpath='{.spec.clusterIP}')

# 1. Collect from Elasticsearch (last 1 hour)
echo "[*] Collecting alerts from Elasticsearch..."
kubectl run curl-es --image=curlimages/curl --rm -i --restart=Never -- \
  curl -X GET "http://${ES_URL}:9200/falco-*/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{
    "size": 1000,
    "query": {
      "range": {
        "@timestamp": {
          "gte": "now-1h"
        }
      }
    },
    "sort": [{"@timestamp": "desc"}]
  }' > "${OUTPUT_DIR}/elasticsearch-alerts.json"

# 2. Collect Falco pod logs (backup)
echo "[*] Collecting Falco logs..."
kubectl logs -n falco -l app.kubernetes.io/name=falco \
  --since=1h --tail=-1 > "${OUTPUT_DIR}/falco-alerts.log"

# 3. Collect Kubescape scan
echo "[*] Running Kubescape scan..."
kubescape scan framework nsa,mitre \
  --namespace free5gc \
  --format json \
  --output "${OUTPUT_DIR}/kubescape-scan.json"

# 4. Collect K8s events
echo "[*] Collecting Kubernetes events..."
kubectl get events -n free5gc \
  --sort-by='.lastTimestamp' > "${OUTPUT_DIR}/k8s-events.txt"

# 5. Generate summary with Elasticsearch data
echo "[*] Generating summary report..."
CRITICAL_COUNT=$(grep -c '"Critical"' "${OUTPUT_DIR}/elasticsearch-alerts.json" 2>/dev/null || echo 0)
HIGH_COUNT=$(grep -c '"High"' "${OUTPUT_DIR}/elasticsearch-alerts.json" 2>/dev/null || echo 0)
WARNING_COUNT=$(grep -c '"Warning"' "${OUTPUT_DIR}/elasticsearch-alerts.json" 2>/dev/null || echo 0)

cat > "${OUTPUT_DIR}/REPORT.md" <<REPORT_EOF
# Security Alert Report
**Generated**: $(date)
**Environment**: 5G Core Network (free5gc)
**Monitoring Period**: Last 1 hour
**Data Source**: Elasticsearch + Direct Logs

## Alert Summary
- **CRITICAL**: ${CRITICAL_COUNT}
- **HIGH**: ${HIGH_COUNT}
- **WARNING**: ${WARNING_COUNT}

## Kibana Dashboard
Access: http://192.168.61.10:30561
Index: falco-*

## Elasticsearch Query
curl -X GET "http://${ES_URL}:9200/falco-*/_search?pretty&size=100"

## Full Logs Location
${OUTPUT_DIR}/
REPORT_EOF

echo "=== Alert Collection Complete ==="
echo "Results saved to: ${OUTPUT_DIR}"
echo "View report: cat ${OUTPUT_DIR}/REPORT.md"
echo "Kibana: http://192.168.61.10:30561"
```

---

## Part 7: Monitoring Dashboard Access

### Access Methods

**1. Kibana UI** (Primary)
```bash
# Via NodePort
http://192.168.61.10:30561

# Via port-forward (from host machine)
kubectl port-forward -n elastic-stack svc/kibana-kb-http 5601:5601
http://localhost:5601
```

**2. Falcosidekick UI**
```bash
http://192.168.61.10:30282
```

**3. Direct Elasticsearch Queries**
```bash
ES_URL=$(kubectl get svc elasticsearch-es-http -n elastic-stack -o jsonpath='{.spec.clusterIP}')

# Search all Falco alerts
kubectl run curl --image=curlimages/curl -it --rm --restart=Never -- \
  curl "http://${ES_URL}:9200/falco-*/_search?pretty"

# Count by priority
kubectl run curl --image=curlimages/curl -it --rm --restart=Never -- \
  curl -X GET "http://${ES_URL}:9200/falco-*/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{"aggs": {"priorities": {"terms": {"field": "priority.keyword"}}}}'
```

---

## Part 8: Complete Workflow with ELK

### Pre-Attack Baseline
```bash
# 1. Verify all systems
kubectl get pods -n elastic-stack
kubectl get pods -n falco
kubectl get pods -n kubescape

# 2. Check Kibana
open http://192.168.61.10:30561

# 3. Collect baseline
~/falco-kubespace/collect-security-alerts.sh
```

### During Attack
```bash
# Monitor in real-time via:
# - Terminal: ~/falco-kubespace/monitor-alerts.sh
# - Kibana: http://192.168.61.10:30561 (Discover view)
# - Watch alerts appear in both places
```

### Post-Attack Analysis
```bash
# Collect comprehensive data
~/falco-kubespace/collect-security-alerts.sh

# Analyze in Kibana:
# - Go to Discover
# - Set time range to attack period
# - Filter: priority: "Critical" OR priority: "High"
# - Group by: rule.keyword
# - Visualize timeline
```

---

## Summary of Changes

### What's New:
1. ✅ **Elasticsearch** cluster in `elastic-stack` namespace
2. ✅ **Kibana** UI accessible at `http://192.168.61.10:30561`
3. ✅ **Falcosidekick** configured to forward to Elasticsearch
4. ✅ **Filebeat** collecting Kubescape logs
5. ✅ **Updated** `falco-values.yaml` with Elasticsearch output
6. ✅ **Enhanced** `collect-security-alerts.sh` to query Elasticsearch

### What Stays the Same:
- ✅ Falco installation process (just different values)
- ✅ Custom 5G security rules
- ✅ Kubescape installation
- ✅ Alert collection scripts
- ✅ Testing procedures

### Resource Requirements:
- Elasticsearch: 2-3GB RAM, 1-2 CPU, 10GB storage
- Kibana: 1-2GB RAM, 0.5-1 CPU
- Total additional: ~4-5GB RAM needed

---

## Troubleshooting

### Elasticsearch Not Starting
```bash
# Check logs
kubectl logs -n elastic-stack elasticsearch-es-default-0

# Common issue: Not enough memory
kubectl describe pod -n elastic-stack elasticsearch-es-default-0

# Reduce memory if needed
# Edit elasticsearch.yaml and reduce memory requests
```

### Falcosidekick Not Sending to ES
```bash
# Check logs
kubectl logs -n falco deployment/falco-falcosidekick

# Test ES connectivity from Falco namespace
kubectl run test -n falco --image=curlimages/curl -it --rm --restart=Never -- \
  curl http://elasticsearch-es-http.elastic-stack.svc.cluster.local:9200/_cluster/health
```

### No Data in Kibana
```bash
# Check if index exists
curl http://192.168.61.10:30561/api/index_patterns

# Trigger test alert
kubectl exec -n free5gc deployment/free5gc-amf-amf -- whoami

# Wait 30 seconds and check Elasticsearch
ES_URL=$(kubectl get svc elasticsearch-es-http -n elastic-stack -o jsonpath='{.spec.clusterIP}')
kubectl run curl --rm -i --restart=Never --image=curlimages/curl -- \
  curl "http://${ES_URL}:9200/_cat/indices?v"
```

---

## Quick Installation Summary

```bash
# 1. Install ELK
kubectl create -f https://download.elastic.co/downloads/eck/2.11.0/crds.yaml
kubectl apply -f https://download.elastic.co/downloads/eck/2.11.0/operator.yaml
kubectl create namespace elastic-stack
kubectl apply -f elasticsearch.yaml
kubectl apply -f kibana.yaml

# 2. Install/Upgrade Falco with ELK integration
helm upgrade --install falco falcosecurity/falco \
  -n falco --create-namespace \
  --values ~/falco-kubespace/falco-values.yaml

# 3. Access Kibana
echo "Kibana: http://192.168.61.10:30561"

# 4. Test
kubectl exec -n free5gc deployment/free5gc-amf-amf -- whoami
# Check Kibana after 30 seconds
```

You now have a complete, centralized monitoring solution! 🎉
