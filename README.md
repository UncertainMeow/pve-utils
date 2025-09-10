# pve-utils

🚀 **Comprehensive Proxmox VE automation suite** - Transform manual PVE setup into simple, automated scripts.

Built on battle-tested community practices with intelligent hardware detection and safety-first design.

## Quick Start

### 🎯 Complete Node Setup (Recommended)
```bash
git clone https://github.com/UncertainMeow/pve-utils.git
cd pve-utils
chmod +x *.sh

# Run complete automated setup
sudo ./80-full-setup.sh
```

### 🔧 Individual Components
```bash
# Fix package sources & remove nag dialogs
sudo ./10-post-install.sh

# CPU microcode for stability  
sudo ./20-microcode.sh

# Monitoring setup
sudo ./30-netdata.sh

# GPU passthrough (auto-detects NVIDIA)
sudo ./50-iommu-setup.sh
sudo ./60-nvidia-setup.sh

# Create cloud-init VM templates
sudo ./70-vm-templates.sh

# System health assessment
sudo ./90-health-check.sh
```

## What This Does

✅ **Fixes Proxmox annoyances** - Removes subscription nag, fixes package sources  
✅ **Hardware optimization** - CPU microcode, GPU passthrough, IOMMU setup  
✅ **Intelligent detection** - Auto-detects Intel/AMD CPU, GRUB/systemd-boot, NVIDIA GPUs  
✅ **Production monitoring** - Netdata with optional cloud connectivity  
✅ **Cloud-init templates** - Ubuntu/Debian VM templates ready for deployment  
✅ **Safety first** - Configuration backups, confirmation prompts, comprehensive logging  

## Features

🧠 **Smart Detection**: Automatically configures based on your hardware  
🛡️ **Safe Operations**: Backups all configurations before changes  
📦 **Template Factory**: Creates cloud-init ready VM templates  
🎮 **GPU Ready**: Full NVIDIA passthrough for VMs and containers  
📊 **Health Monitoring**: Built-in system health assessment  
🔧 **Zero Dependencies**: Pure shell scripts, no Ansible required  

## Configuration

### Environment Setup
```bash
# Optional Netdata Cloud integration
export NETDATA_CLAIM_TOKEN="your-token"
export NETDATA_CLAIM_ROOMS="your-room-id"

# Template storage
export TEMPLATE_STORAGE="local-lvm"
export CREATE_TEST_LXC="true"
```

### Customize Full Setup
Edit `80-full-setup.sh`:
```bash
RUN_POST_INSTALL="true"      # Always recommended
RUN_MICROCODE="true"         # CPU stability  
RUN_NETDATA="false"          # Monitoring
RUN_IOMMU_SETUP="false"      # PCI passthrough
RUN_NVIDIA_SETUP="auto"      # Auto-detect GPU
```

## After Setup

### 🎉 Your Node is Ready!
- **Web UI**: https://your-node:8006
- **Monitoring**: http://your-node:19999 (if Netdata enabled)
- **Templates**: Ready for VM creation
- **GPU Access**: Available for VMs/containers (if NVIDIA detected)

### 📋 Next Steps
1. **Create VMs** from templates: `qm clone 9001 100 --name my-vm`
2. **Setup backups** with [pbs-utils](https://github.com/UncertainMeow/pbs-utils)
3. **Health monitoring**: Run `./90-health-check.sh` regularly

## Documentation

- **[CLAUDE.md](CLAUDE.md)** - Comprehensive documentation and advanced usage
- **[Community Scripts](https://community-scripts.github.io/ProxmoxVE/)** - Source of our battle-tested components

## Hardware Support

- ✅ **Intel/AMD CPUs** with automatic IOMMU configuration
- ✅ **GRUB/systemd-boot** automatic detection and configuration  
- ✅ **NVIDIA GPUs** full passthrough setup
- ✅ **UEFI/Legacy** boot support

## Safety & Recovery

All configurations are backed up with timestamps. Logs stored in `/var/log/pve-utils/`.

```bash
# View logs
tail -f /var/log/pve-utils/pve-utils.log

# Restore GRUB (example)
sudo cp /etc/default/grub.backup-* /etc/default/grub
sudo update-grub
```

## Why Shell Scripts Over Ansible?

- ✅ **No dependencies** - Works on any Proxmox installation
- ✅ **Immediate deployment** - No Ansible installation required
- ✅ **Easier debugging** - Direct shell command execution
- ✅ **Universal compatibility** - Works with any Linux distribution

*Built from proven Ansible playbooks, optimized for shell execution.*

---

**🤖 Part of the automation suite**: [pbs-utils](https://github.com/UncertainMeow/pbs-utils) • [Ubuntu-CloudInit-Docs](https://github.com/UncertainMeow/Ubuntu-CloudInit-Docs)

*Perfect companion to pbs-utils for complete Proxmox infrastructure automation.*