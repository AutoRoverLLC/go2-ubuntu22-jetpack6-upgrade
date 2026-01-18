# SDK Manager in VirtualBox VM - Quick Start Guide

## Current Status
✅ VirtualBox installed
✅ VM created (Ubuntu-22.04-SDK-Manager)
✅ Ubuntu 22.04 ISO attached
✅ VM configured (8GB RAM, 4 CPUs, 50GB disk)
✅ USB 3.0 controller enabled
✅ USB filter added for Jetson (VID:0955, PID:7323)

⏳ **Next:** Install Ubuntu 22.04 in the VM

---

## Quick Start: 3 Steps to Flash with SDK Manager

### Step 1: Complete Ubuntu Installation in VM

```bash
# Unload KVM (conflicts with VirtualBox)
sudo modprobe -r kvm_intel kvm

# Start the VM
VBoxManage startvm "Ubuntu-22.04-SDK-Manager" --type gui
```

**In the VM window:**
1. Click "Install Ubuntu"
2. Follow the installer
3. **User credentials:**
   - Name: Unitree
   - Username: `unitree`
   - Password: `123`
   - Computer name: `ubuntu-sdk`
4. Complete installation and reboot

### Step 2: Install SDK Manager in VM

**In the VM (after Ubuntu is installed):**

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install required packages
sudo apt install -y wget

# Download SDK Manager
cd ~
wget https://developer.nvidia.com/downloads/sdkmanager-2.4.0-12101_amd64.deb

# Install SDK Manager
sudo apt install ./sdkmanager_2.4.0-12101_amd64.deb
```

### Step 3: Flash the Jetson

**A. Put Jetson in Recovery Mode:**
1. Disconnect robot battery
2. Hold recovery button (small hole on Jetson module)
3. Reconnect battery while holding button
4. Hold for 5 seconds, then release
5. Verify on HOST: `lsusb | grep NVIDIA` (should show ID 0955:7323)

**B. Pass USB to VM:**
1. In VirtualBox window menu: **Devices → USB → NVIDIA Corp. APX [0955:7323]**
2. Check that it's selected (checkmark)
3. In VM terminal: `lsusb | grep NVIDIA` (should now appear in VM)

**C. Run SDK Manager:**
```bash
# In the VM
sdkmanager
```

**In SDK Manager:**
1. **Step 1:** Select "Jetson" product
2. **Step 2:**
   - Target Hardware: Jetson Orin NX 16GB
   - Host Machine: Ubuntu 22.04 x86_64
3. **Step 3:** Select JetPack 6.2.1
4. **Click Continue** and accept licenses
5. **IMPORTANT:** When SDK Manager asks about user creation:
   - Username: `unitree`
   - Password: `123`
   - Hostname: `go2-robot`
6. Wait for flash to complete (~30-60 minutes)

**D. Verify SSH After Flash:**
```bash
# On your host PC (not VM)
# Configure network: IP 192.168.123.99, Netmask 255.255.255.0

# Try SSH
ssh unitree@192.168.123.18
# Password: 123
```

---

## Troubleshooting

### VM Won't Start - KVM Conflict
```bash
# Error: "VirtualBox can't operate in VMX root mode"
sudo modprobe -r kvm_intel kvm
VBoxManage startvm "Ubuntu-22.04-SDK-Manager" --type gui
```

### Jetson Not Detected in VM
```bash
# 1. Verify Jetson is in recovery mode (on HOST)
lsusb | grep NVIDIA
# Should show: ID 0955:7323 NVIDIA Corp. APX

# 2. In VirtualBox: Devices → USB → Select "NVIDIA Corp. APX"

# 3. Verify in VM
lsusb | grep NVIDIA
# Should now appear in VM
```

### SDK Manager Says No Devices Found
```bash
# 1. Check USB connection in VM
lsusb | grep NVIDIA

# 2. Reconnect USB in VirtualBox menu
#    Devices → USB → Uncheck, then Check again

# 3. Try different USB port on host PC
# 4. Use USB-C to USB-A cable (more reliable than USB-C to USB-C)
```

### SSH Still Not Working After Flash

This is the OEM-config bug. If SDK Manager didn't create the user properly:

**Option 1: Use Serial Console** (if you have UART access)

**Option 2: Reflash with Manual Method** (guaranteed to work):
```bash
# On host PC (Ubuntu 24.04), not VM
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra

# Create user BEFORE flashing
sudo tools/l4t_create_default_user.sh -u unitree -p 123 -n go2-robot --accept-license

# Flash
sudo ./flash.sh jetson-orin-nano-devkit-nvme nvme0n1p1
```

---

## Important Notes

### Why Use SDK Manager in VM?

**Advantages:**
- User-friendly GUI
- Automatic dependency installation
- Can install additional SDK components (CUDA, cuDNN, TensorRT)

**Disadvantages:**
- More complex setup (VM required)
- USB passthrough can be unreliable
- Same oem-config bug as manual flash

### SDK Manager vs Manual Flash

Both methods require proper user creation for SSH to work:
- **SDK Manager:** Set username/password in Step 3
- **Manual Flash:** Run `l4t_create_default_user.sh` before flashing

### After Successful Flash

```bash
# SSH into Jetson
ssh unitree@192.168.123.18

# Verify installation
cat /etc/nv_tegra_release  # Should show R36 (release), REVISION: 4.4
lsb_release -a             # Should show Ubuntu 22.04.5 LTS

# Install Unitree software (see UPGRADE_PLAN.md)
```

---

## Files & Locations

- **VM Name:** Ubuntu-22.04-SDK-Manager
- **VM Location:** ~/VirtualBox VMs/Ubuntu-22.04-SDK-Manager/
- **Setup Script:** ~/go2_update_ubuntu/vm_sdk_manager_setup.sh
- **VM Disk:** 50GB (dynamic allocation)
- **VM RAM:** 8GB
- **VM CPUs:** 4 cores

---

## Recovery Commands

```bash
# Start VM
VBoxManage startvm "Ubuntu-22.04-SDK-Manager" --type gui

# Stop VM
VBoxManage controlvm "Ubuntu-22.04-SDK-Manager" poweroff

# Reset VM (if needed)
VBoxManage controlvm "Ubuntu-22.04-SDK-Manager" reset

# Check VM status
VBoxManage showvminfo "Ubuntu-22.04-SDK-Manager" | grep "State:"

# List all VMs
VBoxManage list vms

# Delete VM (if you need to start over)
VBoxManage unregistervm "Ubuntu-22.04-SDK-Manager" --delete
```

---

**Last Updated:** 2026-01-17
**Status:** Ready for Ubuntu installation in VM
