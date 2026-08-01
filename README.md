# SleekOS - Lightweight Modern Linux Distribution

## 🎯 Overview
SleekOS is a lightweight, stable, and modern Linux distribution designed to work seamlessly on both old and new hardware. It features a custom UI inspired by Windows 11 and macOS, optimized for minimal resource consumption while delivering a sleek user experience.

## ✨ Features
- **Lightweight Core**: Based on Debian/Alpine slim for minimal footprint.
- **Universal Hardware Support**: Auto-detection and driver integration for Nvidia, Intel, and AMD GPUs.
- **Sleek Store**: One-click installation for apps, tools, and games.
- **Modern UI**: Custom desktop environment blending Windows 11 and macOS aesthetics.
- **Automatic GPU Integration**: Seamless setup for graphics drivers.
- **GitHub Actions CI/CD**: Automated ISO builds, error detection, self-healing workflows, and artifact publishing.

## 📁 Project Structure
```
/workspace
├── configs/           # Configuration files for system customization
├── scripts/           # Build and automation scripts
├── iso/               # Generated ISO artifacts
├── packages/          # Custom packages and software definitions
├── themes/            # UI themes and assets
├── github_workflows/  # GitHub Actions workflow definitions
└── README.md          # This file
```

## 🚀 Getting Started
1. Clone this repository.
2. Ensure GitHub Actions is enabled on your repo.
3. Push changes to trigger automated ISO builds.
4. Download built ISOs from GitHub Actions artifacts or Releases.

## 🛠️ Build Process
The build process is fully automated via GitHub Actions:
- Builds are triggered on every push.
- Errors are automatically analyzed and fixed where possible.
- Successful builds produce downloadable ISO images.

## 📦 Included Software
- System tools (file manager, terminal, settings)
- Multimedia codecs and players
- Office suite alternatives
- Gaming support (Steam, Lutris, Wine)
- Browser (Firefox/Chromium)

## 🔧 Technical Details
- **Base**: Debian Stable (Slim) / Alpine Linux
- **Desktop Environment**: Custom XFCE/Openbox with modern theme
- **Package Manager**: APT + custom Sleek Store
- **Init System**: systemd / OpenRC (configurable)

## 📄 License
This project is open-source under the MIT License.

---
*Built with ❤️ using GitHub Actions for continuous integration and delivery.*
