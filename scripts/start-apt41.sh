#!/usr/bin/env bash
set -euo pipefail

# Helper to guide creating UMI5G_APT41 adversary & operation in Caldera
echo "UMI5G_APT41 setup guide"
echo "1) Ensure apt41-abilities.yml is imported (run import-apt41-abilities.sh)."
echo "2) In Caldera UI: Adversaries -> Create"
echo "   Name: UMI5G_APT41_Adversary"
echo "   Description: APT41 Linux-safe telecom campaign"
echo "   Tags: apt, apt41, umi5g, telecom, 5g"
echo "   Add abilities in order:"
cat <<'ORDER'
apt41-initial-001  - UMI5G_APT41 Spearphishing Attachment (T1566.001)
apt41-exec-001     - UMI5G_APT41 Shell Script Execution (T1059.004)
apt41-persist-001  - UMI5G_APT41 Cron Enumeration (T1053.003)
apt41-priv-001     - UMI5G_APT41 Privilege Escalation Check (T1068)
apt41-masq-001     - UMI5G_APT41 Process Masquerading (T1036.004)
apt41-evasion-001  - UMI5G_APT41 Command History Check (T1070.003)
apt41-cred-001     - UMI5G_APT41 Browser Credentials Discovery (T1555.003)
apt41-recon-001    - UMI5G_APT41 System Information Discovery (T1082)
apt41-lateral-001  - UMI5G_APT41 SSH Key Enumeration (T1021.004)
apt41-collect-001  - UMI5G_APT41 Local Data Discovery (T1005)
apt41-exfil-001    - UMI5G_APT41 HTTP Exfiltration Probe (T1048)
apt41-c2-001       - UMI5G_APT41 DNS Resolution Test (T1071.004)
apt41-impact-001   - UMI5G_APT41 Safety Check (T1486)
ORDER
echo "3) Operations -> Create:"
echo "   Name: UMI5G_APT41_Operation"
echo "   Adversary: UMI5G_APT41_Adversary"
echo "   Planner: batch (autonomous on)"
echo "4) Start operation and monitor outputs/logs."
