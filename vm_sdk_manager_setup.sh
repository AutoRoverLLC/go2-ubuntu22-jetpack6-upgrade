#!/bin/bash
# VM SDK Manager Setup Script for Unitree Go2 JetPack 6.2.1 Flash
# This script helps you complete the VM setup and flash the Jetson

set -e

echo "===================================="
echo "VM SDK Manager Setup for Go2 Robot"
echo "===================================="
echo ""

# Step 1: Start the VM
echo "Step 1: Starting VirtualBox VM..."
echo "The VM will open in a new window for Ubuntu installation."
echo ""
read -p "Press Enter to launch the VM..."

# Ensure KVM is not loaded
sudo modprobe -r kvm_intel kvm 2>/dev/null || true

# Start VM with GUI
VBoxManage startvm "Ubuntu-22.04-SDK-Manager" --type gui

echo ""
echo "✓ VM Started!"
echo ""
echo "===================================="
echo "INSTALL UBUNTU 22.04 IN THE VM"
echo "===================================="
echo ""
echo "In the VM window that just opened:"
echo "1. Select 'Install Ubuntu' (not Try Ubuntu)"
echo "2. Choose your language and keyboard layout"
echo "3. Select 'Normal installation'"
echo "4. Choose 'Erase disk and install Ubuntu' (this is the VM disk, not your PC)"
echo "5. Set timezone and user account:"
echo "   - Your name: Unitree"
echo "   - Computer name: ubuntu-sdk"
echo "   - Username: unitree"
echo "   - Password: 123"
echo "6. Wait for installation to complete (~10-15 minutes)"
echo "7. Reboot when prompted"
echo ""
read -p "Press Enter AFTER Ubuntu installation is complete and you've logged in..."

echo ""
echo "===================================="
echo "DOWNLOADING SDK MANAGER"
echo "===================================="
echo ""

# Download SDK Manager in host (we'll transfer to VM)
cd ~/go2_update_ubuntu
if [ ! -f "sdkmanager_2.4.0-12101_amd64.deb" ]; then
    echo "Downloading NVIDIA SDK Manager 2.4.0..."
    wget https://developer.nvidia.com/downloads/sdkmanager-2.4.0-12101_amd64.deb \
        -O sdkmanager_2.4.0-12101_amd64.deb
    echo "✓ SDK Manager downloaded"
else
    echo "✓ SDK Manager already downloaded"
fi

echo ""
echo "===================================="
echo "NEXT STEPS - DO THIS IN THE VM"
echo "===================================="
echo ""
echo "Now, IN THE VM, open Terminal and run these commands:"
echo ""
echo "# Update system"
echo "sudo apt update && sudo apt upgrade -y"
echo ""
echo "# Install SSH server (so we can transfer files)"
echo "sudo apt install -y openssh-server"
echo "sudo systemctl enable ssh"
echo "sudo systemctl start ssh"
echo ""
echo "# Check VM IP address"
echo "ip addr show"
echo ""
read -p "Press Enter after you've run these commands and noted the VM's IP address..."

echo ""
echo "Enter the VM's IP address (from 'ip addr show' command):"
read VM_IP

echo ""
echo "Transferring SDK Manager to VM..."
scp ~/go2_update_ubuntu/sdkmanager_2.4.0-12101_amd64.deb unitree@$VM_IP:/home/unitree/

echo ""
echo "===================================="
echo "INSTALL SDK MANAGER IN VM"
echo "===================================="
echo ""
echo "Now, IN THE VM terminal, run:"
echo ""
echo "cd ~"
echo "sudo apt install ./sdkmanager_2.4.0-12101_amd64.deb"
echo ""
read -p "Press Enter after SDK Manager is installed..."

echo ""
echo "===================================="
echo "USB PASSTHROUGH SETUP"
echo "===================================="
echo ""
echo "The VM is configured to automatically capture the Jetson when in recovery mode."
echo ""
echo "To flash the Jetson:"
echo "1. Put Jetson in recovery mode (follow your notes)"
echo "2. In VirtualBox window: Devices → USB → Check 'NVIDIA Corp. APX [0955:7323]'"
echo "3. In VM, verify with: lsusb | grep NVIDIA"
echo "4. Run SDK Manager in VM"
echo "5. Follow SDK Manager prompts to flash JetPack 6.2.1"
echo ""
echo "✓ Setup complete!"
echo ""
echo "IMPORTANT: SDK Manager has the SAME oem-config bug as manual flash."
echo "To ensure SSH works, in SDK Manager:"
echo "- In Step 3 (SDK Manager Components), click the settings icon"
echo "- Look for 'Create User' or 'OEM Configuration' options"
echo "- Set username: unitree, password: 123"
echo ""
