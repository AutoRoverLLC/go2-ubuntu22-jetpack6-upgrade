# JetPack 6.2.1 Flash Plan - Night of Jan 16, 2025

## Goal
Flash Unitree Go2 EDU robot's Jetson Orin NX with JetPack 6.2.1 and ensure SSH works on first boot.

## Problem Solved
Previous flashes resulted in SSH port 22 being CLOSED because:
- system.img was only 63MB (just /boot directory)
- Full 6.7GB rootfs with OEM-config bypass was NOT included

## What We Fixed
Manually rebuilt system.img (now 6.4GB) containing the full Ubuntu rootfs with:

| Modification | Path | Purpose |
|-------------|------|---------|
| OEM-config disabled | `/etc/systemd/system/nv-oem-config.service` -> `/dev/null` | Prevents first-boot wizard blocking SSH |
| User created | `unitree:x:1000:1000::/home/unitree:/bin/bash` | Default login user |
| Password set | Shadow file updated | Password: `123` |
| Completion marker | `/var/lib/oem-config/run` | Signals OEM setup complete |
| SSH enabled | `/etc/systemd/system/multi-user.target.wants/ssh.service` | SSH starts on boot |

## Flash Command
```bash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra
sudo ./flash.sh -r jetson-orin-nano-devkit-nvme internal
```

The `-r` flag reuses our manually-built 6.4GB system.img.

## Pre-Flash Checklist
- [ ] Robot powered off completely
- [ ] USB-C cable disconnected
- [ ] Enter recovery mode: Hold recovery button + power on
- [ ] Connect USB-C cable
- [ ] Verify with: `lsusb | grep -i nvidia` (should show 0955:7323)

## Flash Stages
1. **SPI Erase** (~3 min) - Erases QSPI bootloader
2. **Firmware Write** (~5 min) - All A/B partitions to QSPI
3. **System Write** (~2 min) - 6.4GB system.img to NVMe APP partition
4. **Coldboot** - Automatic reboot

## Post-Flash Verification
1. Wait for robot to boot (~2 min)
2. Check network: `ping 192.168.123.18`
3. Test SSH: `ssh unitree@192.168.123.18` (password: `123`)

## Files Location
- Linux_for_Tegra: `~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/`
- system.img: `~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/bootloader/system.img` (6.4GB)
- system.img.raw: `~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/bootloader/system.img.raw` (55GB)
- rootfs: `~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/rootfs/`

## Status
- [x] OEM bypass applied to rootfs
- [x] system.img rebuilt with full rootfs (6.4GB)
- [x] Verified OEM bypass is in system.img
- [x] Flash completed successfully (Jan 17, 01:32 AM) - 12 minutes
- [ ] **SSH NOT WORKING** - Port 22 closed on 192.168.123.161

## Current Issue (Jan 17, 01:45 AM)
Flash completed but SSH is not accessible:
- 192.168.123.18 - No response (expected Jetson IP)
- 192.168.123.161 - Jetson is HERE but SSH port 22 is CLOSED
- Unitree services running on .161 (ports 80, 8551, 9991, 10001)

**OEM bypass is in the image but SSH still doesn't start.** Possible causes:
1. First-boot process blocking SSH despite masked nv-oem-config
2. Different service or boot stage blocking
3. May need serial console to diagnose

## Next Steps to Get SSH Working

### PLAN: Initrd Flash Method (Jan 17, ~01:50 AM)

**Why Initrd Flash:**
- Standard flash.sh may not properly handle first-boot SSH setup
- Initrd method is reported to work better for preserving SSH access
- Used successfully by The RoboVerse community for Go2 EDU

**Pre-Flight:**
1. Power cycle robot completely (disconnect power, wait 60s)
2. Re-enter recovery mode
3. Connect USB-C
4. Verify: `lsusb | grep -i nvidia` (should show 0955:7323)

**Initrd Flash Command:**
```bash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra

# Ensure OEM bypass is still in rootfs
ls -la rootfs/etc/systemd/system/nv-oem-config.service
grep "^unitree:" rootfs/etc/passwd

# Run initrd flash
sudo ./tools/kernel_flash/l4t_initrd_flash.sh \
  --external-device nvme0n1p1 \
  -c ./tools/kernel_flash/flash_l4t_t234_nvme.xml \
  --showlogs \
  jetson-orin-nano-devkit-nvme internal
```

**Post-Flash:**
1. Wait 2-3 minutes for boot
2. Check: `nmap -p 22 192.168.123.18 192.168.123.161`
3. SSH: `ssh unitree@192.168.123.18` (password: 123)

**Fallback Options:**
1. Serial Console - Connect USB-to-serial to UART pins, 115200 baud
2. HDMI Monitor - See if GUI login or error message

## How to Rebuild system.img (If Needed)

If system.img gets corrupted or you need to rebuild it:

```bash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/bootloader

# 1. Remove old images
sudo rm -f system.img system.img.raw

# 2. Create 55GB raw image
sudo truncate --size=55G system.img.raw

# 3. Set up loop device and format
LOOP=$(sudo losetup --show -f system.img.raw)
sudo mkfs.ext4 $LOOP

# 4. Mount and copy rootfs
sudo mkdir -p mnt
sudo mount $LOOP mnt
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra
sudo bash -c 'cd rootfs && tar --xattrs --xattrs-include=* -cpf - . | (cd ../bootloader/mnt && tar --xattrs --xattrs-include=* -xpf -)'

# 5. Sync, unmount, detach
sudo sync && sudo sync
sudo umount bootloader/mnt
sudo losetup -d $LOOP

# 6. Convert to sparse image
cd bootloader
sudo ./mksparse --fillpattern=0 system.img.raw system.img

# 7. Verify size (should be ~6.4GB)
ls -lh system.img
```

## How to Re-apply OEM Bypass to rootfs (If Needed)

```bash
cd ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra

# 1. Create user with l4t tool
sudo ./tools/l4t_create_default_user.sh -u unitree -p 123 -a --accept-license

# 2. Mask OEM-config service
sudo ln -sf /dev/null rootfs/etc/systemd/system/nv-oem-config.service

# 3. Create completion marker
sudo mkdir -p rootfs/var/lib/oem-config
sudo touch rootfs/var/lib/oem-config/run

# 4. Verify SSH is enabled
ls -la rootfs/etc/systemd/system/multi-user.target.wants/ssh.service
```

## Troubleshooting

### USB Communication Errors
If flash fails with "probing target board failed" or USB timeout:
1. Unplug USB-C cable
2. Power off robot completely (hold power 5+ seconds)
3. Wait 10 seconds
4. Re-enter recovery mode
5. Reconnect USB-C
6. Retry flash

### Verify Recovery Mode
```bash
lsusb | grep -i nvidia
# Should show: 0955:7323 NVIDIA Corp. APX
```

### Verify system.img Contains OEM Bypass
```bash
sudo mkdir -p /tmp/verify_img
sudo mount -o loop,ro ~/go2_update_ubuntu/jetpack_download/Linux_for_Tegra/bootloader/system.img.raw /tmp/verify_img
ls -la /tmp/verify_img/etc/systemd/system/nv-oem-config.service  # Should -> /dev/null
grep "^unitree:" /tmp/verify_img/etc/passwd  # Should show unitree user
sudo umount /tmp/verify_img
```

## Notes
- Flash failed multiple times due to USB communication timeout
- Robot needs hard power cycle to reset USB controller before retry
- The GPT initialization error at [179.0775] was a USB glitch, not a permanent issue
- Put robot on stand during flash to prevent unexpected movement on boot
