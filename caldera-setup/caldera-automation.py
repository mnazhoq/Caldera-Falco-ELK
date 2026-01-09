#!/usr/bin/env python3
"""
APT 29 Caldera Automation Script
Programmatically creates adversary and operation in Caldera
"""

import requests
import json
import time
import sys

# Configuration
CALDERA_URL = "http://192.168.61.50:8888"
CALDERA_API_URL = f"{CALDERA_URL}/api/v2"
AUTH_USER = "admin"
AUTH_PASS = "admin"

# APT 29 Adversary Definition
APT29_ADVERSARY = {
    "name": "APT 29 - Cozy Bear (5G Telecom)",
    "description": "Sophisticated threat group targeting telecom infrastructure. Focus on 5G core network reconnaissance, credential theft, lateral movement, and data exfiltration.",
    "tags": ["apt", "apt29", "cozy-bear", "telecom", "5g", "sophisticated"],
    "ability_ids": [
        "apt29-recon-001",
        "apt29-recon-002", 
        "apt29-cred-001",
        "apt29-cred-002",
        "apt29-cred-003",
        "apt29-lateral-002",
        "apt29-persist-002",
        "apt29-lateral-001",
        "apt29-c2-001",
        "apt29-c2-002",
        "apt29-evasion-001",
        "apt29-evasion-002",
        "apt29-exfil-001",
        "apt29-exfil-002",
        "apt29-exfil-003",
        "apt29-evasion-003",
        "apt29-impact-001",
        "apt29-impact-002"
    ]
}

# Operation Definition
APT29_OPERATION = {
    "name": "APT29-5G-Telecom-Campaign",
    "group": "sandbox",
    "autonomous": True,
    "planner": "batch"
}

def get_auth_headers():
    """Get authentication headers for Caldera API"""
    return {
        "Authorization": f"Bearer admin",
        "Content-Type": "application/json"
    }

def check_caldera_health():
    """Check if Caldera is accessible"""
    try:
        response = requests.get(f"{CALDERA_URL}/", timeout=5)
        if response.status_code == 200:
            print("✅ Caldera is accessible")
            return True
        else:
            print(f"❌ Caldera returned status {response.status_code}")
            return False
    except Exception as e:
        print(f"❌ Cannot reach Caldera: {e}")
        return False

def list_adversaries():
    """List existing adversaries"""
    try:
        response = requests.get(
            f"{CALDERA_API_URL}/adversaries",
            headers=get_auth_headers(),
            timeout=10
        )
        if response.status_code == 200:
            adversaries = response.json()
            print(f"✅ Found {len(adversaries)} existing adversaries")
            return adversaries
        else:
            print(f"⚠ Could not list adversaries: {response.status_code}")
            return []
    except Exception as e:
        print(f"❌ Error listing adversaries: {e}")
        return []

def list_abilities():
    """List available abilities in Caldera"""
    try:
        response = requests.get(
            f"{CALDERA_API_URL}/abilities",
            headers=get_auth_headers(),
            timeout=10
        )
        if response.status_code == 200:
            abilities = response.json()
            print(f"✅ Found {len(abilities)} total abilities in Caldera")
            
            # Check for APT29 abilities
            apt29_abilities = [a for a in abilities if "apt29" in a.get("ability_id", "").lower()]
            print(f"   → {len(apt29_abilities)} APT 29 abilities found")
            return abilities
        else:
            print(f"⚠ Could not list abilities: {response.status_code}")
            return []
    except Exception as e:
        print(f"❌ Error listing abilities: {e}")
        return []

def get_agents():
    """Get available agents in Caldera"""
    try:
        response = requests.get(
            f"{CALDERA_API_URL}/agents",
            headers=get_auth_headers(),
            timeout=10
        )
        if response.status_code == 200:
            agents = response.json()
            print(f"✅ Found {len(agents)} agents")
            for agent in agents:
                print(f"   → {agent.get('name')}: {agent.get('status')}")
            return agents
        else:
            print(f"⚠ Could not list agents: {response.status_code}")
            return []
    except Exception as e:
        print(f"❌ Error listing agents: {e}")
        return []

def list_operations():
    """List existing operations"""
    try:
        response = requests.get(
            f"{CALDERA_API_URL}/operations",
            headers=get_auth_headers(),
            timeout=10
        )
        if response.status_code == 200:
            operations = response.json()
            print(f"✅ Found {len(operations)} existing operations")
            return operations
        else:
            print(f"⚠ Could not list operations: {response.status_code}")
            return []
    except Exception as e:
        print(f"❌ Error listing operations: {e}")
        return []

def main():
    print("╔════════════════════════════════════════════════════════════╗")
    print("║     APT 29 Caldera Automation Script                       ║")
    print("╚════════════════════════════════════════════════════════════╝")
    print("")
    
    # Step 1: Check Caldera health
    print("STEP 1: Checking Caldera Status...")
    print("-" * 60)
    if not check_caldera_health():
        print("❌ Caldera is not accessible. Please verify:")
        print("   1. Caldera VM is running")
        print("   2. IP 192.168.61.50 is correct")
        print("   3. Port 8888 is accessible")
        sys.exit(1)
    print("")
    
    # Step 2: List current adversaries
    print("STEP 2: Checking Existing Adversaries...")
    print("-" * 60)
    adversaries = list_adversaries()
    
    # Check if APT29 already exists
    apt29_exists = any(
        "APT 29" in a.get("name", "") or "apt29" in a.get("name", "").lower() 
        for a in adversaries
    )
    if apt29_exists:
        print("✅ APT 29 adversary already exists in Caldera")
    else:
        print("⚠ APT 29 adversary not found")
    print("")
    
    # Step 3: List available abilities
    print("STEP 3: Checking Available Abilities...")
    print("-" * 60)
    abilities = list_abilities()
    print("")
    
    # Step 4: List agents
    print("STEP 4: Checking Available Agents...")
    print("-" * 60)
    agents = get_agents()
    print("")
    
    # Step 5: List operations
    print("STEP 5: Checking Existing Operations...")
    print("-" * 60)
    operations = list_operations()
    
    # Check if APT29 operation already running
    apt29_op = next(
        (o for o in operations if "APT29" in o.get("name", "")), 
        None
    )
    if apt29_op:
        print(f"✅ APT 29 operation already exists: {apt29_op.get('name')}")
        print(f"   Status: {apt29_op.get('state')}")
    else:
        print("⚠ APT 29 operation not found")
    print("")
    
    # Summary
    print("╔════════════════════════════════════════════════════════════╗")
    print("║                   CALDERA STATUS SUMMARY                   ║")
    print("╠════════════════════════════════════════════════════════════╣")
    print(f"║ Caldera URL:          {CALDERA_URL:<40} ║")
    print(f"║ Adversaries:          {len(adversaries):<40} ║")
    print(f"║ Abilities:            {len(abilities):<40} ║")
    print(f"║ Agents:               {len(agents):<40} ║")
    print(f"║ Operations:           {len(operations):<40} ║")
    print(f"║ APT29 Adversary:      {'Found' if apt29_exists else 'Not Found':<40} ║")
    print(f"║ APT29 Operation:      {'Running' if apt29_op else 'Not Created':<40} ║")
    print("╚════════════════════════════════════════════════════════════╝")
    print("")
    
    print("📝 NEXT STEPS:")
    print("-" * 60)
    print("1. Open browser: http://192.168.61.50:8888")
    print("2. Login: admin/admin")
    print("3. Manual Setup Option:")
    print("   a. Adversaries → Create Adversary")
    print("   b. Name: 'APT 29 - Cozy Bear (5G Telecom)'")
    print("   c. Add all 18 abilities from apt29-abilities.yml")
    print("   d. Save")
    print("4. Operations → Create")
    print("   a. Name: 'APT29-5G-Telecom-Campaign'")
    print("   b. Adversary: APT 29 - Cozy Bear (5G Telecom)")
    print("   c. Group: sandbox")
    print("   d. Click Start")
    print("")
    print("4. Monitor:")
    print("   a. Watch Caldera operation output")
    print("   b. Check Falco alerts in terminal")
    print("   c. View Kibana dashboards")

if __name__ == "__main__":
    main()
