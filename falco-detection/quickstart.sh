#!/bin/bash

# Quick Start: ELK Stack + Falco + Kubescape
# This script provides one-command access to all deployment info and management

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KUBECTL_CONTEXT="vagrant"

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Functions
print_header() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

# Command: status
cmd_status() {
    print_header "System Status"
    
    cd /home/ubuntu/quick-kubernetes
    
    vagrant ssh k8s-master << 'EOF'
echo "Falco:"
kubectl get pods -n falco -l app.kubernetes.io/name=falco --no-headers | awk '{print "  " $0}'

echo ""
echo "Falcosidekick:"
kubectl get pods -n falco -l app.kubernetes.io/name=falcosidekick --no-headers | awk '{print "  " $0}'

echo ""
echo "Elasticsearch:"
kubectl get pods -n elastic-stack -l app=elasticsearch --no-headers | awk '{print "  " $0}'

echo ""
echo "Kibana:"
kubectl get pods -n elastic-stack -l app=kibana --no-headers | awk '{print "  " $0}'

echo ""
echo "Kubescape:"
kubectl get pods -n kubescape -l app=kubescape --no-headers | awk '{print "  " $0}'
EOF
}

# Command: kibana-url
cmd_kibana_url() {
    print_header "Kibana Access"
    
    cd /home/ubuntu/quick-kubernetes
    
    vagrant ssh k8s-master << 'EOF'
MASTER_IP=$(hostname -I | awk '{print $2}')
echo "🌐 Kibana Dashboard:"
echo "   http://$MASTER_IP:32052"
echo ""
echo "📝 To copy: CTRL+C when ready"
EOF
}

# Command: test-alerts
cmd_test_alerts() {
    print_header "Triggering Test Alerts"
    
    cd /home/ubuntu/quick-kubernetes
    
    vagrant ssh k8s-master << 'EOF'
echo "Getting free5gc AMF pod..."
POD=$(kubectl -n free5gc get pod -l app=amf -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)

if [ -z "$POD" ]; then
    echo "❌ No free5gc pods found"
    exit 1
fi

echo "Using pod: $POD"
echo ""

echo "Test 1: Reconnaissance (ping)..."
kubectl -n free5gc exec $POD -- ping -c 2 8.8.8.8 >/dev/null 2>&1 || true

echo "Test 2: Shell spawning..."
kubectl -n free5gc exec $POD -- /bin/sh -c 'echo test' >/dev/null 2>&1 || true

echo "Test 3: Process execution..."
kubectl -n free5gc exec $POD -- ps aux >/dev/null 2>&1 || true

echo ""
echo "✅ Test alerts sent!"
echo "Check Kibana Discover tab (alerts appear within 10 seconds)"
EOF
}

# Command: scan-kubescape
cmd_scan_kubescape() {
    print_header "Triggering Kubescape Scan"
    
    cd /home/ubuntu/quick-kubernetes
    
    vagrant ssh k8s-master << 'EOF'
JOB_NAME="ks-scan-$(date +%s)"
echo "Creating scan job: $JOB_NAME"
kubectl create job -n kubescape "$JOB_NAME" --from=cronjob/kubescape-scheduler

echo ""
echo "⏳ Waiting for scan to start..."
sleep 5

echo ""
echo "Job status:"
kubectl get job -n kubescape "$JOB_NAME"

echo ""
echo "Checking results (may take 2-3 minutes)..."
sleep 120

kubectl get servicesscanresults -n kubescape -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}'
EOF
}

# Command: export-kubescape
cmd_export_kubescape() {
    print_header "Export Kubescape to Elasticsearch"
    
    bash "$SCRIPT_DIR/kubescape-export-to-es.sh"
}

# Command: logs
cmd_logs() {
    if [ -z "$1" ]; then
        print_header "Available Components"
        echo "Usage: ./quickstart.sh logs [component]"
        echo ""
        echo "Components:"
        echo "  - falco"
        echo "  - falcosidekick"
        echo "  - elasticsearch"
        echo "  - kibana"
        echo "  - kubescape"
        return
    fi
    
    cd /home/ubuntu/quick-kubernetes
    
    case "$1" in
        falco)
            echo "Latest Falco logs:"
            vagrant ssh k8s-master -c "kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=20"
            ;;
        falcosidekick)
            echo "Latest Falcosidekick logs:"
            vagrant ssh k8s-master -c "kubectl logs -n falco -l app.kubernetes.io/name=falcosidekick --tail=20"
            ;;
        elasticsearch)
            echo "Latest Elasticsearch logs:"
            vagrant ssh k8s-master -c "kubectl logs -n elastic-stack -l app=elasticsearch --tail=20"
            ;;
        kibana)
            echo "Latest Kibana logs:"
            vagrant ssh k8s-master -c "kubectl logs -n elastic-stack -l app=kibana --tail=20"
            ;;
        kubescape)
            echo "Latest Kubescape logs:"
            vagrant ssh k8s-master -c "kubectl logs -n kubescape -l app=kubescape --tail=20"
            ;;
        *)
            print_error "Unknown component: $1"
            ;;
    esac
}

# Command: help
cmd_help() {
    print_header "ELK + Falco + Kubescape Quick Start"
    
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  status           Show status of all components"
    echo "  kibana-url       Get Kibana dashboard URL"
    echo "  test-alerts      Trigger sample Falco alerts"
    echo "  scan-kubescape   Trigger a Kubescape compliance scan"
    echo "  export-kubescape Export Kubescape results to Elasticsearch"
    echo "  logs [component] Show logs (falco, falcosidekick, elasticsearch, kibana, kubescape)"
    echo "  help             Show this message"
    echo ""
    echo "Examples:"
    echo "  $0 status"
    echo "  $0 kibana-url"
    echo "  $0 test-alerts"
    echo "  $0 logs falcosidekick"
    echo ""
    echo "Documentation:"
    echo "  - DEPLOYMENT_COMPLETE.md - Full deployment guide"
    echo "  - KIBANA_SETUP_GUIDE.md - Kibana configuration"
    echo "  - FINAL_ELK_INTEGRATION.md - Architecture details"
}

# Main
case "${1:-help}" in
    status)
        cmd_status
        ;;
    kibana-url)
        cmd_kibana_url
        ;;
    test-alerts)
        cmd_test_alerts
        ;;
    scan-kubescape)
        cmd_scan_kubescape
        ;;
    export-kubescape)
        cmd_export_kubescape
        ;;
    logs)
        cmd_logs "$2"
        ;;
    help|--help|-h)
        cmd_help
        ;;
    *)
        print_error "Unknown command: $1"
        cmd_help
        exit 1
        ;;
esac
