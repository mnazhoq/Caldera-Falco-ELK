# Caldera-Falco-ELK Integration Guide

A comprehensive guide to setup **Caldera** C2 server, detect threats with **Falco**, and visualize them in **ELK Stack**.

## 📋 Project Structure

### 1. **caldera-setup/** - Caldera C2 Server
   - `caldera-automation.py` - Automated Caldera setup and configuration
   - `generate_caldera_apt.py` - APT behavior simulation and scenario generator
   - `apt29-abilities.yml` - APT29 attack abilities and techniques
   - `apt41-abilities.yml` - APT41 attack abilities and techniques
   - Comprehensive ability definitions for attack simulation

### 2. **falco-detection/** - Falco Runtime Detection
   - `falco-values.yaml` - Helm deployment configuration
   - `falco-apt29-rules.yaml` - Detection rules for APT29 threats
   - `falco-apt41-rules.yaml` - Detection rules for APT41 threats
   - `falco-apt10-rules.yaml` - Detection rules for APT10 threats
   - `falco-comprehensive-apt-rules.yaml` - Combined comprehensive ruleset
   - `falco-custom-rules.yaml` - Custom detection rules
   - Kubescape policies and configurations
   - Complete detection workflow documentation

### 3. **elk-integration/** - ELK Stack Setup
   - `install-elk.sh` - Automated ELK stack deployment script
   - `elk-simple.yaml` - Kubernetes configuration for ELK
   - `monitor-apt41-to-elk.sh` - APT41 alert forwarding to ELK
   - `export-kubescape-to-es.sh` - Kubescape export to Elasticsearch
   - Integration guides and troubleshooting
   - Logstash configurations

### 4. **guides/** - Step-by-Step Guides
   - Complete documentation for each component
   - APT29 implementation guide
   - Integration walkthrough
   - Troubleshooting and best practices

### 5. **scripts/** - Automation Scripts
   - `import-apt29-abilities.sh` - Import APT29 abilities to Caldera
   - `import-apt41-abilities.sh` - Import APT41 abilities to Caldera
   - `start-apt10.sh` - Start APT10 campaign
   - `start-apt41.sh` - Start APT41 campaign
   - Monitoring and forwarding utilities
   - Export scripts for visualization

## 🚀 Quick Start

### Prerequisites
- Kubernetes cluster (1.20+)
- Helm 3+
- kubectl configured
- Docker (for Caldera)
- Python 3.8+

### Installation in 5 Steps

**Step 1: Deploy Caldera C2**
```bash
cd caldera-setup
python3 caldera-automation.py
```

**Step 2: Deploy Falco for Detection**
```bash
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update
helm install falco falcosecurity/falco -f falco-detection/falco-values.yaml
```

**Step 3: Setup ELK Stack**
```bash
cd elk-integration
bash install-elk.sh
```

**Step 4: Import APT Abilities**
```bash
cd scripts
bash import-apt29-abilities.sh
bash import-apt41-abilities.sh
```

**Step 5: Trigger Alerts and Monitor**
```bash
# In Caldera UI: Create operation and execute abilities
# Monitor in Kibana: http://localhost:5601
```

## 📊 Architecture

```
┌─────────────────────────────────┐
│  Caldera C2 Server              │
│  ├─ APT29 Simulation            │
│  ├─ APT41 Simulation            │
│  └─ APT10 Simulation            │
└──────────────┬──────────────────┘
               │
               ↓ (Attacks)
┌──────────────────────────────────┐
│  Kubernetes Cluster              │
│  ├─ Falco Runtime Detection      │
│  ├─ Services under test          │
│  └─ Monitoring agents            │
└──────────────┬───────────────────┘
               │ (Alerts)
               ↓
┌──────────────────────────────────┐
│  ELK Stack                       │
│  ├─ Elasticsearch (Storage)      │
│  ├─ Logstash (Processing)        │
│  └─ Kibana (Visualization)       │
└──────────────────────────────────┘
```

## 🎯 Use Cases

1. **Red Team Exercise**
   - Simulate realistic APT attacks with Caldera
   - Measure detection coverage with Falco
   - Analyze attack patterns in Kibana

2. **Detection Testing**
   - Test Falco rules against known attack signatures
   - Validate security configurations
   - Improve detection accuracy

3. **Incident Response Training**
   - Generate realistic alerts for training
   - Practice incident response procedures
   - Analyze attack timelines

4. **Security Validation**
   - Verify threat detection capabilities
   - Test alert forwarding and integration
   - Validate monitoring pipelines

## 📖 Key Documentation

| Document | Purpose |
|----------|---------|
| [APT29 Implementation Guide](guides/APT29_IMPLEMENTATION.md) | Step-by-step guide for APT29 simulation |
| [ELK Integration Guide](falco-detection/ELK_INTEGRATION_GUIDE.md) | Complete ELK setup and integration |
| [Falco Configuration](falco-detection/FALCO_KUBESCAPE_IMPLEMENTATION.md) | Detailed Falco configuration |
| [Detection Workflow](falco-detection/DETECTION_WORKFLOW.md) | Complete detection pipeline |
| [Quick Reference](falco-detection/QUICK_REFERENCE.md) | Quick commands and configurations |

## 🔧 Configuration Files

### Falco Detection Rules
- **APT29**: [falco-apt29-rules.yaml](falco-detection/falco-apt29-rules.yaml)
- **APT41**: [falco-apt41-rules.yaml](falco-detection/falco-apt41-rules.yaml)
- **APT10**: [falco-apt10-rules.yaml](falco-detection/falco-apt10-rules.yaml)
- **Custom**: [falco-custom-rules.yaml](falco-detection/falco-custom-rules.yaml)
- **Comprehensive**: [falco-comprehensive-apt-rules.yaml](falco-detection/falco-comprehensive-apt-rules.yaml)

### Caldera Ability Definitions
- **APT29**: [apt29-abilities.yml](caldera-setup/apt29-abilities.yml)
- **APT41**: [apt41-abilities.yml](caldera-setup/apt41-abilities.yml)

### Automation Scripts
- **Caldera Setup**: [caldera-automation.py](caldera-setup/caldera-automation.py)
- **APT Generation**: [generate_caldera_apt.py](caldera-setup/generate_caldera_apt.py)

## 🛠️ Automation Scripts

| Script | Purpose | Location |
|--------|---------|----------|
| `caldera-automation.py` | Automated Caldera setup | caldera-setup/ |
| `generate_caldera_apt.py` | Generate APT scenarios | caldera-setup/ |
| `import-apt29-abilities.sh` | Import APT29 abilities | scripts/ |
| `import-apt41-abilities.sh` | Import APT41 abilities | scripts/ |
| `start-apt10.sh` | Start APT10 campaign | scripts/ |
| `start-apt41.sh` | Start APT41 campaign | scripts/ |
| `install-elk.sh` | Deploy ELK stack | elk-integration/ |
| `monitor-apt41-to-elk.sh` | Forward APT41 alerts | elk-integration/ |
| `export-kubescape-to-es.sh` | Export to Elasticsearch | elk-integration/ |

## 📊 Integration Points

### Caldera → Falco
- Caldera executes simulated attack behaviors
- Falco monitors system calls and events
- Alerts are generated in real-time

### Falco → ELK
- Falco sends alerts via JSON output
- Logstash processes and enriches alerts
- Elasticsearch stores indexed data
- Kibana visualizes and correlates alerts

### Monitoring Flow
```
Caldera (Attack Simulation)
    ↓
Kubernetes (Execution)
    ↓
Falco (Detection Rules)
    ↓
Filebeat/Syslog (Collection)
    ↓
Logstash (Processing)
    ↓
Elasticsearch (Indexing)
    ↓
Kibana (Visualization)
```

## 🔍 Troubleshooting

### Falco Rules Not Triggering
- Check Falco pod logs: `kubectl logs -l app=falco`
- Verify rules are loaded: `kubectl get cm falco-config`
- Test with manual command execution

### No Alerts in Kibana
- Verify Logstash is receiving data
- Check Elasticsearch indices: `curl http://localhost:9200/_cat/indices`
- Verify Kibana data source configuration

### Caldera Connection Issues
- Check Caldera logs: `docker logs caldera`
- Verify network connectivity
- Check API credentials

See [SETUP_INSTRUCTIONS.md](SETUP_INSTRUCTIONS.md) for detailed troubleshooting.

## 📝 File Structure

```
Caldera-Falco-ELK/
├── caldera-setup/              # Caldera C2 configuration
│   ├── caldera-automation.py
│   ├── generate_caldera_apt.py
│   ├── apt29-abilities.yml
│   └── apt41-abilities.yml
├── falco-detection/            # Falco rules and config
│   ├── falco-values.yaml
│   ├── falco-apt*.yaml
│   ├── ELK_INTEGRATION_GUIDE.md
│   └── [other documentation]
├── elk-integration/            # ELK deployment
│   ├── install-elk.sh
│   ├── elk-simple.yaml
│   └── [configuration files]
├── guides/                     # Step-by-step guides
│   └── APT29_IMPLEMENTATION.md
├── scripts/                    # Automation scripts
│   ├── import-apt*.sh
│   └── start-apt*.sh
├── README.md                   # This file
└── SETUP_INSTRUCTIONS.md       # Detailed setup guide
```

## 🎓 Learning Path

1. **Beginner**: Start with [Quick Reference](falco-detection/QUICK_REFERENCE.md)
2. **Intermediate**: Follow [Falco Configuration](falco-detection/FALCO_KUBESCAPE_IMPLEMENTATION.md)
3. **Advanced**: Review [ELK Integration](falco-detection/ELK_INTEGRATION_GUIDE.md)
4. **Expert**: Implement [APT29 Simulation](guides/APT29_IMPLEMENTATION.md)

## 🤝 Support & Contribution

For issues, suggestions, or improvements:
1. Review existing documentation
2. Check [QUICK_REFERENCE.md](falco-detection/QUICK_REFERENCE.md) for common issues
3. Refer to official documentation for tools

## 📜 License

Proprietary - All rights reserved

## 👤 Author

mnazhoq (mnsalim.cse@gmail.com)

---

**Last Updated**: January 9, 2026

**Version**: 1.0

**Status**: Production Ready
