# January 17, 2026 - Evening Notes

## CRITICAL INCIDENT: Robot Dropped/Fell During Flash Attempts

**Time:** ~20:45 (evening session)
**Status:** FLASH FAILED - ROBOT FELL - UNACCEPTABLE

---

## Summary

Multiple flash attempts failed with consistent USB write timeout errors. The robot fell/dropped during the troubleshooting process. This is a critical safety issue that must be addressed before further flash attempts.

---

## Session Timeline

### Initial State
- Jetson in recovery mode (APX device detected: VID 0955, PID 7323)
- Device on USB Bus 003, Port 1, running at 480Mbps (USB 2.0 High-Speed)
- L4T R36.4.4 (JetPack 6.2.1) prepared for flash
- User `unitree` with password `123` pre-configured via `l4t_create_default_user.sh`
- NetworkManager static IP config (192.168.123.18) in place

### USB Power Management Adjustments
1. Disabled USB autosuspend for Jetson device:
   - Set `/sys/bus/usb/devices/3-1/power/control` to "on"
   - Set `/sys/bus/usb/devices/3-1/power/autosuspend_delay_ms` to "-1"
   - Verified runtime_status showed "active"

2. Disabled autosuspend on all USB devices globally

### Flash Attempts

#### Attempt 1: Standard flash (no USB instance)
```bash
sudo ./flash.sh jetson-orin-nano-devkit-nvme nvme0n1p1
```
**Result:** FAILED - "ECID is empty, probing target board failed"

#### Attempt 2: With USB instance flag
```bash
sudo ./flash.sh --usb-instance 3-1 jetson-orin-nano-devkit-nvme nvme0n1p1
```
**Result:** ECID detected successfully: `0x80012344705DF2DF8400000012008080`
- BR_CID retrieved successfully
- FAILED at "Sending bct_br" with USB write timeout
- Error: `ERROR: might be timeout in USB write. Error: Return value 3`

#### Attempt 3: After USB device unbind/rebind
```bash
echo '3-1' | sudo tee /sys/bus/usb/drivers/usb/unbind
sleep 2
echo '3-1' | sudo tee /sys/bus/usb/drivers/usb/bind
sudo ./flash.sh --usb-instance 3-1 jetson-orin-nano-devkit-nvme nvme0n1p1
```
**Result:** FAILED - Same USB write timeout at "Sending bct_br"

#### Attempt 4: After USB reset
```bash
sudo usbreset 0955:7323
sudo ./flash.sh --usb-instance 3-1 jetson-orin-nano-devkit-nvme nvme0n1p1
```
**Result:** FAILED - Same USB write timeout at "Sending bct_br"

#### Multiple retry attempts
- All failed at the exact same point: "Sending bct_br"
- ECID and BR_CID always retrieved successfully
- Data transfer fails ~30ms into the write operation

#### Attempt 5: Different USB port (3-6)
- Moved cable to different physical USB-C port
- Device appeared on port 3-6 instead of 3-1
```bash
sudo ./flash.sh --usb-instance 3-6 jetson-orin-nano-devkit-nvme nvme0n1p1
```
**Result:** FAILED - Same USB write timeout at "Sending bct_br"

#### Attempt 6: USB-A to USB-C cable
- Tried USB-A to USB-C cable instead of USB-C to USB-C
**Result:** FAILED - Same USB write timeout

#### Attempt 7: USB-C to USB-C on different port (3-3)
- Back to USB-C to USB-C cable on yet another port
- Device appeared on port 3-3
```bash
sudo ./flash.sh --usb-instance 3-3 jetson-orin-nano-devkit-nvme nvme0n1p1
```
**Result:** FAILED - Same USB write timeout at "Sending bct_br"

#### Key Observation
- ALL USB-C ports on this laptop route to Bus 003 (same xHCI controller)
- Changing ports/cables doesn't help because they all use the same controller
- Need to try USB-A port (different controller) or different machine

---

## Technical Analysis

### What Works
- Device detection (lsusb shows NVIDIA Corp. APX)
- ECID retrieval (0x80012344705DF2DF8400000012008080)
- BR_CID retrieval
- All flash preparation steps (image signing, BCT generation, etc.)
- `--usb-instance 3-1` flag enables ECID detection

### What Fails
- USB bulk data transfer at "Sending bct_br" stage
- Consistent timeout error: `ERROR: might be timeout in USB write. Error: Return value 3`
- Failure occurs ~30ms after starting data transfer

### USB Hardware Info
- Laptop: Intel Meteor Lake-P with Thunderbolt 4
- USB Controllers:
  - Intel Meteor Lake-P Thunderbolt 4 USB Controller
  - Intel Thunderbolt 80/120G (Barlow Ridge Host 80G 2023)
- Jetson connected to Bus 003 (xHCI, 480Mbps USB 2.0)
- Multiple USB-C/Thunderbolt ports available (port0, port1, port2)

### Kernel Messages (dmesg)
- Multiple "reset high-speed USB device number X using xhci_hcd" messages
- Device detected and enumerated correctly
- No explicit error messages, just resets during flash attempts

---

## Methods Attempted to Fix USB Issue

1. **USB Power Management**
   - Disabled autosuspend (control=on, autosuspend_delay=-1)
   - Set all USB devices to power "on"
   - Verified device runtime_status is "active"

2. **USB Device Reset**
   - Used `usbreset 0955:7323`
   - Unbind/rebind via sysfs

3. **Service Management**
   - Previously stopped ModemManager, brltty, udisks2 (from morning session)

4. **Flash Command Variations**
   - Standard flash.sh
   - With `--usb-instance 3-1` flag (required for ECID detection)
   - With `--no-flash` for testing (works fine)

5. **Multiple Retry Loops**
   - Automated retry with USB reset between attempts
   - All attempts fail at same point

---

## What Was NOT Tried (Potential Next Steps)

1. **Different USB cable** - Most likely fix based on morning notes
2. **Different USB port** - Try Thunderbolt/USB-C ports
3. **USB-A to USB-C cable** instead of USB-C to USB-C
4. **Complete power cycle** - Disconnect robot battery for 30+ seconds
5. **VM-based SDK Manager flash** - Different USB stack might behave differently
6. **USB hub** - Sometimes helps with signal integrity

---

## CRITICAL SAFETY ISSUE

### Robot Fell/Dropped
- The robot fell during flash troubleshooting
- This is UNACCEPTABLE and dangerous
- Robot must be secured/supported during any flash operations

### Safety Recommendations for Future Flash Attempts
1. **SECURE THE ROBOT** - Place on stable surface, use supports if needed
2. **Disconnect battery** before putting in recovery mode if possible
3. **Support the robot body** - Do not let it stand unsupported
4. **Clear the area** - Remove obstacles that could be damaged
5. **Have someone assist** - One person handles robot, one handles laptop

---

## Previous Session Reference

See `jan_17_morning_notes.md` for earlier flash attempts where:
- One flash DID succeed at 02:24 AM
- USB cable/port instability was identified as root cause
- `--instance` flag with tegrarcm_v2 helped with ECID detection

---

## Files Modified/Created This Session

- `/sys/bus/usb/devices/3-1/power/control` - Set to "on"
- `/sys/bus/usb/devices/3-1/power/autosuspend_delay_ms` - Set to "-1"
- `/tmp/flash_output.txt` - Flash attempt logs

## Files Previously Configured (Still in Place)

- `rootfs/etc/NetworkManager/system-connections/ethernet-static.nmconnection` - Static IP 192.168.123.18
- `rootfs/etc/netplan/01-ethernet.yaml` - NetworkManager renderer
- User `unitree` created with `l4t_create_default_user.sh`

---

## Next Session TODO

1. [ ] SECURE ROBOT PROPERLY before any flash attempts
2. [ ] Try different USB cable (USB-A to USB-C preferred)
3. [ ] Try different USB port (Thunderbolt/USB-C)
4. [ ] Complete power cycle of robot (battery disconnect 30+ sec)
5. [ ] Consider VM-based SDK Manager approach
6. [ ] If all else fails, try on different host machine

---

## Online Research - Key Solutions Found

Searched NVIDIA forums, GitHub issues, and official documentation for "Jetson Orin flash USB timeout Sending bct_br ERROR".

### Sources Consulted
1. [NVIDIA Forums - Sending bct_br timeout](https://forums.developer.nvidia.com/t/sending-bct-br-0-0620-error-might-be-timeout-in-usb-write/302770)
2. [NVIDIA Forums - AGX Orin reflash timeout](https://forums.developer.nvidia.com/t/jetson-agx-orin-reflash-r35-6-0-error-might-be-timeout-in-usb-write/328965)
3. [Balena Jetson Flash Issue #110](https://github.com/balena-os/jetson-flash/issues/110) - **CONFIRMED FIX**
4. [NVIDIA IGX Orin Troubleshooting Guide](https://docs.nvidia.com/igx-orin/user-guide/latest/troubleshooting.html)
5. [Seeed Studio Forum - reComputer J4012 timeout](https://forum.seeedstudio.com/t/flash-recomputer-j4012-might-be-timeout-in-usb-write/270954)

### KEY SOLUTION #1: Enter Recovery Mode from POWERED OFF State (CONFIRMED FIX)
From Balena GitHub Issue #110 - this was the **confirmed working solution**:

> "Entering recovery mode from a powered off state made the difference and fixes the issue."

**Correct Procedure:**
1. **Power OFF the Jetson completely** (disconnect battery)
2. Wait 10+ seconds
3. Keep the Force Recovery button pressed
4. Connect power (plug in battery) while holding recovery button
5. Press the power button briefly
6. Release both buttons
7. Connect USB cable to host
8. Then attempt flash

**This is different from** entering recovery mode while the device is already powered on.

### KEY SOLUTION #2: Disable USB Autosuspend Globally
From NVIDIA official troubleshooting:
```bash
sudo bash -c 'echo -1 > /sys/module/usbcore/parameters/autosuspend'
```
Then **power cycle the device** (critical - error doesn't clear without power cycle).

**Applied:** YES - Set autosuspend to -1

### KEY SOLUTION #3: Enable IPv6
From NVIDIA forums - IPv6 must be enabled on host:
```bash
sudo sysctl -w net.ipv6.conf.all.disable_ipv6=0
```

**Applied:** YES - IPv6 enabled (disable_ipv6 = 0)

### KEY SOLUTION #4: Power Cycle Between Attempts
From NVIDIA documentation:
> "This error does not clear until you power cycle the device, so don't skip that step."

**Issue:** We were retrying without full power cycles. Each attempt should be preceded by complete power off.

### Other Suggestions (Not Yet Tried)
- Try Ubuntu 20.04 host instead of 24.04 (compatibility issues reported)
- Run `sudo bash ./bootloader/flashcmd.txt` directly instead of flash.sh
- Use a USB hub (sometimes helps with signal integrity)
- Try different host machine entirely

### Root Cause Analysis
The consistent failure at "Sending bct_br" (~30ms into data transfer) suggests:
1. **Recovery mode state issue** - Device not cleanly in RCM mode
2. **USB controller compatibility** - Intel Meteor Lake-P Thunderbolt 4 controller may have issues
3. **Power state** - Device needs complete power cycle, not just USB reconnect

### What We Applied Tonight
```bash
# Disabled global USB autosuspend
sudo bash -c 'echo -1 > /sys/module/usbcore/parameters/autosuspend'

# Enabled IPv6
sudo sysctl -w net.ipv6.conf.all.disable_ipv6=0
```

### Next Step: Proper Recovery Mode Entry
Must try the **powered-off recovery mode entry** procedure:
1. Disconnect robot battery completely
2. Wait 10+ seconds
3. Hold recovery button
4. Connect battery while holding button
5. Press power button
6. Release buttons
7. Connect USB
8. Flash

---

---

## FLASH SUCCESS (x2) - But Network Still Not Working

### Flash #1: ~22:40 - SUCCESS
After applying the **powered-off recovery mode entry** procedure:
1. Disconnected battery completely
2. Held recovery button
3. Connected battery while holding
4. Released after power button press
5. Connected USB

```
*** The target generic has been flashed successfully. ***
```

**Result:** Flash completed successfully in ~8 minutes. However, Jetson not reachable at 192.168.123.18.

Network scan found other devices on robot network (.20, .161) but NOT the Jetson at .18. NetworkManager config didn't apply.

### Flash #2: ~23:05 - SUCCESS
Added systemd-networkd config as alternative to NetworkManager:
```
/etc/systemd/network/10-ethernet.network:
[Match]
Type=ether

[Network]
Address=192.168.123.18/24
Gateway=192.168.123.1
DNS=8.8.8.8
```

Enabled systemd-networkd.service.

Flash completed successfully again:
```
*** The target generic has been flashed successfully. ***
```

**Result:** Still not reachable at 192.168.123.18 after 60+ seconds of waiting.

### Additional Fix Attempted: rc.local fallback
Created `/etc/rc.local` script to configure network at boot:
```bash
#!/bin/bash
sleep 5
for iface in $(ls /sys/class/net/ | grep -v lo); do
    ip addr add 192.168.123.18/24 dev $iface 2>/dev/null
    ip link set $iface up
done
```
Enabled rc-local.service - **NOT YET FLASHED** with this change.

---

## Key Discovery: Powered-Off Recovery Mode Entry WORKS

The **confirmed fix** from online research worked:
- Entering recovery mode from a **completely powered-off state** (battery disconnected) allows flash to succeed
- Previous failures were due to entering recovery mode while device was still partially powered

This solved the "ERROR: might be timeout in USB write" at "Sending bct_br" stage.

---

## Current Problem: Network Config Not Applying

After two successful flashes, the Jetson boots but is NOT reachable at 192.168.123.18.

**Configs tried:**
1. NetworkManager keyfile connection - didn't work
2. systemd-networkd .network file - didn't work
3. rc.local fallback script - not yet tested (needs reflash)

**Possible causes:**
1. First-boot OEM config might be blocking network
2. Interface name mismatch
3. Network services not starting properly
4. Jetson ethernet might be on different physical connection than expected

**Network environment:**
- Host laptop connected to robot via USB-Ethernet adapter (enx00e04c6808ba)
- Host IP: 192.168.123.99/24
- Other robot devices visible: 192.168.123.20, 192.168.123.161
- Jetson expected at: 192.168.123.18 - NOT RESPONDING

---

## Files in rootfs (Current State)

```
/etc/NetworkManager/system-connections/ethernet-static.nmconnection (600 perms)
/etc/systemd/network/10-ethernet.network
/etc/rc.local (executable)
/etc/netplan/01-ethernet.yaml (renderer: NetworkManager)
```

User `unitree` with password `123` configured via l4t_create_default_user.sh.

---

## Next Steps

1. [ ] Reflash with rc.local fallback (already in rootfs)
2. [ ] Or try serial console access if available
3. [ ] Or check if Jetson needs display for first-boot OEM setup
4. [ ] Consider different network approach (DHCP instead of static?)

---

**Last Updated:** 2026-01-17 ~23:20
**Session Status:** 2x successful flashes, network config not working, needs debugging
