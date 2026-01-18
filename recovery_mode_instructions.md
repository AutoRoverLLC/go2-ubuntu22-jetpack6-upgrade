# Recovery Mode Instructions for Jetson Orin NX on Go2 EDU

## Physical Steps Required

⚠️ **This step requires physical access to the Go2 EDU robot.**

## Method 1: Standard Recovery Mode (Most Common)

1. **Shutdown the Jetson**
   ```bash
   # Via SSH (if still accessible)
   ssh unitree@192.168.4.82
   sudo shutdown -h now
   ```
   OR simply disconnect power

2. **Locate Recovery Button**
   - On Jetson Orin NX modules, the recovery button is typically:
     - A small button near the USB-C port
     - Or a jumper that needs to be shorted
     - Check Unitree Go2 EDU documentation for exact location
   - May require removing expansion dock cover

3. **Enter Recovery Mode**
   - **Disconnect power** from Go2 robot
   - **Hold down the recovery button** (or short the recovery jumper)
   - **While holding recovery**, reconnect power to Go2
   - **Keep holding for 2-3 seconds** after power is connected
   - **Release the recovery button**
   - Jetson should now be in recovery mode

4. **Verify Recovery Mode**
   - On your host laptop, run:
     ```bash
     lsusb | grep -i nvidia
     ```
   - Should show: `NVIDIA Corp. APX` or similar
   - If not detected, try different USB port or cable

## Method 2: Alternative Recovery (If Standard Method Fails)

Some Jetson modules require:
- Shorting specific pins on the board
- Using a recovery cable
- Accessing via serial console

Refer to:
- Unitree Go2 EDU hardware documentation
- NVIDIA Jetson Orin NX Developer Kit documentation

## Verification

Once in recovery mode:

```bash
# On host laptop
lsusb | grep -i nvidia
# Expected output: Bus XXX Device XXX: ID 0955:XXXX NVIDIA Corp. APX

# Check if device is ready for flashing
ls -la /dev/ttyACM* 2>/dev/null || echo "Device may be in recovery mode"
```

## Troubleshooting

### Jetson Not Detected
- Try different USB-C cable (must support data, not just power)
- Try different USB port on laptop
- Check if laptop recognizes USB device: `dmesg | tail -20`
- Ensure recovery button was held correctly

### Device Shows But Flash Fails
- Ensure host machine is Ubuntu 22.04 or 24.04
- Check USB connection is stable
- Try different USB port
- Verify JetPack image is correct for Orin NX

### Recovery Button Not Found
- Check Unitree Go2 EDU expansion dock documentation
- May require removing cover to access
- Contact Unitree support for exact location

## After Recovery Mode

Once Jetson is in recovery mode and detected:
1. Proceed with flash script
2. Do NOT disconnect USB or power during flash
3. Flash will take 30-60 minutes
4. Jetson will reboot automatically when done

## Safety Notes

- ⚠️ Do NOT interrupt power during recovery mode entry
- ⚠️ Do NOT disconnect USB during flash process
- ⚠️ Ensure stable power supply
- ⚠️ Keep recovery button accessible in case of issues

---

**Next Step**: Once Jetson is in recovery mode and detected, proceed with flash script.

