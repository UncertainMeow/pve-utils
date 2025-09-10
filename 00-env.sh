#!/usr/bin/env bash
set -euo pipefail

# PVE Node Configuration
PVE_NODE="${PVE_NODE:-$(hostname -s)}"

# Community Scripts Base URL
COMMUNITY_SCRIPTS_BASE="https://community-scripts.github.io/ProxmoxVE/scripts"

# Hardware Detection
CPU_VENDOR=""
BOOT_MANAGER=""
HAS_NVIDIA=""

# Netdata Cloud Configuration (optional)
NETDATA_CLAIM_TOKEN="${NETDATA_CLAIM_TOKEN:-}"
NETDATA_CLAIM_ROOMS="${NETDATA_CLAIM_ROOMS:-}"

# Test LXC Configuration
TEST_LXC_ID="${TEST_LXC_ID:-999}"
TEST_LXC_CORES="${TEST_LXC_CORES:-2}"
TEST_LXC_MEMORY="${TEST_LXC_MEMORY:-4096}"
TEST_LXC_DISK="${TEST_LXC_DISK:-32}"
CREATE_TEST_LXC="${CREATE_TEST_LXC:-false}"

# Log Directory
LOG_DIR="/var/log/pve-utils"

# Create log directory if it doesn't exist
if [[ ! -d "$LOG_DIR" ]]; then
  mkdir -p "$LOG_DIR"
fi

# Hardware Detection Functions
detect_cpu_vendor() {
  if grep -q "AuthenticAMD" /proc/cpuinfo; then
    CPU_VENDOR="amd"
  elif grep -q "GenuineIntel" /proc/cpuinfo; then
    CPU_VENDOR="intel"
  else
    CPU_VENDOR="unknown"
  fi
}

detect_boot_manager() {
  if [[ -d "/sys/firmware/efi" ]]; then
    if [[ -f "/etc/systemd/system/systemd-boot-system-token.service" ]] || [[ -d "/boot/efi/loader" ]]; then
      BOOT_MANAGER="systemd-boot"
    elif [[ -f "/boot/efi/EFI/proxmox/grubx64.efi" ]] || [[ -f "/etc/default/grub" ]]; then
      BOOT_MANAGER="grub"
    else
      BOOT_MANAGER="unknown"
    fi
  else
    BOOT_MANAGER="grub"
  fi
}

detect_nvidia_gpu() {
  if lspci | grep -qi nvidia; then
    HAS_NVIDIA="true"
  else
    HAS_NVIDIA="false"
  fi
}

# Initialize hardware detection
detect_cpu_vendor
detect_boot_manager
detect_nvidia_gpu

# Logging helper
log() {
  local level="$1"
  shift
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$level] $*" | tee -a "${LOG_DIR}/pve-utils.log"
}

log_info() {
  log "INFO" "$@"
}

log_warn() {
  log "WARN" "$@"
}

log_error() {
  log "ERROR" "$@"
}

# Confirmation helper
confirm() {
  local message="$1"
  local default="${2:-n}"
  
  if [[ "$default" == "y" ]]; then
    prompt="$message [Y/n]: "
  else
    prompt="$message [y/N]: "
  fi
  
  read -r -p "$prompt" response
  
  case "$response" in
    [yY][eS]|[yY]) return 0 ;;
    [nN][oO]|[nN]) return 1 ;;
    "") [[ "$default" == "y" ]] && return 0 || return 1 ;;
    *) confirm "$message" "$default" ;;
  esac
}