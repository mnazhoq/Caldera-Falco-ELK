# APT41 Detection to ELK Stack - Forwarding Guide

## Overview
Forward APT41 detection alerts from Falco, Kubescape, Calico, and K8s Audit logs to your ELK stack for centralized monitoring.

## Prerequisites
- ELK stack running (Elasticsearch, Logstash, Kibana)
- Filebeat/Fluentd installed on K8s nodes
- APT41 detection rules deployed

## 1. Falco Logs to ELK

### Configure Falco to output JSON
```bash
kubectl -n falco edit configmap falco
```

Add/update:
```yaml
json_output: true
json_include_output_property: true
http_output:
  enabled: true
  url: "http://logstash-service:5044"
```

### Apply APT41 Falco rules
```bash
kubectl apply -f /home/ubuntu/quick-kubernetes/falco-kubescape/falco-apt41-rules.yaml
kubectl rollout restart daemonset/falco -n falco
```

### Monitor APT41 Falco alerts
```bash
kubectl logs -n falco -l app.kubernetes.io/name=falco -f | grep -E "APT41|apt41"
```

## 2. Kubernetes Audit Logs to ELK

### Enable audit logging (if not already)
On K8s master nodes, edit `/etc/kubernetes/manifests/kube-apiserver.yaml`:

```yaml
spec:
  containers:
  - command:
    - kube-apiserver
    - --audit-policy-file=/etc/kubernetes/audit-policy-apt41.yaml
    - --audit-log-path=/var/log/kubernetes/audit-apt41.log
    - --audit-log-maxage=30
    - --audit-log-maxbackup=10
    - --audit-log-maxsize=100
    volumeMounts:
    - name: audit-policy
      mountPath: /etc/kubernetes/audit-policy-apt41.yaml
      readOnly: true
    - name: audit-logs
      mountPath: /var/log/kubernetes
  volumes:
  - name: audit-policy
    hostPath:
      path: /etc/kubernetes/audit-policy-apt41.yaml
      type: File
  - name: audit-logs
    hostPath:
      path: /var/log/kubernetes
      type: DirectoryOrCreate
```

### Copy APT41 audit policy to master
```bash
# On K8s master node
sudo cp /home/ubuntu/kubernetes-free5gc-multi-cluster/audit-logging/audit-policy-apt41.yaml \
  /etc/kubernetes/audit-policy-apt41.yaml
```

### Configure Filebeat to ship audit logs
Create `/etc/filebeat/filebeat.yml` on master:

```yaml
filebeat.inputs:
- type: log
  enabled: true
  paths:
    - /var/log/kubernetes/audit-apt41.log
  fields:
    log_type: k8s_audit
    apt_group: apt41
  json.keys_under_root: true
  json.add_error_key: true

output.elasticsearch:
  hosts: ["<elasticsearch-ip>:9200"]
  index: "apt41-k8s-audit-%{+yyyy.MM.dd}"

setup.template.name: "apt41-k8s-audit"
setup.template.pattern: "apt41-k8s-audit-*"
```

Restart Filebeat:
```bash
sudo systemctl restart filebeat
```

## 3. Calico Network Policy Logs to ELK

### Enable Calico logging
```bash
kubectl patch felixconfiguration default --type='merge' -p '{"spec":{"flowLogsEnableNetworkSets": true}}'
```

### Apply APT41 Calico policies
```bash
kubectl apply -f /home/ubuntu/quick-kubernetes/falco-kubescape/calico-apt41-network-policies.yaml
```

### Configure log forwarding
Calico logs go to syslog. Configure rsyslog to forward:

```bash
# On each K8s node
sudo tee -a /etc/rsyslog.d/60-calico.conf <<EOF
:programname, isequal, "calico-node" @<logstash-ip>:5144
EOF

sudo systemctl restart rsyslog
```

### Logstash filter for Calico
Add to Logstash config:

```ruby
filter {
  if [program] == "calico-node" {
    grok {
      match => { "message" => "%{TIMESTAMP_ISO8601:timestamp}.*policy=%{WORD:policy_action}.*src=%{IP:src_ip}.*dst=%{IP:dst_ip}.*proto=%{WORD:protocol}.*dport=%{INT:dst_port}" }
    }
    mutate {
      add_field => { "apt_group" => "apt41" }
      add_field => { "log_type" => "network_policy" }
    }
  }
}
```

## 4. Kubescape Results to ELK

### Run Kubescape scan with APT41 policies
```bash
kubescape scan framework /home/ubuntu/quick-kubernetes/falco-kubescape/kubescape-apt41-policies.yaml \
  --format json \
  --output /tmp/kubescape-apt41-results.json
```

### Export to Elasticsearch using existing script
```bash
cd /home/ubuntu/quick-kubernetes/falco-kubescape
chmod +x export-kubescape-to-es.sh

# Edit script to add APT41 results
./export-kubescape-to-es.sh /tmp/kubescape-apt41-results.json apt41-kubescape-scan
```

Or manually:
```bash
curl -X POST "http://<elasticsearch-ip>:9200/apt41-kubescape/_doc" \
  -H 'Content-Type: application/json' \
  -d @/tmp/kubescape-apt41-results.json
```

## 5. Logstash Configuration

### Complete Logstash pipeline for APT41
Create `/etc/logstash/conf.d/apt41-pipeline.conf`:

```ruby
input {
  # Falco alerts
  http {
    port => 5044
    codec => json
    type => "falco"
    tags => ["apt41"]
  }
  
  # Calico network logs
  syslog {
    port => 5144
    type => "calico"
    tags => ["apt41"]
  }
  
  # Kubernetes audit logs (via Filebeat)
  beats {
    port => 5045
    type => "k8s_audit"
  }
}

filter {
  # Tag APT41-specific events
  if [tags] in ["apt41"] or [message] =~ /APT41|apt41|UMI5G_APT41/ {
    mutate {
      add_field => { "apt_campaign" => "apt41" }
      add_field => { "severity" => "high" }
    }
  }
  
  # Extract MITRE ATT&CK techniques
  if [message] =~ /T\d{4}(\.\d{3})?/ {
    grok {
      match => { "message" => "(?<mitre_technique>T\d{4}(\.\d{3})?)" }
    }
  }
  
  # Parse Falco priority
  if [type] == "falco" {
    if [priority] == "WARNING" or [priority] == "ERROR" or [priority] == "CRITICAL" {
      mutate { add_tag => ["alert"] }
    }
  }
}

output {
  # APT41-specific index
  if [apt_campaign] == "apt41" {
    elasticsearch {
      hosts => ["<elasticsearch-ip>:9200"]
      index => "apt41-detections-%{+YYYY.MM.dd}"
    }
  }
  
  # General security events
  elasticsearch {
    hosts => ["<elasticsearch-ip>:9200"]
    index => "security-events-%{+YYYY.MM.dd}"
  }
  
  # Debug output
  stdout { codec => rubydebug }
}
```

Restart Logstash:
```bash
sudo systemctl restart logstash
```

## 6. Kibana Dashboards

### Create APT41 Index Pattern
```bash
curl -X POST "http://<kibana-ip>:5601/api/saved_objects/index-pattern/apt41-*" \
  -H 'kbn-xsrf: true' \
  -H 'Content-Type: application/json' \
  -d '{
    "attributes": {
      "title": "apt41-*",
      "timeFieldName": "@timestamp"
    }
  }'
```

### Import APT41 Dashboard (manual in Kibana UI)

1. Go to Kibana → Management → Saved Objects → Import
2. Create visualizations:
   - **Timeline**: APT41 events over time
   - **Table**: Top 10 APT41 techniques detected
   - **Pie chart**: Detection sources (Falco/Calico/K8s Audit)
   - **Geo map**: Source IPs (if egress detected)
   - **Tag cloud**: MITRE ATT&CK techniques

3. Queries to use:
   ```
   apt_campaign:apt41
   tags:apt41
   message:*APT41* OR message:*UMI5G_APT41*
   mitre_technique:T*
   ```

## 7. Automated Alert Forwarding Script

Create a consolidated monitoring script:

```bash
#!/bin/bash
# /home/ubuntu/quick-kubernetes/falco-kubescape/monitor-apt41-to-elk.sh

ELASTIC_URL="http://<elasticsearch-ip>:9200"
INDEX_PREFIX="apt41-realtime"

echo "Starting APT41 real-time monitoring to ELK..."

# Monitor Falco logs
kubectl logs -n falco -l app.kubernetes.io/name=falco -f | grep -E "APT41|apt41" | while read line; do
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")
  curl -X POST "${ELASTIC_URL}/${INDEX_PREFIX}-falco/_doc" \
    -H 'Content-Type: application/json' \
    -d "{
      \"@timestamp\": \"${timestamp}\",
      \"message\": \"${line}\",
      \"source\": \"falco\",
      \"apt_campaign\": \"apt41\"
    }"
done &

# Monitor Calico logs
kubectl logs -n kube-system -l k8s-app=calico-node -f | grep -i "policy" | while read line; do
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")
  curl -X POST "${ELASTIC_URL}/${INDEX_PREFIX}-calico/_doc" \
    -H 'Content-Type: application/json' \
    -d "{
      \"@timestamp\": \"${timestamp}\",
      \"message\": \"${line}\",
      \"source\": \"calico\",
      \"apt_campaign\": \"apt41\"
    }"
done &

echo "Monitoring active. Press Ctrl+C to stop."
wait
```

Make executable and run:
```bash
chmod +x /home/ubuntu/quick-kubernetes/falco-kubescape/monitor-apt41-to-elk.sh
./monitor-apt41-to-elk.sh
```

## 8. Testing the Pipeline

### Test APT41 Detection Flow

1. **Start monitoring ELK**:
   ```bash
   # Watch incoming logs
   watch -n 5 'curl -s http://<elasticsearch-ip>:9200/apt41-*/_count'
   ```

2. **Run APT41 Campaign in Caldera**:
   - Log into Caldera UI: http://<caldera-ip>:8888
   - Credentials: red / 3RPASQluzbAksqUyPv0DyO8bOlwURmHHD_qKOTuUvzA
   - Create adversary: UMI5G_APT41_Adversary
   - Add all apt41-* abilities
   - Create operation: UMI5G_APT41_Operation
   - Start operation

3. **Verify in Kibana**:
   ```
   - Go to Discover → Select apt41-* index
   - Search: apt_campaign:apt41
   - Check for events within last 15 minutes
   ```

## 9. Quick Verification Commands

```bash
# Check Falco is sending logs
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=50 | grep -i apt41

# Check Elasticsearch indices
curl -s "http://<elasticsearch-ip>:9200/_cat/indices/apt41*?v"

# Query APT41 events
curl -s "http://<elasticsearch-ip>:9200/apt41-*/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{"query":{"match":{"apt_campaign":"apt41"}},"size":10}'

# Check Logstash is receiving
sudo tail -f /var/log/logstash/logstash-plain.log | grep -i apt41
```

## 10. Troubleshooting

### No logs in ELK
1. Check Logstash is running: `sudo systemctl status logstash`
2. Verify Falco http_output config: `kubectl -n falco get cm falco -o yaml | grep http_output`
3. Test connectivity: `curl -X POST http://logstash-service:5044/_test`

### Abilities not executing
1. Verify agents connected: Check Caldera UI → Agents
2. Check agent logs: Look for sandbox agent in free5gc pods
3. Re-deploy agent if needed

### Network policies blocking legitimate traffic
1. Review Calico logs: `kubectl logs -n kube-system -l k8s-app=calico-node`
2. Adjust policies: Edit `calico-apt41-network-policies.yaml`
3. Temporarily disable: `kubectl delete -f calico-apt41-network-policies.yaml`

## Summary

You now have:
- ✅ APT41 abilities in Caldera (13 abilities with UMI5G_ prefix)
- ✅ Falco rules forwarding to ELK
- ✅ Kubernetes audit logs indexed
- ✅ Calico network policy logs captured
- ✅ Kubescape scan results exportable
- ✅ Centralized monitoring in Kibana

**Next**: Execute UMI5G_APT41 campaign and monitor real-time detections in Kibana!
