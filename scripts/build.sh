#!/bin/bash
# SleekOS Build Script
# This script automates the ISO building process locally

set -e

# Configuration
BUILD_DIR="${BUILD_DIR:-/tmp/sleekos-build}"
ISO_OUTPUT="${ISO_OUTPUT:-./sleekos.iso}"
BASE_URL="${BASE_URL:-http://deb.debian.org/debian}"
ARCH="${ARCH:-amd64}"
VERSION="${VERSION:-stable}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check if running as root
check_root() {
    if [ "$EUID" -ne 0 ]; then
        log_error "Please run as root (sudo)"
        exit 1
    fi
}

# Install dependencies
install_deps() {
    log_info "Installing required packages..."
    apt-get update
    apt-get install -y \
        debootstrap \
        genisoimage \
        xorriso \
        isolinux \
        syslinux-efi \
        grub-pc-bin \
        grub-efi-amd64-bin \
        mtools \
        squashfs-tools \
        rsync \
        wget \
        curl \
        jq || {
        log_error "Failed to install dependencies"
        exit 1
    }
    log_success "Dependencies installed"
}

# Setup build environment
setup_env() {
    log_info "Setting up build environment..."
    mkdir -p "$BUILD_DIR"/{rootfs,iso,work}
    log_success "Build environment ready at $BUILD_DIR"
}

# Bootstrap base system
bootstrap() {
    log_info "Bootstrapping Debian $VERSION ($ARCH)..."
    
    debootstrap --arch=$ARCH \
        --include=systemd,sudo,firmware-linux-nonfree \
        --exclude=x11-common,gnome-core,kde-plasma-desktop \
        $VERSION "$BUILD_DIR/rootfs" "$BASE_URL" || {
        log_error "Bootstrap failed"
        exit 1
    }
    
    log_success "Base system bootstrapped"
}

# Customize the system
customize() {
    log_info "Customizing system..."
    
    local ROOTFS="$BUILD_DIR/rootfs"
    
    # Mount filesystems
    mount -t proc /proc "$ROOTFS/proc"
    mount -t sysfs /sys "$ROOTFS/sys"
    mount --rbind /dev "$ROOTFS/dev"
    mount --rbind /run "$ROOTFS/run"
    
    # Configure hostname
    echo "sleekos" > "$ROOTFS/etc/hostname"
    
    # Configure locale
    echo "LANG=en_US.UTF-8" > "$ROOTFS/etc/locale.conf"
    echo "en_US.UTF-8 UTF-8" > "$ROOTFS/etc/locale.gen"
    
    # Add repositories
    cat > "$ROOTFS/etc/apt/sources.list" << EOF
deb $BASE_URL $VERSION main contrib non-free non-free-firmware
deb $BASE_URL $VERSION-updates main contrib non-free non-free-firmware
deb http://security.debian.org/debian-security $VERSION-security main contrib non-free non-free-firmware
EOF
    
    # Update and install packages
    chroot "$ROOTFS" apt-get update
    chroot "$ROOTFS" apt-get install -y \
        linux-image-amd64 \
        linux-headers-amd64 \
        firmware-misc-nonfree \
        firmware-realtek \
        firmware-iwlwifi \
        network-manager \
        wpasupplicant \
        dhcpcd-base \
        openssh-server \
        vim \
        nano \
        htop \
        wget \
        curl \
        git \
        firefox-esr \
        lightdm \
        xfce4 \
        xfce4-goodies \
        plymouth \
        plymouth-themes \
        grub2-common \
        grub-pc \
        os-prober \
        efibootmgr \
        --no-install-recommends || true
    
    # Cleanup
    chroot "$ROOTFS" apt-get clean
    chroot "$ROOTFS" apt-get autoremove -y
    
    # Unmount
    umount -l "$ROOTFS/proc"
    umount -l "$ROOTFS/sys"
    umount -l "$ROOTFS/dev"
    umount -l "$ROOTFS/run"
    
    log_success "System customized"
}

# Create ISO structure
create_iso_structure() {
    log_info "Creating ISO structure..."
    
    mkdir -p "$BUILD_DIR/iso"/{boot/grub,isolinux,live,EFI/boot}
    
    # Copy kernel and initrd
    cp "$BUILD_DIR/rootfs/boot/vmlinuz-"* "$BUILD_DIR/iso/boot/vmlinuz"
    cp "$BUILD_DIR/rootfs/boot/initrd.img-"* "$BUILD_DIR/iso/boot/initrd"
    
    # Create squashfs
    mksquashfs "$BUILD_DIR/rootfs" "$BUILD_DIR/iso/live/rootfs.squashfs" -comp xz -b 1M
    
    # Create GRUB config
    cat > "$BUILD_DIR/iso/boot/grub/grub.cfg" << 'GRUBCFG'
set timeout=10
set default=0

menuentry "SleekOS Live" {
    linux /boot/vmlinuz boot=live live-media-path=/live quiet splash
    initrd /boot/initrd
}

menuentry "SleekOS Install" {
    linux /boot/vmlinuz boot=live live-media-path=/live installer quiet splash
    initrd /boot/initrd
}

menuentry "SleekOS Safe Mode" {
    linux /boot/vmlinuz boot=live live-media-path=/live nomodeset quiet
    initrd /boot/initrd
}
GRUBCFG
    
    # Create isolinux config
    cat > "$BUILD_DIR/iso/isolinux/isolinux.cfg" << 'ISOCFG'
DEFAULT sleekos
LABEL sleekos
  MENU LABEL SleekOS Live
  KERNEL /boot/vmlinuz
  INITRD /boot/initrd
  APPEND boot=live live-media-path=/live quiet splash
LABEL install
  MENU LABEL SleekOS Install
  KERNEL /boot/vmlinuz
  INITRD /boot/initrd
  APPEND boot=live live-media-path=/live installer quiet splash
LABEL safe
  MENU LABEL SleekOS Safe Mode
  KERNEL /boot/vmlinuz
  INITRD /boot/initrd
  APPEND boot=live live-media-path=/live nomodeset quiet
ISOCFG
    
    # Copy boot files
    cp /usr/lib/ISOLINUX/isolinux.bin "$BUILD_DIR/iso/isolinux/" 2>/dev/null || true
    cp /usr/lib/syslinux/modules/bios/* "$BUILD_DIR/iso/isolinux/" 2>/dev/null || true
    
    log_success "ISO structure created"
}

# Generate ISO
generate_iso() {
    log_info "Generating ISO image..."
    
    xorriso -as mkisofs \
        -o "$ISO_OUTPUT" \
        -b isolinux/isolinux.bin \
        -c isolinux/boot.cat \
        -no-emul-boot \
        -boot-load-size 4 \
        -boot-info-table \
        -eltorito-alt-boot \
        -e EFI/boot/grub.efi \
        -no-emul-boot \
        -isohybrid-mbr /usr/lib/ISOLINUX/isohdpfx.bin \
        -J -R -V "SLEEKOS" \
        "$BUILD_DIR/iso" || \
    genisoimage \
        -o "$ISO_OUTPUT" \
        -b isolinux/isolinux.bin \
        -c isolinux/boot.cat \
        -no-emul-boot \
        -boot-load-size 4 \
        -boot-info-table \
        -J -R -V "SLEEKOS" \
        "$BUILD_DIR/iso"
    
    log_success "ISO generated: $ISO_OUTPUT"
}

# Verify ISO
verify_iso() {
    log_info "Verifying ISO..."
    
    ls -lh "$ISO_OUTPUT"
    file "$ISO_OUTPUT"
    isoinfo -d -i "$ISO_OUTPUT" | head -20
    
    log_success "ISO verification complete"
}

# Cleanup
cleanup() {
    log_info "Cleaning up..."
    rm -rf "$BUILD_DIR"
    log_success "Cleanup complete"
}

# Main execution
main() {
    log_info "🚀 Starting SleekOS Build Process"
    echo "======================================"
    
    check_root
    install_deps
    setup_env
    bootstrap
    customize
    create_iso_structure
    generate_iso
    verify_iso
    
    echo ""
    log_success "🎉 SleekOS ISO build completed successfully!"
    log_info "ISO location: $ISO_OUTPUT"
    log_info "Size: $(ls -lh "$ISO_OUTPUT" | awk '{print $5}')"
    echo ""
    log_info "To test the ISO:"
    echo "  qemu-system-x86_64 -cdrom $ISO_OUTPUT -m 2048 -boot d"
    echo ""
    log_info "To create a bootable USB:"
    echo "  sudo dd if=$ISO_OUTPUT of=/dev/sdX bs=4M status=progress && sync"
    echo "  (Replace /dev/sdX with your USB device)"
}

# Parse arguments
case "${1:-build}" in
    build)
        main
        ;;
    cleanup)
        cleanup
        ;;
    *)
        echo "Usage: $0 {build|cleanup}"
        exit 1
        ;;
esac
