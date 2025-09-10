#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

SCRIPT_NAME="netdata"
LOG_FILE="${LOG_DIR}/pve-${SCRIPT_NAME}.log"

log_info "Starting Netdata monitoring setup"

if [[ -z "$NETDATA_CLAIM_TOKEN" ]]; then
  log_warn "NETDATA_CLAIM_TOKEN not set in environment"
  echo
  echo "⚠️  To connect to Netdata Cloud, you need:"
  echo "   1. Go to Netdata Cloud → Your Space → Manage Space → Nodes"
  echo "   2. Copy the claim token and room ID"
  echo "   3. Set environment variables:"
  echo "      export NETDATA_CLAIM_TOKEN='your-token'"
  echo "      export NETDATA_CLAIM_ROOMS='your-room-id'"
  echo
  if ! confirm "Continue with local-only Netdata installation?" "y"; then
    log_info "Netdata installation cancelled by user"
    exit 0
  fi
fi

if ! confirm "Install Netdata monitoring with Proxmox optimizations?" "y"; then
  log_info "Netdata installation cancelled by user"
  exit 0
fi

log_info "Downloading community Netdata script"
cd /tmp
curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/misc/netdata.sh -o netdata.sh

if [[ ! -f netdata.sh ]]; then
  log_error "Failed to download Netdata script"
  exit 1
fi

log_info "Running Netdata installation script"
chmod +x netdata.sh

# Set environment variables for the script if available
if [[ -n "$NETDATA_CLAIM_TOKEN" ]]; then
  export NETDATA_CLAIM_TOKEN
fi
if [[ -n "$NETDATA_CLAIM_ROOMS" ]]; then
  export NETDATA_CLAIM_ROOMS  
fi

# Capture script output
if ./netdata.sh 2>&1 | tee -a "$LOG_FILE"; then
  log_info "Netdata script completed successfully"
else
  log_error "Netdata script failed - check $LOG_FILE"
  exit 1
fi

# Clean up
rm -f netdata.sh

log_info "Netdata installation complete"
log_info "Log saved to: $LOG_FILE"

echo
echo "🎉 Netdata monitoring installed!"
echo "   Access via: http://${PVE_NODE}:19999"
if [[ -n "$NETDATA_CLAIM_TOKEN" ]]; then
  echo "   Connected to Netdata Cloud"
else
  echo "   Local installation only (no cloud connection)"
fi
echo "   Log: $LOG_FILE"