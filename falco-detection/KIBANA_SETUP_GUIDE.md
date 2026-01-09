# Kibana Quick Setup Guide

## 🎯 Access Kibana

Open in browser:
```
http://<k8s-master-ip>:32052
```

To find your k8s-master IP:
```bash
cd /home/ubuntu/quick-kubernetes
vagrant ssh k8s-master -c "hostname -I | awk '{print \$2}'"
# or
vagrant ssh-config k8s-master | grep HostName
```

---

## 📊 Create Data Views

### Data View 1: Falco Alerts (Primary)

1. Click **☰ Menu** (top-left)
2. Go to **Stack Management** → **Data Views**
3. Click **Create data view** (blue button)
4. Fill in:
   - **Name**: `Falco Alerts`
   - **Index pattern**: `falco*`
   - **Timestamp field**: `@timestamp` (auto-selected)
5. Click **Save data view**

### Data View 2: Kubescape Scans (Optional, after results appear)

1. Repeat steps 1-3
2. Fill in:
   - **Name**: `Kubescape Results`
   - **Index pattern**: `kubescape*`
   - **Timestamp field**: `timestamp`
3. Click **Save data view**

---

## 🔍 View & Filter Alerts

### Discover Tab (View All Alerts)
1. Click **Analytics** → **Discover**
2. Select `Falco Alerts` from dropdown
3. See all Falco alerts in real-time

### Add Useful Columns
Click **Add field** and add:
- `rule` - Alert rule name
- `priority` - Alert severity (CRITICAL, WARNING, etc)
- `output` - Alert message
- `k8s.pod.name` - Pod that triggered alert
- `k8s.ns.name` - Namespace
- `k8s.container.name` - Container name
- `process.name` - Process that triggered alert
- `process.args` - Process arguments

### Filter by Priority
In the filter bar, add:
```
priority:(critical OR warning)
```

### Filter by 5G Alerts Only
```
k8s.ns.name:free5gc AND rule:*5G*
```

### Filter by Specific Rule
```
rule:"Reconnaissance in 5G Environment"
```

### Filter by Time Range
Click time picker (top-right) and select:
- Last 15 minutes (for recent activity)
- Last 1 hour (for testing)
- Last 24 hours (for daily review)

---

## 📈 Create a Simple Dashboard

1. From Discover, click **Save** (top-right)
   - Choose **Save as new** → **Dashboard**
   - Name: "Falco Security Dashboard"
   - This saves your current view as a dashboard panel
2. Click **Edit Dashboard** to add more panels:
   - **Alerts by Priority** - Pie chart of rule priorities
   - **Alerts by Namespace** - Bar chart by k8s.ns.name
   - **Top Rules** - Bar chart of most-fired rules
   - **Timeline** - Area chart of alerts over time

---

## 🚨 Set Up Alerting (Optional)

1. In Discover, click **Alerts & Actions** → **Create Alert**
2. Configure:
   - **Name**: "Critical Falco Alert"
   - **Condition**: When `priority:(critical)` returns > 0 results
   - **Action**: Email / Slack / Webhook
3. Save alert

---

## 📝 Sample KQL Queries (Copy & Paste)

**High-Risk Alerts:**
```
priority:(critical OR warning) AND k8s.ns.name:free5gc
```

**Shell Execution Detections:**
```
rule:*"Shell Spawning"* OR rule:*"Suspicious"*
```

**Reconnaissance Activity:**
```
rule:"Reconnaissance in 5G Environment"
```

**By Pod Name:**
```
k8s.pod.name:amf* OR k8s.pod.name:smf*
```

**Last Hour:**
```
@timestamp:[now-1h TO now]
```

**Exclude System Pods:**
```
NOT k8s.ns.name:(kube-system OR kube-public OR elastic-stack OR kubescape OR falco)
```

---

## ✅ Verify Data is Flowing

1. Go to **Discover** → **Falco Alerts** data view
2. You should see:
   - Total number of documents
   - Time range selector
   - List of alerts with all fields
3. If no data appears:
   - Check Elasticsearch has data: `curl http://<k8s-master-ip>:32052/api/es/_count?index=falco*`
   - Wait 30s for Falco alerts to batch
   - Trigger a test alert (see Testing section below)

---

## 🧪 Trigger Test Alerts

Manually trigger Falco rules to see alerts in Kibana:

```bash
# Get a pod from free5gc
POD=$(kubectl -n free5gc get pod -l app=amf -o jsonpath='{.items[0].metadata.name}')

# Test 1: Ping (Reconnaissance alert)
kubectl -n free5gc exec $POD -- ping -c 2 8.8.8.8

# Test 2: File download (Suspicious activity)
kubectl -n free5gc exec $POD -- wget http://example.com/test 2>&1 | head -5

# Test 3: Shell spawning (Explicit /bin/sh)
kubectl -n free5gc exec $POD -- /bin/sh -c 'echo test'

# Test 4: Process execution
kubectl -n free5gc exec $POD -- bash -c 'ps aux'
```

Check Kibana within 10 seconds - you should see new alerts appearing.

---

## 🔗 Useful Kibana URLs

- **Discover**: `/app/discover#/`
- **Dashboards**: `/app/dashboards`
- **Data Views**: `/app/management/kibana/dataViews`
- **Alerts & Actions**: `/app/management/insightsAndAlerting/alerts`

---

## ❓ Troubleshooting

| Issue | Solution |
|-------|----------|
| No alerts visible | Wait 30s, then refresh page. Check Falco pods: `kubectl get pods -n falco` |
| Data view won't create | Use lowercase index pattern: `falco*` (not `Falco*`) |
| Field not appearing | Click refresh icon next to index pattern name |
| Kibana won't load | Check it's running: `kubectl get pods -n elastic-stack` |
| Can't connect to ES | Check network: `curl http://elasticsearch.elastic-stack.svc.cluster.local:9200` |

---

## 📊 Next: Create Visualizations

Once comfortable with Discover, explore:
- **Visualization** tab: Create charts, heatmaps, maps
- **Canvas**: Build custom dashboards with text, images, metrics
- **Alerts**: Set up automated notifications for suspicious activity
