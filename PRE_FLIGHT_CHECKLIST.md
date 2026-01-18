# Pre-Flight Checklist: Jetson Upgrade Preparation

**Date:** _______________  
**Prepared by:** _______________

---

## System Information

### Current State (Fill in before upgrade)

- [ ] **Jetson Model:** Orin NX
- [ ] **Current JetPack:** `cat /etc/nv_tegra_release` → _______________
- [ ] **Current Ubuntu:** `cat /etc/os-release | grep VERSION` → _______________
- [ ] **Current ROS2:** `ros2 --version` → _______________
- [ ] **RealSense FW:** `rs-enumerate-devices | grep Firmware` → _______________
- [ ] **Disk Space:** `df -h /` → _______________ (need >20GB free)
- [ ] **Network IP:** `ip addr show` → WiFi: _______________ Ethernet: _______________

---

## Prerequisites

### Hardware
- [ ] USB-C cable for recovery mode
- [ ] Recovery button location identified on Go2 EDU
- [ ] Stable power supply
- [ ] Ethernet cable (recommended for stability)

### Software
- [ ] Host laptop running Ubuntu 22.04 or 24.04
- [ ] At least 50GB free on laptop for JetPack image
- [ ] Internet connection (for downloads)

### Access
- [ ] SSH access to Jetson working
- [ ] Password known: `123` (unitree user)
- [ ] Sudo access confirmed

---

## Backup Status

### Data Backed Up
- [ ] Configuration files (`~/.bashrc`, network configs)
- [ ] Installed packages list (`dpkg --get-selections`)
- [ ] ROS2 workspace (if exists)
- [ ] Project code (`go2_data_collection`)
- [ ] WiFi credentials
- [ ] Camera server script (if exists)
- [ ] System info snapshot

### Backup Location
- [ ] Backup directory created: `~/go2_update_ubuntu/backups/YYYYMMDD/`
- [ ] Backup verified (files exist and are readable)
- [ ] Backup size noted: _______________ GB

---

## Network Configuration

### Current Network Setup
- [ ] WiFi SSID: _______________
- [ ] WiFi password: _______________ (backed up)
- [ ] Static IP (if used): _______________
- [ ] Network interface names: WiFi: _______________ Ethernet: _______________

### Post-Upgrade Network Plan
- [ ] WiFi credentials documented
- [ ] Network config backup location: _______________

---

## Project Dependencies

### Required ROS2 Packages (verify after upgrade)
- [ ] `ros-humble-navigation2`
- [ ] `ros-humble-nav2-bringup`
- [ ] `ros-humble-slam-toolbox`
- [ ] `ros-humble-realsense2-camera`
- [ ] `ros-humble-realsense2-camera-msgs`
- [ ] `ros-humble-realsense2-description`
- [ ] `ros-humble-depthimage-to-laserscan`
- [ ] `ros-humble-rtabmap-ros`
- [ ] `ros-humble-rmw-cyclonedds-cpp`

### Python Dependencies
- [ ] Python 3.10+ (Ubuntu 22.04 default)
- [ ] NumPy 1.26.4 (ROS2 compatible)
- [ ] OpenCV 4.8+
- [ ] pyrealsense2

---

## Time Allocation

- [ ] **3-4 hours** blocked for upgrade
- [ ] No critical operations scheduled during upgrade window
- [ ] Backup plan if upgrade takes longer

---

## Risk Assessment

### Potential Issues
- [ ] RealSense ROS2 node may need rebuild
- [ ] Unitree Go2 SDK may need update
- [ ] Network config may need manual restoration
- [ ] Some custom scripts may need updates

### Mitigation
- [ ] Full backup completed
- [ ] Rollback procedure understood
- [ ] Support resources identified

---

## Post-Upgrade Verification Plan

### System Checks
- [ ] Ubuntu 22.04 confirmed
- [ ] JetPack 6.x confirmed
- [ ] ROS2 Humble installed
- [ ] RealSense detected
- [ ] Network working (WiFi + Ethernet)
- [ ] SSH access working

### Functionality Tests
- [ ] ROS2 daemon working
- [ ] RealSense ROS2 node launches (no segfault)
- [ ] ROS2 topics publishing
- [ ] Data collection project runs
- [ ] Integration tests pass

---

## Sign-Off

- [ ] All prerequisites met
- [ ] Backups completed and verified
- [ ] Ready to proceed with upgrade
- [ ] Rollback plan understood

**Date:** _______________  
**Signature:** _______________

---

## Notes

_Use this space for any additional notes or concerns:_




