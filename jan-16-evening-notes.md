# Unitree Go2 EDU - JetPack 6.2.1 Upgrade Session Notes
**Date:** January 16, 2026 (Evening Session)
**Objective:** Upgrade Jetson Orin NX from JetPack 5.x (Ubuntu 20.04) to JetPack 6.2.1 (Ubuntu 22.04)
**Status:** ⚠️ INCOMPLETE - Requires Reflash with OEM-Config Bypass

---

## System Information

### Hardware
- **Robot:** Unitree Go2 EDU
- **Jetson Module:** NVIDIA Orin NX Developer Kit (16GB)
- **Storage:** 469GB NVMe SSD
- **Additional Systems:**
  - Hesai Pandar 40 LiDAR (192.168.123.20)
  - Unitree embedded control system
  - Multiple processors for motor control, balance, vision

### Original System
- **JetPack:** R35.3.1 (JetPack 5.x)
- **OS:** Ubuntu 20.04.6 LTS (Focal Fossa)
- **ROS:** ROS2 Foxy
- **Ethernet IP:** 192.168.123.18
- **WiFi IP:** 192.168.4.82

### Target System
- **JetPack:** R36.4.4 (JetPack 6.2.1)
- **OS:** Ubuntu 22.04 LTS (Jammy Jellyfish)
- **ROS:** ROS2 Humble (to be installed)
- **Kernel:** Linux 5.15

---

## Session Timeline

### 1. Preparation Phase
- Disconnected robot power
- Installed SDK Manager locally
- Researched upgrade path via https://theroboverse.com/unitree-go2-edu-jetpack-6-2-1-update/
- Created `~/robot_info.txt` documenting original system state

### 2. Recovery Mode Entry (SUCCESSFUL)
**Challenge:** Initial attempts failed - USB-C cable was connected to power-only port

**Solution:**
- Found correct USB-C data port on Jetson module (not carrier board)
- Recovery procedure:
  1. Disconnect battery
  2. Hold recovery button
  3. Reconnect battery (keep holding)
  4. Hold for 5 seconds
  5. Release button
- **Verification:** `lsusb` showed `ID 0955:7323 NVIDIA Corp. APX`

### 3. SDK Manager Issue
**Problem:** SDK Manager doesn't support Ubuntu 24.04 host system

**Solution:** Switched to command-line flashing method

### 4. JetPack Download (SUCCESSFUL)
Downloaded files to `~/go2_update_ubuntu/jetpack_download/`:
- `Jetson_Linux_R36.4.4_aarch64.tbz2` (712MB) - BSP package
- `Tegra_Linux_Sample-Root-Filesystem_R36.4.4_aarch64.tbz2` (1.8GB) - Ubuntu 22.04 rootfs

### 5. Package Installation
Installed required dependencies:
```bash
sudo apt-get install -y qemu-user-static abootimg nfs-kernel-server
```

### 6. First Flash Attempt - USB Timeout Error (FAILED)
**Error:** `ERROR: might be timeout in USB write` when sending MB1 firmware

**Root Cause:** USB autosuspend feature in Ubuntu interfering with tegrarcm_v2

**Solution Applied:**
```bash
# Temporary fix
sudo bash -c 'echo -1 > /sys/module/usbcore/parameters/autosuspend'

# Permanent fix
sudo sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="[^"]*/& usbcore.autosuspend=-1/' /etc/default/grub
sudo update-grub
```

**File Modified:** `/etc/default/grub`
```
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash usbcore.autosuspend=-1"
```

### 7. Second Flash Attempt - USB Cable Issue (FAILED)
**Problem:** Still getting USB timeout despite autosuspend fix

**Research:** NVIDIA forums indicated USB 2.0 (USB-A) connections more reliable than USB 3.0 (USB-C)

**Solution:** Switched to Unitree-provided USB-C to USB-A cable

### 8. Third Flash Attempt - SUCCESS! ✅
**Cable:** USB-C (Jetson) to USB-A (laptop)
**Command Used:**
```bash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra
sudo ./flash.sh jetson-orin-nano-devkit-nvme nvme0n1p1 2>&1 | tee ~/go2_update_ubuntu/flash_usbc_cable_attempt.log
```

**Duration:** ~8.5 minutes (506 seconds)

**What Was Flashed:**
1. **QSPI Flash (64MB internal):** Bootloader components
   - MB1, MB2 (microboot stages)
   - UEFI bootloader
   - Firmware (BPMP, TSEC, NVDEC, XUSB, etc.)
   - Boot Configuration Tables (BCT)
   - A/B redundant partitions for resilience

2. **NVMe SSD:** Operating system and data
   - Ubuntu 22.04 LTS root filesystem
   - Kernel images (A/B redundant)
   - Device trees
   - EFI System Partition
   - Recovery partitions

**Flash Completed Successfully:**
```
*** The target generic has been flashed successfully. ***
Make the target filesystem available to the device and reset the board to boot from external nvme0n1p1.
```

### 9. Post-Flash Boot - SSH Access Issue ❌

**Problem:** Robot boots but SSH port 22 is closed

**Network Detection:**
- Jetson responding at `192.168.123.161` (not the default 192.168.123.18)
- Open ports: 80, 8551, 9991, 10001
- Port 22 (SSH): CLOSED

**Services Found:**
- **Port 8551:** GStreamer RTSP server (camera stream working!)
  - URL: `rtsp://192.168.123.161:8551/video`
  - Format: H.264 video
- **Port 9991:** Boost.Beast HTTP API (rate-limited)
- **Port 10001:** Unknown Unitree proprietary service
- **Port 80:** HTTP server (not responding, half-initialized)

**Investigation Results:**
- WiFi: Not connected (old IP 192.168.4.82 unreachable)
- Robot functionality: Fully operational via iOS app and controller
- Camera streaming: Working (verified with ffplay)

---

## Root Cause Analysis

### Critical Discovery: OEM-Config Blocking SSH

**Research Findings:**
1. **openssh-server IS included** in JetPack 6.2.1 by default (verified in package lists)
2. **JetPack 6.2/6.2.1 has a KNOWN BUG** with headless first-boot setup
3. The `oem-config` (first-boot configuration) must complete before SSH starts
4. Without display or serial console, oem-config cannot complete
5. This is documented in NVIDIA Developer Forums with many users reporting same issue

**Why SSH Isn't Working:**
```
Fresh JetPack 6.2.1 boot
    ↓
oem-config starts (needs user interaction)
    ↓
No display/serial → oem-config stalls
    ↓
User account not created
    ↓
SSH service doesn't fully initialize
    ↓
Port 22 remains closed
```

### HDMI Display Attempt - Hardware Limitation ❌

**Attempted:** USB-C to HDMI adapter
**Result:** No signal

**Critical Discovery:**
- **Jetson Orin NX USB-C ports do NOT support DisplayPort Alt Mode**
- USB-C is for data and power ONLY, not video output
- USB-C to HDMI adapters will NEVER work on this device
- This is a hardware limitation, not a configuration issue

**Alternative Display Options:**
1. Native DisplayPort (if accessible on carrier board)
2. HDMI port (if present on carrier board)
3. Serial console via UART debug pins

---

## Multi-Computer Architecture Discovery

The Unitree Go2 robot contains **multiple independent computers:**

1. **Jetson Orin NX (192.168.123.161)**
   - Purpose: AI processing, computer vision, ROS2 development
   - Status: Fresh Ubuntu 22.04, stuck in oem-config
   - **NOT required for basic robot operation**

2. **Hesai Pandar 40 LiDAR (192.168.123.20)**
   - Independent embedded system
   - Web interface: http://192.168.123.20
   - SSH available (different credentials)

3. **Unitree Embedded Control System**
   - Motor control
   - Balance and locomotion
   - Sensor integration
   - **Fully functional - robot works normally**

**Important:** The robot operates perfectly without Jetson SSH access. The Jetson is only needed for custom ROS2 development and advanced AI features.

---

## Current Status

### ✅ Working
- Robot power and mobility
- Motor control via iOS app and controller
- Camera streaming (RTSP at port 8551)
- Balance and locomotion
- LiDAR system
- Ethernet connectivity
- Basic robot operation

### ❌ Not Working
- SSH access to Jetson
- WiFi connectivity
- HDMI/DisplayPort output (hardware limitation)
- OEM-config completion
- ROS2 development environment (not yet installed)

### 📊 Network Status
- **Jetson Ethernet:** 192.168.123.161 (responding, no SSH)
- **Jetson WiFi:** Not connected
- **LiDAR:** 192.168.123.20 (SSH available with different credentials)
- **Host Laptop:** 192.168.123.222 (ethernet), 192.168.4.84 (WiFi)

---

## The Solution: OEM-Config Bypass Script

### Discovery
NVIDIA provides an official tool to bypass oem-config entirely:
```bash
~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/tools/l4t_create_default_user.sh
```

### How It Works
- Creates a default user account in the rootfs BEFORE flashing
- Bypasses the oem-config first-boot setup completely
- SSH service starts normally on first boot
- No display or user interaction required

### Command to Run
```bash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra
sudo tools/l4t_create_default_user.sh -u unitree -p 123 -n go2-robot --accept-license
```

**Parameters:**
- `-u unitree` - Username (matches Unitree default)
- `-p 123` - Password (matches Unitree default)
- `-n go2-robot` - Hostname
- `--accept-license` - Automatically accept NVIDIA EULA

---

## Next Steps Required

### 1. Prepare for Reflash with Bypass
```bash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra

# Create default user (bypasses oem-config)
sudo tools/l4t_create_default_user.sh -u unitree -p 123 -n go2-robot --accept-license
```

### 2. Enter Recovery Mode
- Disconnect battery from robot
- Hold recovery button
- Reconnect battery (keep holding button)
- Hold for 5 seconds
- Release button
- Verify with: `lsusb | grep NVIDIA` (should show ID 0955:7323)

### 3. Reflash with Bypass Configuration
```bash
# Ensure USB autosuspend is disabled
sudo bash -c 'echo -1 > /sys/module/usbcore/parameters/autosuspend'

# Flash with bypass script applied
sudo ./flash.sh jetson-orin-nano-devkit-nvme nvme0n1p1 2>&1 | tee ~/go2_update_ubuntu/flash_with_bypass_$(date +%Y%m%d_%H%M%S).log
```

**Expected Duration:** ~10 minutes

### 4. Verify SSH Access
After flash completes and robot reboots:
```bash
# Wait 2-3 minutes for boot
sleep 180

# Try SSH (should work immediately)
ssh unitree@192.168.123.161
# or
ssh unitree@192.168.123.18

# Password: 123
```

### 5. Post-SSH Setup
Once SSH is working:

**A. Verify System**
```bash
# Check Ubuntu version
lsb_release -a
# Should show: Ubuntu 22.04 LTS

# Check JetPack version
cat /etc/nv_tegra_release
# Should show: R36.4.4

# Check kernel
uname -r
# Should show: 5.15.x
```

**B. Configure WiFi**
```bash
# Connect to WiFi network
sudo nmcli device wifi connect "SSID" password "PASSWORD"

# Verify WiFi IP
ip addr show wlan0
```

**C. Install ROS2 Humble**
```bash
# Add ROS2 apt repository
sudo apt update && sudo apt install -y software-properties-common
sudo add-apt-repository universe
sudo apt update && sudo apt install curl -y
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg

# Add ROS2 source
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) main" | sudo tee /etc/apt/sources.list.d/ros2.list > /dev/null

# Install ROS2 Humble
sudo apt update
sudo apt install -y ros-humble-desktop
sudo apt install -y ros-humble-ros-base
sudo apt install -y python3-colcon-common-extensions

# Setup environment
echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc
source ~/.bashrc
```

**D. Install Unitree SDK**
```bash
# Clone Unitree SDK2
cd ~
git clone https://github.com/unitreerobotics/unitree_sdk2.git
cd unitree_sdk2
# Follow build instructions in repository
```

**E. Test RealSense Camera** (if installed)
```bash
# Install RealSense SDK
sudo apt install -y ros-humble-librealsense2*
sudo apt install -y ros-humble-realsense2-camera

# Test camera
realsense-viewer
```

---

## Problems Encountered & Solutions

### Problem 1: USB Timeout During Flash
**Symptom:** `ERROR: might be timeout in USB write`
**Cause:** Ubuntu USB autosuspend interfering with tegrarcm_v2
**Solution:** Disable USB autosuspend globally
**Status:** ✅ RESOLVED

### Problem 2: Recovery Mode Not Detected
**Symptom:** Jetson not appearing in `lsusb`
**Cause:** Wrong USB-C port (power-only port)
**Solution:** Use USB-C port on Jetson module itself
**Status:** ✅ RESOLVED

### Problem 3: SSH Not Available After Flash
**Symptom:** Port 22 closed, SSH connection refused
**Cause:** JetPack 6.2.1 oem-config bug - requires display to complete setup
**Solution:** Use `l4t_create_default_user.sh` bypass script and reflash
**Status:** ⚠️ REQUIRES ACTION (reflash with bypass)

### Problem 4: HDMI Display No Signal
**Symptom:** USB-C to HDMI adapter shows "no signal"
**Cause:** Jetson Orin NX USB-C does not support DisplayPort Alt Mode (hardware limitation)
**Solution:** Use bypass script (display not needed)
**Status:** ✅ WORKAROUND AVAILABLE (bypass script)

### Problem 5: SDK Manager Compatibility
**Symptom:** SDK Manager won't run on Ubuntu 24.04 host
**Cause:** Only supports Ubuntu 20.04/22.04
**Solution:** Use command-line flash.sh method
**Status:** ✅ RESOLVED

---

## Important Files & Locations

### Installation Files
- **JetPack Location:** `~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/`
- **Flash Script:** `~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/flash.sh`
- **Bypass Script:** `~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/tools/l4t_create_default_user.sh`
- **QSPI Config:** `~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/bootloader/generic/cfg/flash_t234_qspi.xml`
- **NVMe Config:** `~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/tools/kernel_flash/flash_l4t_t234_nvme.xml`

### Documentation
- **Robot Info:** `~/robot_info.txt` (original system documentation)
- **This Document:** `~/go2_update_ubuntu/jan-16-evening-notes.md`
- **Flash Logs:** `~/go2_update_ubuntu/flash_*.log`

### Configuration Files Modified
- `/etc/default/grub` - Added `usbcore.autosuspend=-1`

---

## Research Sources & References

### Official Documentation
- NVIDIA JetPack 6.2.1: https://developer.nvidia.com/embedded/jetpack-sdk-62
- Jetson Linux R36.4.4: https://developer.nvidia.com/embedded/jetson-linux-r3644
- Flashing Guide: https://docs.nvidia.com/jetson/archives/r36.4.3/DeveloperGuide/SD/FlashingSupport.html

### Community Resources
- The RoboVerse Wiki: https://wiki.theroboverse.com/
- Unitree Go2 JetPack Update: https://theroboverse.com/unitree-go2-edu-jetpack-6-2-1-update/
- NVIDIA Developer Forums: https://forums.developer.nvidia.com/

### Key Forum Threads
- OEM-Config Headless Issues: https://forums.developer.nvidia.com/t/oem-configuration-window-via-serial-port-not-displaying/329946
- USB-C Display Limitations: https://nvidia-jetson.piveral.com/jetson-orin-nano/can-usb-c-be-used-for-display-output-on-jetson-orin-nano/
- Bypass OEM Configuration: https://forums.developer.nvidia.com/t/bypass-the-oem-configuration-setup/145619

---

## Lessons Learned

1. **USB Cable Quality Matters:** Manufacturer-provided USB-C to USB-A cable was more reliable than generic USB-C cables

2. **Recovery Mode Port Location:** The correct USB-C port is on the Jetson module itself, not the carrier board

3. **USB Autosuspend Conflicts:** Ubuntu's USB power management interferes with Jetson flashing - must be disabled

4. **JetPack 6.2 OEM-Config Bug:** Headless first-boot setup doesn't work properly - bypass script is required

5. **USB-C Display Limitation:** Jetson Orin NX USB-C ports don't support video output - this is a hardware limitation, not fixable with software

6. **Multi-Computer Architecture:** The Go2 robot has multiple independent systems - the Jetson is not required for basic operation

7. **Battery Considerations:** Swapped to 100% battery for safety, but Jetson draws power from USB during flashing

8. **Camera Stream Accessibility:** Robot's camera streams via RTSP even when SSH is unavailable

---

## Technical Specifications

### Flash Configuration Used
- **Board:** jetson-orin-nano-devkit
- **Storage:** nvme0n1p1 (NVMe boot)
- **Method:** flash.sh (standard flash, not initrd flash)
- **Bootloader:** UEFI 36.4.x (irreversible - incompatible with JetPack 5.x)

### Network Configuration
- **Ethernet Interface:** USB RNDIS/Ethernet (enx00e04c6808ba)
- **Subnet:** 192.168.123.0/24
- **Expected IP:** 192.168.123.18 (Unitree default)
- **Actual IP:** 192.168.123.161 (DHCP assigned)

### Partition Layout (NVMe)
- APP: Root filesystem (largest partition)
- A_kernel / B_kernel: Redundant kernel images
- A_kernel-dtb / B_kernel-dtb: Device trees
- esp: EFI System Partition
- recovery / recovery_alt: Recovery images
- UDA: User data area

---

## Notes & Observations

### Battery Life
- Started at 100% (swapped from 40% for safety)
- Flash process draws from USB, battery is backup
- No battery issues during 8.5 minute flash

### USB Port Compatibility
- USB-A ports (USB 2.0) more reliable than USB-C (USB 3.0)
- Unitree-provided cable worked first try
- Generic cables caused timeout errors

### Robot Behavior During Flash
- Robot remained powered off during QSPI flash
- NVMe flash occurred while Jetson in recovery mode
- No interference with other robot systems (motor controllers, LiDAR)

### Post-Flash First Boot
- Boot time: ~30-60 seconds to network availability
- Services started: Camera (RTSP), HTTP servers, proprietary APIs
- Services blocked: SSH (waiting for oem-config completion)
- Display output: None (USB-C limitation)

---

## Warnings & Important Notes

⚠️ **IRREVERSIBLE UPGRADE:** JetPack 6.2.1 UEFI firmware is incompatible with JetPack 5.x - cannot downgrade

⚠️ **BACKUP CRITICAL:** Original Unitree software must be reinstalled after OS upgrade (not included in stock JetPack)

⚠️ **DISPLAY HARDWARE LIMITATION:** USB-C to HDMI will never work on Jetson Orin NX - this is not a bug

⚠️ **MULTIPLE COMPUTERS:** Robot has independent systems - Jetson failure doesn't brick the entire robot

⚠️ **OEM-CONFIG BUG:** JetPack 6.2/6.2.1 headless setup is broken - bypass script is mandatory for headless operation

---

## Success Criteria

### Completed ✅
- [x] Enter recovery mode successfully
- [x] Download JetPack 6.2.1 files
- [x] Install required dependencies
- [x] Fix USB autosuspend issue
- [x] Flash JetPack 6.2.1 to NVMe
- [x] Verify robot boots with new OS
- [x] Confirm camera streaming works
- [x] Identify oem-config as root cause
- [x] Find official bypass solution

### Pending ⏳
- [ ] Apply oem-config bypass script
- [ ] Reflash with bypass configuration
- [ ] Verify SSH access works
- [ ] Configure WiFi connectivity
- [ ] Install ROS2 Humble
- [ ] Install Unitree SDK
- [ ] Test RealSense camera
- [ ] Verify all robot functions
- [ ] Update robot_info.txt with new system info

---

## Command Reference

### Recovery Mode
```bash
# Verify recovery mode
lsusb | grep NVIDIA
# Should show: Bus XXX Device XXX: ID 0955:7323 NVIDIA Corp. APX
```

### Flash Commands
```bash
# Standard flash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra
sudo ./flash.sh jetson-orin-nano-devkit-nvme nvme0n1p1

# With bypass script
sudo tools/l4t_create_default_user.sh -u unitree -p 123 -n go2-robot --accept-license
sudo ./flash.sh jetson-orin-nano-devkit-nvme nvme0n1p1
```

### Network Diagnostics
```bash
# Check Jetson connectivity
ping 192.168.123.161

# Scan for SSH
nmap -p 22 192.168.123.161

# Check open ports
nmap 192.168.123.161

# Try SSH
ssh unitree@192.168.123.161
```

### Camera Stream
```bash
# View camera stream
ffplay -rtsp_transport tcp rtsp://192.168.123.161:8551/video

# Or with VLC
vlc rtsp://192.168.123.161:8551/video
```

---

## Contact & Resources

### Support Channels
- NVIDIA Developer Forums: https://forums.developer.nvidia.com/
- Unitree Support: https://support.unitree.com/
- The RoboVerse Community: https://theroboverse.com/

### Useful Tools
- Jetson Stats: `sudo pip3 install jetson-stats`
- RealSense Viewer: `realsense-viewer`
- ROS2 Tools: `ros2 topic list`, `ros2 node list`

---

**Document Created:** January 16, 2026, 23:15 EST
**Last Updated:** January 16, 2026, 23:15 EST
**Status:** DRAFT - Awaiting reflash with bypass script
