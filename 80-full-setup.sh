#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

SCRIPT_NAME="full-setup"
LOG_FILE="${LOG_DIR}/pve-${SCRIPT_NAME}.log"

# Configuration flags - edit these to customize
RUN_POST_INSTALL="${RUN_POST_INSTALL:-true}"
RUN_MICROCODE="${RUN_MICROCODE:-true}"
RUN_NETDATA="${RUN_NETDATA:-false}"
RUN_KERNEL_CLEAN="${RUN_KERNEL_CLEAN:-false}"
RUN_IOMMU_SETUP="${RUN_IOMMU_SETUP:-false}"
RUN_NVIDIA_SETUP="${RUN_NVIDIA_SETUP:-auto}"
RUN_VM_TEMPLATES="${RUN_VM_TEMPLATES:-false}"

log_info "Starting full Proxmox VE setup"
log_info "Node: $PVE_NODE"
log_info "CPU: $CPU_VENDOR, Boot: $BOOT_MANAGER, GPU: $HAS_NVIDIA"

echo
echo "🚀 Proxmox VE Full Setup"
echo "========================="
echo "Node: $PVE_NODE"
echo "CPU: $CPU_VENDOR"
echo "Boot Manager: $BOOT_MANAGER"
echo "NVIDIA GPU: $HAS_NVIDIA"
echo
echo "Planned setup stages:"
[[ "$RUN_POST_INSTALL" == "true" ]] && echo "✅ Post-install fixes (remove nag, update packages)"
[[ "$RUN_MICROCODE" == "true" ]] && echo "✅ CPU microcode installation ($CPU_VENDOR)"
[[ "$RUN_NETDATA" == "true" ]] && echo "✅ Netdata monitoring setup"
[[ "$RUN_KERNEL_CLEAN" == "true" ]] && echo "✅ Kernel cleanup (free /boot space)"
[[ "$RUN_IOMMU_SETUP" == "true" ]] && echo "✅ IOMMU/PCI passthrough setup"
[[ "$RUN_NVIDIA_SETUP" == "true" || ("$RUN_NVIDIA_SETUP" == "auto" && "$HAS_NVIDIA" == "true") ]] && echo "✅ NVIDIA GPU setup"
[[ "$RUN_VM_TEMPLATES" == "true" ]] && echo "✅ VM template creation"
echo

if ! confirm "Continue with full setup?" "y"; then
  log_info "Full setup cancelled by user"
  exit 0
fi

# Stage 1: Post-install fixes
if [[ "$RUN_POST_INSTALL" == "true" ]]; then
  echo
  echo "🔧 Stage 1: Post-install Configuration"
  echo "======================================"
  if [[ -x "./10-post-install.sh" ]]; then
    ./10-post-install.sh || {
      log_error "Post-install setup failed"
      exit 1
    }
  else
    log_error "Post-install script not found or not executable"
    exit 1
  fi
fi

# Stage 2: Microcode
if [[ "$RUN_MICROCODE" == "true" ]]; then
  echo
  echo "🔬 Stage 2: CPU Microcode Installation"
  echo "======================================"
  if [[ -x "./20-microcode.sh" ]]; then
    ./20-microcode.sh || {
      log_error "Microcode installation failed"
      exit 1
    }
  else
    log_error "Microcode script not found or not executable"
    exit 1
  fi
fi

# Stage 3: Netdata monitoring
if [[ "$RUN_NETDATA" == "true" ]]; then
  echo
  echo "📊 Stage 3: Netdata Monitoring Setup"
  echo "===================================="
  if [[ -x "./30-netdata.sh" ]]; then
    ./30-netdata.sh || {
      log_error "Netdata setup failed"
      exit 1
    }
  else
    log_error "Netdata script not found or not executable"
    exit 1
  fi
fi

# Stage 4: Kernel cleanup
if [[ "$RUN_KERNEL_CLEAN" == "true" ]]; then
  echo
  echo "🧹 Stage 4: Kernel Cleanup"
  echo "=========================="
  if [[ -x "./40-kernel-clean.sh" ]]; then
    ./40-kernel-clean.sh || {
      log_error "Kernel cleanup failed"
      exit 1
    }
  else
    log_error "Kernel cleanup script not found or not executable"
    exit 1
  fi
fi

# Stage 5: IOMMU setup
if [[ "$RUN_IOMMU_SETUP" == "true" ]]; then
  echo
  echo "🔌 Stage 5: IOMMU/PCI Passthrough Setup"
  echo "======================================="
  if [[ -x "./50-iommu-setup.sh" ]]; then
    ./50-iommu-setup.sh || {
      log_error "IOMMU setup failed"
      exit 1
    }
  else
    log_error "IOMMU setup script not found or not executable"
    exit 1
  fi
fi

# Stage 6: NVIDIA setup
if [[ "$RUN_NVIDIA_SETUP" == "true" || ("$RUN_NVIDIA_SETUP" == "auto" && "$HAS_NVIDIA" == "true") ]]; then
  echo
  echo "🎮 Stage 6: NVIDIA GPU Setup"
  echo "============================"
  if [[ -x "./60-nvidia-setup.sh" ]]; then
    ./60-nvidia-setup.sh || {
      log_error "NVIDIA setup failed"
      exit 1
    }
  else
    log_error "NVIDIA setup script not found or not executable"
    exit 1
  fi
fi

# Stage 7: VM templates
if [[ "$RUN_VM_TEMPLATES" == "true" ]]; then
  echo
  echo "📦 Stage 7: VM Template Creation"
  echo "================================"
  if [[ -x "./70-vm-templates.sh" ]]; then
    ./70-vm-templates.sh || {
      log_warn "VM template creation had issues (non-fatal)"
    }
  else
    log_error "VM templates script not found or not executable"
  fi
fi

echo
echo "🎉 Full Proxmox VE Setup Complete!"
echo "=================================="
log_info "Full setup completed successfully"
log_info "Log saved to: $LOG_FILE"

# Check if reboot is needed
REBOOT_NEEDED="false"
[[ "$RUN_MICROCODE" == "true" ]] && REBOOT_NEEDED="true"
[[ "$RUN_IOMMU_SETUP" == "true" ]] && REBOOT_NEEDED="true"
[[ "$RUN_NVIDIA_SETUP" == "true" || ("$RUN_NVIDIA_SETUP" == "auto" && "$HAS_NVIDIA" == "true") ]] && REBOOT_NEEDED="true"

if [[ "$REBOOT_NEEDED" == "true" ]]; then
  echo
  echo "⚠️  REBOOT REQUIRED"
  echo "   Changes made require a system restart:"
  [[ "$RUN_MICROCODE" == "true" ]] && echo "   - CPU microcode updates"
  [[ "$RUN_IOMMU_SETUP" == "true" ]] && echo "   - IOMMU kernel parameters"
  [[ "$RUN_NVIDIA_SETUP" == "true" || ("$RUN_NVIDIA_SETUP" == "auto" && "$HAS_NVIDIA" == "true") ]] && echo "   - NVIDIA driver installation"
  echo
  if confirm "Reboot now?" "n"; then
    log_info "Rebooting system as requested"
    shutdown -r now
  else
    echo "   Remember to reboot later: shutdown -r now"
  fi
fi

echo
echo "Setup Summary:"
echo "   Node: $PVE_NODE"
echo "   Log: $LOG_FILE"
echo "   All logs: $LOG_DIR/"
echo
echo "Next steps:"
echo "   - Access web UI: https://$PVE_NODE:8006"
[[ "$RUN_NETDATA" == "true" ]] && echo "   - Monitor with Netdata: http://$PVE_NODE:19999"
echo "   - Create VMs and containers"
echo "   - Configure backups with pbs-utils"