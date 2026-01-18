# Quick Reference: Jetson Upgrade to Ubuntu 22.04 + ROS2 Humble

**For:** Unitree Go2 EDU with Jetson Orin NX  
**From:** Ubuntu 20.04 (Foxy) → **To:** Ubuntu 22.04 (Humble)

---

## Pre-Flight Checklist

Before starting, verify:

- [ ] Current system backed up (see `UPGRADE_PLAN.md` section 2)
- [ ] At least 20GB free disk space on Jetson
- [ ] Network connectivity (WiFi + Ethernet) working
- [ ] Host laptop running Ubuntu 22.04 or 24.04
- [ ] USB-C cable available for recovery mode
- [ ] 3-4 hours of uninterrupted time
- [ ] Recovery button location identified on Go2 EDU

---

## Quick Commands

### Check Current State

```bash
# On Jetson (via SSH)
cat /etc/nv_tegra_release    # Current JetPack version
cat /etc/os-release           # Current Ubuntu version
ros2 --version                # Current ROS2 version
df -h                         # Disk space
```

### Backup (Run from laptop)

```bash
cd ~/go2_update_ubuntu/backups/$(date +%Y%m%d)
sshpass -p '123' scp -r unitree@192.168.4.82:/home/unitree/.bashrc ./
sshpass -p '123' ssh unitree@192.168.4.82 "dpkg --get-selections > /tmp/pkgs.txt"
sshpass -p '123' scp unitree@192.168.4.82:/tmp/pkgs.txt ./
```

### After Flash - Initial Setup

```bash
# On Jetson (first boot)
sudo apt update && sudo apt upgrade -y
sudo reboot
```

### Install ROS2 Humble

```bash
# On Jetson
sudo apt install software-properties-common
sudo add-apt-repository universe
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) main" | sudo tee /etc/apt/sources.list.d/ros2.list
sudo apt update
sudo apt install ros-humble-ros-base -y
```

### Install Required Packages

```bash
sudo apt install -y \
  ros-humble-navigation2 \
  ros-humble-nav2-bringup \
  ros-humble-slam-toolbox \
  ros-humble-realsense2-camera \
  ros-humble-realsense2-camera-msgs \
  ros-humble-realsense2-description \
  ros-humble-depthimage-to-laserscan \
  ros-humble-rtabmap-ros \
  ros-humble-rmw-cyclonedds-cpp
```

### Configure Environment

```bash
# Add to ~/.bashrc
echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc
echo "export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp" >> ~/.bashrc
source ~/.bashrc
```

### Test RealSense

```bash
# Check camera
rs-enumerate-devices

# Test ROS2 node
ros2 launch realsense2_camera rs_launch.py
# In another terminal:
ros2 topic list | grep camera
ros2 topic hz /camera/color/image_raw
```

---

## Recovery Mode Entry

1. **Shutdown Jetson:** `sudo shutdown -h now`
2. **Disconnect power**
3. **Hold recovery button** (check Go2 EDU docs for location)
4. **While holding, reconnect power**
5. **Hold for 2-3 seconds, then release**
6. **Jetson in recovery mode** (no display, USB device visible)

---

## Flash Command

```bash
# On laptop, with Jetson in recovery mode
cd ~/go2_update_ubuntu/jetpack6/Linux_for_Tegra
sudo ./flash.sh jetson-orin-nx-devkit internal
```

---

## Verification

```bash
# After upgrade, verify:
cat /etc/os-release | grep VERSION      # Should show 22.04
cat /etc/nv_tegra_release                # Should show R36.x.x
ros2 --version                           # Should show Humble
rs-enumerate-devices                     # Should detect D435i
ros2 topic list                          # Should work
```

---

## Rollback

If upgrade fails:
1. Enter recovery mode
2. Re-flash JetPack 5.x image
3. Restore from backups

---

## Time Estimates

- Backup: 15 min
- Download: 30-60 min
- Flash: 30-60 min
- Setup: 2-3 hours
- **Total: 3-4 hours**

---

## Support Resources

- Full plan: `UPGRADE_PLAN.md`
- NVIDIA Jetson Docs: https://docs.nvidia.com/jetson/
- ROS2 Humble Docs: https://docs.ros.org/en/humble/
- RealSense: https://github.com/IntelRealSense/librealsense

