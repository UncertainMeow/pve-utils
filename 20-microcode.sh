#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

SCRIPT_NAME="microcode"
LOG_FILE="${LOG_DIR}/pve-${SCRIPT_NAME}.log"

log_info "Starting microcode installation for CPU: $CPU_VENDOR"

if [[ "$CPU_VENDOR" == "unknown" ]]; then
  log_error "Unknown CPU vendor - cannot determine microcode package"
  exit 1
fi

if ! confirm "Install ${CPU_VENDOR} microcode updates for better CPU stability?" "y"; then
  log_info "Microcode installation cancelled by user"
  exit 0
fi

log_info "Downloading community microcode script"
cd /tmp
curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/misc/microcode.sh -o microcode.sh

if [[ ! -f microcode.sh ]]; then
  log_error "Failed to download microcode script"
  exit 1
fi

log_info "Running microcode script for $CPU_VENDOR processor"
chmod +x microcode.sh

# Capture script output
if ./microcode.sh 2>&1 | tee -a "$LOG_FILE"; then
  log_info "Microcode script completed successfully"
else
  log_error "Microcode script failed - check $LOG_FILE"
  exit 1
fi

# Clean up
rm -f microcode.sh

log_info "Microcode installation complete"
log_info "Installed microcode package for: $CPU_VENDOR"
log_info "Log saved to: $LOG_FILE"

echo
echo "🎉 Microcode installation complete!"
echo "   CPU: $CPU_VENDOR microcode installed"
echo "   Log: $LOG_FILE"
echo
echo "⚠️  REBOOT REQUIRED for microcode to take effect"
echo "   Run: shutdown -r now"