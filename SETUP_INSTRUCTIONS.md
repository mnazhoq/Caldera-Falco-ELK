# Complete Setup Instructions

## Table of Contents
1. [Phase 1: Caldera Setup](#phase-1-caldera-setup)
2. [Phase 2: Falco Deployment](#phase-2-falco-deployment)
3. [Phase 3: ELK Stack Integration](#phase-3-elk-stack-integration)
4. [Phase 4: Test Detection](#phase-4-test-detection)
5. [Troubleshooting](#troubleshooting)

---

## Phase 1: Caldera Setup

### Prerequisites
- Python 3.8+
- pip installed
- Docker (optional, for Caldera container)
- Network access to C2 server

### Installation Steps

**Step 1: Install Dependencies**
```bash
cd caldera-setup
pip install pyyaml jinja2 requests
```

**Step 2: Review Configuration**
```bash
cat caldera-automation.py
# Review the configuration parameters
```

**Step 3: Run Automation**
```bash
python3 caldera-automation.py
# This will setup Caldera with initial configuration
```

**Step 4: Verify Installation**
```bash
# Check if Caldera is running
curl http://localhost:8888/
# Should return Caldera UI
```

**Step 5: Import Abilities** (Optional, if using Caldera container)
```bash
cd ../scripts
bash import-apt29-abilities.sh
bash import-apt41-abilities.sh
```

### Configuration

Edit `caldera-automation.py` to customize:
```python
CALDERA_HOST = "localhost"
CALDERA_PORT = 8888
CALDERA_USER = "admin"
CALDERA_PASS = "admin"
```

### Starting Campaigns

**APT29 Campaign:**
```bash
cd scripts
bash start-apt29.sh
# Or manually in Caldera UI
```

**APT41 Campaign:**
```bash
bash start-apt41.sh
```

---

## Phase 2: Falco Deployment

### Prerequisites
- Kubernetes cluster (1.20+)
- kubectl configured
- Helm 3+
- Persistent storage (optional)

### Installation Steps

**Step 1: Add Falco Helm Repository**
```bash
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update
```

**Step 2: Create Kubernetes Namespace**
```bash
kubectl create namespace falco
```

**Step 3: Install Falco**
```bash
cd falco-detection

# Using APT29 rules
helm install falco falcosecurity/falco \
  -f falco-values.yaml \
  --namespace falco

# Or with specific APT rules
helm install falco falcosecurity/falco \
  -f falco-values.yaml \
  --set falco.rulesFile=/etc/falco/falco-apt29-rules.yaml \
  --namespace falco
```

**Step 4: Verify Falco Installation**
```bash
# Check pods
kubectl get pods -n falco

# Check logs
kubectl logs -n falco -l app=falco --tail=20

# Verify rules are loaded
kubectl get cm -n falco
```

**Step 5: Configure Custom Rules**
```bash
# Edit Falco rules
kubectl edit cm falco-rules -n falco

# Restart Falco to apply
kubectl rollout restart daemonset/falco -n falco
```

### Custom Rules Configuration

Edit `falco-apt29-rules.yaml` to add custom detections:
```yaml
- rule: Suspicious Process Execution
  desc: Detect suspicious process execution patterns
  condition: >
    spawned_process and
    (process.name in (bash, sh, cmd.exe) and
     parent.name in (sshd, docker))
  output: >
    Suspicious process execution
    (user=%user.name proc=%proc.name parent=%parent.name)
  priority: WARNING
  tags: [process, execution, suspicious]
```

### Deployment Options

**Option 1: DaemonSet (Recommended)**
- Monitors all nodes
- Best for cluster-wide detection
- Default deployment method

**Option 2: Single Pod**
```bash
helm install falco falcosecurity/falco \
  -f falco-values.yaml \
  --set ebpf.enabled=true \
  --set falco.kind=Deployment
```

---

## Phase 3: ELK Stack Integration

### Prerequisites
- Kubernetes cluster
- Sufficient storage (10GB+ recommended)
- Network connectivity
- Helm 3+ (optional but recommended)

### Installation Steps

**Step 1: Deploy ELK Stack**
```bash
cd elk-integration

# Automated deployment
bash install-elk.sh

# Or manual Kubernetes deployment
kubectl apply -f elk-simple.yaml
```

**Step 2: Verify ELK Deployment**
```bash
# Check pods
kubectl get pods | grep -E "(elasticsearch|kibana|logstash)"

# Wait for all pods to be ready
kubectl rollout status statefulset/elasticsearch
```

**Step 3: Access Kibana**
```bash
# Port forward to local machine
kubectl port-forward svc/kibana 5601:5601

# Open in browser
# http://localhost:5601
```

**Step 4: Configure Elasticsearch Index**
```bash
# In Kibana UI:
# 1. Go to "Stack Management" → "Kibana" → "Index Patterns"
# 2. Create new index pattern: "falco-*"
# 3. Set time field to "@timestamp"
```

**Step 5: Configure Falco Output to ELK**

Edit Falco ConfigMap to send JSON output:
```bash
kubectl edit cm falco-config -n falco
```

Add to falco.yaml:
```yaml
json_output: true
file_output:
  enabled: true
  keep_alive: false
  filename: ./events.json
  
http_output:
  enabled: true
  url: "http://logstash:5000"
```

**Step 6: Configure Logstash**
```bash
# Edit logstash configuration
kubectl edit cm logstash-config

# Add input for Falco
input {
  http {
    port => 5000
    codec => json
  }
}

# Add output to Elasticsearch
output {
  elasticsearch {
    hosts => ["elasticsearch:9200"]
    index => "falco-%{+YYYY.MM.dd}"
  }
}
```

### ELK Configuration Details

**Elasticsearch**
- Stores indexed security events
- 3 replicas for high availability
- Index lifecycle management for retention

**Logstash**
- Receives events from Falco
- Enriches alerts with additional context
- Normalizes log format

**Kibana**
- Visualizes security events
- Creates dashboards for threat monitoring
- Enables alert correlation

### Integration Points

```
Falco → Filebeat/Syslog → Logstash → Elasticsearch → Kibana
```

**Step-by-Step Data Flow:**
1. Falco generates alert (JSON format)
2. Alert sent via HTTP to Logstash
3. Logstash processes and enriches data
4. Data indexed in Elasticsearch
5. Visible in Kibana dashboards

### Troubleshooting ELK Integration

**Check Elasticsearch Health:**
```bash
curl -X GET "localhost:9200/_cluster/health?pretty"
```

**Check Indices:**
```bash
curl -X GET "localhost:9200/_cat/indices?v"
```

**Logstash Logs:**
```bash
kubectl logs -f deployment/logstash
```

---

## Phase 4: Test Detection

### End-to-End Testing

**Step 1: Prepare Test Environment**
```bash
# Ensure all components are running
kubectl get pods -n falco
kubectl get pods | grep -E "(elasticsearch|kibana)"
```

**Step 2: Trigger Test Alert**
```bash
# Option 1: Using Caldera
# - Go to Caldera UI (http://localhost:8888)
# - Create new operation
# - Select APT29 abilities
# - Execute operation

# Option 2: Manual test
kubectl exec -it <pod-name> -- bash
# Run suspicious command
ls -la /root
cat /etc/shadow
```

**Step 3: Monitor Falco Alerts**
```bash
# Check Falco logs for alerts
kubectl logs -f -n falco -l app=falco | grep "Alert"

# Or check via grep
kubectl logs -n falco -l app=falco | grep "rule:" | tail -20
```

**Step 4: Verify in Kibana**
```bash
# Open Kibana: http://localhost:5601
# Navigate to Discover
# Check index: falco-* or similar
# Look for alert entries
```

**Step 5: Create Detection Dashboard**
```
In Kibana:
1. Go to Dashboard
2. Create new dashboard
3. Add visualizations for:
   - Alert count over time
   - Top rules triggered
   - Process executions
   - File accesses
   - Network connections
```

### Test Scenarios

**Scenario 1: Process Injection Detection**
```bash
# Trigger process injection alert
# Expected: Falco detects in ELK within seconds
# Verify: Check Kibana for alert
```

**Scenario 2: Privilege Escalation Detection**
```bash
# Trigger privilege escalation
# Expected: Multiple Falco rules trigger
# Verify: Correlate alerts in Kibana
```

**Scenario 3: File System Tampering**
```bash
# Modify system files
# Expected: Falco detects file changes
# Verify: Track changes in Kibana timeline
```

---

## Validation Checklist

- [ ] Caldera C2 is running and accessible
- [ ] Falco DaemonSet is running on all nodes
- [ ] Elasticsearch cluster is healthy
- [ ] Kibana is accessible
- [ ] Logstash is processing events
- [ ] Index pattern "falco-*" created in Kibana
- [ ] Test alert generated and visible in Kibana
- [ ] Dashboard showing alerts
- [ ] APT abilities imported in Caldera
- [ ] Campaign can be executed
- [ ] Alerts correlate between tools

---

## Production Hardening

### Security Considerations

1. **Caldera Security**
   - Change default credentials
   - Enable TLS/SSL
   - Restrict network access
   - Use API tokens instead of passwords

2. **Falco Security**
   - Use privileged containers with caution
   - Implement RBAC
   - Monitor Falco pod logs
   - Validate rule configurations

3. **ELK Security**
   - Enable Elasticsearch authentication
   - Use TLS for all communications
   - Implement role-based access control
   - Encrypt data at rest
   - Regular backups

### Performance Optimization

1. **Falco**
   - Tune buffer sizes
   - Adjust sampling rates
   - Configure rule priorities
   - Monitor performance metrics

2. **Elasticsearch**
   - Adjust shard allocation
   - Configure index lifecycle policies
   - Monitor disk usage
   - Implement log rotation

3. **Logstash**
   - Tune worker threads
   - Batch size optimization
   - Filter complexity review
   - Performance monitoring

---

## Troubleshooting

### Common Issues

**Issue: Falco pods not starting**
```bash
# Check events
kubectl describe pod -n falco <pod-name>

# Check logs
kubectl logs -n falco <pod-name>

# Verify node has required capabilities
kubectl get nodes -o json | grep -i privileged
```

**Issue: No data in Elasticsearch**
```bash
# Check Logstash is running
kubectl get pods | grep logstash

# Check Logstash logs
kubectl logs -f deployment/logstash

# Verify input is receiving data
kubectl logs -n falco -l app=falco | grep "http_output"
```

**Issue: Kibana showing no data**
```bash
# Verify index exists
curl -X GET "localhost:9200/_cat/indices?v" | grep falco

# Check index has documents
curl -X GET "localhost:9200/falco-*/_doc/_count?pretty"

# Verify data source in Kibana
# Stack Management → Index Patterns
```

**Issue: Alerts not triggering**
```bash
# Verify rules are loaded
kubectl get cm -n falco falco-rules

# Check rule syntax
kubectl exec -it -n falco <falco-pod> -- /usr/bin/falco --validate

# Review rule conditions
grep -r "rule:" falco-apt29-rules.yaml
```

### Performance Issues

**High CPU Usage**
```bash
# Reduce sample rate in rules
# Disable unused rules
# Adjust buffer sizes
kubectl set env daemonset/falco -n falco \
  FALCO_BPF_BUFFER_SIZE=8388608
```

**Storage Issues**
```bash
# Configure index lifecycle policy
# Set retention to 7 days
# Archive old indices
```

---

## Support Resources

- [Falco Documentation](https://falco.org/docs/)
- [ELK Documentation](https://www.elastic.co/guide/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Caldera Documentation](https://caldera.mitre.org/)

## Next Steps

1. Review [ELK_INTEGRATION_GUIDE.md](falco-detection/ELK_INTEGRATION_GUIDE.md) for detailed configuration
2. Check [QUICK_REFERENCE.md](falco-detection/QUICK_REFERENCE.md) for common commands
3. Read [DETECTION_WORKFLOW.md](falco-detection/DETECTION_WORKFLOW.md) for complete workflow
4. Implement custom rules based on your threat model

---

**Last Updated**: January 9, 2026
**Version**: 1.0
**Status**: Production Ready
