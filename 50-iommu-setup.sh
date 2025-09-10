#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

SCRIPT_NAME="iommu-setup"
LOG_FILE="${LOG_DIR}/pve-${SCRIPT_NAME}.log"

log_info "Starting IOMMU/PCI passthrough configuration"
log_info "Detected: CPU=$CPU_VENDOR, Boot Manager=$BOOT_MANAGER"

if [[ "$CPU_VENDOR" == "unknown" ]]; then
  log_error "Unknown CPU vendor - cannot configure IOMMU parameters"
  exit 1
fi

if [[ "$BOOT_MANAGER" == "unknown" ]]; then
  log_error "Unknown boot manager - cannot configure kernel parameters"
  exit 1
fi

echo
echo "Current IOMMU status:"
if dmesg | grep -qi "iommu.*enabled"; then
  echo "✅ IOMMU appears to be enabled"
  dmesg | grep -i iommu | head -3
else
  echo "❌ IOMMU not detected in kernel messages"
fi
echo

if ! confirm "Configure IOMMU for PCI device passthrough?" "n"; then
  log_info "IOMMU setup cancelled by user"
  exit 0
fi

# Determine kernel parameters based on CPU
case "$CPU_VENDOR" in
  "intel")
    IOMMU_PARAMS="intel_iommu=on iommu=pt"
    ;;
  "amd")  
    IOMMU_PARAMS="amd_iommu=on iommu=pt"
    ;;
  *)
    log_error "Unsupported CPU vendor: $CPU_VENDOR"
    exit 1
    ;;
esac

log_info "Adding IOMMU parameters: $IOMMU_PARAMS"

# Backup current configuration
backup_file=""
case "$BOOT_MANAGER" in
  "grub")
    backup_file="/etc/default/grub.backup-$(date +%Y%m%d-%H%M%S)"
    cp /etc/default/grub "$backup_file"
    log_info "Backed up GRUB config to: $backup_file"
    
    # Check if IOMMU parameters already exist
    if grep -q "$IOMMU_PARAMS" /etc/default/grub; then
      log_info "IOMMU parameters already present in GRUB config"
    else
      # Add IOMMU parameters to GRUB_CMDLINE_LINUX_DEFAULT
      sed -i.bak "s/GRUB_CMDLINE_LINUX_DEFAULT=\"\([^\"]*\)\"/GRUB_CMDLINE_LINUX_DEFAULT=\"\1 $IOMMU_PARAMS\"/" /etc/default/grub
      log_info "Added IOMMU parameters to GRUB config"
      
      # Update GRUB
      log_info "Updating GRUB configuration"
      update-grub 2>&1 | tee -a "$LOG_FILE"
    fi
    ;;
    
  "systemd-boot")
    # Find the current boot entry
    BOOT_ENTRY=$(find /boot/efi/loader/entries -name "*.conf" | head -1)
    if [[ -z "$BOOT_ENTRY" ]]; then
      log_error "No systemd-boot entries found"
      exit 1
    fi
    
    backup_file="${BOOT_ENTRY}.backup-$(date +%Y%m%d-%H%M%S)"
    cp "$BOOT_ENTRY" "$backup_file"
    log_info "Backed up systemd-boot entry to: $backup_file"
    
    # Check if IOMMU parameters already exist
    if grep -q "$IOMMU_PARAMS" "$BOOT_ENTRY"; then
      log_info "IOMMU parameters already present in systemd-boot config"
    else
      # Add IOMMU parameters to options line
      sed -i.bak "/^options/ s/$/ $IOMMU_PARAMS/" "$BOOT_ENTRY"
      log_info "Added IOMMU parameters to systemd-boot entry"
    fi
    ;;
    
  *)
    log_error "Unsupported boot manager: $BOOT_MANAGER"
    exit 1
    ;;
esac

# Enable VFIO modules
log_info "Configuring VFIO modules"
cat > /etc/modules-load.d/vfio.conf << EOF
vfio
vfio_iommu_type1
vfio_pci
vfio_virqfd
EOF

# Update initramfs
log_info "Updating initramfs"
update-initramfs -u -k all 2>&1 | tee -a "$LOG_FILE"

log_info "IOMMU configuration complete"
log_info "Configuration backup: $backup_file"
log_info "Log saved to: $LOG_FILE"

echo
echo "🎉 IOMMU/PCI passthrough configured!"
echo "   CPU: $CPU_VENDOR IOMMU parameters added"
echo "   Boot: $BOOT_MANAGER configuration updated"
echo "   VFIO modules configured"
echo "   Backup: $backup_file"
echo "   Log: $LOG_FILE"
echo
echo "⚠️  REBOOT REQUIRED for IOMMU to take effect"
echo "   After reboot, check: dmesg | grep -i iommu"
echo "   Run: shutdown -r now"