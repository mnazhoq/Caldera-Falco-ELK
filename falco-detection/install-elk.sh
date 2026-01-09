#!/bin/bash
# Quick ELK Stack Installation Script

set -e

echo "╔════════════════════════════════════════════════════════════╗"
echo "║         ELK Stack Installation for 5G Monitoring          ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Check if running on k8s-master
if ! kubectl cluster-info &>/dev/null; then
    echo "❌ Error: kubectl not configured. Run this on k8s-master!"
    exit 1
fi

echo "Step 1/6: Installing ECK Operator..."
kubectl create -f https://download.elastic.co/downloads/eck/2.11.0/crds.yaml 2>/dev/null || echo "  CRDs already exist"
kubectl apply -f https://download.elastic.co/downloads/eck/2.11.0/operator.yaml

echo ""
echo "Step 2/6: Waiting for ECK operator..."
kubectl wait --for=condition=ready pod -l control-plane=elastic-operator -n elastic-system --timeout=300s

echo ""
echo "Step 3/6: Creating elastic-stack namespace..."
kubectl create namespace elastic-stack 2>/dev/null || echo "  Namespace already exists"

echo ""
echo "Step 4/6: Deploying Elasticsearch..."
kubectl apply -f ~/falco-kubespace/elasticsearch.yaml

echo "  Waiting for Elasticsearch to be ready (this may take 3-5 minutes)..."
kubectl wait --for=condition=ready pod -l elasticsearch.k8s.elastic.co/cluster-name=elasticsearch -n elastic-stack --timeout=600s

echo ""
echo "Step 5/6: Deploying Kibana..."
kubectl apply -f ~/falco-kubespace/kibana.yaml

echo "  Waiting for Kibana to be ready..."
kubectl wait --for=condition=ready pod -l kibana.k8s.elastic.co/name=kibana -n elastic-stack --timeout=300s

echo ""
echo "Step 6/6: Verifying installation..."
kubectl get pods -n elastic-stack

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║                 Installation Complete! ✅                  ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Get Elasticsearch endpoint
ES_IP=$(kubectl get svc elasticsearch-es-http -n elastic-stack -o jsonpath='{.spec.clusterIP}')
echo "📊 Elasticsearch: http://${ES_IP}:9200"
echo "📈 Kibana UI: http://192.168.61.10:30561"
echo ""

echo "Next steps:"
echo "1. Access Kibana: http://192.168.61.10:30561"
echo "2. Upgrade Falco with ELK integration:"
echo "   helm upgrade falco falcosecurity/falco -n falco --values ~/falco-kubespace/falco-values.yaml"
echo "3. Test alert generation and check Kibana after 30 seconds"
echo ""
