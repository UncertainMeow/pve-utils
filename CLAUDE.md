# PVE-Utils - Proxmox VE Automation Suite

**Repository**: `pve-utils`  
**Purpose**: Comprehensive automation for Proxmox VE node setup, configuration, and maintenance  
**Target Environment**: Homelab and enterprise Proxmox VE deployments  

## Overview

This repository transforms complex Proxmox VE setup procedures into simple, automated shell scripts. Built on battle-tested community practices and real-world deployment experience, these utilities eliminate hours of manual configuration and ensure consistent, repeatable node setup.

**Born from Ansible expertise, optimized for immediate deployment.**

## Architecture

- **Modular Design**: Individual scripts for specific tasks
- **Hardware Intelligence**: Automatic CPU, GPU, and boot manager detection  
- **Safety First**: Comprehensive backups and confirmation prompts
- **Community Powered**: Leverages proven community scripts
- **Production Ready**: Extensive logging and error handling

## Scripts & Purpose

### Core Setup Scripts
- **`00-env.sh`** - Environment configuration and hardware detection
- **`10-post-install.sh`** - Fix package sources, remove nag dialogs, update system
- **`20-microcode.sh`** - CPU microcode installation (Intel/AMD auto-detection)
- **`30-netdata.sh`** - Monitoring setup with optional Netdata Cloud integration
- **`40-kernel-clean.sh`** - Clean old kernels to free /boot space
- **`50-iommu-setup.sh`** - IOMMU/PCI passthrough configuration
- **`60-nvidia-setup.sh`** - NVIDIA GPU drivers and LXC container access
- **`70-vm-templates.sh`** - Cloud-init VM template creation (Ubuntu, Debian)
- **`80-full-setup.sh`** - Orchestrated complete node setup
- **`90-health-check.sh`** - Comprehensive system health assessment

### Key Features
- **🧠 Smart Hardware Detection**: Automatically detects CPU vendor, boot manager, and GPU presence
- **🛡️  Safety-First Design**: Configuration backups, confirmation prompts, detailed logging
- **📦 Cloud-Init Ready**: Automated VM template creation with cloud-init support  
- **🎮 GPU Acceleration**: Full NVIDIA GPU passthrough for VMs and LXC containers
- **📊 Built-in Monitoring**: Netdata integration with cloud connectivity
- **🔧 Zero Dependencies**: Pure shell scripts, no Ansible or Python required

## Quick Start

### Basic Node Setup
```bash
# Download and make executable
curl -fsSL https://raw.githubusercontent.com/UncertainMeow/pve-utils/master/setup.sh | bash

# Or clone repository
git clone https://github.com/UncertainMeow/pve-utils.git
cd pve-utils
chmod +x *.sh

# Run complete setup
sudo ./80-full-setup.sh
```

### Individual Components
```bash
# Just fix the annoying stuff first
sudo ./10-post-install.sh

# Add CPU stability improvements  
sudo ./20-microcode.sh

# Set up monitoring
sudo ./30-netdata.sh

# Enable GPU passthrough
sudo ./50-iommu-setup.sh
sudo ./60-nvidia-setup.sh

# Create VM templates
sudo ./70-vm-templates.sh
```

## Configuration

### Environment Variables
```bash
# Netdata Cloud (optional)
export NETDATA_CLAIM_TOKEN="your-claim-token"
export NETDATA_CLAIM_ROOMS="your-room-id"

# Template defaults
export TEMPLATE_STORAGE="local-lvm"
export TEMPLATE_BRIDGE="vmbr0"

# Test LXC settings
export CREATE_TEST_LXC="true"
export TEST_LXC_ID="999"
```

### Full Setup Customization
Edit variables in `80-full-setup.sh`:
```bash
RUN_POST_INSTALL="true"      # Always recommended
RUN_MICROCODE="true"         # CPU stability
RUN_NETDATA="false"          # Monitoring (needs cloud token)
RUN_KERNEL_CLEAN="false"     # Free disk space  
RUN_IOMMU_SETUP="false"      # PCI passthrough
RUN_NVIDIA_SETUP="auto"      # Auto-detects GPU
RUN_VM_TEMPLATES="false"     # Create cloud-init templates
```

## Advanced Features

### Cloud-Init VM Templates
Create production-ready VM templates with cloud-init support:

```bash
# Interactive template creator
sudo ./70-vm-templates.sh

# Available templates:
# - Ubuntu 22.04 LTS (Jammy)  
# - Ubuntu 20.04 LTS (Focal)
# - Debian 12 (Bookworm)
# - CentOS Stream 9 (planned)
```

### Template Usage
```bash
# Clone template to new VM
qm clone 9001 100 --name "web-server-01"

# Configure cloud-init
qm set 100 --ipconfig0 ip=192.168.1.100/24,gw=192.168.1.1
qm set 100 --nameserver 8.8.8.8
qm set 100 --sshkey ~/.ssh/id_rsa.pub

# Start VM
qm start 100
```

### NVIDIA GPU Passthrough
Full GPU acceleration for VMs and containers:

```bash
# Automatic setup
sudo ./60-nvidia-setup.sh

# Test in LXC container
pct exec 999 -- nvidia-smi

# Manual LXC GPU access
pct set 100 -dev0 /dev/nvidia0,mode=0666
pct set 100 -dev1 /dev/nvidiactl,mode=0666
```

### IOMMU PCI Passthrough
Complete PCI device passthrough setup:

```bash
# Auto-detects CPU (Intel/AMD) and boot manager
sudo ./50-iommu-setup.sh

# Verify after reboot
dmesg | grep -i iommu
lspci -nnv | grep -A5 "IOMMU group"
```

## Hardware Compatibility

### Automatic Detection
- **CPU Vendors**: Intel (intel_iommu=on) / AMD (amd_iommu=on)
- **Boot Managers**: GRUB / systemd-boot  
- **GPU Detection**: NVIDIA GPUs via lspci
- **UEFI/Legacy**: Automatic UEFI detection

### Supported Hardware
- **Intel CPUs**: VT-d enabled processors
- **AMD CPUs**: IOMMU enabled processors  
- **NVIDIA GPUs**: All modern GeForce/Quadro/Tesla cards
- **Boot**: GRUB2 and systemd-boot configurations

## Safety & Backup

### Configuration Backups
All scripts create timestamped backups:
- `/etc/default/grub.backup-YYYYMMDD-HHMMSS`
- `/boot/efi/loader/entries/*.conf.backup-YYYYMMDD-HHMMSS`
- Kernel configurations preserved

### Comprehensive Logging
```bash
# All operations logged to:
/var/log/pve-utils/pve-*.log

# Main log:
/var/log/pve-utils/pve-utils.log

# Per-script logs:
/var/log/pve-utils/pve-post-install.log
/var/log/pve-utils/pve-microcode.log
/var/log/pve-utils/pve-nvidia-setup.log
# ... etc
```

### Recovery Operations
```bash
# Restore GRUB backup
sudo cp /etc/default/grub.backup-* /etc/default/grub
sudo update-grub

# Remove IOMMU parameters
sudo nano /etc/default/grub
# Remove: intel_iommu=on iommu=pt
sudo update-grub

# Disable VFIO modules
sudo rm /etc/modules-load.d/vfio.conf
sudo update-initramfs -u
```

## Monitoring & Health

### Health Check System
```bash
# Comprehensive system assessment
sudo ./90-health-check.sh

# Covers:
# - System information and versions
# - Hardware status (CPU, memory, GPU)
# - Storage health (disk usage, ZFS)
# - Network connectivity
# - Service status (PVE services, Netdata)
# - IOMMU and GPU functionality
# - VM/Container inventory
# - Security configuration
# - Recent system issues
# - Backup configuration status
```

### Netdata Integration
```bash
# Local monitoring
http://your-pve-node:19999

# Cloud connectivity (optional)
# Set NETDATA_CLAIM_TOKEN before running 30-netdata.sh
```

## Integration with Other Tools

### Backup Integration
Perfect companion to [pbs-utils](https://github.com/UncertainMeow/pbs-utils):

```bash
# Setup sequence for new nodes:
# 1. Deploy PVE node
# 2. Run pve-utils for complete configuration  
# 3. Configure backups with pbs-utils
# 4. Create VMs from templates
# 5. Production ready!
```

### Cloud-Init Documentation
Leverages techniques from [Ubuntu-CloudInit-Docs](https://github.com/UncertainMeow/Ubuntu-CloudInit-Docs) for template creation.

## Troubleshooting

### Common Issues

**Post-Install Script Fails**
```bash
# Check internet connectivity
ping -c3 8.8.8.8

# Verify repository access
apt update
```

**Microcode Not Applied**
```bash
# Verify installation
ls /boot | grep -i microcode

# Check if reboot needed
dmesg | grep -i microcode
```

**NVIDIA GPU Not Detected**
```bash
# Verify hardware
lspci | grep -i nvidia
lspci | grep -i vga

# Check power connections and BIOS settings
```

**IOMMU Not Working**
```bash
# Check BIOS settings (VT-d/IOMMU enabled)
# Verify kernel parameters
cat /proc/cmdline | grep iommu

# Check IOMMU groups
find /sys/kernel/iommu_groups -name devices
```

**Template Creation Fails**
```bash
# Check disk space
df -h /var/lib/vz

# Verify network connectivity
wget -O /dev/null https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img

# Check storage configuration
pvesm status
```

### Log Analysis
```bash
# View specific operation logs
tail -f /var/log/pve-utils/pve-nvidia-setup.log

# System-wide PVE logs  
journalctl -u pveproxy -u pvedaemon -f

# Hardware issues
dmesg | grep -E "(error|fail|warn)" | tail -10
```

## Best Practices

### Deployment Workflow
1. **Fresh Install**: Start with clean Proxmox VE installation
2. **Network Setup**: Ensure internet connectivity and DNS resolution
3. **Basic Setup**: Run `10-post-install.sh` first
4. **Hardware Setup**: Run microcode, IOMMU, GPU scripts as needed
5. **Templates**: Create VM templates for consistent deployments
6. **Health Check**: Regular `90-health-check.sh` execution
7. **Backup Integration**: Configure with pbs-utils

### Security Considerations
- **Root Access**: Scripts require root/sudo privileges
- **Network Security**: Scripts download from trusted community sources
- **Configuration Review**: Always review configurations before deployment
- **Backup Strategy**: Maintain system backups before major changes

### Maintenance Schedule
```bash
# Weekly health checks
sudo ./90-health-check.sh

# Monthly kernel cleanup (if /boot is full)
sudo ./40-kernel-clean.sh

# Quarterly template updates
sudo ./70-vm-templates.sh
```

## Evolution & Customization

This repository is designed for continuous improvement:

- **Add New Templates**: Extend `70-vm-templates.sh` with additional OS support
- **Custom Hardware**: Modify detection logic in `00-env.sh`
- **Additional Monitoring**: Integrate other monitoring solutions
- **Security Hardening**: Add security-focused scripts
- **Cluster Support**: Extend for multi-node cluster setup

The goal is to make Proxmox VE deployment as effortless as possible while maintaining the flexibility to customize for specific needs.

## Contributing

When adding features:
1. **Follow existing patterns** - Use the same logging, confirmation, and error handling
2. **Hardware detection** - Leverage existing detection functions in `00-env.sh`
3. **Safety first** - Always create configuration backups
4. **Community sources** - Prefer proven community scripts when available
5. **Documentation** - Update this guide and script comments

---

*"The best virtualization platform is one that sets itself up."*