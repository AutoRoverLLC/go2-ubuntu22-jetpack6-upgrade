#!/bin/bash
# Execute OTA upgrade from JetPack 5.x to 6.x
# WARNING: This is a major upgrade - may not fully work, but we'll try

set -e

JETSON_IP="${JETSON_IP:-192.168.4.82}"
JETSON_USER="${JETSON_USER:-unitree}"
JETSON_PASS="${JETSON_PASS:-123}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SUURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/ota_upgrade_execution.log"

echo "=== Executing OTA Upgrade: JetPack 5.x → 6.x ===" | tee -a "$LOG_FILE"
date | tee -a "$LOG_FILE"
echo "Target: $JETSON_USER@$JETSON_IP" | tee -a "$LOG_FILE"
echo ""
echo "⚠️  WARNING: This is a MAJOR upgrade attempt"
echo "⚠️  WARNING: Ubuntu 20.04 → 22.04"
echo "⚠️  WARNING: May take 30-60 minutes"
echo "⚠️  WARNING: System will reboot"
echo ""
read -p "Continue? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Aborted by user"
    exit 1
fi

# Function to run SSH command with password
ssh_cmd() {
    sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
        "$JETSON_USER@$JETSON_IP" "echo '$JETSON_PASS' | sudo -S $@"
}

# Check current state
echo ""
echo "1. Current state..."
CURRENT_RELEASE=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "cat /etc/nv_tegra_release | head -1")
echo "   Before: $CURRENT_RELEASE" | tee -a "$LOG_FILE"

# Update package lists
echo ""
echo "2. Updating package lists..."
ssh_cmd "apt update" 2>&1 | tee -a "$LOG_FILE"

# Check what will be upgraded
echo ""
echo "3. Checking upgradable packages..."
UPGRADABLE=$(ssh_cmd "apt list --upgradable 2>/dev/null | wc -l")
echo "   Packages to upgrade: $UPGRADABLE" | tee -a "$LOG_FILE"

# Try dist-upgrade
echo ""
echo "4. Performing dist-upgrade (this will take a while)..."
echo "   This may upgrade Ubuntu 20.04 → 22.04"
ssh_cmd "DEBIAN_FRONTEND=noninteractive apt dist-upgrade -y" 2>&1 | tee -a "$LOG_FILE"

# Install/upgrade nvidia-jetpack
echo ""
echo "5. Installing/upgrading nvidia-jetpack..."
ssh_cmd "DEBIAN_FRONTEND=noninteractive apt install -y nvidia-jetpack" 2>&1 | tee -a "$LOG_FILE"

# Check new version
echo ""
echo "6. Verifying new version..."
NEW_RELEASE=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "cat /etc/nv_tegra_release | head -1" 2>&1 || echo "Cannot read")
echo "   After: $NEW_RELEASE" | tee -a "$LOG_FILE"

NEW_UBUNTU=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "cat /etc/os-release | grep VERSION_ID | cut -d'=' -f2 | tr -d '\"'" 2>&1 || echo "Cannot read")
echo "   Ubuntu: $NEW_UBUNTU" | tee -a "$LOG_FILE"

# Reboot
echo ""
echo "7. Rebooting to apply changes..."
echo "   Jetson will reboot in 10 seconds..."
sleep 10
ssh_cmd "reboot" 2>&1 | tee -a "$LOG_FILE"

echo ""
echo "=== Upgrade Execution Complete ===" | tee -a "$LOG_FILE"
echo "Jetson is rebooting. Wait 2-3 minutes, then verify:" | tee -a "$LOG_FILE"
echo "  ssh $JETSON_USER@$JETSON_IP" | tee -a "$LOG_FILE"
echo "  cat /etc/os-release | grep VERSION" | tee -a "$LOG_FILE"
echo "  cat /etc/nv_tegra_release" | tee -a "$LOG_FILE"

