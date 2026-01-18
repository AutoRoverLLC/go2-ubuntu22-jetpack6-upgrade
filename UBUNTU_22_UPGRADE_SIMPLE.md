# Simplest Way: Ubuntu 20.04 → 22.04 Upgrade on Jetson Go2

## ⚠️ Important Note

**The current OTA upgrade (via apt) will NOT upgrade Ubuntu 20.04 → 22.04.**  
It only upgrades JetPack packages while keeping Ubuntu 20.04.

To get Ubuntu 22.04, you need a **full image flash** with JetPack 6.x.

---

## 🎯 Simplest Method: NVIDIA SDK Manager (Recommended)

### Why SDK Manager?
- ✅ **GUI-based** - No command line complexity
- ✅ **Automatic** - Handles everything for you
- ✅ **Safe** - Official NVIDIA tool
- ✅ **Complete** - Full Ubuntu 22.04 + JetPack 6.x

### Steps:

#### 1. Download SDK Manager
```bash
# On your laptop
cd ~/Downloads
# Visit: https://developer.nvidia.com/sdk-manager
# Download: SDK Manager for Linux
```

#### 2. Install SDK Manager
```bash
sudo apt install ./sdkmanager_*.deb
```

#### 3. Launch SDK Manager
```bash
sdkmanager
```

#### 4. Configure in SDK Manager
- **Target Hardware**: Jetson Orin NX
- **JetPack Version**: 6.2.1 (or latest)
- **Operating System**: Ubuntu 22.04
- **Host Machine**: Your laptop (Ubuntu 24.04)

#### 5. Put Jetson in Recovery Mode
- Disconnect power from Go2 robot
- Hold recovery button (check Go2 EDU docs for location)
- While holding, reconnect power
- Hold for 2-3 seconds, then release
- Jetson should be in recovery mode

#### 6. Connect via USB-C
- Connect USB-C cable from laptop to Jetson
- SDK Manager should detect: "Jetson device detected"

#### 7. Flash
- Click "Flash" in SDK Manager
- Wait 30-60 minutes
- Jetson will reboot automatically

#### 8. After Flash
- Jetson boots into Ubuntu 22.04 + JetPack 6.x
- Configure network (WiFi/Ethernet)
- Run post-flash setup scripts

---

## 🔧 Alternative: Manual Flash (If SDK Manager Not Available)

### Prerequisites
- NVIDIA Developer account (to download JetPack image)
- USB-C cable
- Host laptop with Ubuntu 22.04 or 24.04

### Steps:

#### 1. Download JetPack 6.x Image
```bash
# Visit: https://developer.nvidia.com/embedded/jetpack
# Sign in with NVIDIA account
# Download: JetPack 6.2.1 for Jetson Orin NX
# File: JetPack_6.2.1_Linux_JETSON_ORIN_NX_TARGETS.tbz2
# Save to: ~/go2_update_ubuntu/jetpack6/
```

#### 2. Extract Image
```bash
cd ~/go2_update_ubuntu/jetpack6
tar xf JetPack_*.tbz2
cd Linux_for_Tegra
```

#### 3. Put Jetson in Recovery Mode
- Same as SDK Manager method above

#### 4. Flash
```bash
sudo ./flash.sh jetson-orin-nx-devkit internal
```

#### 5. Wait for Completion
- Takes 30-60 minutes
- Jetson reboots automatically

---

## 📋 Comparison: Current vs Full Upgrade

| Method | Ubuntu Version | JetPack | Time | Complexity |
|--------|---------------|---------|------|------------|
| **Current OTA** | 20.04 (stays) | 6.x | 15 min | Easy |
| **SDK Manager** | 22.04 | 6.x | 30-60 min | Easy (GUI) |
| **Manual Flash** | 22.04 | 6.x | 30-60 min | Medium |

---

## ⚡ Quick Decision Guide

**Use SDK Manager if:**
- ✅ You want the simplest method
- ✅ You prefer GUI over command line
- ✅ You have NVIDIA Developer account
- ✅ You can access Go2 robot physically

**Use Manual Flash if:**
- ✅ SDK Manager not available
- ✅ You prefer command line control
- ✅ You want to customize the process

**Stick with Current OTA if:**
- ✅ Ubuntu 20.04 is acceptable
- ✅ You don't need ROS2 Humble (requires 22.04)
- ✅ You want fastest upgrade

---

## 🎯 For ROS2 Humble (Requires Ubuntu 22.04)

If you need ROS2 Humble, you **MUST** upgrade to Ubuntu 22.04:

1. **Complete current OTA upgrade** (gets JetPack 6.x on Ubuntu 20.04)
2. **Then do full flash** to Ubuntu 22.04 (using SDK Manager or manual)
3. **Or skip current upgrade** and go straight to full flash

**Recommendation**: Since current upgrade is almost done, let it finish, then do full flash to Ubuntu 22.04 when ready.

---

## 📝 After Ubuntu 22.04 Upgrade

Once on Ubuntu 22.04:

1. **Install ROS2 Humble**:
   ```bash
   ~/go2_update_ubuntu/install_ros2_humble.sh
   ```

2. **Setup RealSense** (script to be created)

3. **Deploy project code** (script to be created)

---

## ⚠️ Important Notes

- **Full flash erases all data** - Make sure backups are complete
- **Requires physical access** - Need to put Jetson in recovery mode
- **Requires NVIDIA account** - To download JetPack image
- **Takes 30-60 minutes** - Be patient, don't interrupt

---

## 🚀 Recommended Path Forward

1. **Let current upgrade finish** (~5-10 minutes remaining)
2. **Verify it completed** (JetPack 6.x on Ubuntu 20.04)
3. **When ready for Ubuntu 22.04**: Use SDK Manager (simplest)
4. **After Ubuntu 22.04**: Install ROS2 Humble and continue

---

**Simplest = SDK Manager** - It's GUI-based and handles everything automatically!

