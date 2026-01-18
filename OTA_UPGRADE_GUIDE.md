# OTA Upgrade Guide: JetPack 5.x → 6.x via Ethernet

**Good News!** You can upgrade JetPack 5.x to 6.x via apt/OTA without downloading from NVIDIA's site!

## ✅ What's Ready

1. **NVIDIA apt sources configured** - Pointing to JetPack 6.x (R36.3)
2. **GPG keys installed** - Authenticated access to repositories
3. **JetPack 6.0 available** - Version 6.0+b106 is in repositories
4. **Upgrade script ready** - Safe, step-by-step upgrade process

## ⚠️ Important Warnings

- **Major upgrade**: This will attempt Ubuntu 20.04 → 22.04
- **Time required**: 30-60 minutes
- **Reboot required**: System will reboot after upgrade
- **May not fully work**: Major version jumps sometimes require full flash
- **Backup done**: Your data is backed up in `~/go2_update_ubuntu/backups/20260116/`

## 🚀 How to Execute

### Option 1: Automated Script (Recommended)

```bash
cd ~/go2_update_ubuntu
./safe_ota_upgrade.sh
```

The script will:
1. Check current state
2. Verify sources are configured
3. Show what will be upgraded
4. Ask for confirmation
5. Perform the upgrade
6. Reboot Jetson

### Option 2: Manual Steps

If you prefer to run commands manually:

```bash
# 1. SSH to Jetson
ssh unitree@192.168.4.82

# 2. Update package lists
sudo apt update

# 3. Check what will upgrade
apt list --upgradable | grep -E 'nvidia-jetpack|nvidia-l4t'

# 4. Perform upgrade
sudo apt dist-upgrade -y

# 5. Install JetPack 6.x
sudo apt install -y nvidia-jetpack

# 6. Fix any broken packages
sudo apt install --fix-broken -y

# 7. Reboot
sudo reboot
```

## 📋 Current Status

- ✅ NVIDIA sources: Configured (R36.3)
- ✅ GPG keys: Installed
- ✅ JetPack 6.0: Available (6.0+b106)
- ✅ Upgrade script: Ready
- ⏳ Waiting: Your confirmation to proceed

## 🔍 Verification After Upgrade

After Jetson reboots (wait 2-3 minutes):

```bash
# SSH to Jetson
ssh unitree@192.168.4.82

# Check Ubuntu version (should be 22.04)
cat /etc/os-release | grep VERSION

# Check JetPack version (should be R36.x.x)
cat /etc/nv_tegra_release

# Check JetPack package
apt list --installed | grep nvidia-jetpack
```

## 🛠️ If Upgrade Fails

If the upgrade doesn't work or Jetson doesn't boot:

1. **Check connectivity**: `ping 192.168.4.82`
2. **Check SSH**: `ssh unitree@192.168.4.82`
3. **Check logs**: Look at `/var/log/apt/` on Jetson
4. **Rollback**: May need to restore from backup or reflash

## 📝 Next Steps After Upgrade

Once upgrade is successful:

1. **Install ROS2 Humble**:
   ```bash
   ~/go2_update_ubuntu/install_ros2_humble.sh
   ```

2. **Setup RealSense** (script to be created)

3. **Deploy project code** (script to be created)

4. **Run verification tests** (script to be created)

## 📁 Files

- `safe_ota_upgrade.sh` - Main upgrade script
- `setup_ota_upgrade.sh` - Initial setup (already run)
- `OTA_UPGRADE_GUIDE.md` - This file

## ⏱️ Estimated Time

- Upgrade execution: 30-60 minutes
- Reboot: 2-3 minutes
- Verification: 5 minutes
- **Total: ~1 hour**

---

**Ready to proceed?** Run: `~/go2_update_ubuntu/safe_ota_upgrade.sh`

