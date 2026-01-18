#!/bin/bash
# SDK Manager Installation Script for VM
# Run this inside the Ubuntu 22.04 VM

set -e

echo "========================================"
echo "SDK Manager Installation for VM"
echo "========================================"
echo ""

# Update system
echo "Step 1: Updating system packages..."
sudo apt update
sudo apt upgrade -y

# Install required packages
echo ""
echo "Step 2: Installing required packages..."
sudo apt install -y wget curl

# Download SDK Manager
echo ""
echo "Step 3: Downloading NVIDIA SDK Manager 2.4.0..."
cd ~
if [ ! -f "sdkmanager_2.4.0-12101_amd64.deb" ]; then
    wget https://developer.nvidia.com/downloads/sdkmanager-2.4.0-12101_amd64.deb -O sdkmanager_2.4.0-12101_amd64.deb
    echo "✓ SDK Manager downloaded"
else
    echo "✓ SDK Manager already downloaded"
fi

# Install SDK Manager
echo ""
echo "Step 4: Installing SDK Manager..."
sudo apt install -y ./sdkmanager_2.4.0-12101_amd64.deb

echo ""
echo "========================================"
echo "✓ SDK Manager Installation Complete!"
echo "========================================"
echo ""
echo "To launch SDK Manager, run: sdkmanager"
echo ""
echo "IMPORTANT: Do NOT connect USB yet!"
echo "Just verify SDK Manager opens and you can log in."
echo ""

# Launch SDK Manager
read -p "Press Enter to launch SDK Manager now..."
sdkmanager
