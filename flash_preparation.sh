#!/bin/bash
# Prepare for flashing JetPack 6.x to Jetson Orin NX
# This script verifies prerequisites and prepares flash environment

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JETPACK_DIR="$SCRIPT_DIR/jetpack6"
LOG_FILE="$SCRIPT_DIR/flash_prep.log"

echo "=== Flash Preparation Check ===" | tee -a "$LOG_FILE"
date | tee -a "$LOG_FILE"

# Check host OS
echo ""
echo "1. Checking host OS..."
if [ -f /etc/os-release ]; then
    . /etc/os-release
    echo "   OS: $PRETTY_NAME"
    if [[ "$VERSION_ID" == "22.04" ]] || [[ "$VERSION_ID" == "24.04" ]]; then
        echo "   ✅ Host OS compatible (Ubuntu 22.04 or 24.04)"
    else
        echo "   ⚠️  WARNING: Host should be Ubuntu 22.04 or 24.04 for JetPack 6.x"
    fi
else
    echo "   ⚠️  Cannot determine OS version"
fi

# Check disk space
echo ""
echo "2. Checking disk space..."
AVAILABLE=$(df -h / | tail -1 | awk '{print $4}')
echo "   Available: $AVAILABLE"
if [ $(df -BG / | tail -1 | awk '{print $4}' | sed 's/G//') -gt 50 ]; then
    echo "   ✅ Sufficient disk space (>50GB required)"
else
    echo "   ❌ ERROR: Need at least 50GB free space"
    exit 1
fi

# Check for JetPack archive
echo ""
echo "3. Checking for JetPack archive..."
if ls "$JETPACK_DIR"/JetPack_*.tbz2 1> /dev/null 2>&1; then
    JETPACK_FILE=$(ls "$JETPACK_DIR"/JetPack_*.tbz2 | head -1)
    echo "   ✅ Found: $(basename "$JETPACK_FILE")"
    echo "   Size: $(du -h "$JETPACK_FILE" | cut -f1)"
    
    # Check if extracted
    if [ -d "$JETPACK_DIR/Linux_for_Tegra" ]; then
        echo "   ✅ Already extracted"
        FLASH_DIR="$JETPACK_DIR/Linux_for_Tegra"
    else
        echo "   ⏳ Not extracted yet"
        echo ""
        echo "   To extract, run:"
        echo "     cd $JETPACK_DIR"
        echo "     tar xf $(basename "$JETPACK_FILE")"
        FLASH_DIR=""
    fi
else
    echo "   ❌ No JetPack archive found"
    echo ""
    echo "   Please download JetPack 6.2.1 first:"
    echo "   1. Visit: https://developer.nvidia.com/embedded/jetpack"
    echo "   2. Download for Jetson Orin NX"
    echo "   3. Save to: $JETPACK_DIR/"
    exit 1
fi

# Check USB connection (if Jetson is in recovery mode)
echo ""
echo "4. Checking for Jetson in recovery mode..."
if lsusb | grep -i nvidia | grep -i apx > /dev/null 2>&1; then
    echo "   ✅ Jetson detected in recovery mode!"
    echo "   Device: $(lsusb | grep -i nvidia | grep -i apx)"
    RECOVERY_MODE=true
else
    echo "   ⏳ Jetson not in recovery mode"
    echo "   (This is OK if you haven't entered recovery mode yet)"
    RECOVERY_MODE=false
fi

# Check flash script
if [ -n "$FLASH_DIR" ] && [ -f "$FLASH_DIR/flash.sh" ]; then
    echo ""
    echo "5. Flash script found:"
    echo "   ✅ $FLASH_DIR/flash.sh"
    echo ""
    echo "   Ready to flash! Command will be:"
    echo "     cd $FLASH_DIR"
    echo "     sudo ./flash.sh jetson-orin-nx-devkit internal"
    echo ""
    echo "   ⚠️  WARNING: This will erase all data on Jetson!"
    echo "   ⚠️  Ensure backups are complete before proceeding"
    echo "   ⚠️  Ensure Jetson is in recovery mode"
    echo ""
    
    if [ "$RECOVERY_MODE" = true ]; then
        echo "   ✅ Jetson is in recovery mode - ready to flash"
    else
        echo "   ⏳ Put Jetson in recovery mode first (see recovery_mode_instructions.md)"
    fi
else
    echo ""
    echo "5. Flash script not found yet"
    echo "   Extract JetPack archive first"
fi

# Summary
echo ""
echo "=== Preparation Summary ===" | tee -a "$LOG_FILE"
echo "Host OS: $(cat /etc/os-release | grep PRETTY_NAME | cut -d'"' -f2)" | tee -a "$LOG_FILE"
echo "Disk space: $AVAILABLE" | tee -a "$LOG_FILE"
if [ -n "$JETPACK_FILE" ]; then
    echo "JetPack archive: $(basename "$JETPACK_FILE")" | tee -a "$LOG_FILE"
fi
echo "Recovery mode: $RECOVERY_MODE" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"

if [ -n "$FLASH_DIR" ] && [ "$RECOVERY_MODE" = true ]; then
    echo "✅ READY TO FLASH" | tee -a "$LOG_FILE"
    echo ""
    echo "Next step: Run flash command (requires sudo confirmation)"
else
    echo "⏳ NOT READY - Complete prerequisites first" | tee -a "$LOG_FILE"
fi

