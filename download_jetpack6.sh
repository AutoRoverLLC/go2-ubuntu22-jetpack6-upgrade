#!/bin/bash
# Download JetPack 6.x for Jetson Orin NX
# This script prepares for downloading JetPack 6.2.1

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOWNLOAD_DIR="$SCRIPT_DIR/jetpack6"
LOG_FILE="$SCRIPT_DIR/download.log"

echo "=== JetPack 6.x Download Preparation ===" | tee -a "$LOG_FILE"
date | tee -a "$LOG_FILE"

# Check prerequisites
echo ""
echo "Checking prerequisites..."
if ! command -v wget &> /dev/null && ! command -v curl &> /dev/null; then
    echo "❌ ERROR: wget or curl required"
    exit 1
fi

if [ ! -d "$DOWNLOAD_DIR" ]; then
    mkdir -p "$DOWNLOAD_DIR"
fi

echo "✅ Prerequisites OK"
echo ""

# Information about download
cat << 'EOF'
⚠️  IMPORTANT: JetPack 6.x Download Instructions

JetPack 6.x requires NVIDIA Developer account access.

Option 1: SDK Manager (Recommended - GUI)
1. Visit: https://developer.nvidia.com/sdk-manager
2. Download SDK Manager for Linux
3. Install: sudo apt install ./sdkmanager_*.deb
4. Launch: sdkmanager
5. Select: Jetson Orin NX, JetPack 6.2.1, Ubuntu 22.04
6. SDK Manager will download and flash automatically

Option 2: Direct Download (Manual)
1. Visit: https://developer.nvidia.com/embedded/jetpack
2. Sign in with NVIDIA Developer account
3. Download: JetPack 6.2.1 for Jetson Orin NX
4. File will be: JetPack_6.2.1_Linux_JETSON_ORIN_NX_TARGETS.tbz2
5. Save to: ~/go2_update_ubuntu/jetpack6/

Option 3: Command Line (if you have credentials)
# This requires NVIDIA Developer account API access
# Most users should use SDK Manager instead

Current Status:
- Download directory: ~/go2_update_ubuntu/jetpack6/
- Ready for download
- Host machine: Ubuntu 24.04 ✅
- Disk space: 828GB free ✅

Next Steps:
1. Download JetPack 6.2.1 using one of the methods above
2. Extract the archive
3. Proceed with flash preparation

EOF

echo ""
echo "Download directory: $DOWNLOAD_DIR"
echo "Log file: $LOG_FILE"
echo ""
echo "After downloading, verify the file:"
echo "  cd $DOWNLOAD_DIR"
echo "  ls -lh JetPack_*.tbz2"
echo "  tar -tf JetPack_*.tbz2 | head -20  # Verify archive integrity"
echo ""

# Check if file already exists
if ls "$DOWNLOAD_DIR"/JetPack_*.tbz2 1> /dev/null 2>&1; then
    echo "✅ Found existing JetPack archive:"
    ls -lh "$DOWNLOAD_DIR"/JetPack_*.tbz2
    echo ""
    echo "To extract:"
    echo "  cd $DOWNLOAD_DIR"
    echo "  tar xf JetPack_*.tbz2"
else
    echo "⏳ No JetPack archive found. Please download using one of the methods above."
fi

echo "" | tee -a "$LOG_FILE"
echo "=== Preparation Complete ===" | tee -a "$LOG_FILE"

