#!/bin/bash
# Setup OTA upgrade from JetPack 5.x to 6.x via apt
# This attempts to upgrade without manual download

set -e

JETSON_IP="${JETSON_IP:-192.168.4.82}"
JETSON_USER="${JETSON_USER:-unitree}"
JETSON_PASS="${JETSON_PASS:-123}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/ota_upgrade.log"

echo "=== Setting up OTA Upgrade: JetPack 5.x → 6.x ===" | tee -a "$LOG_FILE"
date | tee -a "$LOG_FILE"
echo "Target: $JETSON_USER@$JETSON_IP" | tee -a "$LOG_FILE"
echo ""

# Function to run SSH command with password
ssh_cmd() {
    sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
        "$JETSON_USER@$JETSON_IP" "echo '$JETSON_PASS' | sudo -S $@"
}

# Check current version
echo "1. Checking current version..."
CURRENT_RELEASE=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "cat /etc/nv_tegra_release | head -1")
echo "   Current: $CURRENT_RELEASE" | tee -a "$LOG_FILE"

CURRENT_UBUNTU=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "cat /etc/os-release | grep VERSION_ID | cut -d'=' -f2 | tr -d '\"'")
echo "   Ubuntu: $CURRENT_UBUNTU" | tee -a "$LOG_FILE"

# Check if NVIDIA sources exist
echo ""
echo "2. Checking for NVIDIA apt sources..."
SOURCES_FILE="/etc/apt/sources.list.d/nvidia-l4t-apt-source.list"
HAS_SOURCES=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP" "test -f $SOURCES_FILE && echo 'YES' || echo 'NO'")

if [ "$HAS_SOURCES" = "NO" ]; then
    echo "   ⚠️  No NVIDIA sources found - will create them"
    
    # Create NVIDIA sources for JetPack 6.x (R36.3)
    echo ""
    echo "3. Creating NVIDIA apt sources for JetPack 6.x (R36.3)..."
    
    ssh_cmd "mkdir -p /etc/apt/sources.list.d" | tee -a "$LOG_FILE"
    
    # Add NVIDIA GPG key first
    echo "   Adding NVIDIA GPG key..."
    ssh_cmd "curl -fsSL https://repo.download.nvidia.com/jetson/jetson-ota-public.asc | sudo tee /usr/share/keyrings/jetson-ota-public.asc > /dev/null" | tee -a "$LOG_FILE"
    
    # Create sources file for R36.3 (JetPack 6.2.1)
    echo "   Creating sources file..."
    ssh_cmd "cat > $SOURCES_FILE << 'EOF'
deb [arch=arm64] https://repo.download.nvidia.com/jetson/common r36.3 main
deb [arch=arm64] https://repo.download.nvidia.com/jetson/t234 r36.3 main
EOF" | tee -a "$LOG_FILE"
    
    echo "   ✅ Sources file created"
else
    echo "   ✅ NVIDIA sources exist"
    echo ""
    echo "3. Checking current sources..."
    CURRENT_SOURCES=$(sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
        "$JETSON_USER@$JETSON_IP" "cat $SOURCES_FILE")
    echo "$CURRENT_SOURCES" | tee -a "$LOG_FILE"
    
    # Backup sources
    echo ""
    echo "   Backing up current sources..."
    ssh_cmd "cp $SOURCES_FILE ${SOURCES_FILE}.backup.$(date +%Y%m%d)" | tee -a "$LOG_FILE"
    
    # Update to R36.3
    echo "   Updating to R36.3 (JetPack 6.x)..."
    ssh_cmd "sed -i 's/r35\./r36.3/g' $SOURCES_FILE" | tee -a "$LOG_FILE"
    ssh_cmd "sed -i 's/r34\./r36.3/g' $SOURCES_FILE" | tee -a "$LOG_FILE"
    ssh_cmd "sed -i 's/r33\./r36.3/g' $SOURCES_FILE" | tee -a "$LOG_FILE"
fi

# Update apt
echo ""
echo "4. Updating package lists..."
UPDATE_OUTPUT=$(ssh_cmd "apt update 2>&1")
echo "$UPDATE_OUTPUT" | tee -a "$LOG_FILE"

# Check for errors
if echo "$UPDATE_OUTPUT" | grep -qiE "404|not found|failed|error"; then
    echo ""
    echo "   ❌ ERROR: Cannot access JetPack 6.x repositories"
    echo "   This likely means:"
    echo "     - Major version jumps (5→6) require full image flash"
    echo "     - OTA upgrade to JetPack 6.x is not available via apt"
    echo ""
    echo "   ⚠️  Restoring original sources..."
    if [ "$HAS_SOURCES" = "YES" ]; then
        ssh_cmd "cp ${SOURCES_FILE}.backup.* $SOURCES_FILE 2>/dev/null || true" | tee -a "$LOG_FILE"
    else
        ssh_cmd "rm -f $SOURCES_FILE" | tee -a "$LOG_FILE"
    fi
    echo ""
    echo "   Alternative: Use SDK Manager or manual flash (requires download)"
    exit 1
fi

echo "   ✅ Package lists updated"

# Check for JetPack 6.x packages
echo ""
echo "5. Checking for JetPack 6.x packages..."
JETPACK_INFO=$(ssh_cmd "apt-cache policy nvidia-jetpack 2>&1" || echo "Package not found")
echo "$JETPACK_INFO" | tee -a "$LOG_FILE"

if echo "$JETPACK_INFO" | grep -qE "6\.|r36"; then
    echo "   ✅ JetPack 6.x packages available!"
    
    echo ""
    echo "6. Ready to upgrade..."
    echo "   ⚠️  WARNING: This is a MAJOR upgrade (Ubuntu 20.04 → 22.04)"
    echo "   ⚠️  WARNING: Will take 30-60 minutes"
    echo "   ⚠️  WARNING: System will reboot"
    echo ""
    echo "   To proceed, run on Jetson:"
    echo "     sudo apt dist-upgrade -y"
    echo "     sudo reboot"
    echo ""
    echo "   Or run automated upgrade? (y/n)"
    read -t 10 -n 1 -r REPLY || REPLY="n"
    echo ""
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "   Proceeding with automated upgrade..."
        echo ""
        echo "   Step 1: dist-upgrade (this will take a while)..."
        ssh_cmd "apt dist-upgrade -y" | tee -a "$LOG_FILE"
        
        echo ""
        echo "   Step 2: Installing nvidia-jetpack..."
        ssh_cmd "apt install -y nvidia-jetpack" | tee -a "$LOG_FILE"
        
        echo ""
        echo "   ✅ Upgrade complete! Rebooting..."
        ssh_cmd "reboot" | tee -a "$LOG_FILE"
        
        echo ""
        echo "   Jetson is rebooting. Wait 2-3 minutes, then verify:"
        echo "     ssh $JETSON_USER@$JETSON_IP"
        echo "     cat /etc/os-release | grep VERSION"
        echo "     cat /etc/nv_tegra_release"
    else
        echo "   Upgrade not executed. Run manually when ready."
    fi
else
    echo "   ❌ JetPack 6.x packages not available"
    echo ""
    echo "   ⚠️  Major version upgrade (5→6) likely requires full image flash"
    echo "   OTA upgrade via apt may not be supported for this jump"
fi

echo ""
echo "=== OTA Setup Complete ===" | tee -a "$LOG_FILE"
echo "Log: $LOG_FILE" | tee -a "$LOG_FILE"

