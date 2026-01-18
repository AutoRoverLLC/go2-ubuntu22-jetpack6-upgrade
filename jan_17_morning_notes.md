# JetPack 6.2.1 Flash Attempts - Jan 16-17, 2026 Summary

## Executive Summary

Over the night of January 16-17, 2026, approximately **10 flash attempts** were made to upgrade the Unitree Go2 EDU robot's Jetson Orin NX from JetPack 5.x to JetPack 6.2.1. **Only 1 flash technically succeeded**, but SSH access remains blocked due to the OEM-config bug and system.img issues.

| Metric | Value |
|--------|-------|
| Total Flash Attempts | 10 |
| Successful Flashes | 1 (but SSH still broken) |
| Failed Attempts | 8 |
| Unknown/Empty | 1 |
| Success Rate | 10% |

---

## Hardware Information

- **Robot:** Unitree Go2 EDU
- **Module:** Jetson Orin NX 16GB (P3767-0000)
- **Chip:** Tegra T234 (chip ID 0x23)
- **Board ID:** 3767, Revision D.1
- **Boot ROM:** 1.4.0.4-t234-54845784-e89ea9bc
- **Target Storage:** NVMe SSD (nvme0n1p1)
- **L4T Version:** R36.4.4 (JetPack 6.2.1)

---

## Flash Methods Attempted

### 1. Standard flash.sh Method
```bash
sudo ./flash.sh jetson-orin-nano-devkit-nvme internal
```
- Most attempts used this method
- One successful completion but SSH still closed

### 2. Standard flash.sh with -r (Reuse Images)
```bash
sudo ./flash.sh -r jetson-orin-nano-devkit-nvme internal
```
- Attempted to reuse pre-built system.img
- Failed due to GPT initialization errors

### 3. Initrd Flash Method
```bash
sudo ./tools/kernel_flash/l4t_initrd_flash.sh \
  --external-device nvme0n1p1 \
  -c ./tools/kernel_flash/flash_l4t_t234_nvme.xml \
  --showlogs jetson-orin-nano-devkit-nvme internal
```
- 3 attempts, all failed
- Device never booted into initrd flash kernel

---

## Detailed Flash Attempt Log

### Attempt 1: flash_after_reset.log (01:19 AM)
- **Status:** FAILED
- **Error:** `Error: probing the target board failed`
- **Cause:** Device not in recovery mode or USB not connected

### Attempt 2: flash_retry.log (01:15 AM)
- **Status:** FAILED
- **Error:** Same as above - ECID blank, board probing failed
- **Cause:** Connectivity/recovery mode issue

### Attempt 3: standard_flash.log (02:09 AM)
- **Status:** FAILED
- **Error:** `Error: probing the target board failed`
- **Cause:** Device not in recovery mode

### Attempt 4: initrd_flash.log (01:51 AM)
- **Status:** FAILED
- **Errors:**
  - `[: : integer expression expected` (script error)
  - Missing recovery ramdisk configuration
  - `gzip: Image: not in gzip format`
  - Missing kernel modules (nvme.ko, nvme-core.ko, etc.)
  - Missing extlinux.conf
- **Cause:** Image generation failed due to incomplete rootfs

### Attempt 5: initrd_flash2.log (01:57 AM)
- **Status:** FAILED
- **Errors:**
  - `ERROR: might be timeout in USB write. Error: Return value 3`
  - `File tmp.bct open failed`
  - Device failed to boot to initrd flash kernel
  - `mount: Structure needs cleaning`
- **Cause:** USB communication timeouts; filesystem corruption

### Attempt 6: initrd_flash3.log (02:07 AM)
- **Status:** FAILED
- **Errors:**
  - Multiple USB timeouts
  - Boot error code: 656573201
  - "Device failed to boot to the initrd flash kernel"
  - Missing cpio files (libgpg-error.so.0, etc.)
- **Cause:** Device boot timeout; incomplete initrd

### Attempt 7: flash_correct_systemimg.log (01:14 AM)
- **Status:** FAILED
- **Errors:**
  - `ERROR: might be timeout in USB write`
  - `File tmp.bct open failed`
  - Missing extlinux.conf
  - Missing kernel modules
- **Cause:** Image generation failed; USB timeout

### Attempt 8: flash_reuse.log (02:34 AM)
- **Status:** FAILED
- **Errors:**
  - `ERROR: might be timeout in USB write`
  - `NV3P_SERVER: Failed to initialize partition table from GPT`
  - `Error: Return value 1`
- **Cause:** GPT partition initialization failed

### Attempt 9: flash_final.log (02:24 AM)
- **Status:** SUCCESS (but SSH broken)
- **Duration:** ~506 seconds (~8.5 minutes)
- **Result:** All partitions written successfully
- **Message:** `*** The target generic has been flashed successfully. ***`
- **Issue:** SSH port 22 still CLOSED after boot

### Attempt 10: build_system_img.log (01:06 AM)
- **Status:** UNKNOWN
- **Result:** Empty log file (0 bytes)

---

## Critical Red Flags Identified

### RED FLAG 1: System.img Size Problem
**Severity: CRITICAL**

The system.img was only **145KB-147KB** when it should be **~6.4GB**!

```
-rwxr-xr-x 1 root root 145K Jan 17 02:16 system.img  # WRONG!
-rwxr-xr-x 1 root root 6.4G Jan 17 02:30 system.img  # CORRECT
```

**Root Cause:** The flash.sh script's mksparse conversion failed because system.img.raw was not a multiple of 4096 bytes.

**Impact:** The rootfs (with OEM bypass, user account, SSH config) was NOT flashed to the device.

### RED FLAG 2: Missing Kernel Modules
**Severity: HIGH**

Multiple flash attempts failed because the rootfs was missing kernel modules:
- `nvme.ko` and `nvme-core.ko` (NVMe storage drivers)
- `phy-tegra194-p2u.ko`
- `pcie-tegra194.ko`
- `tegra-bpmp-thermal.ko`
- `pwm-tegra.ko`, `pwm-fan.ko`
- `modules.alias`

**Solution Applied:** Ran `apply_binaries.sh` to install kernel modules to rootfs.

### RED FLAG 3: Missing extlinux.conf
**Severity: HIGH**

```
/home/autorover/.../rootfs/boot/extlinux/extlinux.conf is not found
Error: failed to generate images
```

**Solution Applied:**
```bash
sudo mkdir -p rootfs/boot/extlinux
sudo cp bootloader/extlinux.conf rootfs/boot/extlinux/
```

### RED FLAG 4: USB Communication Timeouts
**Severity: MEDIUM-HIGH**

6 out of 10 attempts had USB timeout errors:
```
ERROR: might be timeout in USB write. Error: Return value 3
```

**Causes:**
- Ubuntu USB autosuspend feature
- Unstable USB connection
- Device state issues after failed flash

**Solutions Applied:**
- Disabled USB autosuspend: `echo -1 > /sys/module/usbcore/parameters/autosuspend`
- Power cycling robot between attempts
- Using USB-A cable instead of USB-C

### RED FLAG 5: Initrd Flash Boot Failure
**Severity: MEDIUM**

All 3 initrd flash attempts failed with:
```
Device failed to boot to the initrd flash kernel.
Please retrieve the serial log during flashing to debug further.
```

**Possible Causes:**
- Incomplete initrd image
- Secure boot constraints
- USB connection dropping after blob transfer

### RED FLAG 6: GPT Initialization Failure
**Severity: MEDIUM**

```
NV3P_SERVER: Failed to initialize partition table from GPT
Error: Return value 1
```

**Cause:** USB communication issue during partition table creation.

### RED FLAG 7: OEM-Config Bug
**Severity: CRITICAL**

Even when flash succeeds, SSH remains closed because:
1. JetPack 6.2.1 has a bug with headless first-boot setup
2. `oem-config` wizard blocks until user interaction
3. Without display/serial, user account not created
4. SSH service doesn't start

**Solution:** Apply OEM bypass BEFORE flashing:
```bash
sudo ./tools/l4t_create_default_user.sh -u unitree -p 123 -a --accept-license
sudo ln -sf /dev/null rootfs/etc/systemd/system/nv-oem-config.service
sudo mkdir -p rootfs/var/lib/oem-config
sudo touch rootfs/var/lib/oem-config/run
```

### RED FLAG 8: apply_binaries.sh Resets OEM Bypass
**Severity: HIGH**

Running `apply_binaries.sh` to install kernel modules **removes the OEM bypass configuration**!

**Workaround:** Must re-apply OEM bypass AFTER running apply_binaries.sh:
```bash
# 1. Install kernel modules
sudo ./apply_binaries.sh

# 2. Re-apply OEM bypass
sudo ./tools/l4t_create_default_user.sh -u unitree -p 123 -a --accept-license
sudo ln -sf /dev/null rootfs/etc/systemd/system/nv-oem-config.service
sudo mkdir -p rootfs/var/lib/oem-config
sudo touch rootfs/var/lib/oem-config/run
```

---

## Current State (Jan 17, ~02:45 AM)

### What's Working
- Flash completes without errors (when USB is stable)
- Robot boots into Ubuntu 22.04
- Robot's MCU and services running on 192.168.123.161
- Camera streams working (RTSP port 8551)
- Ports 80, 8551, 9991, 10001 responding

### What's NOT Working
- **SSH port 22 is CLOSED**
- Cannot access terminal/shell
- WiFi not configured
- HDMI output (hardware limitation - USB-C doesn't support DisplayPort)

### Files Ready
- **system.img:** 6.4GB (correctly rebuilt with full rootfs)
- **Rootfs contains:**
  - OEM-config masked (`/dev/null` symlink)
  - User: unitree (password: 123)
  - SSH enabled in systemd
  - Kernel modules installed
  - Completion marker present

---

## Recommended Next Steps

### Step 1: Verify system.img is correct
```bash
ls -lh ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/bootloader/system.img
# Should be ~6.4GB, NOT 145KB
```

### Step 2: Verify OEM bypass in rootfs
```bash
ls -la rootfs/etc/systemd/system/nv-oem-config.service  # -> /dev/null
grep "^unitree:" rootfs/etc/passwd  # Should show unitree user
ls rootfs/var/lib/oem-config/run  # Marker file should exist
ls rootfs/etc/systemd/system/multi-user.target.wants/ssh.service  # SSH enabled
```

### Step 3: Power cycle and enter recovery mode
1. Disconnect USB-C
2. Power off robot completely (5+ seconds)
3. Wait 10 seconds
4. Hold recovery button + power on
5. Connect USB-C
6. Verify: `lsusb | grep -i nvidia` (should show 0955:7323)

### Step 4: Flash with correct system.img
```bash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra
sudo ./flash.sh -r jetson-orin-nano-devkit-nvme internal
```

### Step 5: Verify SSH after boot
```bash
# Wait 2 minutes for boot
nmap -p 22 192.168.123.18 192.168.123.161
ssh unitree@192.168.123.18  # or .161
# Password: 123
```

---

## Alternative: Serial Console Access

If SSH still fails, serial console is the only remaining option:

1. **Locate UART pins** on Jetson carrier board
2. **Connect USB-to-serial adapter** (3.3V TTL)
3. **Settings:** 115200 baud, 8N1
4. **Software:** `minicom` or `screen /dev/ttyUSB0 115200`

This would allow:
- Viewing boot logs
- Completing OEM-config manually
- Debugging SSH issues
- Creating user account if missing

---

## Lessons Learned

1. **Always check system.img size** - It must be ~6-7GB, not KB
2. **apply_binaries.sh resets configs** - Re-apply OEM bypass after
3. **USB is unreliable** - Power cycle between attempts
4. **Initrd flash is fragile** - Standard flash.sh is more reliable
5. **OEM-config is mandatory to bypass** - JetPack 6.2.1 bug
6. **USB-C doesn't support display** - Hardware limitation on Orin NX
7. **Serial console is the ultimate fallback** - When all else fails

---

## File Locations Reference

| File | Location | Purpose |
|------|----------|---------|
| Flash script | `Linux_for_Tegra/flash.sh` | Main flash tool |
| OEM bypass | `Linux_for_Tegra/tools/l4t_create_default_user.sh` | Create default user |
| Apply binaries | `Linux_for_Tegra/apply_binaries.sh` | Install kernel modules |
| system.img | `Linux_for_Tegra/bootloader/system.img` | Rootfs image (should be 6.4GB) |
| Rootfs | `Linux_for_Tegra/rootfs/` | Root filesystem directory |
| Flash logs | `/tmp/flash*.log`, `/tmp/initrd*.log` | Debug logs |
| Initrd logs | `Linux_for_Tegra/initrdlog/` | Initrd flash specific logs |

---

*Document created: Jan 17, 2026 ~02:50 AM EST*
*Based on analysis of 10 flash attempts and multiple log files*

---

## Jan 17 Morning Execution Plan (ACTIVE)

### Credentials
- **Username:** unitree
- **Password:** 123
- **Expected IPs:** 192.168.123.18 or 192.168.123.161

### Phase 1: Flash (Current)
```bash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra
sudo ./tools/kernel_flash/l4t_initrd_flash.sh \
  --external-device nvme0n1p1 \
  -p "-c ./bootloader/generic/cfg/flash_t234_qspi.xml" \
  -c ./tools/kernel_flash/flash_l4t_t234_nvme.xml \
  --showlogs --network usb0 \
  jetson-orin-nano-devkit external
```
Fallback: `sudo ./flash.sh -r jetson-orin-nano-devkit-nvme internal`

### Phase 2: SSH Verification
```bash
sudo ip addr add 192.168.123.222/24 dev enx00e04c6808ba
nmap -sn 192.168.123.0/24
ssh unitree@192.168.123.18  # password: 123
```

### Phase 3: ROS2 Humble Install
```bash
sudo apt update && sudo apt install -y software-properties-common curl
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.asc | sudo apt-key add -
sudo sh -c 'echo "deb http://packages.ros.org/ros2/ubuntu jammy main" > /etc/apt/sources.list.d/ros2.list'
sudo apt update
sudo apt install -y ros-humble-desktop python3-colcon-common-extensions python3-rosdep
sudo rosdep init && rosdep update
echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc
```

### Phase 4: Unitree SDK
```bash
sudo apt install -y build-essential cmake git libbullet-dev
mkdir -p ~/unitree_ws/src && cd ~/unitree_ws/src
git clone https://github.com/unitreerobotics/unitree_sdk2.git
git clone https://github.com/unitreerobotics/unitree_ros2.git
cd ~/unitree_ws && colcon build --symlink-install
```

### Phase 5: Transfer Project
```bash
# From laptop:
scp -r ~/go2_data_collection unitree@192.168.123.18:~/
# On Jetson:
cd ~/go2_data_collection/ros2_ws && colcon build --symlink-install
```

### Prerequisites Verified ✓
- system.img: 6.4GB ✓
- Flash scripts: Present ✓
- USB autosuspend: -1 ✓
- Ethernet: enx00e04c6808ba ✓

---

## Jan 17 Afternoon Session (1:00 PM - 3:00 PM EST)

### Session Summary

Spent ~2 hours debugging flash failures. **Root cause identified: USB cable cannot sustain high-speed data transfer** needed for initrd flash kernel to boot.

### What We Did

#### Phase 0: Host Prerequisites (COMPLETED ✓)

1. **Stopped and disabled ModemManager**
   ```bash
   sudo systemctl stop ModemManager
   sudo systemctl disable ModemManager
   ```
   - Result: Removed from multi-user.target.wants

2. **Installed missing prerequisites**
   ```bash
   sudo ./tools/l4t_flash_prerequisites.sh
   ```
   - Installed: binfmt-support, device-tree-compiler, lbzip2, lz4, whois, xmlstarlet, libfdt1

3. **Verified host settings**
   - USB autosuspend: `-1` (disabled) ✓
   - Firewall (ufw): `inactive` ✓

#### Phase 1: Flash Attempts (ALL FAILED)

| Attempt | Board Config | Result | Error |
|---------|--------------|--------|-------|
| 1 | jetson-orin-nano-devkit | FAILED | Waiting for target to boot-up... Timeout |
| 2 | jetson-orin-nano-devkit (USB device workaround) | FAILED | Same timeout |
| 3 | p3509-a02-p3767-0000 | FAILED | Same timeout |
| 4 | QSPI-only flash | FAILED | ECID detection failed |

All attempts reached **RCM-boot started** but then timed out waiting for initrd kernel to boot.

#### Phase 2: USB Interface Debugging

**Problem Discovered:** Something was grabbing the USB interface before tegrarcm_v2 could claim it.

**dmesg errors:**
```
usb 3-6: usbfs: USBDEVFS_CLAIMINTERFACE failed ... ret -1 ENOENT
usb 3-6: can't set config #1, error -110
USBDEVFS_CONTROL failed cmd tegrarcm_v2 ... ret -110
```

Error -110 = ETIMEDOUT (USB commands timing out)

**Fixes Applied:**

1. **Stopped additional USB grabbers**
   ```bash
   sudo systemctl stop brltty
   sudo systemctl disable brltty
   sudo systemctl stop udisks2
   ```

2. **Created comprehensive udev rules**
   ```bash
   sudo tee /etc/udev/rules.d/99-nvidia-apx-ignore.rules >/dev/null <<'EOF'
   SUBSYSTEM=="usb", ATTR{idVendor}=="0955", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{MTP_NO_PROBE}="1", MODE="0666"
   EOF
   sudo udevadm control --reload-rules
   sudo udevadm trigger
   ```

3. **Also created basic NVIDIA udev rule earlier**
   ```bash
   echo 'SUBSYSTEM=="usb", ATTR{idVendor}=="0955", MODE="0666"' | sudo tee /etc/udev/rules.d/99-nvidia.rules
   ```

#### Phase 3: ECID Detection Fix (SUCCESS ✓)

After applying udev rules and stopping USB grabbers:

```bash
sudo ./bootloader/tegrarcm_v2 --instance 3-6 --chip 0x23 0 --uid
```

**Result:** `BR_CID: 0x80012344705DF2DF8400000012008080` ✓

**Key finding:** Must specify `--instance 3-6` (USB bus-port) for tegrarcm_v2 to work reliably.

#### Phase 4: Initrd Kernel Boot (STILL FAILING)

Even with ECID working, initrd flash still fails:
- RCM-boot starts successfully
- Blob is sent to device
- Device never boots initrd kernel
- USB gadget (usb0) never appears on host
- Timeout after ~2 minutes

### Network Discovery

Scanned 192.168.123.0/24 network:

| IP | Device | Notes |
|----|--------|-------|
| 192.168.123.20 | Hesai Pandar LiDAR | HTTP (80), FTP (21), SSH (22 - Dropbear), Telnet (23) |
| 192.168.123.161 | Robot MCU | HTTP (80) only |
| 192.168.123.222 | Host laptop | Our machine |
| 192.168.123.18 | Expected Jetson | NOT RESPONDING |

### Root Cause Analysis

**Primary Issue: USB Cable Quality**

The USB-A to USB-C cable can:
- ✓ Enumerate device (lsusb shows APX 0955:7323)
- ✓ Basic USB control transfers (ECID read with --instance flag)
- ✗ Sustain high-speed data transfer for initrd kernel boot

**Evidence from dmesg:**
```
usb 3-6: usbfs: USBDEVFS_CONTROL failed cmd tegrarcm_v2 rqt 128 rq 6 len 130 ret -110
usb 3-6: can't set config #1, error -110
```

The `-110` error (ETIMEDOUT) indicates USB commands are timing out during high-bandwidth operations.

**Secondary Issues Ruled Out:**
- ✗ ModemManager - stopped and disabled
- ✗ brltty - stopped and disabled
- ✗ udisks2 - stopped
- ✗ USB permissions - fixed with udev rules (0666)
- ✗ Board config - tried both jetson-orin-nano-devkit and p3509-a02-p3767-0000
- ✗ USB device on Jetson - tried with WiFi adapter plugged in

### What's Working Now

1. **Host prerequisites** - All installed
2. **ModemManager/brltty/udisks2** - Stopped, won't interfere
3. **udev rules** - NVIDIA devices get proper permissions
4. **ECID detection** - Works with `--instance 3-6` flag
5. **Recovery mode entry** - Reliable with 30-second power cycle
6. **RCM boot** - Blob transfers successfully

### What's NOT Working

1. **Initrd kernel boot** - Times out every time
2. **USB gadget (usb0)** - Never appears on host
3. **Flash completion** - Cannot proceed past Step 3
4. **SSH access** - Jetson not on network

### Files Created/Modified Today

| File | Purpose |
|------|---------|
| `/etc/udev/rules.d/99-nvidia.rules` | Basic NVIDIA USB permissions |
| `/etc/udev/rules.d/99-nvidia-apx-ignore.rules` | Ignore APX for ModemManager/MTP |
| `flash_jan17_morning.log` | First flash attempt |
| `flash_jan17_attempt2.log` | Second attempt |
| `flash_jan17_phase1.log` | Phase 1 flash |
| `flash_jan17_usb_workaround.log` | USB device workaround attempt |
| `flash_jan17_verbose.log` | Verbose logging attempt |
| `flash_jan17_p3509.log` | p3509 board config attempt |
| `flash_jan17_qspi_only.log` | QSPI-only attempt |
| `flash_jan17_after_fixes.log` | After USB fixes |

### Next Steps (REQUIRED)

#### Option 1: Get Better USB Cable (RECOMMENDED)
- Need USB-C cable rated for data transfer (not just charging)
- Should support USB 2.0 High Speed (480 Mbps) minimum
- Try USB 3.0 cable if available

#### Option 2: Try USB-C to USB-C
- If laptop has Thunderbolt/USB-C port
- May provide more stable connection

#### Option 3: Use NVIDIA SDK Manager
- GUI tool sometimes handles USB issues better
- Download from NVIDIA developer site

#### Option 4: Try Powered USB Hub
- Can help with power delivery issues
- Place between laptop and Jetson

#### Option 5: Serial Console (Ultimate Fallback)
- Would allow seeing exactly where initrd fails
- Need USB-to-UART adapter (3.3V TTL)
- Connect to Jetson carrier board UART pins

### Commands Reference

**Check recovery mode:**
```bash
lsusb | grep -i nvidia
# Should show: 0955:7323 NVIDIA Corp. APX
```

**Test ECID (with instance):**
```bash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra
sudo ./bootloader/tegrarcm_v2 --instance 3-6 --chip 0x23 0 --uid
```

**Check what's grabbing USB:**
```bash
sudo fuser -v /dev/bus/usb/003/XXX  # Replace XXX with device number
```

**Full flash command:**
```bash
sudo ./tools/kernel_flash/l4t_initrd_flash.sh \
  --external-device nvme0n1p1 \
  -p "-c ./bootloader/generic/cfg/flash_t234_qspi.xml" \
  -c ./tools/kernel_flash/flash_l4t_t234_nvme.xml \
  --network usb0 \
  --showlogs \
  jetson-orin-nano-devkit external
```

### Research Sources

- [Waiting for target to boot-up Timeout - Piveral](https://nvidia-jetson.piveral.com/jetson-orin-nano/waiting-for-target-to-boot-up-timeout-and-there-is-no-usb0-device-on-host/)
- [Issue with Waiting for target - NVIDIA Forums](https://forums.developer.nvidia.com/t/issue-with-waiting-for-target-to-boot-up-error-while-flashing-jetson-orin-nx/296200)
- [ECID read failed - NVIDIA Forums](https://forums.developer.nvidia.com/t/ecid-read-failed/336939)
- [Unitree Go2 EDU JetPack 6.2.1 Update - TheRoboverse](https://theroboverse.com/unitree-go2-edu-jetpack-6-2-1-update/)
- [OE4T Discussion: Issues with Orin NX 16GB](https://github.com/orgs/OE4T/discussions/1304)

---

*Updated: Jan 17, 2026 ~3:00 PM EST*
*Session duration: ~2 hours*

---

## USB-C to USB-C Cable Test (3:00 PM)

### Result: SAME FAILURE

Switched to USB-C to USB-C cable. Same result - initrd kernel doesn't boot.

**New cable details:**
- USB speed: 480 Mbps (USB 2.0 High Speed) - correct for APX mode
- USB port: 3-1 (different from USB-A port 3-6)

**dmesg errors with new cable:**
```
xhci_hcd: Timeout while waiting for setup device command
usb 3-1: Device not responding to setup address
usb 3-1: device not accepting address XX, error -62  (ETIME)
usb 3-1: device not accepting address XX, error -71  (EPROTO)
```

**Conclusion:**
The issue is NOT the USB cable quality. Both USB-A and USB-C cables show similar behavior:
- Device enumerates as APX
- RCM-boot starts
- Blob transfers
- Device disconnects/reconnects as APX (never transitions to USB gadget)
- Timeout waiting for initrd kernel

### Possible Root Causes

1. **Jetson carrier board USB issue** - The USB-C port on Unitree's custom carrier board may have issues
2. **Initrd kernel incompatibility** - The L4T R36.4.4 initrd kernel may not be compatible with this hardware
3. **Secure boot/fuse constraints** - The device may have fusing that prevents initrd boot
4. **Missing device tree customization** - Unitree's carrier board may need custom DTB

### Final Status

**BLOCKED** - Cannot flash via initrd method. Need one of:
1. Serial console to debug initrd boot failure
2. NVIDIA SDK Manager (GUI tool)
3. Contact Unitree for custom BSP/instructions
4. Try different laptop/computer

*Updated: Jan 17, 2026 ~3:15 PM EST*

---

## Jan 17 Late Afternoon Session (3:30 PM - 4:30 PM EST)

### Third USB Cable Test

Tested a **third different USB cable** to definitively rule out cable issues.

#### Cable Details
- **Type:** Unknown brand USB cable (user described as "different")
- **Connection:** USB port 3-1 (same port as USB-C to USB-C test)
- **Speed detected:** USB 2.0 High Speed (480 Mbps) - normal for APX mode

#### dmesg Output
```
usb 3-1: new high-speed USB device number 99 using xhci_hcd
usb 3-1: New USB device found, idVendor=0955, idProduct=7323, bcdDevice= 4.01
usb 3-1: Product: APX
usb 3-1: Manufacturer: NVIDIA Corp.
```

Note: dmesg shows "high-speed" which is USB 2.0 (480 Mbps). USB 3.0 would show as "SuperSpeed". However, the APX recovery interface only operates at USB 2.0 speed - this is normal.

#### Flash Attempt with New Cable

**Command:**
```bash
sudo ./tools/kernel_flash/l4t_initrd_flash.sh \
  --external-device nvme0n1p1 \
  -p "-c ./bootloader/generic/cfg/flash_t234_qspi.xml" \
  -c ./tools/kernel_flash/flash_l4t_t234_nvme.xml \
  --network usb0 \
  --showlogs \
  jetson-orin-nano-devkit external
```

**Log file:** `flash_jan17_newcable.log`

#### Progress Achieved
1. ✓ RCM communication successful
2. ✓ Board detected: ID 3767, version 303, SKU 0000, revision D.1
3. ✓ RAMCODE: 1, Chip SKU: 00:00:00:D3
4. ✓ system.img built successfully (6.4GB)
5. ✓ esp.img created (64 MiB)
6. ✓ All bootloader components signed
7. ✓ rcmboot_blob generated
8. ✓ RCM-boot started at 3.78 seconds
9. ✗ **"Waiting for target to boot-up..."** - HUNG HERE

#### Result: SAME FAILURE

The flash progressed through all preparation stages:
- Built system.img
- Created tar archives
- Generated signed bootloader blobs
- Successfully initiated RCM-boot

But then hung at **"Waiting for target to boot-up..."** for 2+ minutes before being killed.

#### dmesg During Flash
```
usb 3-1: USB disconnect, device number 101
usb 3-1: new high-speed USB device number 102 using xhci_hcd
usb 3-1: New USB device found, idVendor=0955, idProduct=7323
usb 3-1: Product: APX
usb 3-1: Manufacturer: NVIDIA Corp.
```

The device kept disconnecting and reconnecting **as APX** (0955:7323) instead of transitioning to USB gadget mode. The initrd kernel never boots.

### Definitive Conclusion

**Three different USB cables tested, ALL show the same failure pattern:**

| Cable | USB Port | Result |
|-------|----------|--------|
| USB-A to USB-C | 3-6 | FAILED - Initrd won't boot |
| USB-C to USB-C | 3-1 | FAILED - Initrd won't boot |
| Third cable | 3-1 | FAILED - Initrd won't boot |

**The issue is NOT USB cable quality.**

### Root Cause: L4T R36.4.4 Initrd Incompatibility

The L4T R36.4.4 (JetPack 6.2.1) initrd flash kernel is **incompatible** with Unitree Go2 EDU's custom carrier board.

**Evidence:**
1. RCM communication works perfectly (ECID, blob transfer)
2. All three cables behave identically
3. Device stays in APX mode instead of booting initrd
4. No USB gadget (usb0) ever appears on host
5. This specific failure mode is documented on NVIDIA forums for custom carrier boards

**Likely causes:**
1. Unitree's carrier board requires custom device tree (DTB) for USB gadget mode
2. L4T R36.4.4 initrd doesn't have drivers for Unitree's USB-C controller configuration
3. Possible secure boot or fuse constraints on the device

### What Would Fix This

1. **Serial console access** - To see exactly where the initrd kernel fails
2. **Unitree custom BSP** - They may have a modified L4T that works with their hardware
3. **NVIDIA SDK Manager** - May handle the flash differently
4. **Direct NVMe flash** - Remove NVMe, flash on another system, reinstall
5. **Different computer** - Try flashing from a different host

### Total Flash Attempts Summary (Jan 17)

| Time | Cable | Board Config | Stage Reached | Result |
|------|-------|--------------|---------------|--------|
| Morning | USB-A to USB-C | jetson-orin-nano-devkit | RCM-boot | TIMEOUT |
| Morning | USB-A to USB-C | jetson-orin-nano-devkit | RCM-boot | TIMEOUT |
| Afternoon | USB-A to USB-C | jetson-orin-nano-devkit | RCM-boot | TIMEOUT |
| Afternoon | USB-A to USB-C | p3509-a02-p3767-0000 | RCM-boot | TIMEOUT |
| 3:00 PM | USB-C to USB-C | jetson-orin-nano-devkit | RCM-boot | TIMEOUT |
| 4:00 PM | Third cable | jetson-orin-nano-devkit | RCM-boot | TIMEOUT |

**Total: 6 attempts today, ALL failed at the same point**

### Files Created Today

| File | Purpose |
|------|---------|
| `flash_jan17_morning.log` | First morning attempt |
| `flash_jan17_attempt2.log` | Second attempt |
| `flash_jan17_phase1.log` | Phase 1 flash |
| `flash_jan17_usb_workaround.log` | USB device workaround |
| `flash_jan17_p3509.log` | p3509 board config |
| `flash_jan17_after_fixes.log` | After USB fixes |
| `flash_jan17_usbc_cable.log` | USB-C to USB-C test |
| `flash_jan17_newcable.log` | Third cable test |
| `/etc/udev/rules.d/99-nvidia.rules` | Basic NVIDIA permissions |
| `/etc/udev/rules.d/99-nvidia-apx-ignore.rules` | ModemManager/MTP ignore |

### System Changes Made Today

1. **Stopped services:**
   - ModemManager (disabled)
   - brltty (disabled)
   - udisks2 (stopped)

2. **Installed packages:**
   - binfmt-support
   - device-tree-compiler
   - lbzip2
   - lz4
   - whois
   - xmlstarlet
   - libfdt1

3. **Created udev rules:**
   - `/etc/udev/rules.d/99-nvidia.rules`
   - `/etc/udev/rules.d/99-nvidia-apx-ignore.rules`

4. **Verified settings:**
   - USB autosuspend: -1 (disabled)
   - Firewall (ufw): inactive

### Next Steps (Recommended Priority Order)

1. **Contact Unitree Support**
   - Ask for JetPack 6.x flashing instructions specific to Go2 EDU
   - Request custom BSP if available
   - Ask about serial console access points

2. **Get Serial Console Access**
   - Need USB-to-UART adapter (3.3V TTL, NOT RS232!)
   - Settings: 115200 baud, 8N1
   - Would show exactly where initrd boot fails

3. **Try NVIDIA SDK Manager**
   - Download from developer.nvidia.com
   - May handle USB communication differently
   - Has built-in troubleshooting

4. **Alternative: Direct NVMe Flash**
   - Remove NVMe from robot
   - Install in USB enclosure or another Linux machine
   - Write partitions directly using dd
   - Reinstall NVMe in robot

5. **Try Different Host Computer**
   - Some USB controllers work better than others
   - Try desktop instead of laptop

### Research Links

- [NVIDIA Forums: Waiting for target to boot-up](https://forums.developer.nvidia.com/t/issue-with-waiting-for-target-to-boot-up-error-while-flashing-jetson-orin-nx/296200)
- [Piveral: Initrd flash timeout](https://nvidia-jetson.piveral.com/jetson-orin-nano/waiting-for-target-to-boot-up-timeout-and-there-is-no-usb0-device-on-host/)
- [NVIDIA Forums: ECID read failed](https://forums.developer.nvidia.com/t/ecid-read-failed/336939)
- [TheRoboverse: Go2 JetPack Update](https://theroboverse.com/unitree-go2-edu-jetpack-6-2-1-update/)
- [OE4T: Orin NX issues](https://github.com/orgs/OE4T/discussions/1304)

---

*Final update: Jan 17, 2026 ~4:30 PM EST*
*Status: BLOCKED - L4T R36.4.4 initrd kernel incompatible with Unitree Go2 carrier board*
*Total session time today: ~4 hours*

