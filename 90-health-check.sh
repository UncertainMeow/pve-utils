#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

SCRIPT_NAME="health-check"
LOG_FILE="${LOG_DIR}/pve-${SCRIPT_NAME}.log"

log_info "Starting Proxmox VE health check"

echo
echo "🏥 Proxmox VE Health Check"
echo "=========================="
echo "Node: $PVE_NODE"
echo "Time: $(date)"
echo

# Check 1: System info
echo "📋 System Information"
echo "-------------------"
echo "Proxmox Version: $(pveversion | head -1)"
echo "Kernel: $(uname -r)"
echo "Uptime: $(uptime -p)"
echo "Load: $(uptime | awk -F'load average:' '{ print $2 }')"
echo

# Check 2: Hardware
echo "🖥️  Hardware Information"  
echo "----------------------"
echo "CPU: $CPU_VENDOR ($(nproc) cores)"
echo "Memory: $(free -h | awk '/^Mem:/ {print $2 " total, " $7 " available"}')"
echo "Boot Manager: $BOOT_MANAGER"

if [[ "$HAS_NVIDIA" == "true" ]]; then
  echo "GPUs: $(lspci | grep -i nvidia | wc -l) NVIDIA GPU(s) detected"
  if command -v nvidia-smi >/dev/null 2>&1; then
    echo "NVIDIA Driver: $(nvidia-smi --query-gpu=driver_version --format=csv,noheader,nounits | head -1)"
  else
    echo "NVIDIA Driver: Not installed"
  fi
else
  echo "GPUs: No NVIDIA GPUs detected"
fi
echo

# Check 3: Storage
echo "💾 Storage Status"
echo "----------------"
df -h | grep -E "(Filesystem|/dev/|tmpfs)" | grep -v "/dev/loop"
echo
echo "ZFS Pools (if any):"
if command -v zpool >/dev/null 2>&1; then
  zpool list 2>/dev/null || echo "No ZFS pools found"
else
  echo "ZFS not installed"
fi
echo

# Check 4: Network
echo "🌐 Network Status"
echo "----------------"
ip -br addr show | grep -v "lo.*127"
echo

# Check 5: Services
echo "🔧 Service Status"
echo "----------------"
systemctl is-active pve-cluster pveproxy pvedaemon pvestatd || true
echo

if systemctl is-active netdata >/dev/null 2>&1; then
  echo "Netdata: Active (http://$PVE_NODE:19999)"
else
  echo "Netdata: Not running"
fi
echo

# Check 6: IOMMU
echo "🔌 IOMMU Status"
echo "--------------"
if dmesg | grep -qi "iommu.*enabled"; then
  echo "IOMMU: Enabled ✅"
  echo "IOMMU Groups: $(find /sys/kernel/iommu_groups -name devices | wc -l) groups"
else
  echo "IOMMU: Disabled or not available ❌"
fi
echo

# Check 7: VMs and Containers
echo "📦 VMs and Containers"
echo "--------------------"
echo "VMs: $(qm list | grep -v VMID | wc -l)"
echo "Containers: $(pct list | grep -v VMID | wc -l)"

if [[ $(qm list | grep -v VMID | wc -l) -gt 0 ]]; then
  echo
  echo "Running VMs:"
  qm list | grep running || echo "None running"
fi

if [[ $(pct list | grep -v VMID | wc -l) -gt 0 ]]; then
  echo
  echo "Running Containers:"
  pct list | grep running || echo "None running"
fi
echo

# Check 8: Templates
echo "📋 Templates"
echo "-----------"
TEMPLATE_COUNT=$(qm list | grep -c template 2>/dev/null || echo 0)
echo "VM Templates: $TEMPLATE_COUNT"
if [[ $TEMPLATE_COUNT -gt 0 ]]; then
  qm list | grep template
fi
echo

# Check 9: Cluster (if clustered)
echo "🔗 Cluster Status"
echo "----------------"
if [[ -f /etc/pve/.members ]]; then
  echo "Cluster Members:"
  pvecm nodes
else
  echo "Single node (not clustered)"
fi
echo

# Check 10: Recent logs
echo "📝 Recent Issues"
echo "---------------"
echo "Last 5 critical messages:"
journalctl -p crit -n 5 --no-pager -q || echo "No critical messages"
echo

# Check 11: Backup status (if configured)
echo "💾 Backup Status"
echo "---------------"
if [[ -f /etc/pve/vzdump.cron ]] && [[ -s /etc/pve/vzdump.cron ]]; then
  echo "Backup jobs configured ✅"
  echo "Last backup logs:"
  ls -lt /var/log/vzdump.log* 2>/dev/null | head -3 || echo "No backup logs found"
else
  echo "No backup jobs configured ❌"
  echo "Consider setting up backups with pbs-utils!"
fi
echo

# Check 12: Security
echo "🔒 Security Check"
echo "----------------"
echo "SSH Root Login: $(grep -E "^PermitRootLogin" /etc/ssh/sshd_config || echo "Default")"
echo "Firewall: $(pve-firewall status 2>/dev/null || echo "Unknown")"
echo "Fail2ban: $(systemctl is-active fail2ban 2>/dev/null || echo "Not installed")"
echo

# Overall health score
echo "🎯 Health Summary"
echo "=================="
SCORE=0
TOTAL=10

# Service check
systemctl is-active pveproxy >/dev/null 2>&1 && ((SCORE++))
# Storage check
[[ $(df / | tail -1 | awk '{print $5}' | sed 's/%//') -lt 90 ]] && ((SCORE++))
# Memory check  
[[ $(free | awk '/^Mem:/ {print ($2-$7)/$2*100}') < 90 ]] && ((SCORE++))
# Load check
[[ $(uptime | awk -F'load average:' '{print $2}' | awk -F, '{print $1}' | tr -d ' ') < $(nproc) ]] && ((SCORE++))
# Network check
ping -c1 8.8.8.8 >/dev/null 2>&1 && ((SCORE++))
# Log check
! journalctl -p crit -n 1 --no-pager -q >/dev/null 2>&1 && ((SCORE++))
# Disk I/O check
[[ $(iostat -x 1 1 2>/dev/null | tail -1 | awk '{print $10}' | cut -d. -f1 2>/dev/null || echo 0) -lt 95 ]] && ((SCORE++))
# Process check
[[ $(ps aux | wc -l) -lt 500 ]] && ((SCORE++))
# Kernel check
[[ $(uname -r) != *"pve"* ]] || ((SCORE++))
# Temperature check (if available)
[[ ! -f /sys/class/thermal/thermal_zone0/temp ]] || [[ $(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null | head -c2) -lt 80 ]] && ((SCORE++))

PERCENTAGE=$((SCORE * 100 / TOTAL))

if [[ $PERCENTAGE -ge 80 ]]; then
  echo "Overall Health: ✅ Excellent ($PERCENTAGE%)"
elif [[ $PERCENTAGE -ge 60 ]]; then
  echo "Overall Health: ⚠️  Good ($PERCENTAGE%)" 
elif [[ $PERCENTAGE -ge 40 ]]; then
  echo "Overall Health: ⚠️  Fair ($PERCENTAGE%)"
else
  echo "Overall Health: ❌ Poor ($PERCENTAGE%)"
fi

echo
echo "Health check complete - $(date)"
echo "Log saved to: $LOG_FILE"

log_info "Health check completed with score: $PERCENTAGE%"