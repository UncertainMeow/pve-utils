#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

SCRIPT_NAME="kernel-clean"
LOG_FILE="${LOG_DIR}/pve-${SCRIPT_NAME}.log"

log_info "Starting kernel cleanup"

# Show current /boot usage
echo
echo "Current /boot disk usage:"
df -h /boot
echo

# Show currently installed kernels
echo "Currently installed kernels:"
dpkg -l | grep -E "(pve-kernel|linux-image)" | awk '{print $2, $3}'
echo

if ! confirm "Clean up old kernel versions to free /boot space?" "n"; then
  log_info "Kernel cleanup cancelled by user"
  exit 0
fi

log_info "Downloading community kernel cleanup script"
cd /tmp
curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/misc/kernel-clean.sh -o kernel-clean.sh

if [[ ! -f kernel-clean.sh ]]; then
  log_error "Failed to download kernel cleanup script"
  exit 1
fi

log_info "Running kernel cleanup script"
chmod +x kernel-clean.sh

# Capture script output
if ./kernel-clean.sh 2>&1 | tee -a "$LOG_FILE"; then
  log_info "Kernel cleanup completed successfully"
else
  log_error "Kernel cleanup failed - check $LOG_FILE"
  exit 1
fi

# Clean up
rm -f kernel-clean.sh

# Show results
echo
echo "After cleanup:"
df -h /boot
echo

log_info "Kernel cleanup complete"
log_info "Log saved to: $LOG_FILE"

echo
echo "🎉 Kernel cleanup complete!"
echo "   Old kernels removed, /boot space freed"
echo "   Current and previous kernels kept for safety"
echo "   Log: $LOG_FILE"