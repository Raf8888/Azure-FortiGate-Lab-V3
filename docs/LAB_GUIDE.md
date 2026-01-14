# 📖 Lab Guide - Azure FortiGate Lab V3

Step-by-step walkthrough for deploying and using the FortiGate lab environment.

---

## 📋 Prerequisites

1. **Azure Subscription** with sufficient quota
2. **Azure CLI** installed and configured
3. **PowerShell 7+** recommended

### Verify Prerequisites
```powershell
# Check Azure CLI
az version

# Login to Azure
az login

# Verify subscription
az account show --query name -o tsv
```

---

## 🚀 Deployment

### Step 1: Clone/Navigate to Project
```powershell
cd "C:\path\to\Azure-FortiGate-Lab-V3"
```

### Step 2: Deploy Infrastructure
```powershell
cd scripts
.\Deploy-Lab.ps1
```

**Expected Output:**
```
========================================
  Azure FortiGate Lab V3 - Deployment
========================================

Configuration Loaded:
  Location: eastus
  HQ RG: rg-fgtlab-hq
  Branch RG: rg-fgtlab-branch
  FortiGate Size: Standard_F4s_v2

Compiling Bicep template...
  Compiled: ..\bicep\site.json

--- Deploying HQ ---
  Creating RG: rg-fgtlab-hq
  Submitting deployment: HQ-deploy-20260114-1130
  Deployment Accepted: Accepted
  Waiting for deployment...
    Status: Running
    Status: Succeeded
  HQ Deployment SUCCEEDED!

--- Deploying Branch ---
  ...
```

**Duration:** ~10-15 minutes

### Step 3: Configure VPN
```powershell
.\Configure-VPN.ps1
```

### Step 4: Verify Connectivity
```powershell
.\Verify-Lab.ps1
```

---

## 🖥️ Accessing Resources

### FortiGate Web GUI
```
https://<FortiGate-Mgmt-IP>
Username: fgtadmin
Password: LabNet!2025xY
```

### SSH to FortiGate
```bash
ssh fgtadmin@<FortiGate-Mgmt-IP>
```

### SSH to Spoke VM (via FortiGate)
1. First, SSH to FortiGate
2. Then connect to Spoke VM:
```bash
# HQ Spoke VM
ssh azureuser@10.1.1.4

# Branch Spoke VM
ssh azureuser@10.201.1.4
```

---

## 🔍 Verification Commands

### On FortiGate CLI
```bash
# Check VPN tunnel status
diagnose vpn ike status

# List active tunnels
diagnose vpn tunnel list

# View routing table
get router info routing-table all

# Check interfaces
get system interface
```

### On Spoke VM
```bash
# Ping remote site
ping 10.201.1.4  # From HQ to Branch
ping 10.1.1.4    # From Branch to HQ

# Traceroute
tracepath 10.201.1.4
```

---

## 🔧 Troubleshooting

### VPN Tunnel Not Coming Up

1. **Check Phase 1:**
   ```bash
   diagnose vpn ike gateway list
   ```

2. **Restart Tunnel:**
   ```bash
   diagnose vpn ike gateway flush
   diagnose vpn tunnel up to-branch  # or to-hq
   ```

3. **Check Logs:**
   ```bash
   diagnose debug application ike -1
   diagnose debug enable
   # Wait for output...
   diagnose debug disable
   ```

### Ping Fails Between Sites

1. Verify VPN tunnel is UP
2. Check routing:
   ```bash
   get router info routing-table all | grep 10.200
   ```
3. Check firewall policies:
   ```bash
   diagnose firewall iprope list
   ```

---

## 🧹 Cleanup

To delete all lab resources:
```powershell
.\Destroy-Lab.ps1
```

Or with force (no prompt):
```powershell
.\Destroy-Lab.ps1 -Force
```

---

## 📚 Additional Resources

- [FortiGate Admin Guide](https://docs.fortinet.com/product/fortigate/7.4)
- [Azure VNet Peering](https://learn.microsoft.com/en-us/azure/virtual-network/virtual-network-peering-overview)
- [FortiGate IPsec VPN](https://docs.fortinet.com/document/fortigate/7.4.0/administration-guide/913270/ipsec-vpn)
