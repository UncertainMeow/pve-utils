#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

SCRIPT_NAME="nvidia-setup"
LOG_FILE="${LOG_DIR}/pve-${SCRIPT_NAME}.log"

log_info "Starting NVIDIA GPU setup"
log_info "GPU Detection: HAS_NVIDIA=$HAS_NVIDIA"

if [[ "$HAS_NVIDIA" == "false" ]]; then
  echo
  echo "ℹ️  No NVIDIA GPUs detected on this system"
  echo "   GPU detection command: lspci | grep -i nvidia"
  echo "   If you expect to see an NVIDIA GPU:"
  echo "   - Check GPU is properly seated and powered"
  echo "   - Verify BIOS PCIe settings"
  echo "   - Run: lspci | grep -i vga"
  log_info "No NVIDIA GPUs found - skipping setup"
  exit 0
fi

echo
echo "🎮 NVIDIA GPUs detected:"
lspci | grep -i nvidia
echo

if ! confirm "Install NVIDIA drivers and configure LXC GPU access?" "y"; then
  log_info "NVIDIA setup cancelled by user"
  exit 0
fi

log_info "Installing NVIDIA drivers and container runtime"

# Add NVIDIA repository
log_info "Adding NVIDIA container toolkit repository"
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

# Update package lists
log_info "Updating package lists"
apt update 2>&1 | tee -a "$LOG_FILE"

# Install NVIDIA drivers
log_info "Installing NVIDIA drivers"
apt install -y nvidia-driver nvidia-smi 2>&1 | tee -a "$LOG_FILE"

# Install container toolkit
log_info "Installing NVIDIA container toolkit"
apt install -y nvidia-container-toolkit 2>&1 | tee -a "$LOG_FILE"

# Configure LXC for GPU access
log_info "Configuring LXC for GPU access"
cat >> /etc/pve/lxc/common.conf << 'EOF'

# NVIDIA GPU access for LXC containers
lxc.cgroup2.devices.allow: c 195:* rwm
lxc.cgroup2.devices.allow: c 509:* rwm
lxc.mount.entry: /dev/nvidia0 dev/nvidia0 none bind,optional,create=file
lxc.mount.entry: /dev/nvidiactl dev/nvidiactl none bind,optional,create=file
lxc.mount.entry: /dev/nvidia-modeset dev/nvidia-modeset none bind,optional,create=file
lxc.mount.entry: /dev/nvidia-uvm dev/nvidia-uvm none bind,optional,create=file
lxc.mount.entry: /dev/nvidia-uvm-tools dev/nvidia-uvm-tools none bind,optional,create=file
EOF

# Create test LXC if requested
if [[ "$CREATE_TEST_LXC" == "true" ]]; then
  log_info "Creating test LXC container for GPU verification"
  
  # Check if container ID already exists
  if pct status "$TEST_LXC_ID" >/dev/null 2>&1; then
    log_warn "Container $TEST_LXC_ID already exists - skipping creation"
  else
    # Download Ubuntu template if not present
    if ! ls /var/lib/vz/template/cache/ubuntu-*.tar.* >/dev/null 2>&1; then
      log_info "Downloading Ubuntu LXC template"
      pveam update
      pveam download local ubuntu-22.04-standard_22.04-1_amd64.tar.zst
    fi
    
    TEMPLATE=$(ls /var/lib/vz/template/cache/ubuntu-*.tar.* | head -1)
    log_info "Creating test LXC with template: $TEMPLATE"
    
    pct create "$TEST_LXC_ID" "$TEMPLATE" \
      --cores "$TEST_LXC_CORES" \
      --memory "$TEST_LXC_MEMORY" \
      --rootfs "local-lvm:${TEST_LXC_DISK}" \
      --hostname "nvidia-test" \
      --unprivileged 1 \
      --features nesting=1 \
      --net0 name=eth0,bridge=vmbr0,ip=dhcp \
      --onboot 0 \
      --startup order=99 2>&1 | tee -a "$LOG_FILE"
    
    # Start the container
    log_info "Starting test LXC container"
    pct start "$TEST_LXC_ID" 2>&1 | tee -a "$LOG_FILE"
    
    # Wait for container to be ready
    sleep 5
    
    # Install nvidia-utils in container for testing
    log_info "Installing nvidia-utils in test container"
    pct exec "$TEST_LXC_ID" -- apt update
    pct exec "$TEST_LXC_ID" -- apt install -y nvidia-utils-535 || \
    pct exec "$TEST_LXC_ID" -- apt install -y nvidia-utils-470 || \
    log_warn "Could not install nvidia-utils in container"
  fi
fi

log_info "NVIDIA setup complete"
log_info "Log saved to: $LOG_FILE"

echo
echo "🎉 NVIDIA GPU setup complete!"
echo "   Drivers installed and LXC configured"
if [[ "$CREATE_TEST_LXC" == "true" ]]; then
  echo "   Test LXC created: $TEST_LXC_ID"
  echo "   Test GPU access: pct exec $TEST_LXC_ID -- nvidia-smi"
fi
echo "   Log: $LOG_FILE"
echo
echo "⚠️  REBOOT RECOMMENDED for driver stability"
echo "   Verify GPU: nvidia-smi"
echo "   Run: shutdown -r now"