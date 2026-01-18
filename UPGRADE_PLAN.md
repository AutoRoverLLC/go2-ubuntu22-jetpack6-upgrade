# Jetson Orin NX Upgrade Plan: Ubuntu 20.04 (Foxy) → Ubuntu 22.04 (Humble)

**Target:** Unitree Go2 EDU Robot with Jetson Orin NX  
**Current:** JetPack 5.x (Ubuntu 20.04) + ROS2 Foxy  
**Target:** JetPack 6.x (Ubuntu 22.04) + ROS2 Humble  
**Date Created:** 2026-01-17

> **💡 Cursor Agent Mode**: This plan is designed to be executed by Cursor's Agent mode. Rules are defined in `.cursor/rules/` directory. See `.cursor/rules/QUICK_START.md` for instructions on using Agent mode to execute this upgrade automatically.

---

## Table of Contents

1. [Pre-Upgrade Assessment](#1-pre-upgrade-assessment)
2. [Backup & Data Preservation](#2-backup--data-preservation)
3. [Upgrade Methods Overview](#3-upgrade-methods-overview)
4. [Method A: Full Image Flash (Recommended)](#4-method-a-full-image-flash-recommended)
5. [Method B: OTA Update (Alternative)](#5-method-b-ota-update-alternative)
6. [Post-Upgrade Setup](#6-post-upgrade-setup)
7. [ROS2 Humble Installation](#7-ros2-humble-installation)
8. [RealSense D435i Setup for Humble](#8-realsense-d435i-setup-for-humble)
9. [Unitree Go2 SDK Compatibility](#9-unitree-go2-sdk-compatibility)
10. [Data Collection Project Reconfiguration](#10-data-collection-project-reconfiguration)
11. [Verification & Testing](#11-verification--testing)
12. [Rollback Procedure](#12-rollback-procedure)
13. [Troubleshooting](#13-troubleshooting)

---

## 1. Pre-Upgrade Assessment

### 1.1 Check Current System State

**On Jetson (via SSH):**

```bash
# Check current JetPack version
cat /etc/nv_tegra_release

# Check Ubuntu version
cat /etc/os-release | grep VERSION

# Check ROS2 version
ros2 --version

# Check RealSense firmware
rs-enumerate-devices | grep -A 5 "Device"

# Check disk space (need at least 20GB free)
df -h

# Check network connectivity
ip addr show
ping -c 3 8.8.8.8
```

**Expected Output:**
- JetPack: `R35.x.x` (5.x series)
- Ubuntu: `20.04.x LTS`
- ROS2: `foxy` (if installed)
- RealSense: Firmware `5.15.1.x` or similar
- Disk: At least 20GB free on `/`

### 1.2 Verify Hardware Compatibility

- ✅ Jetson Orin NX (confirmed)
- ✅ RealSense D435i (confirmed, FW: 5.15.1)
- ✅ USB 3.0 connection (required for RealSense)
- ✅ Network: WiFi + Ethernet (both available)

### 1.3 Check Project Dependencies

**Required ROS2 Packages (from project):**
- `ros-humble-navigation2`
- `ros-humble-nav2-bringup`
- `ros-humble-slam-toolbox`
- `ros-humble-realsense2-camera`
- `ros-humble-depthimage-to-laserscan`
- `ros-humble-rtabmap-ros`
- `ros-humble-rmw-cyclonedds-cpp`

**Python Dependencies:**
- Python 3.10+ (Ubuntu 22.04 default)
- NumPy 1.26.4 (ROS2 compatible)
- OpenCV 4.8+
- pyrealsense2

---

## 2. Backup & Data Preservation

### 2.1 Critical Data to Backup

**Before starting, backup these items:**

```bash
# On your laptop, create backup directory
mkdir -p ~/go2_update_ubuntu/backups/$(date +%Y%m%d)
cd ~/go2_update_ubuntu/backups/$(date +%Y%m%d)

# 1. Backup configuration files
sshpass -p '123' scp -r unitree@192.168.4.82:/home/unitree/.bashrc ./bashrc_backup
sshpass -p '123' scp -r unitree@192.168.4.82:/etc/network/interfaces ./interfaces_backup 2>/dev/null || echo "No interfaces file"
sshpass -p '123' scp -r unitree@192.168.4.82:/etc/netplan/* ./netplan_backup/ 2>/dev/null || echo "No netplan files"

# 2. Backup ROS2 workspace (if exists)
sshpass -p '123' scp -r unitree@192.168.4.82:~/ros2_ws ./ros2_ws_backup/ 2>/dev/null || echo "No ros2_ws"

# 3. Backup project code
sshpass -p '123' scp -r unitree@192.168.4.82:~/go2_data_collection ./go2_data_collection_backup/ 2>/dev/null || echo "No project code"

# 4. Backup WiFi credentials
sshpass -p '123' ssh unitree@192.168.4.82 "sudo cat /etc/netplan/*.yaml" > wifi_config_backup.yaml 2>/dev/null || \
sshpass -p '123' ssh unitree@192.168.4.82 "sudo cat /etc/wpa_supplicant/wpa_supplicant.conf" > wpa_supplicant_backup.conf 2>/dev/null || echo "WiFi config not found"

# 5. Backup installed packages list
sshpass -p '123' ssh unitree@192.168.4.82 "dpkg --get-selections > /tmp/installed_packages.txt"
sshpass -p '123' scp unitree@192.168.4.82:/tmp/installed_packages.txt ./installed_packages.txt

# 6. Backup camera server script (if exists)
sshpass -p '123' scp unitree@192.168.4.82:~/camera_server.py ./camera_server_backup.py 2>/dev/null || echo "No camera server"

# 7. Create system info snapshot
sshpass -p '123' ssh unitree@192.168.4.82 "cat /etc/nv_tegra_release > /tmp/system_info.txt && \
  cat /etc/os-release >> /tmp/system_info.txt && \
  uname -a >> /tmp/system_info.txt && \
  ros2 --version >> /tmp/system_info.txt 2>&1 || echo 'No ROS2' >> /tmp/system_info.txt"
sshpass -p '123' scp unitree@192.168.4.82:/tmp/system_info.txt ./system_info.txt

echo "✅ Backup complete. Files saved to: $(pwd)"
```

### 2.2 Create Backup Verification Checklist

```bash
# Verify backups
cd ~/go2_update_ubuntu/backups/$(date +%Y%m%d)
ls -lh

# Should see:
# - bashrc_backup
# - installed_packages.txt
# - system_info.txt
# - (other files as available)
```

---

## 3. Upgrade Methods Overview

### Method Comparison

| Method | Pros | Cons | Time | Risk |
|--------|------|------|------|------|
| **Full Image Flash** | Clean install, guaranteed compatibility | Requires recovery mode, data loss | 2-3 hours | Medium |
| **OTA Update** | Preserves some data, no recovery mode | May fail, compatibility issues | 1-2 hours | Higher |

**Recommendation:** Use **Method A (Full Image Flash)** for major version upgrades (JetPack 5 → 6).

---

## 4. Method A: Full Image Flash (Recommended)

### 4.1 Prerequisites on Host Machine

**Your laptop must have:**
- Ubuntu 22.04 or 24.04 (required for JetPack 6.x flash tools)
- USB-C cable (for recovery mode)
- At least 50GB free disk space
- Internet connection

**Check host OS:**
```bash
cat /etc/os-release | grep VERSION
# Should show Ubuntu 22.04 or 24.04
```

### 4.2 Download JetPack 6.x Image

**On your laptop:**

```bash
# Create download directory
mkdir -p ~/go2_update_ubuntu/jetpack6
cd ~/go2_update_ubuntu/jetpack6

# Download JetPack 6.2.1 (latest stable as of 2024)
# Visit: https://developer.nvidia.com/embedded/jetpack
# Or use direct download (check for latest version):
wget https://developer.nvidia.com/downloads/embedded/l4t/r36_Release_v2.0/T186/JetPack_6.2.1_Linux_JETSON_ORIN_NX_TARGETS.tbz2

# Extract
tar xf JetPack_6.2.1_Linux_JETSON_ORIN_NX_TARGETS.tbz2

# Or use SDK Manager (GUI method):
# 1. Download NVIDIA SDK Manager from: https://developer.nvidia.com/sdk-manager
# 2. Install: sudo apt install ./sdkmanager_*.deb
# 3. Launch: sdkmanager
# 4. Select: Jetson Orin NX, JetPack 6.2.1, Ubuntu 22.04
# 5. Download and flash
```

### 4.3 Prepare Jetson for Recovery Mode

**On Jetson (via SSH):**

```bash
# 1. Shutdown gracefully
sudo shutdown -h now

# 2. Wait for shutdown, then:
#    - Disconnect power
#    - Locate recovery button (check Go2 EDU documentation)
#    - Hold recovery button
#    - While holding, reconnect power
#    - Keep holding for 2-3 seconds
#    - Release recovery button
#    - Jetson should be in recovery mode (no display output, USB device visible)
```

**Alternative (if recovery button not accessible):**
```bash
# Some Go2 EDU units may require:
# - Remove expansion dock cover
# - Locate recovery pin/button
# - Follow Unitree documentation for recovery mode
```

### 4.4 Flash JetPack 6.x Image

**On your laptop (with Jetson in recovery mode):**

```bash
cd ~/go2_update_ubuntu/jetpack6/Linux_for_Tegra

# Verify Jetson is detected
lsusb | grep -i nvidia
# Should show: "NVIDIA Corp. APX"

# Flash the image
sudo ./flash.sh jetson-orin-nx-devkit internal

# This will:
# - Flash bootloader
# - Flash kernel
# - Flash rootfs (Ubuntu 22.04)
# - Install JetPack 6.x components
# - Take 30-60 minutes
```

**Important Notes:**
- Do NOT disconnect USB or power during flash
- Monitor for errors (should complete without errors)
- Jetson will reboot automatically when done

### 4.5 Initial Setup After Flash

**On Jetson (first boot - connect via serial/USB or wait for network):**

```bash
# 1. Verify Ubuntu version
cat /etc/os-release | grep VERSION
# Should show: VERSION="22.04.x LTS (Jammy Jellyfish)"

# 2. Verify JetPack version
cat /etc/nv_tegra_release
# Should show: R36.x.x (JetPack 6.x)

# 3. Set up network (if needed)
# WiFi setup:
sudo nmtui
# Or edit: /etc/netplan/50-cloud-init.yaml

# 4. Update system
sudo apt update && sudo apt upgrade -y

# 5. Reboot
sudo reboot
```

---

## 5. Method B: OTA Update (Alternative)

**⚠️ Warning:** OTA updates for major version jumps (JetPack 5 → 6) are complex and may not be officially supported. Use only if full flash is not possible.

### 5.1 Prepare OTA Update Package

**On your laptop:**

```bash
# Download both source and target BSPs
# Source: JetPack 5.x BSP
# Target: JetPack 6.x BSP

# Extract both
tar xf Tegra_Linux_Sample-Root-Filesystem_R35.x.x_aarch64.tbz2
tar xf Tegra_Linux_Sample-Root-Filesystem_R36.x.x_aarch64.tbz2

# Generate OTA payload (requires NVIDIA OTA tools)
# This is complex - refer to NVIDIA documentation
```

### 5.2 Apply OTA Update

**On Jetson:**

```bash
# Transfer OTA package to Jetson
# Place in /ota/ directory

# Run OTA update
cd /opt/Linux_for_Tegra/tools/ota_tools/version_upgrade
sudo ./nv_ota_start.sh /dev/mmcblk0 /ota/ota_payload_package.tar.gz

# Wait for completion (30-60 minutes)
# Reboot when done
sudo reboot
```

**Note:** This method is not recommended for major version upgrades. Use Method A instead.

---

## 6. Post-Upgrade Setup

### 6.1 Network Configuration

**Restore WiFi (if using backup):**

```bash
# On Jetson, restore WiFi config from backup
# Option 1: Netplan (Ubuntu 22.04 default)
sudo nano /etc/netplan/50-cloud-init.yaml

# Add WiFi configuration:
network:
  version: 2
  wifis:
    wlan0:
      dhcp4: true
      access-points:
        "YOUR_SSID":
          password: "YOUR_PASSWORD"

# Apply
sudo netplan apply

# Option 2: wpa_supplicant (if preferred)
sudo nano /etc/wpa_supplicant/wpa_supplicant.conf
# (Restore from backup)

# Verify connection
ip addr show wlan0
ping -c 3 8.8.8.8
```

### 6.2 SSH Access

**Verify SSH is working:**

```bash
# On Jetson
sudo systemctl status ssh
sudo systemctl enable ssh

# On laptop, test connection
ssh unitree@192.168.4.82
# (May need to accept new host key)
```

### 6.3 System Updates

```bash
# On Jetson
sudo apt update
sudo apt upgrade -y
sudo apt autoremove -y
sudo reboot
```

---

## 7. ROS2 Humble Installation

### 7.1 Install ROS2 Humble Base

**On Jetson:**

```bash
# 1. Set locale
sudo apt update && sudo apt install locales
sudo locale-gen en_US en_US.UTF-8
sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
export LANG=en_US.UTF-8

# 2. Setup sources
sudo apt install software-properties-common
sudo add-apt-repository universe

# 3. Add ROS2 GPG key
sudo apt update && sudo apt install curl -y
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg

# 4. Add ROS2 repository
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) main" | sudo tee /etc/apt/sources.list.d/ros2.list > /dev/null

# 5. Install ROS2 Humble
sudo apt update
sudo apt install ros-humble-ros-base -y

# 6. Install development tools
sudo apt install ros-dev-tools -y
```

### 7.2 Install Required ROS2 Packages

```bash
# Install all packages needed for data collection project
sudo apt install -y \
  ros-humble-navigation2 \
  ros-humble-nav2-bringup \
  ros-humble-slam-toolbox \
  ros-humble-realsense2-camera \
  ros-humble-realsense2-camera-msgs \
  ros-humble-realsense2-description \
  ros-humble-depthimage-to-laserscan \
  ros-humble-rtabmap-ros \
  ros-humble-rmw-cyclonedds-cpp \
  ros-humble-tf2-tools \
  ros-humble-rviz2 \
  ros-humble-joint-state-publisher \
  ros-humble-robot-state-publisher \
  ros-humble-xacro
```

### 7.3 Configure Environment

**On Jetson:**

```bash
# Add to ~/.bashrc
cat >> ~/.bashrc << 'EOF'

# ROS2 Humble
source /opt/ros/humble/setup.bash

# CycloneDDS (required for Go2)
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
export CYCLONEDDS_URI=file://$HOME/cyclonedds/cyclonedds.xml

# ROS2 workspace (if exists)
if [ -f ~/ros2_ws/install/setup.bash ]; then
    source ~/ros2_ws/install/setup.bash
fi
EOF

# Source immediately
source ~/.bashrc

# Verify
ros2 --version
# Should show: ros2 3.3.x (Humble Hawksbill)
```

### 7.4 Configure CycloneDDS

```bash
# Create CycloneDDS config directory
mkdir -p ~/cyclonedds

# Create config file
cat > ~/cyclonedds/cyclonedds.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8" ?>
<CycloneDDS xmlns="https://cdds.io/config" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="https://cdds.io/config https://raw.githubusercontent.com/eclipse-cyclonedds/cyclonedds/master/etc/cyclonedds.xsd">
    <Domain>
        <General>
            <NetworkInterfaceAddress>auto</NetworkInterfaceAddress>
            <AllowMulticast>default</AllowMulticast>
        </General>
    </Domain>
</CycloneDDS>
EOF

# Verify
export CYCLONEDDS_URI=file://$HOME/cyclonedds/cyclonedds.xml
ros2 daemon stop
ros2 daemon start
ros2 topic list
```

---

## 8. RealSense D435i Setup for Humble

### 8.1 Install librealsense2 SDK

**On Jetson:**

```bash
# Method 1: Install from APT (recommended for Humble)
sudo apt update
sudo apt install -y \
  librealsense2-dkms \
  librealsense2-utils \
  librealsense2-dev \
  librealsense2-dbg

# Verify installation
rs-enumerate-devices
# Should detect D435i
```

### 8.2 Install Python Bindings

```bash
# Install pyrealsense2
pip3 install pyrealsense2

# Verify
python3 -c "import pyrealsense2 as rs; print('pyrealsense2 installed')"
```

### 8.3 Install RealSense ROS2 Package

```bash
# Already installed via apt in step 7.2, but verify:
ros2 pkg list | grep realsense
# Should show:
# - realsense2_camera
# - realsense2_camera_msgs
# - realsense2_description

# Test launch
ros2 launch realsense2_camera rs_launch.py
# Should start without segfault (unlike Foxy!)
```

### 8.4 Configure UDEV Rules

```bash
# Install udev rules
cd /tmp
git clone https://github.com/IntelRealSense/librealsense.git
cd librealsense
sudo ./scripts/setup_udev_rules.sh
sudo udevadm control --reload-rules && sudo udevadm trigger

# Verify camera access
rs-enumerate-devices
```

### 8.5 Test RealSense ROS2 Node

```bash
# Launch RealSense node
ros2 launch realsense2_camera rs_launch.py \
    initial_reset:=true \
    depth_module.profile:=640x480x30 \
    rgb_camera.profile:=640x480x30

# In another terminal, check topics
ros2 topic list | grep camera
# Should see:
# /camera/color/image_raw
# /camera/depth/image_rect_raw
# /camera/infra1/image_rect_raw
# /camera/infra2/image_rect_raw

# Check if images are publishing
ros2 topic hz /camera/color/image_raw
# Should show ~30 Hz
```

---

## 9. Unitree Go2 SDK Compatibility

### 9.1 Check SDK Compatibility

**Important:** Unitree Go2 SDK2 may need updates for ROS2 Humble. Check:

```bash
# On Jetson, check if SDK exists
ls -la ~/go2_ros2_sdk/ 2>/dev/null || echo "SDK not found"

# Check SDK ROS2 version requirements
cat ~/go2_ros2_sdk/package.xml 2>/dev/null | grep -i "ros" || echo "Check SDK documentation"
```

### 9.2 Rebuild SDK for Humble (if needed)

```bash
# If SDK exists and needs rebuild:
cd ~/ros2_ws/src/go2_ros2_sdk
git pull  # Update to latest
cd ~/ros2_ws
source /opt/ros/humble/setup.bash
colcon build --symlink-install

# Source workspace
source ~/ros2_ws/install/setup.bash
```

### 9.3 Verify SDK Functionality

```bash
# Test SDK connection
ros2 run go2_sdk go2_bridge
# Should connect to Go2 robot without errors
```

---

## 10. Data Collection Project Reconfiguration

### 10.1 Deploy Project Code

**From your laptop:**

```bash
# Deploy project to Jetson
cd ~/go2_data_collection
rsync -avz --exclude 'venv' --exclude '__pycache__' --exclude '*.pyc' \
  -e "sshpass -p '123' ssh" \
  ./ unitree@192.168.4.82:~/go2_data_collection/

# Or use SCP
sshpass -p '123' scp -r \
  --exclude='venv' --exclude='__pycache__' \
  ~/go2_data_collection unitree@192.168.4.82:~/
```

### 10.2 Update Configuration Files

**On Jetson:**

```bash
cd ~/go2_data_collection

# Update robot_config.yaml if needed
nano config/robot_config.yaml
# Verify:
# - IP addresses are correct
# - ROS2 topics match Humble naming
# - Camera stream URLs are correct

# Update launch files for Humble (if needed)
# Check launch/*.launch.py files
# Change: ros_foxy_* → ros_humble_* (if any hardcoded references)
```

### 10.3 Install Python Dependencies

```bash
# On Jetson
cd ~/go2_data_collection

# Create virtual environment
python3 -m venv venv
source venv/bin/activate

# Install dependencies (NumPy 1.26.4 for ROS2 compatibility)
pip install --upgrade pip
pip install "numpy>=1.24.0,<2.0"
pip install -r requirements.txt

# Install ROS2 Python packages (via apt, not pip)
sudo apt install -y \
  python3-rosdep \
  python3-rosinstall \
  python3-rosinstall-generator \
  python3-wstool

# Initialize rosdep
sudo rosdep init
rosdep update
```

### 10.4 Update ROS2 Workspace

```bash
# On Jetson, rebuild ROS2 workspace
cd ~/ros2_ws

# Update launch files for Humble
# (Check if any Foxy-specific code needs updating)

# Build workspace
source /opt/ros/humble/setup.bash
colcon build --symlink-install

# Source workspace
source ~/ros2_ws/install/setup.bash
```

---

## 11. Verification & Testing

### 11.1 System Verification

**On Jetson:**

```bash
# 1. Check Ubuntu version
cat /etc/os-release | grep VERSION
# Expected: VERSION="22.04.x LTS"

# 2. Check JetPack version
cat /etc/nv_tegra_release
# Expected: R36.x.x (JetPack 6.x)

# 3. Check ROS2 version
ros2 --version
# Expected: ros2 3.3.x (Humble Hawksbill)

# 4. Check ROS2 packages
ros2 pkg list | grep -E "nav2|slam|realsense"
# Should list all required packages

# 5. Check RealSense
rs-enumerate-devices
# Should detect D435i

# 6. Check Python
python3 --version
# Expected: Python 3.10.x

# 7. Check network
ip addr show
ping -c 3 8.8.8.8
```

### 11.2 ROS2 Functionality Tests

```bash
# 1. Test ROS2 daemon
ros2 daemon stop
ros2 daemon start
ros2 topic list
# Should work without errors

# 2. Test RealSense ROS2 node
ros2 launch realsense2_camera rs_launch.py &
sleep 5
ros2 topic list | grep camera
ros2 topic hz /camera/color/image_raw
# Should show ~30 Hz
pkill -f realsense2_camera

# 3. Test navigation stack (if configured)
ros2 launch nav2_bringup bringup_launch.py
# Should start without errors (may need config files)
```

### 11.3 Data Collection Project Tests

```bash
# On Jetson
cd ~/go2_data_collection
source venv/bin/activate
source /opt/ros/humble/setup.bash

# Test ROS2 capture
python local/ros2_capture.py --help
# Should show help without import errors

# Test SSH capture
python local/ssh_capture.py --help
# Should show help

# Test simple analyzer
python local/simple_analyzer.py --input data/test_images/ --output data/test_analysis/
# Should analyze images successfully
```

### 11.4 Integration Test

**From your laptop:**

```bash
# 1. Test SSH connection
ssh unitree@192.168.4.82 "ros2 --version"
# Should show: ros2 3.3.x (Humble)

# 2. Test ROS2 topic communication
# On Jetson: ros2 topic pub /test std_msgs/String "data: 'hello'"
# On laptop: ros2 topic echo /test
# Should receive message (if using same DDS)

# 3. Test camera capture
cd ~/go2_data_collection
source venv/bin/activate
python local/ssh_capture.py --output data/images/test_capture/
# Should capture images from Jetson

# 4. Test full workflow
python local/simple_analyzer.py --input data/images/test_capture/ --output data/analysis/test/
python local/report_generator.py --results data/analysis/test/ --output data/reports/
# Should generate report successfully
```

---

## 12. Rollback Procedure

### 12.1 If Upgrade Fails

**Option 1: Re-flash JetPack 5.x**

```bash
# On laptop, download JetPack 5.x image
# Follow same flash procedure as Method A
# Restore from backups after flash
```

**Option 2: Restore from Backup**

```bash
# If system is still bootable:
# 1. Restore configuration files from backup
# 2. Reinstall ROS2 Foxy
# 3. Restore project code
```

### 12.2 Recovery Mode Access

If Jetson won't boot:
1. Enter recovery mode (hold recovery button + power)
2. Re-flash using Method A
3. Restore data from backups

---

## 13. Troubleshooting

### 13.1 Common Issues

**Issue: RealSense ROS2 node still crashes**

```bash
# Solution: Rebuild librealsense from source
cd ~/realsense_ws/src/librealsense
git checkout v2.54.1  # Known stable for Humble
mkdir build && cd build
cmake .. -DFORCE_RSUSB_BACKEND=ON -DBUILD_WITH_CUDA=ON
make -j4 && sudo make install
```

**Issue: ROS2 topics not visible between Jetson and laptop**

```bash
# Solution: Ensure both use CycloneDDS
# On Jetson:
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
# On laptop:
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp

# Check network connectivity
ping <jetson_ip>
```

**Issue: Python import errors for ROS2**

```bash
# Solution: Install ROS2 Python packages
sudo apt install python3-rosdep python3-rosinstall python3-rosinstall-generator
sudo rosdep init
rosdep update
```

**Issue: WiFi not working after upgrade**

```bash
# Solution: Reconfigure network
sudo nmtui
# Or restore from backup netplan config
```

### 13.2 Getting Help

- **NVIDIA Jetson Forums:** https://forums.developer.nvidia.com/c/agx-autonomous-machines/jetson-embedded-systems/
- **ROS2 Humble Docs:** https://docs.ros.org/en/humble/
- **RealSense GitHub:** https://github.com/IntelRealSense/librealsense
- **Unitree Go2 Docs:** Check Unitree documentation

---

## 14. Post-Upgrade Checklist

- [ ] Ubuntu 22.04 confirmed
- [ ] JetPack 6.x confirmed
- [ ] ROS2 Humble installed and working
- [ ] RealSense D435i detected and working
- [ ] RealSense ROS2 node launches without segfault
- [ ] ROS2 topics publishing correctly
- [ ] Network connectivity (WiFi + Ethernet) working
- [ ] SSH access working
- [ ] Data collection project deployed
- [ ] Python dependencies installed
- [ ] ROS2 workspace built successfully
- [ ] Integration tests passing
- [ ] Backup of new configuration created

---

## 15. Estimated Time

| Phase | Time | Notes |
|-------|------|-------|
| Backup | 15 min | Depends on data size |
| Download JetPack 6.x | 30-60 min | Depends on internet speed |
| Flash image | 30-60 min | Automated process |
| Initial setup | 15 min | Network, SSH |
| ROS2 Humble install | 30-45 min | Package downloads |
| RealSense setup | 20-30 min | Includes testing |
| Project deployment | 15-20 min | Code + dependencies |
| Testing | 30-45 min | Full verification |
| **Total** | **3-4 hours** | With breaks |

---

## 16. Success Criteria

✅ Upgrade is successful when:
1. Jetson boots into Ubuntu 22.04
2. ROS2 Humble is installed and functional
3. RealSense ROS2 node launches without segfault
4. All ROS2 topics are publishing correctly
5. Data collection project runs without errors
6. Integration between Jetson and laptop works
7. All tests pass

---

**Last Updated:** 2026-01-17  
**Version:** 1.0  
**Status:** Ready for execution

