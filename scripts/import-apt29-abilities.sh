#!/bin/bash
# Import APT 29 abilities into Caldera

echo "╔════════════════════════════════════════════════════════════╗"
echo "║     Importing APT 29 Abilities into Caldera                ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Step 1: Copy abilities file to Caldera container
echo "STEP 1: Copying apt29-abilities.yml to Caldera container..."
echo "------------------------------------------------------------"
docker cp /home/vagrant/apt29-abilities.yml caldera-caldera-1:/usr/src/app/data/abilities/apt29-abilities.yml

if [ $? -eq 0 ]; then
    echo "✅ File copied successfully"
else
    echo "❌ Failed to copy file"
    exit 1
fi
echo ""

# Step 2: Restart Caldera to load new abilities
echo "STEP 2: Restarting Caldera container to load abilities..."
echo "------------------------------------------------------------"
docker restart caldera-caldera-1

echo "⏳ Waiting for Caldera to restart (30 seconds)..."
sleep 30

# Check if Caldera is back up
for i in {1..10}; do
    if curl -s http://localhost:8888 > /dev/null 2>&1; then
        echo "✅ Caldera is back online"
        break
    fi
    echo "   Waiting... ($i/10)"
    sleep 3
done
echo ""

# Step 3: Verify abilities were loaded
echo "STEP 3: Verifying APT29 abilities are loaded..."
echo "------------------------------------------------------------"
docker exec caldera-caldera-1 ls -la /usr/src/app/data/abilities/ | grep apt29

if [ $? -eq 0 ]; then
    echo "✅ APT29 abilities file is present in Caldera"
else
    echo "⚠️  Could not verify file presence"
fi
echo ""

echo "╔════════════════════════════════════════════════════════════╗"
echo "║                    IMPORT COMPLETE                          ║"
echo "╠════════════════════════════════════════════════════════════╣"
echo "║ Next Steps:                                                 ║"
echo "║ 1. Open http://192.168.61.50:8888 in browser              ║"
echo "║ 2. Login: admin/admin                                       ║"
echo "║ 3. Go to Abilities section                                  ║"
echo "║ 4. Search for 'apt29' - you should see 18 abilities        ║"
echo "║ 5. Continue with creating adversary profile                ║"
echo "╚════════════════════════════════════════════════════════════╝"
