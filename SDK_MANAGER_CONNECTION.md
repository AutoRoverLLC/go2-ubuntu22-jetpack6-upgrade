# How to Connect SDK Manager to Jetson

## Connection Method: USB-C Cable (NOT Ethernet)

SDK Manager connects to the Jetson via **USB-C cable** when the Jetson is in **recovery mode**.

---

## Step-by-Step Connection Process

### 1. Prepare USB-C Cable
- Use a **USB-C to USB-C** or **USB-C to USB-A** cable
- Must support **data transfer** (not just charging)
- Connect one end to your **laptop**
- Keep other end ready for Jetson

### 2. Put Jetson in Recovery Mode

**On the Go2 EDU robot:**

1. **Shutdown Jetson** (if running):
   ```bash
   # Via SSH (if accessible)
   ssh unitree@192.168.4.82
   sudo shutdown -h now
   ```
   OR simply disconnect power

2. **Locate Recovery Button**:
   - Check Unitree Go2 EDU documentation
   - Usually on the expansion dock
   - May require removing cover
   - Could be a small button or jumper pins

3. **Enter Recovery Mode**:
   - **Disconnect power** from Go2 robot
   - **Hold down the recovery button** (or short recovery pins)
   - **While holding recovery**, reconnect power to Go2
   - **Keep holding for 2-3 seconds** after power is connected
   - **Release the recovery button**
   - Jetson is now in recovery mode

### 3. Connect USB-C Cable
- Connect USB-C cable from **laptop** to **Jetson** (USB-C port on expansion dock)
- Jetson should be detected as USB device

### 4. Verify Connection on Laptop
```bash
# Check if Jetson is detected
lsusb | grep -i nvidia
# Should show: "NVIDIA Corp. APX" or similar
```

### 5. Launch SDK Manager
```bash
sdkmanager
```

### 6. SDK Manager Will:
- Detect the Jetson automatically
- Show "Jetson device detected" or similar
- Allow you to select JetPack version and flash

---

## Connection Diagram

```
Laptop (USB-C port)
    |
    | USB-C Cable
    |
Jetson (USB-C port on expansion dock)
    |
    | (Jetson in Recovery Mode)
```

---

## Troubleshooting

### Jetson Not Detected?

1. **Check USB cable**:
   ```bash
   lsusb
   # Look for NVIDIA device
   ```

2. **Try different USB port** on laptop

3. **Try different USB cable** (must support data)

4. **Verify recovery mode**:
   - Jetson should have no display output
   - No network activity
   - Just USB device visible

5. **Check dmesg**:
   ```bash
   dmesg | tail -20
   # Look for USB device connection messages
   ```

### Recovery Button Not Found?

- Check Unitree Go2 EDU hardware documentation
- May require removing expansion dock cover
- Could be labeled "REC" or "RECOVERY"
- Some models use jumper pins instead of button

---

## Important Notes

- ⚠️ **USB-C required** - Ethernet won't work for flashing
- ⚠️ **Recovery mode required** - Jetson must be in recovery mode
- ⚠️ **Power must be stable** - Don't disconnect during flash
- ⚠️ **Don't interrupt** - Let flash complete (30-60 minutes)

---

## After Connection

Once SDK Manager detects the Jetson:

1. Select **Jetson Orin NX** as target
2. Select **JetPack 6.2.1** (or latest)
3. Select **Ubuntu 22.04**
4. Click **Flash**
5. Wait for completion

---

**Connection = USB-C cable + Recovery Mode**

