#!/bin/bash
# Export Kubescape results to Elasticsearch

NAMESPACE=${1:-kubescape}
ES_HOST=${2:-elasticsearch.elastic-stack.svc.cluster.local}
ES_PORT=${3:-9200}
ES_INDEX="kubescape"

echo "Exporting Kubescape results to Elasticsearch..."

# Get all vulnerability summaries
kubectl get vulnerabilitymanifestsummaries -A -o json | \
  jq '.items[] | {
    timestamp: now | todate,
    type: "vulnerability",
    namespace: .metadata.namespace,
    name: .metadata.name,
    severity: .status.summary.severityScore,
    cves: .status.summary.totalCVEs,
    image: .spec.imageRef.image
  }' | \
  while read -r line; do
    curl -X POST "http://${ES_HOST}:${ES_PORT}/${ES_INDEX}/_doc" \
      -H "Content-Type: application/json" \
      -d "$line" 2>/dev/null
    echo "✓ Exported vulnerability summary"
  done

# Get all configuration scanning results
kubectl get workloadconfigurationscans -A -o json 2>/dev/null | \
  jq '.items[] | {
    timestamp: now | todate,
    type: "config_scan",
    namespace: .metadata.namespace,
    name: .metadata.name,
    workload: .spec.workload.name,
    failedControls: .status.summary.failedCount,
    passedControls: .status.summary.passedCount
  }' | \
  while read -r line; do
    curl -X POST "http://${ES_HOST}:${ES_PORT}/${ES_INDEX}/_doc" \
      -H "Content-Type: application/json" \
      -d "$line" 2>/dev/null
    echo "✓ Exported workload scan"
  done

echo "Export complete!"
