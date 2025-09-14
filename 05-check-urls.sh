#!/usr/bin/env bash
  set -euo pipefail
  source "$(dirname "$0")/00-env.sh"

  SCRIPT_NAME="check-urls"
  LOG_FILE="${LOG_DIR}/pve-${SCRIPT_NAME}.log"

  log_info "Checking community script URLs"

  # Define URL mappings
  declare -A COMMUNITY_URLS=(
      ["post-pve-install"]="https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/tools/pve/post-pve-install.sh"
      ["microcode"]="https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/tools/pve/microcode.sh"
      ["kernel-clean"]="https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/tools/pve/kernel-clean.sh"
  )

  # Check each URL
  for name in "${!COMMUNITY_URLS[@]}"; do
      url="${COMMUNITY_URLS[$name]}"
      echo -n "Checking $name: "

      if curl -fsSL --head "$url" >/dev/null 2>&1; then
          echo "✅ OK"
      else
          echo "❌ FAILED"
          log_error "$name URL failed: $url"
      fi
  done

  log_info "URL check complete - see above for any failures"
