---
description: Use SSH/CLI for all FortiGate firewall configuration and verification
---

# FortiGate SSH Configuration Workflow

## User Preference
**Always use SSH/CLI** for FortiGate firewall operations instead of Web GUI.

## How to Connect via SSH

```powershell
# HQ FortiGate
ssh fgtadmin@<HQ_PUBLIC_IP>

# Branch FortiGate  
ssh fgtadmin@<BRANCH_PUBLIC_IP>
```

Password: `LabNet!2025xY`

## Common Verification Commands

```bash
# VPN Status
diagnose vpn ike status
diagnose vpn tunnel list

# Routing Table
get router info routing-table all

# Firewall Policies
show firewall policy

# Interface Status
get system interface

# Packet Capture
diagnose sniffer packet any "icmp" 4 5
```

## Applying VPN Configuration
1. SSH into FortiGate
2. Copy/paste config from `docs/vpn-config-*.txt`
3. Verify with `diagnose vpn ike status`
