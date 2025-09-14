#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

SCRIPT_NAME="post-install"
LOG_FILE="${LOG_DIR}/pve-${SCRIPT_NAME}.log"

log_info "Starting Proxmox VE post-install configuration"

if ! confirm "Fix package sources, remove nag dialog, and update packages?" "y"; then
  log_info "Post-install setup cancelled by user"
  exit 0
fi

log_info "Downloading community post-install script"
cd /tmp
curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/tools/pve/post-pve-install.sh -o post-pve-install.sh

if [[ ! -f post-pve-install.sh ]]; then
  log_error "Failed to download post-install script"
  exit 1
fi

log_info "Running post-install script"
chmod +x post-pve-install.sh

# Capture script output
if ./post-pve-install.sh 2>&1 | tee -a "$LOG_FILE"; then
  log_info "Post-install script completed successfully"
else
  log_error "Post-install script failed - check $LOG_FILE"
  exit 1
fi

# Clean up
rm -f post-pve-install.sh

log_info "Post-install configuration complete"
log_info "Changes made:"
log_info "  - Updated package sources to use free repositories" 
log_info "  - Removed subscription nag dialog"
log_info "  - Updated all packages to latest versions"
log_info "  - Log saved to: $LOG_FILE"

echo
echo "🎉 Post-install setup complete!"
echo "   Subscription nag removed, packages updated"
echo "   Log: $LOG_FILE"
