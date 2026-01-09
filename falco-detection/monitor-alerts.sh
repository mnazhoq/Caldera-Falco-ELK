#!/bin/bash
# Real-time security alert monitor

echo "=== Real-Time Security Alert Monitor ==="
echo "Monitoring Falco alerts from free5gc namespace..."
echo "Press Ctrl+C to stop"
echo ""

# Follow Falco logs and filter for critical alerts
kubectl logs -n falco -l app.kubernetes.io/name=falco -f | \
  jq --unbuffered -r '
    select(.priority == "Critical" or .priority == "Warning" or .priority == "Error") |
    "\(.time) | \(.priority) | \(.rule) | \(.output)"
  '
