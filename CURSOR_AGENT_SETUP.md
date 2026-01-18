# Cursor Agent Setup for Jetson Upgrade - Complete ✅

## What Was Created

### Cursor Rules Directory
All rules are in: `/home/autorover/go2_data_collection/.cursor/rules/`

**Files Created:**
1. ✅ `safety-first.md` (65 lines) - Core safety principles
2. ✅ `upgrade-workflow.md` (93 lines) - Step-by-step execution protocol
3. ✅ `terminal-behavior.md` (96 lines) - Command execution discipline
4. ✅ `yolo-exceptions.md` (113 lines) - Auto-run whitelist
5. ✅ `README.md` (64 lines) - Overview and usage
6. ✅ `QUICK_START.md` - Quick start guide for Agent mode

**Total:** 431 lines of rules to guide Agent execution

## How It Works

### Rule System
- Cursor Agent automatically reads `.cursor/rules/*.md` files
- Rules are applied when Agent mode is active
- Agent follows safety-first principles
- Agent asks for confirmation on risky operations
- Agent verifies each step before proceeding

### Safety Features
- ✅ Never runs destructive commands without confirmation
- ✅ Shows exact commands before execution
- ✅ Verifies each step with checks
- ✅ Stops on errors and asks for guidance
- ✅ Maintains state across steps
- ✅ Provides rollback instructions

## Quick Start

### 1. Open Cursor Agent Mode
```
⌘+I (Mac) or Ctrl+I (Linux/Windows)
Make sure Agent mode toggle is ON (bottom-left)
```

### 2. Use This Prompt
```
Follow project rules strictly.
I want to execute the JetPack/Ubuntu upgrade plan for the Go2 robot.
Read ~/go2_update_ubuntu/UPGRADE_PLAN.md.
Start with phase 1 (Pre-Upgrade Assessment), show commands, run them via SSH when approved, verify outputs, and only proceed when checks pass.
Be extremely careful — ask before any risky action.
Current Jetson: unitree@192.168.4.82 (password: 123)
```

### 3. Guide the Agent
- **"yes"** or **"continue"** - Proceed
- **"next phase"** - Move forward
- **"fix that error"** - Address issues
- **"verify again"** - Re-check
- **"stop"** - Pause

### 4. Optional: Enable YOLO Mode
For auto-running safe commands:
```
Enable yolo for this session. Proceed with safe operations automatically, but still ask for high-risk operations like flashing, shutdown, or network changes.
```

## What Agent Will Do

The Agent will execute the upgrade plan in phases:

1. ✅ **Pre-Upgrade Assessment** (Already done)
2. ✅ **Backup** (Already done - saved to `~/go2_update_ubuntu/backups/20260116/`)
3. ⏳ **Download JetPack 6.x** (Next step)
4. ⏳ **Flash Preparation** (Recovery mode instructions)
5. ⏳ **Flash Execution** (Requires physical confirmation)
6. ⏳ **Post-Flash Setup** (Network, SSH, updates)
7. ⏳ **ROS2 Humble Installation** (Packages, config)
8. ⏳ **RealSense Setup** (Camera configuration)
9. ⏳ **Project Deployment** (Code, dependencies)
10. ⏳ **Verification** (Full testing)

## Current Status

### Completed ✅
- Pre-flight assessment
- Comprehensive backups
- Cursor rules setup

### Ready For ⏳
- JetPack 6.x download
- Flash execution
- Post-upgrade setup

## File Locations

### Upgrade Plan
- Main plan: `~/go2_update_ubuntu/UPGRADE_PLAN.md`
- Quick reference: `~/go2_update_ubuntu/QUICK_REFERENCE.md`
- Pre-flight checklist: `~/go2_update_ubuntu/PRE_FLIGHT_CHECKLIST.md`

### Cursor Rules
- All rules: `~/go2_data_collection/.cursor/rules/`
- Quick start: `~/go2_data_collection/.cursor/rules/QUICK_START.md`

### Backups
- Backup location: `~/go2_update_ubuntu/backups/20260116/`
- Contains: bashrc, packages list, system info, ROS2 workspace, camera server

## Key Features

### Safety First
- Agent asks before risky operations
- Shows commands before execution
- Verifies after each step
- Stops on errors

### Verification Loop
- Execute command
- Capture output
- Run verification
- Compare to expected
- Fix if needed
- Proceed when verified

### State Tracking
- Remembers current phase
- Tracks last successful step
- Notes problems
- Suggests next actions

## Next Steps

1. **Start Cursor Agent mode**
2. **Use the prompt above**
3. **Let Agent guide you through upgrade**
4. **Confirm each risky operation**
5. **Verify each step**

The Agent is now ready to execute the upgrade plan safely and systematically! 🚀

---

**Created:** 2026-01-16  
**Status:** Ready for execution  
**Rules Version:** 1.0

