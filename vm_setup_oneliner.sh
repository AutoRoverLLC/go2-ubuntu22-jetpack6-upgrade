#!/bin/bash
# One-liner to set up SDK Manager in VM
# Copy this ENTIRE line and paste it into the VM terminal

sudo apt update && sudo apt install -y wget openssh-server && sudo systemctl enable ssh && sudo systemctl start ssh && cd ~ && wget https://developer.nvidia.com/downloads/sdkmanager_2.3.0-12199_amd64.deb -O sdkmanager.deb && sudo apt install -y ./sdkmanager.deb && echo "✓ Setup complete! SDK Manager installed. IP: $(hostname -I)" && sdkmanager
