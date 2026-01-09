#!/bin/bash

# Export Kubescape scan results to Elasticsearch
# Usage: ./kubescape-export-to-es.sh

set -e

KUBESCAPE_NS="kubescape"
ES_ENDPOINT="http://elasticsearch.elastic-stack.svc.cluster.local:9200"
ES_INDEX="kubescape"

echo "🚀 Kubescape to Elasticsearch Exporter"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Step 1: Check if Kubescape operator is ready
echo "[1/4] Checking Kubescape operator status..."
POD_COUNT=$(kubectl get pods -n $KUBESCAPE_NS -l app=kubescape 2>/dev/null | tail -1 | wc -l)
if [ "$POD_COUNT" -eq 0 ]; then
    echo "❌ Kubescape operator not found in namespace $KUBESCAPE_NS"
    exit 1
fi
echo "✅ Kubescape operator found"

# Step 2: Check for scan results
echo "[2/4] Checking for ServiceScanResults..."
RESULTS_COUNT=$(kubectl get servicesscanresults -n $KUBESCAPE_NS 2>/dev/null | tail -n +2 | wc -l)
if [ "$RESULTS_COUNT" -eq 0 ]; then
    echo "⚠️  No scan results found yet. Triggering manual scan..."
    kubectl create job -n $KUBESCAPE_NS ks-scan-$(date +%s) --from=cronjob/kubescape-scheduler 2>/dev/null || true
    echo "⏳ Waiting for scan to complete (this may take 1-2 minutes)..."
    sleep 60
    RESULTS_COUNT=$(kubectl get servicesscanresults -n $KUBESCAPE_NS 2>/dev/null | tail -n +2 | wc -l)
fi
echo "✅ Found $RESULTS_COUNT scan result(s)"

# Step 3: Export results to Elasticsearch
echo "[3/4] Exporting scan results to Elasticsearch..."

TIMESTAMP=$(date -u +'%Y-%m-%dT%H:%M:%SZ')

# Get all ServiceScanResults and convert to ES documents
kubectl get servicesscanresults -n $KUBESCAPE_NS -o json | jq -r '.items[] | {
    timestamp: "'$TIMESTAMP'",
    scanName: .metadata.name,
    namespace: .metadata.namespace,
    status: .status,
    results: .status.results
} | @json' | while read -r doc; do
    # Post each result to ES
    STATUS=$(curl -s -o /dev/null -w "%{http_code}" -X POST \
        "$ES_ENDPOINT/$ES_INDEX-daily/_doc" \
        -H 'Content-Type: application/json' \
        -d "$doc")
    
    if [ "$STATUS" = "201" ] || [ "$STATUS" = "200" ]; then
        echo "  ✅ Posted result"
    else
        echo "  ❌ Failed to post (HTTP $STATUS)"
    fi
done

echo "✅ Exported to Elasticsearch"

# Step 4: Verify in ES
echo "[4/4] Verifying data in Elasticsearch..."
ES_STATUS=$(curl -s -w "%{http_code}" -o /tmp/es_response.txt \
    "$ES_ENDPOINT/$ES_INDEX-daily/_count")

if [ "$ES_STATUS" = "200" ]; then
    DOC_COUNT=$(jq '.count' /tmp/es_response.txt)
    echo "✅ Elasticsearch contains $DOC_COUNT Kubescape document(s)"
else
    echo "⚠️  Could not verify Elasticsearch connection (HTTP $ES_STATUS)"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Export complete!"
echo ""
echo "Next steps:"
echo "1. Open Kibana: http://<k8s-master-ip>:32052"
echo "2. Create data view: kubescape*"
echo "3. Go to Discover and view Kubescape scan results"
