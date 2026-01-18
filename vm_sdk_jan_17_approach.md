# VM SDK Manager Approach - January 17, 2026

## Status: Ready to Resume After Relogin

**Last Updated:** January 17, 2026 02:40 AM EST

---

## What's Been Done

✅ VirtualBox installed (7.0.16)
✅ Ubuntu 22.04 VM created (Ubuntu-22.04-SDK-Manager)
✅ VM configured: 8GB RAM, 4 CPUs, 50GB disk, USB 3.0 enabled
✅ Ubuntu 22.04 installed in VM (username: unitree, password: 123)
✅ SDK Manager 2.4.0 downloaded and ready in shared folder
✅ USB filter configured for Jetson (VID:0955, PID:7323)
✅ User added to vboxusers group
✅ Jetson in recovery mode and detected on host
✅ VM state saved

---

## What You Need to Do After Logging Back In

### Step 1: Resume the VM

Open terminal and run:

```bash
cd ~/go2_update_ubuntu
./AFTER_RELOGIN.sh
```

**OR manually:**

```bash
# Unload KVM modules
sudo modprobe -r kvm_intel kvm

# Start the VM
VBoxManage startvm "Ubuntu-22.04-SDK-Manager" --type gui
```

---

### Step 2: Install SDK Manager in the VM

Once the VM window opens, **in the VM terminal**, run:

```bash
sudo mkdir -p /mnt/host_shared
sudo mount -t vboxsf host_shared /mnt/host_shared
sudo apt install -y /mnt/host_shared/sdkmanager_2.4.0-13235_amd64.deb
```

Password: `123`

---

### Step 3: Connect Jetson USB to VM

**Make sure Jetson is in recovery mode first!**

**In the VirtualBox VM window menu:**

1. Click: `Devices` → `USB`
2. Click on: `NVIDIA Corp. APX [0955:7323]`
3. A checkmark appears when connected

**Verify in VM terminal:**

```bash
lsusb | grep NVIDIA
```

Should show: `Bus XXX Device XXX: ID 0955:7323 NVIDIA Corp.`

---

### Step 4: Launch SDK Manager and Flash

**In the VM terminal:**

```bash
sdkmanager
```

**In SDK Manager:**

1. **Log in** with your NVIDIA Developer account
2. **Step 1:** Product Category → Select "Jetson"
3. **Step 2:**
   - Target Hardware: Jetson Orin NX 16GB
   - Host Machine: Ubuntu 22.04 x86_64
4. **Step 3:** Select JetPack 6.2.1
5. **Continue** and accept licenses
6. **IMPORTANT - User Creation:**
   - Username: `unitree`
   - Password: `123`
   - Hostname: `go2-robot`
   - This ensures SSH works after flashing!
7. Wait for flash to complete (~30-60 minutes)

---

### Step 5: Verify SSH After Flash

On your **host PC** (not VM), configure network:

```bash
# Set your ethernet IP to 192.168.123.99
# Netmask: 255.255.255.0
```

**Test SSH:**

```bash
ssh unitree@192.168.123.18
# Password: 123
```

---

## Important Notes

### USB Behavior
- When USB is connected to VM: **Host loses access, VM gains access**
- When USB is disconnected from VM: **Host regains access, VM loses access**
- You CANNOT have both at the same time

### If SDK Manager Doesn't Detect Jetson
1. Verify in VM: `lsusb | grep NVIDIA`
2. In VirtualBox menu: Devices → USB → Uncheck and recheck the device
3. Try different USB-C cable (use Unitree-provided USB-C to USB-A)
4. Restart SDK Manager in VM

### If SSH Still Doesn't Work After Flash
This means SDK Manager didn't create the user properly. You'll need to:
1. Use the manual flash method with `l4t_create_default_user.sh`
2. See: `~/go2_update_ubuntu/jan-16-evening-notes.md` for manual method

---

## File Locations

**VM Files:**
- VM Location: `~/VirtualBox VMs/Ubuntu-22.04-SDK-Manager/`
- Shared Folder: `~/go2_update_ubuntu/vm_shared/`
- SDK Manager in shared folder: `sdkmanager_2.4.0-13235_amd64.deb`

**Documentation:**
- This file: `~/go2_update_ubuntu/vm_sdk_jan_17_approach.md`
- Quick start: `~/go2_update_ubuntu/SDK_MANAGER_VM_QUICKSTART.md`
- Original notes: `~/go2_update_ubuntu/jan-16-evening-notes.md`

**Scripts:**
- Resume script: `~/go2_update_ubuntu/AFTER_RELOGIN.sh`

---

## Quick Reference Commands

### On Host (After Relogin)

```bash
# Start VM
VBoxManage startvm "Ubuntu-22.04-SDK-Manager" --type gui

# Check VM status
VBoxManage showvminfo "Ubuntu-22.04-SDK-Manager" | grep State

# Check if Jetson is in recovery mode
lsusb | grep NVIDIA
```

### In VM

```bash
# Mount shared folder and install SDK Manager
sudo mkdir -p /mnt/host_shared
sudo mount -t vboxsf host_shared /mnt/host_shared
sudo apt install -y /mnt/host_shared/sdkmanager_2.4.0-13235_amd64.deb

# Launch SDK Manager
sdkmanager

# Check if Jetson is connected to VM
lsusb | grep NVIDIA

# After successful flash, verify system
ssh unitree@192.168.123.18
cat /etc/nv_tegra_release  # Should show R36 (release), REVISION: 4.4
lsb_release -a             # Should show Ubuntu 22.04 LTS
```

---

## Troubleshooting

### VM Won't Start - KVM Conflict
```bash
sudo modprobe -r kvm_intel kvm
VBoxManage startvm "Ubuntu-22.04-SDK-Manager" --type gui
```

### Can't Access USB in VirtualBox
```bash
# Check if in vboxusers group
groups | grep vboxusers

# If not there, add and REBOOT
sudo usermod -aG vboxusers $USER
# Then log out and back in or reboot
```

### Shared Folder Not Mounting
```bash
# In VM
sudo apt install -y virtualbox-guest-utils
sudo mkdir -p /mnt/host_shared
sudo mount -t vboxsf host_shared /mnt/host_shared
```

---

## Recovery/Cleanup Commands

```bash
# Stop VM
VBoxManage controlvm "Ubuntu-22.04-SDK-Manager" poweroff

# Save VM state
VBoxManage controlvm "Ubuntu-22.04-SDK-Manager" savestate

# Reset VM
VBoxManage controlvm "Ubuntu-22.04-SDK-Manager" reset

# Delete VM completely (start over)
VBoxManage unregistervm "Ubuntu-22.04-SDK-Manager" --delete
```

---

## Next Steps After Successful Flash

1. **SSH into Jetson**
   ```bash
   ssh unitree@192.168.123.18
   ```

2. **Verify System**
   ```bash
   cat /etc/nv_tegra_release
   lsb_release -a
   uname -r
   ```

3. **Configure WiFi**
   ```bash
   sudo nmcli device wifi connect "SSID" password "PASSWORD"
   ```

4. **Install ROS2 Humble** (see `UPGRADE_PLAN.md`)

5. **Install Unitree SDK** (see `UPGRADE_PLAN.md`)

6. **Test Robot Functions**

---

## Why This Approach?

**Problem:** SDK Manager 2.4.0 doesn't work on Ubuntu 24.04 host (your laptop)

**Solution:** Run SDK Manager in Ubuntu 22.04 VM

**Advantages:**
- SDK Manager GUI (easier than command line)
- Can configure user creation during flash
- Automatic dependency handling
- Works around Ubuntu 24.04 incompatibility

**Disadvantages:**
- More complex setup (VM required)
- USB passthrough can be finicky
- Requires vboxusers group permissions

---

**Status:** Ready to resume after you log back in!

**Next Step:** Run `./AFTER_RELOGIN.sh` after logging back in.
