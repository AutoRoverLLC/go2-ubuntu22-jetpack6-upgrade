#!/bin/bash
# Run this after you log back in to resume the VM and connect USB

echo "═══════════════════════════════════════════════════════════════"
echo "  RESUMING VM WITH USB ACCESS"
echo "═══════════════════════════════════════════════════════════════"
echo ""

# Unload KVM
echo "Step 1: Unloading KVM modules..."
sudo modprobe -r kvm_intel kvm 2>/dev/null || true

# Restore VM
echo "Step 2: Restoring VM..."
VBoxManage startvm "Ubuntu-22.04-SDK-Manager" --type gui

echo ""
echo "✓ VM is starting!"
echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "  NEXT: CONNECT USB IN VM"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "1. Make sure Jetson is in recovery mode"
echo "2. In VirtualBox menu: Devices → USB → NVIDIA Corp. APX [0955:7323]"
echo "3. Click it - should work now!"
echo "4. In VM terminal: lsusb | grep NVIDIA"
echo "5. SDK Manager should detect the Jetson"
echo ""
