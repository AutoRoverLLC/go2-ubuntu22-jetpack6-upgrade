#!/bin/bash
# Install ROS2 Humble on Jetson Orin NX
# Run this after post-flash setup

set -e

JETSON_IP="${JETSON_IP:-192.168.4.82}"
JETSON_USER="${JETSON_USER:-unitree}"
JETSON_PASS="${JETSON_PASS:-123}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/ros2_install.log"

echo "=== ROS2 Humble Installation ===" | tee -a "$LOG_FILE"
date | tee -a "$LOG_FILE"
echo "Target: $JETSON_USER@$JETSON_IP" | tee -a "$LOG_FILE"
echo ""

# Function to run SSH command
ssh_cmd() {
    sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no \
        "$JETSON_USER@$JETSON_IP" "$@"
}

# Verify connectivity
echo "1. Verifying connectivity..."
if ! ping -c 2 -W 2 "$JETSON_IP" > /dev/null 2>&1; then
    echo "   ❌ ERROR: Cannot reach Jetson at $JETSON_IP"
    exit 1
fi
echo "   ✅ Jetson reachable"

# Set locale
echo ""
echo "2. Setting locale..."
ssh_cmd "sudo apt update && sudo apt install -y locales" | tee -a "$LOG_FILE"
ssh_cmd "sudo locale-gen en_US en_US.UTF-8" | tee -a "$LOG_FILE"
ssh_cmd "sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8" | tee -a "$LOG_FILE"
ssh_cmd "export LANG=en_US.UTF-8" | tee -a "$LOG_FILE"
echo "   ✅ Locale configured"

# Setup sources
echo ""
echo "3. Setting up ROS2 sources..."
ssh_cmd "sudo apt install -y software-properties-common" | tee -a "$LOG_FILE"
ssh_cmd "sudo add-apt-repository universe" | tee -a "$LOG_FILE"
ssh_cmd "sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg" | tee -a "$LOG_FILE"
ssh_cmd 'echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) main" | sudo tee /etc/apt/sources.list.d/ros2.list > /dev/null' | tee -a "$LOG_FILE"
echo "   ✅ Sources configured"

# Install ROS2 Humble
echo ""
echo "4. Installing ROS2 Humble (this may take 10-15 minutes)..."
ssh_cmd "sudo apt update" | tee -a "$LOG_FILE"
ssh_cmd "sudo apt install -y ros-humble-ros-base" | tee -a "$LOG_FILE"
ssh_cmd "sudo apt install -y ros-dev-tools" | tee -a "$LOG_FILE"
echo "   ✅ ROS2 Humble base installed"

# Install required packages
echo ""
echo "5. Installing required ROS2 packages..."
ssh_cmd "sudo apt install -y \
  ros-humble-navigation2 \
  ros-humble-nav2-bringup \
  ros-humble-slam-toolbox \
  ros-humble-realsense2-camera \
  ros-humble-realsense2-camera-msgs \
  ros-humble-realsense2-description \
  ros-humble-depthimage-to-laserscan \
  ros-humble-rtabmap-ros \
  ros-humble-rmw-cyclonedds-cpp \
  ros-humble-tf2-tools \
  ros-humble-rviz2" | tee -a "$LOG_FILE"
echo "   ✅ Required packages installed"

# Configure environment
echo ""
echo "6. Configuring environment..."
ssh_cmd 'echo "" >> ~/.bashrc'
ssh_cmd 'echo "# ROS2 Humble" >> ~/.bashrc'
ssh_cmd 'echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc'
ssh_cmd 'echo "export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp" >> ~/.bashrc'
ssh_cmd 'echo "export CYCLONEDDS_URI=file://\$HOME/cyclonedds/cyclonedds.xml" >> ~/.bashrc'
echo "   ✅ Environment configured"

# Create CycloneDDS config
echo ""
echo "7. Creating CycloneDDS configuration..."
ssh_cmd 'cat > ~/cyclonedds/cyclonedds.xml << "EOF"
<?xml version="1.0" encoding="UTF-8" ?>
<CycloneDDS xmlns="https://cdds.io/config" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="https://cdds.io/config https://raw.githubusercontent.com/eclipse-cyclonedds/cyclonedds/master/etc/cyclonedds.xsd">
    <Domain>
        <General>
            <NetworkInterfaceAddress>auto</NetworkInterfaceAddress>
            <AllowMulticast>default</AllowMulticast>
        </General>
    </Domain>
</CycloneDDS>
EOF' | tee -a "$LOG_FILE"
echo "   ✅ CycloneDDS config created"

# Verify installation
echo ""
echo "8. Verifying installation..."
ROS2_VERSION=$(ssh_cmd "source /opt/ros/humble/setup.bash && ros2 --version" 2>&1 | grep "ros2" | head -1)
echo "   ROS2 version: $ROS2_VERSION"

PACKAGE_COUNT=$(ssh_cmd "source /opt/ros/humble/setup.bash && ros2 pkg list | wc -l" 2>&1 | tail -1)
echo "   Installed packages: $PACKAGE_COUNT"

# Test ROS2
echo ""
echo "9. Testing ROS2..."
ssh_cmd "source /opt/ros/humble/setup.bash && export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp && ros2 daemon stop && ros2 daemon start && ros2 topic list" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "   ✅ ROS2 daemon working"
else
    echo "   ⚠️  WARNING: ROS2 daemon test had issues (may be normal on first run)"
fi

# Summary
echo ""
echo "=== ROS2 Humble Installation Complete ===" | tee -a "$LOG_FILE"
echo "ROS2 Version: $ROS2_VERSION" | tee -a "$LOG_FILE"
echo "Packages: $PACKAGE_COUNT" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"
echo "Next steps:" | tee -a "$LOG_FILE"
echo "  1. Setup RealSense (run: setup_realsense.sh)" | tee -a "$LOG_FILE"
echo "  2. Deploy project code (run: deploy_project.sh)" | tee -a "$LOG_FILE"

echo ""
echo "✅ ROS2 Humble installation complete!"

