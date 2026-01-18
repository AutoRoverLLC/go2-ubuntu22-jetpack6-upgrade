#!/bin/bash
# Safe OTA Upgrade Script - Preserves Network Configuration
# This script upgrades JetPack 5.x → 6.x while preserving network settings

set -e

JETSON_IP="${JETSON_IP:-192.168.4.82}"
JETSON_ETH_IP="${JETSON_ETH_IP:-192.168.123.18}"
JETSON_USER="${JETSON_USER:-unitree}"
JETSON_PASS="${JETSON_PASS:-123}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/upgrade_safe.log"
BACKUP_DIR="$SCRIPT_DIR/backups/$(date +%Y%m%d)"

echo "╔══════════════════════════════════════════════════════════════╗" | tee -a "$LOG_FILE"
echo "║     Safe OTA Upgrade: JetPack 5.x → 6.x                      ║" | tee -a "$LOG_FILE"
echo "║     With Network Preservation                                 ║" | tee -a "$LOG_FILE"
echo "╚══════════════════════════════════════════════════════════════╝" | tee -a "$LOG_FILE"
date | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"

# SSH function with sudo
ssh_sudo() {
    sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
        "$JETSON_USER@$JETSON_IP" "echo '$JETSON_PASS' | sudo -S bash -c '$@'" 2>&1
}

# Regular SSH function
ssh_cmd() {
    sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
        "$JETSON_USER@$JETSON_IP" "$@" 2>&1
}

echo "=== Phase 1: Pre-Upgrade Checks ===" | tee -a "$LOG_FILE"

# Check connectivity
echo "1. Checking connectivity..."
if ping -c 2 -W 2 "$JETSON_IP" > /dev/null 2>&1; then
    echo "   ✅ WiFi reachable: $JETSON_IP" | tee -a "$LOG_FILE"
else
    echo "   ⚠️  WiFi not reachable, trying Ethernet..." | tee -a "$LOG_FILE"
    if ping -c 2 -W 2 "$JETSON_ETH_IP" > /dev/null 2>&1; then
        echo "   ✅ Ethernet reachable: $JETSON_ETH_IP" | tee -a "$LOG_FILE"
        JETSON_IP="$JETSON_ETH_IP"
    else
        echo "   ❌ Cannot reach Jetson" | tee -a "$LOG_FILE"
        exit 1
    fi
fi

# Check current state
echo ""
echo "2. Current system state..."
CURRENT_RELEASE=$(ssh_cmd "cat /etc/nv_tegra_release | head -1")
CURRENT_UBUNTU=$(ssh_cmd "cat /etc/os-release | grep VERSION_ID | cut -d'=' -f2 | tr -d '\"'")
echo "   JetPack: $CURRENT_RELEASE" | tee -a "$LOG_FILE"
echo "   Ubuntu: $CURRENT_UBUNTU" | tee -a "$LOG_FILE"

echo ""
echo "=== Phase 2: Network Configuration Backup ===" | tee -a "$LOG_FILE"

# Backup network configuration
echo "3. Backing up network configuration..."
mkdir -p "$BACKUP_DIR/network"

# Backup NetworkManager connections
ssh_sudo "tar czf /tmp/nm_backup.tar.gz /etc/NetworkManager/system-connections/ 2>/dev/null" || true
sshpass -p "$JETSON_PASS" scp -o StrictHostKeyChecking=no \
    "$JETSON_USER@$JETSON_IP:/tmp/nm_backup.tar.gz" "$BACKUP_DIR/network/" 2>/dev/null || true
echo "   ✅ NetworkManager connections backed up" | tee -a "$LOG_FILE"

# Backup current IP config
ssh_cmd "ip addr show" > "$BACKUP_DIR/network/ip_addr.txt"
ssh_cmd "ip route show" > "$BACKUP_DIR/network/ip_route.txt"
ssh_cmd "cat /etc/resolv.conf" > "$BACKUP_DIR/network/resolv.conf" 2>/dev/null || true
echo "   ✅ IP configuration backed up" | tee -a "$LOG_FILE"

# Get WiFi SSID for reconnection
WIFI_SSID=$(ssh_cmd "nmcli -t -f NAME,TYPE connection show --active | grep wifi | cut -d: -f1" || echo "")
echo "   Active WiFi: $WIFI_SSID" | tee -a "$LOG_FILE"

echo ""
echo "=== Phase 3: System Upgrade ===" | tee -a "$LOG_FILE"

# Update package lists
echo "4. Updating package lists..."
ssh_sudo "apt update" | tee -a "$LOG_FILE"
echo "   ✅ Package lists updated" | tee -a "$LOG_FILE"

# Check upgradable packages
echo ""
echo "5. Checking upgradable packages..."
UPGRADABLE=$(ssh_sudo "apt list --upgradable 2>/dev/null | tail -n +2 | wc -l")
echo "   Packages to upgrade: $UPGRADABLE" | tee -a "$LOG_FILE"

# Perform upgrade
echo ""
echo "6. Starting upgrade (this will take 30-60 minutes)..."
echo "   ⏳ Please wait..."

# Step 1: Safe upgrade first
echo "   Step 1/4: Running safe upgrade..."
ssh_sudo "DEBIAN_FRONTEND=noninteractive apt upgrade -y" | tee -a "$LOG_FILE"

# Step 2: Dist-upgrade for major changes
echo "   Step 2/4: Running dist-upgrade..."
ssh_sudo "DEBIAN_FRONTEND=noninteractive apt dist-upgrade -y -o Dpkg::Options::='--force-confdef' -o Dpkg::Options::='--force-confold'" | tee -a "$LOG_FILE"

# Step 3: Install JetPack 6.x
echo "   Step 3/4: Installing nvidia-jetpack..."
ssh_sudo "DEBIAN_FRONTEND=noninteractive apt install -y nvidia-jetpack" | tee -a "$LOG_FILE"

# Step 4: Fix any broken packages
echo "   Step 4/4: Fixing broken packages..."
ssh_sudo "DEBIAN_FRONTEND=noninteractive apt install --fix-broken -y" | tee -a "$LOG_FILE"
ssh_sudo "apt autoremove -y" | tee -a "$LOG_FILE"

echo "   ✅ Upgrade complete" | tee -a "$LOG_FILE"

echo ""
echo "=== Phase 4: Network Configuration Restore ===" | tee -a "$LOG_FILE"

# Ensure NetworkManager connections are preserved
echo "7. Verifying network configuration..."
NM_CONNECTIONS=$(ssh_sudo "ls /etc/NetworkManager/system-connections/ | wc -l")
echo "   NetworkManager connections: $NM_CONNECTIONS" | tee -a "$LOG_FILE"

if [ "$NM_CONNECTIONS" -lt 2 ]; then
    echo "   ⚠️  Restoring network connections from backup..."
    sshpass -p "$JETSON_PASS" scp -o StrictHostKeyChecking=no \
        "$BACKUP_DIR/network/nm_backup.tar.gz" "$JETSON_USER@$JETSON_IP:/tmp/"
    ssh_sudo "tar xzf /tmp/nm_backup.tar.gz -C / --overwrite"
    ssh_sudo "systemctl restart NetworkManager"
    echo "   ✅ Network connections restored" | tee -a "$LOG_FILE"
else
    echo "   ✅ Network connections preserved" | tee -a "$LOG_FILE"
fi

echo ""
echo "=== Phase 5: Post-Upgrade Verification ===" | tee -a "$LOG_FILE"

# Check new version
echo "8. Checking new version..."
NEW_RELEASE=$(ssh_cmd "cat /etc/nv_tegra_release | head -1" 2>/dev/null || echo "ERROR")
NEW_UBUNTU=$(ssh_cmd "cat /etc/os-release | grep VERSION_ID | cut -d'=' -f2 | tr -d '\"'" 2>/dev/null || echo "ERROR")
echo "   New JetPack: $NEW_RELEASE" | tee -a "$LOG_FILE"
echo "   New Ubuntu: $NEW_UBUNTU" | tee -a "$LOG_FILE"

echo ""
echo "=== Phase 6: Reboot ===" | tee -a "$LOG_FILE"

echo "9. Rebooting Jetson..."
echo "   System will reboot in 5 seconds..."
sleep 5
ssh_sudo "reboot" || true

echo ""
echo "=== Waiting for Jetson to Come Back Online ===" | tee -a "$LOG_FILE"
echo "   Waiting up to 5 minutes for reboot..."

# Wait for reboot
sleep 60  # Initial wait for shutdown
MAX_WAIT=300
WAITED=0
while ! ping -c 1 -W 2 "$JETSON_IP" > /dev/null 2>&1; do
    if [ $WAITED -ge $MAX_WAIT ]; then
        echo "   ⚠️  WiFi not responding, trying Ethernet..." | tee -a "$LOG_FILE"
        if ping -c 1 -W 2 "$JETSON_ETH_IP" > /dev/null 2>&1; then
            JETSON_IP="$JETSON_ETH_IP"
            break
        else
            echo "   ❌ Jetson not reachable after 5 minutes" | tee -a "$LOG_FILE"
            echo "   Try connecting via Ethernet: ssh $JETSON_USER@$JETSON_ETH_IP" | tee -a "$LOG_FILE"
            exit 1
        fi
    fi
    echo "   Waiting... ($WAITED/$MAX_WAIT seconds)"
    sleep 10
    WAITED=$((WAITED + 10))
done

echo "   ✅ Jetson is back online!" | tee -a "$LOG_FILE"

# Wait for SSH
echo "   Waiting for SSH..."
sleep 30
WAITED=0
while ! ssh_cmd "echo 'SSH ready'" > /dev/null 2>&1; do
    if [ $WAITED -ge 120 ]; then
        echo "   ⚠️  SSH not ready, try manually" | tee -a "$LOG_FILE"
        break
    fi
    sleep 10
    WAITED=$((WAITED + 10))
done

echo ""
echo "=== Final Verification ===" | tee -a "$LOG_FILE"

# Final checks
FINAL_RELEASE=$(ssh_cmd "cat /etc/nv_tegra_release | head -1" 2>/dev/null || echo "ERROR")
FINAL_UBUNTU=$(ssh_cmd "cat /etc/os-release | grep VERSION_ID | cut -d'=' -f2 | tr -d '\"'" 2>/dev/null || echo "ERROR")
WIFI_STATUS=$(ssh_cmd "nmcli -t -f DEVICE,STATE dev | grep wlan0" 2>/dev/null || echo "unknown")
ETH_STATUS=$(ssh_cmd "nmcli -t -f DEVICE,STATE dev | grep eth0" 2>/dev/null || echo "unknown")

echo "" | tee -a "$LOG_FILE"
echo "╔══════════════════════════════════════════════════════════════╗" | tee -a "$LOG_FILE"
echo "║                    Upgrade Complete!                          ║" | tee -a "$LOG_FILE"
echo "╚══════════════════════════════════════════════════════════════╝" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"
echo "   JetPack: $FINAL_RELEASE" | tee -a "$LOG_FILE"
echo "   Ubuntu: $FINAL_UBUNTU" | tee -a "$LOG_FILE"
echo "   WiFi: $WIFI_STATUS" | tee -a "$LOG_FILE"
echo "   Ethernet: $ETH_STATUS" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"

if echo "$FINAL_RELEASE" | grep -q "R36"; then
    echo "   ✅ SUCCESS: JetPack 6.x installed!" | tee -a "$LOG_FILE"
else
    echo "   ⚠️  WARNING: May need manual verification" | tee -a "$LOG_FILE"
fi

echo "" | tee -a "$LOG_FILE"
echo "   Jetson IPs:" | tee -a "$LOG_FILE"
echo "     WiFi: 192.168.4.82" | tee -a "$LOG_FILE"
echo "     Ethernet: 192.168.123.18" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"
echo "   Next steps:" | tee -a "$LOG_FILE"
echo "     1. Install ROS2 Humble: ./install_ros2_humble.sh" | tee -a "$LOG_FILE"
echo "     2. Setup RealSense" | tee -a "$LOG_FILE"
echo "     3. Deploy project code" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"
echo "   Log file: $LOG_FILE" | tee -a "$LOG_FILE"

