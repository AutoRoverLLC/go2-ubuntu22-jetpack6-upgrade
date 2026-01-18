# Jetson Orin NX Upgrade Documentation

**Purpose:** Upgrade Unitree Go2 EDU robot's Jetson Orin NX from Ubuntu 20.04 (ROS2 Foxy) to Ubuntu 22.04 (ROS2 Humble)

---

## Files in This Directory

1. **`UPGRADE_PLAN.md`** - Complete, detailed upgrade guide
   - Step-by-step instructions
   - All methods and procedures
   - Troubleshooting section
   - **Start here for full details**

2. **`QUICK_REFERENCE.md`** - Quick command reference
   - Essential commands only
   - Fast lookup during upgrade
   - Use alongside full plan

3. **`PRE_FLIGHT_CHECKLIST.md`** - Pre-upgrade checklist
   - Verify all prerequisites
   - Document current state
   - Ensure backups are complete

4. **`README.md`** - This file (overview)

---

## Quick Start

### 1. Read the Full Plan
```bash
cat ~/go2_update_ubuntu/UPGRADE_PLAN.md
```

### 2. Complete Pre-Flight Checklist
```bash
# Fill out PRE_FLIGHT_CHECKLIST.md
# Verify all prerequisites are met
```

### 3. Create Backups
```bash
# Follow section 2 of UPGRADE_PLAN.md
# Backup all critical data
```

### 4. Execute Upgrade
```bash
# Follow Method A (Full Image Flash) in UPGRADE_PLAN.md
# Use QUICK_REFERENCE.md for command lookup
```

### 5. Verify Success
```bash
# Follow section 11 (Verification & Testing) in UPGRADE_PLAN.md
# Complete post-upgrade checklist
```

---

## Upgrade Summary

**Current State:**
- Ubuntu 20.04 (Focal)
- JetPack 5.x
- ROS2 Foxy
- RealSense ROS2 node crashes (segfault)

**Target State:**
- Ubuntu 22.04 (Jammy)
- JetPack 6.x
- ROS2 Humble
- RealSense ROS2 node working

**Benefits:**
- ✅ RealSense ROS2 node stable (no segfault)
- ✅ Better ROS2 package support
- ✅ Python 3.10+ (better compatibility)
- ✅ Official ROS2 Humble support
- ✅ Better cross-distro communication

**Time Required:** 3-4 hours

**Risk Level:** Medium (full backup recommended)

---

## Recommended Workflow

1. **Preparation (30 min)**
   - Read `UPGRADE_PLAN.md`
   - Complete `PRE_FLIGHT_CHECKLIST.md`
   - Create backups

2. **Download (30-60 min)**
   - Download JetPack 6.x image
   - Verify download integrity

3. **Flash (30-60 min)**
   - Enter recovery mode
   - Flash image
   - Wait for completion

4. **Setup (2-3 hours)**
   - Initial system setup
   - Install ROS2 Humble
   - Configure RealSense
   - Deploy project code
   - Run tests

5. **Verification (30-45 min)**
   - System checks
   - Functionality tests
   - Integration tests

---

## Important Notes

⚠️ **This is a major upgrade that will:**
- Wipe all data on Jetson (unless using OTA method)
- Require reinstallation of all software
- Require reconfiguration of network settings
- Require rebuilding of ROS2 workspace

✅ **Backups are critical:**
- All configuration files
- Installed packages list
- Project code
- Network settings
- WiFi credentials

📋 **Have ready:**
- 3-4 hours of uninterrupted time
- USB-C cable for recovery mode
- Stable internet connection
- Recovery button location on Go2 EDU

---

## Support

If you encounter issues:

1. Check `UPGRADE_PLAN.md` section 13 (Troubleshooting)
2. Verify all prerequisites are met
3. Check backup integrity
4. Review error messages carefully
5. Consult NVIDIA/ROS2 documentation

**Resources:**
- NVIDIA Jetson Docs: https://docs.nvidia.com/jetson/
- ROS2 Humble Docs: https://docs.ros.org/en/humble/
- RealSense GitHub: https://github.com/IntelRealSense/librealsense

---

## Version History

- **v1.0** (2026-01-17): Initial comprehensive upgrade plan created

---

**Last Updated:** 2026-01-17

