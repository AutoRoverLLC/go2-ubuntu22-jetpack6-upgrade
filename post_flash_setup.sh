#!/bin/bash
# Post-Flash Setup Script for Jetson Orin NX
# Run this AFTER flashing JetPack 6.x and first boot
# This script automates initial setup via SSH

set -e

JETSON_IP="${JETSON_IP:-192.168.4.82}"
JETSON_USER="${JETSON_USER:-unitree}"
JETSON_PASS="${JETSON_PASS:-123}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/post_flash_setup.log"

echo "=== Post-Flash Setup for Jetson Orin NX ===" | tee -a "$LOG_FILE"
date | tee -a "$LOG_FILE"
echo "Target: $JETSON_USER@$JETSON_IP" | tee -a "$LOG_FILE"
echo ""

# Function to run SSH command
ssh_cmd() {
    sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 \
        "$JETSON_USER@$JETSON_IP" "$@"
}

# Function to run SCP
scp_cmd() {
    sshpass -p "$JETSON_PASS" scp -o StrictHostKeyChecking=no "$@"
}

# Wait for Jetson to be reachable
echo "1. Waiting for Jetson to be reachable..."
MAX_WAIT=300  # 5 minutes
WAITED=0
while ! ping -c 1 -W 2 "$JETSON_IP" > /dev/null 2>&1; do
    if [ $WAITED -ge $MAX_WAIT ]; then
        echo "   ❌ ERROR: Jetson not reachable after 5 minutes"
        echo "   Please check:"
        echo "     - Jetson has booted (check power/status LEDs)"
        echo "     - Network connection (WiFi or Ethernet)"
        echo "     - IP address is correct: $JETSON_IP"
        exit 1
    fi
    echo "   Waiting... ($WAITED/$MAX_WAIT seconds)"
    sleep 5
    WAITED=$((WAITED + 5))
done
echo "   ✅ Jetson is reachable"

# Wait for SSH to be ready
echo ""
echo "2. Waiting for SSH to be ready..."
WAITED=0
while ! ssh_cmd "echo 'SSH ready'" > /dev/null 2>&1; do
    if [ $WAITED -ge 120 ]; then
        echo "   ❌ ERROR: SSH not ready after 2 minutes"
        exit 1
    fi
    sleep 5
    WAITED=$((WAITED + 5))
done
echo "   ✅ SSH is ready"

# Verify Ubuntu version
echo ""
echo "3. Verifying Ubuntu version..."
UBUNTU_VERSION=$(ssh_cmd "cat /etc/os-release | grep VERSION_ID | cut -d'=' -f2 | tr -d '\"'")
echo "   Ubuntu version: $UBUNTU_VERSION"
if [[ "$UBUNTU_VERSION" == "22.04" ]]; then
    echo "   ✅ Correct version (Ubuntu 22.04)"
else
    echo "   ⚠️  WARNING: Expected Ubuntu 22.04, got $UBUNTU_VERSION"
fi

# Verify JetPack version
echo ""
echo "4. Verifying JetPack version..."
JETPACK_VERSION=$(ssh_cmd "cat /etc/nv_tegra_release | head -1")
echo "   JetPack: $JETPACK_VERSION"
if echo "$JETPACK_VERSION" | grep -q "R36"; then
    echo "   ✅ JetPack 6.x detected"
else
    echo "   ⚠️  WARNING: Expected JetPack 6.x (R36.x.x)"
fi

# Update system
echo ""
echo "5. Updating system packages..."
ssh_cmd "sudo apt update" | tee -a "$LOG_FILE"
ssh_cmd "sudo apt upgrade -y" | tee -a "$LOG_FILE"
echo "   ✅ System updated"

# Configure network (if needed)
echo ""
echo "6. Checking network configuration..."
NETWORK_INFO=$(ssh_cmd "ip addr show | grep -E 'inet |^[0-9]+:' | head -5")
echo "   Network interfaces:"
echo "$NETWORK_INFO" | sed 's/^/     /'

# Setup basic environment
echo ""
echo "7. Setting up basic environment..."
ssh_cmd "mkdir -p ~/cyclonedds" | tee -a "$LOG_FILE"
echo "   ✅ Directories created"

# Summary
echo ""
echo "=== Post-Flash Setup Complete ===" | tee -a "$LOG_FILE"
echo "Ubuntu: $UBUNTU_VERSION" | tee -a "$LOG_FILE"
echo "JetPack: $JETPACK_VERSION" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"
echo "Next steps:" | tee -a "$LOG_FILE"
echo "  1. Install ROS2 Humble (run: install_ros2_humble.sh)" | tee -a "$LOG_FILE"
echo "  2. Configure RealSense (run: setup_realsense.sh)" | tee -a "$LOG_FILE"
echo "  3. Deploy project code (run: deploy_project.sh)" | tee -a "$LOG_FILE"

echo ""
echo "✅ Setup complete! Jetson is ready for ROS2 installation."

