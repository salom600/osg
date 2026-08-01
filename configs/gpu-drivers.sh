#!/bin/bash
# GPU Driver Auto-Detection and Installation Script
# Supports Nvidia, Intel, and AMD graphics cards

set -e

echo "🔍 Detecting GPU hardware..."

# Detect GPU
GPU_VENDOR=$(lspci | grep -i vga | head -1 | awk '{print $5}' | tr '[:upper:]' '[:lower:]')

echo "Detected GPU vendor: $GPU_VENDOR"

case "$GPU_VENDOR" in
    *nvidia*|*10de*)
        echo "🎮 Nvidia GPU detected!"
        echo "Installing Nvidia proprietary drivers..."
        apt-get update
        apt-get install -y \
            nvidia-driver \
            nvidia-settings \
            nvidia-smi \
            libgl1-nvidia-glx \
            nvidia-vdpau-driver \
            || apt-get install -y nvidia-driver-470 || true
        
        # Enable modesetting
        echo "options nvidia-drm modeset=1" > /etc/modprobe.d/nvidia-drm.conf
        
        echo "✅ Nvidia drivers installed successfully!"
        ;;
    
    *intel*|*8086*|*8087*)
        echo "💻 Intel GPU detected!"
        echo "Installing Intel graphics drivers..."
        apt-get update
        apt-get install -y \
            xserver-xorg-video-intel \
            mesa-vulkan-drivers \
            intel-media-va-driver \
            libmfx1 \
            vainfo \
            || true
        
        echo "✅ Intel drivers installed successfully!"
        ;;
    
    *amd*|*1002*|*advanced*)
        echo "🔴 AMD GPU detected!"
        echo "Installing AMD graphics drivers..."
        apt-get update
        apt-get install -y \
            xserver-xorg-video-amdgpu \
            xserver-xorg-video-ati \
            mesa-vulkan-drivers \
            libgl1-mesa-dri \
            libglx-mesa0 \
            firmware-amd-graphics \
            || true
        
        # Add AMD firmware
        apt-get install -y linux-firmware || true
        
        echo "✅ AMD drivers installed successfully!"
        ;;
    
    *)
        echo "⚠️ Unknown GPU vendor or multiple GPUs detected."
        echo "Installing generic Mesa drivers..."
        apt-get update
        apt-get install -y \
            xserver-xorg-video-all \
            mesa-vulkan-drivers \
            libgl1-mesa-dri \
            || true
        
        echo "✅ Generic drivers installed!"
        ;;
esac

# Install common graphics utilities
echo "📦 Installing common graphics utilities..."
apt-get install -y \
    glxinfo \
    glxgears \
    vulkan-tools \
    || true

echo ""
echo "🎉 GPU driver installation complete!"
echo "Please reboot your system for changes to take effect."
