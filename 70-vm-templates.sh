#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

SCRIPT_NAME="vm-templates"
LOG_FILE="${LOG_DIR}/pve-${SCRIPT_NAME}.log"

# Template Configuration
TEMPLATE_STORAGE="${TEMPLATE_STORAGE:-local-lvm}"
TEMPLATE_BRIDGE="${TEMPLATE_BRIDGE:-vmbr0}"

log_info "Starting VM template creation"

show_templates() {
  echo
  echo "Available templates to create:"
  echo "  1) Ubuntu 22.04 LTS (Cloud-Init)"
  echo "  2) Ubuntu 20.04 LTS (Cloud-Init)" 
  echo "  3) Debian 12 (Cloud-Init)"
  echo "  4) CentOS Stream 9 (Cloud-Init)"
  echo "  5) List current templates"
  echo "  6) Exit"
  echo
}

create_ubuntu_template() {
  local version="$1"
  local vmid="$2"
  local image_url=""
  local template_name=""
  
  case "$version" in
    "22.04")
      image_url="https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img"
      template_name="ubuntu-22.04-template"
      ;;
    "20.04")
      image_url="https://cloud-images.ubuntu.com/focal/current/focal-server-cloudimg-amd64.img"
      template_name="ubuntu-20.04-template"
      ;;
    *)
      log_error "Unsupported Ubuntu version: $version"
      return 1
      ;;
  esac
  
  log_info "Creating Ubuntu $version template (VM ID: $vmid)"
  
  # Download cloud image
  local image_file="/tmp/${template_name}.img"
  log_info "Downloading Ubuntu $version cloud image"
  wget -O "$image_file" "$image_url" 2>&1 | tee -a "$LOG_FILE"
  
  # Create VM
  log_info "Creating VM $vmid"
  qm create "$vmid" \
    --name "$template_name" \
    --memory 2048 \
    --cores 2 \
    --net0 "virtio,bridge=${TEMPLATE_BRIDGE}" \
    --scsihw virtio-scsi-pci \
    --ostype l26 2>&1 | tee -a "$LOG_FILE"
  
  # Import disk
  log_info "Importing disk image"
  qm importdisk "$vmid" "$image_file" "$TEMPLATE_STORAGE" 2>&1 | tee -a "$LOG_FILE"
  
  # Configure VM
  log_info "Configuring VM settings"
  qm set "$vmid" \
    --scsi0 "${TEMPLATE_STORAGE}:vm-${vmid}-disk-0" \
    --boot c \
    --bootdisk scsi0 \
    --serial0 socket \
    --vga serial0 \
    --agent enabled=1 2>&1 | tee -a "$LOG_FILE"
  
  # Add Cloud-Init drive
  log_info "Adding Cloud-Init drive"
  qm set "$vmid" --ide2 "${TEMPLATE_STORAGE}:cloudinit" 2>&1 | tee -a "$LOG_FILE"
  
  # Convert to template
  log_info "Converting VM to template"
  qm template "$vmid" 2>&1 | tee -a "$LOG_FILE"
  
  # Clean up
  rm -f "$image_file"
  
  echo
  echo "✅ Ubuntu $version template created!"
  echo "   VM ID: $vmid"
  echo "   Name: $template_name"
  echo "   Clone with: qm clone $vmid <new-vmid> --name <vm-name>"
  echo
}

create_debian_template() {
  local vmid="$1"
  local image_url="https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-generic-amd64.qcow2"
  local template_name="debian-12-template"
  
  log_info "Creating Debian 12 template (VM ID: $vmid)"
  
  # Download cloud image
  local image_file="/tmp/${template_name}.qcow2"
  log_info "Downloading Debian 12 cloud image"
  wget -O "$image_file" "$image_url" 2>&1 | tee -a "$LOG_FILE"
  
  # Create VM
  log_info "Creating VM $vmid"
  qm create "$vmid" \
    --name "$template_name" \
    --memory 2048 \
    --cores 2 \
    --net0 "virtio,bridge=${TEMPLATE_BRIDGE}" \
    --scsihw virtio-scsi-pci \
    --ostype l26 2>&1 | tee -a "$LOG_FILE"
  
  # Import disk
  log_info "Importing disk image"
  qm importdisk "$vmid" "$image_file" "$TEMPLATE_STORAGE" 2>&1 | tee -a "$LOG_FILE"
  
  # Configure VM
  log_info "Configuring VM settings"
  qm set "$vmid" \
    --scsi0 "${TEMPLATE_STORAGE}:vm-${vmid}-disk-0" \
    --boot c \
    --bootdisk scsi0 \
    --serial0 socket \
    --vga serial0 \
    --agent enabled=1 2>&1 | tee -a "$LOG_FILE"
  
  # Add Cloud-Init drive
  log_info "Adding Cloud-Init drive"
  qm set "$vmid" --ide2 "${TEMPLATE_STORAGE}:cloudinit" 2>&1 | tee -a "$LOG_FILE"
  
  # Convert to template
  log_info "Converting VM to template"
  qm template "$vmid" 2>&1 | tee -a "$LOG_FILE"
  
  # Clean up
  rm -f "$image_file"
  
  echo
  echo "✅ Debian 12 template created!"
  echo "   VM ID: $vmid"
  echo "   Name: $template_name"
  echo "   Clone with: qm clone $vmid <new-vmid> --name <vm-name>"
  echo
}

list_templates() {
  echo
  echo "Current VM templates:"
  qm list | grep -E "(template|Template)" || echo "No templates found"
  echo
}

# Main menu loop
while true; do
  show_templates
  read -r -p "Select option [1-6]: " choice
  
  case "$choice" in
    1)
      read -r -p "Enter VM ID for Ubuntu 22.04 template (e.g., 9001): " vmid
      if [[ "$vmid" =~ ^[0-9]+$ ]]; then
        create_ubuntu_template "22.04" "$vmid"
      else
        echo "Invalid VM ID"
      fi
      ;;
    2)
      read -r -p "Enter VM ID for Ubuntu 20.04 template (e.g., 9002): " vmid
      if [[ "$vmid" =~ ^[0-9]+$ ]]; then
        create_ubuntu_template "20.04" "$vmid"
      else
        echo "Invalid VM ID"
      fi
      ;;
    3)
      read -r -p "Enter VM ID for Debian 12 template (e.g., 9003): " vmid
      if [[ "$vmid" =~ ^[0-9]+$ ]]; then
        create_debian_template "$vmid"
      else
        echo "Invalid VM ID"
      fi
      ;;
    4)
      echo "CentOS Stream 9 template creation - coming soon!"
      ;;
    5)
      list_templates
      ;;
    6)
      echo "Exiting template creator"
      break
      ;;
    *)
      echo "Invalid option. Please select 1-6."
      ;;
  esac
  
  if [[ "$choice" != "5" && "$choice" != "6" ]]; then
    read -r -p "Press Enter to continue..."
  fi
done

log_info "VM template creation session ended"