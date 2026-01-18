#!/bin/bash
# Attempt OTA/apt-based upgrade from JetPack 5.x to 6.x
# This script tries to upgrade via apt without requiring manual download
# Note: Major version jumps (5→6) may not be fully supported via apt

set -e

JETSON_IP="${JETSON_IP:-192.168.4.82}"
JETSON_USER="${JETSON_USER:-unitree}"
JETSON_PASS="${JETSON_PASS:-123}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/ota_upgrade.log"

echo "=== Attempting OTA Upgrade: JetPack 5.x → 6.x ===" | tee -a "$LOG_FILE"
date | tee -a "$LOG_FILE"
echo "Target: $JETSON_USER@$JETSON_IP" | tee -a "$LOG_FILE"
echo ""

# Function to run SSH command
ssh_cmd() {
    sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
        "$JETSON_USER@$JETSON_IP" "$@"
}

# Check current version
echo "1. Checking current version..."
CURRENT_RELEASE=$(ssh_cmd "cat /etc/nv_tegra_release | head -1")
echo "   Current: $CURRENT_RELEASE" | tee -a "$LOG_FILE"

CURRENT_UBUNTU=$(ssh_cmd "cat /etc/os-release | grep VERSION_ID | cut -d'=' -f2 | tr -d '\"'")
echo "   Ubuntu: $CURRENT_UBUNTU" | tee -a "$LOG_FILE"

# Check NVIDIA apt sources
echo ""
echo "2. Checking NVIDIA apt sources..."
SOURCES_FILE="/etc/apt/sources.list.d/nvidia-l4t-apt-source.list"
SOURCES_CONTENT=$(ssh_cmd "cat $SOURCES_FILE 2>/dev/null" || echo "NOT_FOUND")
echo "$SOURCES_CONTENT" | tee -a "$LOG_FILE"

if [ "$SOURCES_CONTENT" = "NOT_FOUND" ]; then
    echo "   ⚠️  No NVIDIA sources found - may need to add them"
else
    echo "   ✅ NVIDIA sources exist"
fi

# Check available JetPack versions
echo ""
echo "3. Checking available JetPack versions..."
ssh_cmd "sudo apt update" | tee -a "$LOG_FILE"
JETPACK_VERSIONS=$(ssh_cmd "apt-cache policy nvidia-jetpack 2>/dev/null | grep -E 'Candidate|Version table' -A 5" || echo "Package not found")
echo "$JETPACK_VERSIONS" | tee -a "$LOG_FILE"

# Try to find JetPack 6.x in repositories
echo ""
echo "4. Searching for JetPack 6.x availability..."
JETPACK_6_AVAILABLE=$(ssh_cmd "apt-cache search nvidia-jetpack 2>/dev/null | grep -i '6\.' || echo 'Not found'")
echo "$JETPACK_6_AVAILABLE" | tee -a "$LOG_FILE"

# Check if we can update sources to JetPack 6.x
echo ""
echo "5. Attempting to update sources to JetPack 6.x..."
echo "   ⚠️  This is experimental - major version jumps may not work via apt"

# Extract current release from sources
CURRENT_REPO_RELEASE=$(echo "$SOURCES_CONTENT" | grep -oP 'r\d+\.\d+' | head -1 || echo "unknown")
echo "   Current repo release: $CURRENT_REPO_RELEASE"

# Try to update to R36.x (JetPack 6.x)
if [ "$CURRENT_REPO_RELEASE" != "unknown" ]; then
    echo ""
    echo "   Attempting to update sources to R36.3 (JetPack 6.2.1)..."
    echo "   ⚠️  This will modify apt sources - backup first"
    
    # Backup sources
    ssh_cmd "sudo cp $SOURCES_FILE ${SOURCES_FILE}.backup.$(date +%Y%m%d)" | tee -a "$LOG_FILE"
    
    # Update sources to R36.3
    ssh_cmd "sudo sed -i 's/r35\./r36.3/g' $SOURCES_FILE" 2>&1 | tee -a "$LOG_FILE"
    ssh_cmd "sudo sed -i 's/r34\./r36.3/g' $SOURCES_FILE" 2>&1 | tee -a "$LOG_FILE"
    
    # Verify change
    UPDATED_SOURCES=$(ssh_cmd "cat $SOURCES_FILE")
    echo "   Updated sources:" | tee -a "$LOG_FILE"
    echo "$UPDATED_SOURCES" | tee -a "$LOG_FILE"
    
    # Update apt
    echo ""
    echo "6. Updating package lists with new sources..."
    UPDATE_OUTPUT=$(ssh_cmd "sudo apt update 2>&1")
    echo "$UPDATE_OUTPUT" | tee -a "$LOG_FILE"
    
    # Check for errors
    if echo "$UPDATE_OUTPUT" | grep -qi "404\|not found\|failed"; then
        echo "   ❌ ERROR: Sources update failed - R36.3 may not be available via apt"
        echo "   Restoring backup..."
        ssh_cmd "sudo cp ${SOURCES_FILE}.backup.* $SOURCES_FILE" 2>&1 | tee -a "$LOG_FILE"
        echo ""
        echo "   ⚠️  OTA upgrade to JetPack 6.x is NOT available via apt"
        echo "   Major version jumps (5→6) require full image flash"
        exit 1
    else
        echo "   ✅ Sources updated successfully"
        
        # Check if JetPack 6.x packages are now available
        echo ""
        echo "7. Checking for JetPack 6.x packages..."
        JETPACK_6_PKG=$(ssh_cmd "apt-cache policy nvidia-jetpack 2>/dev/null | grep -E 'Candidate|Version' | head -5")
        echo "$JETPACK_6_PKG" | tee -a "$LOG_FILE"
        
        if echo "$JETPACK_6_PKG" | grep -q "6\."; then
            echo "   ✅ JetPack 6.x packages found!"
            echo ""
            echo "8. Attempting upgrade..."
            echo "   ⚠️  WARNING: This is a major upgrade - may take 30-60 minutes"
            echo "   ⚠️  WARNING: System will reboot after upgrade"
            echo ""
            echo "   To proceed, run on Jetson:"
            echo "     sudo apt dist-upgrade -y"
            echo "     sudo reboot"
            echo ""
            echo "   Or continue automatically? (requires confirmation)"
        else
            echo "   ❌ JetPack 6.x packages not available via apt"
            echo "   Major version upgrade requires full image flash"
        fi
    fi
else
    echo "   ❌ Cannot determine current release - cannot update sources"
fi

echo ""
echo "=== OTA Upgrade Attempt Complete ===" | tee -a "$LOG_FILE"
echo "Check log: $LOG_FILE" | tee -a "$LOG_FILE"

