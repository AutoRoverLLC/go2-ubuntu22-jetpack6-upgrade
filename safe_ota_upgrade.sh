#!/bin/bash
# Safe OTA upgrade from JetPack 5.x to 6.x via apt
# This script attempts the upgrade with safety checks

set -e

JETSON_IP="${JETSON_IP:-192.168.4.82}"
JETSON_USER="${JETSON_USER:-unitree}"
JETSON_PASS="${JETSON_PASS:-123}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/ota_upgrade_safe.log"

echo "=== Safe OTA Upgrade: JetPack 5.x → 6.x ===" | tee -a "$LOG_FILE"
date | tee -a "$LOG_FILE"
echo "Target: $JETSON_USER@$JETSON_IP" | tee -a "$LOG_FILE"
echo ""

# Function to run SSH command
ssh_cmd() {
    sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
        "$JETSON_USER@$JETSON_IP" "echo '$JETSON_PASS' | sudo -S $@"
}

# Check current state
echo "1. Checking current state..."
CURRENT_RELEASE=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "cat /etc/nv_tegra_release | head -1")
CURRENT_UBUNTU=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "cat /etc/os-release | grep VERSION_ID | cut -d'=' -f2 | tr -d '\"'")
echo "   Current JetPack: $CURRENT_RELEASE" | tee -a "$LOG_FILE"
echo "   Current Ubuntu: $CURRENT_UBUNTU" | tee -a "$LOG_FILE"

# Verify sources are configured
echo ""
echo "2. Verifying NVIDIA sources..."
HAS_SOURCES=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "test -f /etc/apt/sources.list.d/nvidia-l4t-apt-source.list && echo 'YES' || echo 'NO'")
if [ "$HAS_SOURCES" = "NO" ]; then
    echo "   ❌ NVIDIA sources not configured"
    echo "   Run setup_ota_upgrade.sh first"
    exit 1
fi
echo "   ✅ Sources configured"

# Check available JetPack version
echo ""
echo "3. Checking available JetPack version..."
JETPACK_VERSION=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "apt-cache policy nvidia-jetpack | grep Candidate | awk '{print \$2}'")
echo "   Available: $JETPACK_VERSION" | tee -a "$LOG_FILE"

if echo "$JETPACK_VERSION" | grep -q "6\."; then
    echo "   ✅ JetPack 6.x available!"
else
    echo "   ❌ JetPack 6.x not available"
    exit 1
fi

# Update package lists
echo ""
echo "4. Updating package lists..."
ssh_cmd "apt update" 2>&1 | tee -a "$LOG_FILE"

# Show what will change
echo ""
echo "5. Preview of changes..."
echo "   Checking upgradable packages..."
UPGRADABLE_COUNT=$(ssh_cmd "apt list --upgradable 2>/dev/null | tail -n +2 | wc -l")
echo "   Packages to upgrade: $UPGRADABLE_COUNT" | tee -a "$LOG_FILE"

# Show critical packages
echo ""
echo "   Critical packages that will change:"
ssh_cmd "apt list --upgradable 2>/dev/null | grep -E 'nvidia-jetpack|nvidia-l4t|linux-|ubuntu-base' | head -10" | tee -a "$LOG_FILE"

# Confirm
echo ""
echo "⚠️  WARNING: This will attempt major upgrade"
echo "⚠️  WARNING: May upgrade Ubuntu 20.04 → 22.04"
echo "⚠️  WARNING: Will take 30-60 minutes"
echo "⚠️  WARNING: System will reboot"
echo ""
read -p "Proceed with upgrade? (type 'yes' to continue): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Aborted by user"
    exit 1
fi

# Perform upgrade
echo ""
echo "6. Starting upgrade (this will take a while)..."
echo "   Step 1: dist-upgrade..."
ssh_cmd "DEBIAN_FRONTEND=noninteractive apt dist-upgrade -y" 2>&1 | tee -a "$LOG_FILE"

echo ""
echo "   Step 2: Installing nvidia-jetpack..."
ssh_cmd "DEBIAN_FRONTEND=noninteractive apt install -y nvidia-jetpack" 2>&1 | tee -a "$LOG_FILE"

echo ""
echo "   Step 3: Fixing any broken packages..."
ssh_cmd "DEBIAN_FRONTEND=noninteractive apt install --fix-broken -y" 2>&1 | tee -a "$LOG_FILE"

# Check result
echo ""
echo "7. Checking upgrade result..."
NEW_RELEASE=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "cat /etc/nv_tegra_release | head -1" 2>&1 || echo "ERROR")
NEW_UBUNTU=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "cat /etc/os-release | grep VERSION_ID | cut -d'=' -f2 | tr -d '\"'" 2>&1 || echo "ERROR")

echo "   New JetPack: $NEW_RELEASE" | tee -a "$LOG_FILE"
echo "   New Ubuntu: $NEW_UBUNTU" | tee -a "$LOG_FILE"

if echo "$NEW_RELEASE" | grep -q "R36"; then
    echo "   ✅ JetPack 6.x detected!"
else
    echo "   ⚠️  WARNING: May not have fully upgraded"
fi

# Reboot
echo ""
echo "8. Rebooting to apply changes..."
echo "   Jetson will reboot in 5 seconds..."
sleep 5
ssh_cmd "reboot" 2>&1 | tee -a "$LOG_FILE" || true

echo ""
echo "=== Upgrade Complete ===" | tee -a "$LOG_FILE"
echo "Jetson is rebooting..." | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"
echo "Wait 2-3 minutes, then verify:" | tee -a "$LOG_FILE"
echo "  ssh $JETSON_USER@$JETSON_IP" | tee -a "$LOG_FILE"
echo "  cat /etc/os-release | grep VERSION" | tee -a "$LOG_FILE"
echo "  cat /etc/nv_tegra_release" | tee -a "$LOG_FILE"
echo "  ros2 --version  # (after installing ROS2)" | tee -a "$LOG_FILE"

