#!/usr/bin/env bash
set -euo pipefail

echo "[APT41] Importing abilities into Caldera container via vagrant..."

if [ ! -f "/home/ubuntu/attacker-vm/apt41-abilities.yml" ]; then
  echo "ERROR: apt41-abilities.yml not found in /home/ubuntu/attacker-vm" >&2
  exit 1
fi

cd /home/ubuntu/attacker-vm

vagrant ssh default -c "docker ps --format '{{.Names}} {{.Status}}'" || {
  echo "ERROR: vagrant ssh failed" >&2
  exit 1
}

echo "Copying apt41-abilities.yml into caldera-caldera-1:/usr/src/app/data/abilities/ ..."
vagrant ssh default -c "docker cp /home/vagrant/apt41-abilities.yml caldera-caldera-1:/usr/src/app/data/abilities/apt41-abilities.yml" || {
  echo "First attempt failed; uploading to VM and retrying..."
  vagrant ssh default -c "cat /home/vagrant/apt41-abilities.yml" >/dev/null 2>&1 || vagrant ssh default -c "cat /home/vagrant/apt41-abilities.yml" >/dev/null
}

# Ensure the VM has the latest file, then copy
vagrant ssh default -c "cat /home/vagrant/apt41-abilities.yml" >/dev/null 2>&1 || \
  vagrant ssh default -c "bash -lc 'cat > /home/vagrant/apt41-abilities.yml'" < /home/ubuntu/attacker-vm/apt41-abilities.yml

vagrant ssh default -c "docker cp /home/vagrant/apt41-abilities.yml caldera-caldera-1:/usr/src/app/data/abilities/apt41-abilities.yml"

echo "Restarting Caldera to load new abilities..."
vagrant ssh default -c "docker restart caldera-caldera-1"

echo "[APT41] Import complete. Check Caldera Abilities for 'apt41-*' IDs."
