#!/bin/bash
#
# Export Falco Alerts from Elasticsearch
# Exports all alerts currently visible in Kibana view
# Supports both CSV (quick) and JSON (detailed) formats
#
# Usage: ./export-falco-alerts.sh [csv|json|both]
#        Default: both
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXPORT_DIR="${SCRIPT_DIR}/../exports"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
EXPORT_FORMAT="${1:-both}"

# Create export directory if it doesn't exist
mkdir -p "$EXPORT_DIR"

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}Falco Alert Export Tool${NC}"
echo "========================================"
echo "Format: $EXPORT_FORMAT"
echo "Timestamp: $(date)"
echo ""

# Function to check if we can reach k8s-master
check_connectivity() {
    if ! ssh -o ConnectTimeout=5 k8s-master 'exit 0' 2>/dev/null; then
        echo "Error: Cannot connect to k8s-master"
        echo "Ensure SSH is configured and k8s-master is running"
        exit 1
    fi
}

# Function to export CSV format
export_csv() {
    local output_file="$EXPORT_DIR/falco-alerts_${TIMESTAMP}.csv"
    echo "Exporting to CSV: $output_file"
    
    ssh k8s-master 'kubectl exec -n elastic-stack $(kubectl get pods -n elastic-stack -o name | head -1) -- \
        curl -s -X GET "http://localhost:9200/falco-*/_search?size=500&sort=@timestamp:desc" \
        -H "Content-Type: application/json" | \
        jq -r ".hits.hits[] | [._source.\"@timestamp\", ._source.rule, ._source.priority, ._source.hostname] | @csv"' \
        > "$output_file" 2>&1
    
    local record_count=$(wc -l < "$output_file")
    echo -e "${GREEN}✓ CSV Export Complete${NC}"
    echo "  File: $output_file"
    echo "  Records: $record_count"
    echo ""
}

# Function to export JSON format
export_json() {
    local output_file="$EXPORT_DIR/falco-alerts_${TIMESTAMP}.json"
    echo "Exporting to JSON (detailed): $output_file"
    
    ssh k8s-master 'kubectl exec -n elastic-stack $(kubectl get pods -n elastic-stack -o name | head -1) -- \
        curl -s -X GET "http://localhost:9200/falco-*/_search?size=500&sort=@timestamp:desc" \
        -H "Content-Type: application/json" | \
        jq ".hits.hits[] | {
            timestamp: ._source.\"@timestamp\",
            rule: ._source.rule,
            priority: ._source.priority,
            hostname: ._source.hostname,
            container: ._source.container,
            user: ._source.user,
            syscall: ._source.syscall,
            namespace: ._source.k8s_ns,
            pod: ._source.k8s_pod,
            proc_name: ._source.proc_name,
            tags: ._source.tags
        }"' > "$output_file" 2>&1
    
    local record_count=$(jq 'length' "$output_file")
    echo -e "${GREEN}✓ JSON Export Complete${NC}"
    echo "  File: $output_file"
    echo "  Records: $record_count"
    echo ""
}

# Function to generate analysis summary
generate_summary() {
    local json_file="$EXPORT_DIR/falco-alerts_${TIMESTAMP}.json"
    local summary_file="$EXPORT_DIR/falco-alerts-summary_${TIMESTAMP}.txt"
    
    echo "Generating analysis summary..."
    
    cat > "$summary_file" << 'SUMMARY_EOF'
================================================================================
FALCO ALERTS ANALYSIS SUMMARY
================================================================================

EXPORT TIMESTAMP: _TIMESTAMP_
TOTAL ALERTS: _TOTAL_ALERTS_

ALERT SEVERITY BREAKDOWN:
_SEVERITY_BREAKDOWN_

ALERT TYPES:
_ALERT_TYPES_

AFFECTED NODES:
_AFFECTED_NODES_

================================================================================
MITRE FRAMEWORK MAPPING:
================================================================================

Critical Alerts (Drop and execute binary):
  - MITRE Technique: TA0003 (Persistence)
  - PCI DSS: 11.5.1 (Intrusion detection and prevention)
  - Indicates: Container escape, binary execution, persistence mechanisms

Notice Alerts (K8S API Contact):
  - MITRE Technique: T1565 (Data Modification)
  - Indicates: Reconnaissance, privilege escalation attempts

================================================================================
EXPORT FILES:
================================================================================

CSV Format: falco-alerts_TIMESTAMP.csv
  - Quick filtering and spreadsheet analysis
  - Columns: timestamp, rule, priority, hostname

JSON Format: falco-alerts_TIMESTAMP.json
  - Detailed forensic analysis
  - Includes: All available fields from Elasticsearch

Summary: falco-alerts-summary_TIMESTAMP.txt
  - Human-readable report

================================================================================
RECOMMENDED ACTIONS:
================================================================================

1. Review critical severity alerts for immediate response
2. Correlate with Caldera campaign timeline
3. Document false positives or tuning requirements
4. Archive for compliance and auditing (90-day retention)
5. Share with security team for incident analysis

================================================================================
SUMMARY_EOF
    
    # Calculate statistics from JSON
    local total=$(jq 'length' "$json_file")
    local critical=$(jq '[.[] | select(.priority == "Critical")] | length' "$json_file")
    local notice=$(jq '[.[] | select(.priority == "Notice")] | length' "$json_file")
    
    # Replace placeholders in summary
    sed -i "s/_TIMESTAMP_/$(date)/g" "$summary_file"
    sed -i "s/_TOTAL_ALERTS_/$total/g" "$summary_file"
    sed -i "s/_SEVERITY_BREAKDOWN_/Critical: $critical ($(echo "scale=1; $critical * 100 / $total" | bc)%)\n  Notice: $notice ($(echo "scale=1; $notice * 100 / $total" | bc)%)/g" "$summary_file"
    
    echo -e "${GREEN}✓ Summary Generated${NC}"
    echo "  File: $summary_file"
    echo ""
}

# Main execution
echo "Checking connectivity to k8s-master..."
check_connectivity
echo -e "${GREEN}✓ Connected${NC}"
echo ""

case "$EXPORT_FORMAT" in
    csv)
        export_csv
        ;;
    json)
        export_json
        ;;
    both)
        export_csv
        export_json
        generate_summary
        ;;
    *)
        echo "Invalid format: $EXPORT_FORMAT"
        echo "Supported formats: csv, json, both"
        exit 1
        ;;
esac

echo -e "${GREEN}✓ Export Complete!${NC}"
echo "Exports saved to: $EXPORT_DIR"
echo ""
echo "Next steps:"
echo "  1. Review the exported files"
echo "  2. Upload to SIEM for correlation"
echo "  3. Archive for compliance"
echo ""
