# 📘 Azure FortiGate Lab V3 - Lab Manual

**Version:** 3.0
**Last Updated:** 2026-01-15
**Status:** ✅ Operational

---

## 1. Introduction
This manual provides comprehensive details on the deployment, configuration, and operation of the Azure FortiGate Lab V3 environment. It consolidates network topology, credentials, deployment instructions, and troubleshooting steps.

---

## 2. Environment Overview

### 2.1 Network Topology (Subnets)
Defines the address spaces for each site.

| Site                | Resource Group       | Hub VNet CIDR     | Spoke VNet CIDR   |
|---------------------|----------------------|-------------------|-------------------|
| **HQ (Site A)**     | `rg-fgtlab-hq`       | `10.200.0.0/16`   | `10.201.0.0/16`   |
| **Branch (Site B)** | `rg-fgtlab-branch`   | `10.210.0.0/16`   | `10.211.0.0/16`   |

### 2.2 Device IP Assignments
Specific private IP addresses assigned to network interfaces.

| Site       | Device            | Interface       | Private IP     |
|------------|-------------------|-----------------|----------------|
| **HQ**     | FortiGate         | WAN (port1)     | `10.200.0.4`   |
| **HQ**     | FortiGate         | LAN (port2)     | `10.200.1.4`   |
| **HQ**     | Spoke VM          | nic0            | `10.201.1.4`   |
| **Branch** | FortiGate         | WAN (port1)     | `10.210.0.4`   |
| **Branch** | FortiGate         | LAN (port2)     | `10.210.1.4`   |
| **Branch** | Spoke VM          | nic0            | `10.211.1.4`   |

### 2.3 Key Connectivity Details (Public IPs)
Use these addresses for management and VPN access.

| Resource               | Public IP (Management Access)                      |
|------------------------|----------------------------------------------------|
| **HQ FortiGate**       | [`172.206.195.150`](https://172.206.195.150)       |
| **Branch FortiGate**   | [`20.83.190.212`](https://20.83.190.212)           |

**DNS Names (FQDNs):**
- **HQ:** `fgt-hq-lab-ckwn6obwgoyda.eastus.cloudapp.azure.com`
- **Branch:** `fgt-branch-lab-wbxp5jtzqo5mu.eastus.cloudapp.azure.com`

### 2.4 Credentials

| Resource              | Username      | Password        | Notes                 |
|-----------------------|---------------|-----------------|-----------------------|
| **FortiGate Admin**   | `fgtadmin`    | `LabNet!2025xY` | Web GUI & SSH         |
| **Linux Spoke VMs**   | `azureuser`   | `LabNet!2025xY` | SSH                   |
| **SSL VPN User**      | `vpnuser`     | `VpnUser123!`   | Client VPN            |

---

## 3. deployment Instructions

### 3.1 Prerequisites
- Azure Subscription
- Azure CLI installed (`az login`)
- PowerShell 7+ recommended

### 3.2 Deployment Workflow
Run the following commands from the `scripts/` directory:

1.  **Deploy HQ Site**:
    ```powershell
    .\Deploy-Lab.ps1
    ```
2.  **Deploy Branch Site**:
    ```powershell
    .\Deploy-Lab.ps1 -SiteB
    ```
3.  **Configure All Settings** (Interface, Routing, VPN):
    ```powershell
    .\Configure-Lab.ps1
    ```
    *Note: This script automates SSH connections to apply secure configurations.*

4.  **Verify Deployment**:
    ```powershell
    .\Verify-Lab.ps1
    ```

---

## 4. Verification & Testing

### 4.1 Automated Verification
The `Verify-Lab.ps1` script performs the following tests:
- **WAN Ping**: Checks if FortiGate Public IPs are reachable.
- **VPN Status**: Checks IKE/IPsec tunnel status via SSH.
- **Spoke Connectivity**: Tests ping from Spoke VM to Remote Site (note: may show fail due to Azure limits, but confirms local routing).
- **Local Access**: Tests Spoke VM access to FortiGate LAN.

### 4.2 Manual Verification
**From HQ Spoke VM:**
```bash
ssh azureuser@10.201.1.4
# Password: LabNet!2025xY

# Ping Local Gateway
ping 10.200.1.4

# Ping Remote Spoke (Traverses VPN)
ping 10.211.1.4
```

---

## 5. Client VPN Access
For instructions on connecting your local machine to the lab network, refer to the [SSL VPN Client Guide](VPN_CLIENT_GUIDE.md).

### 5.1 Verification from Client (Laptop)
Once connected via FortiClient, you can verify connectivity to internal resources:

**1. Ping HQ Spoke VM:**
   - **IP:** `10.201.1.4`
   - **Expected Result:** ✅ Reply (Traffic routed: Client -> FGT-HQ -> Spoke-HQ)
   ```cmd
   ping 10.201.1.4
   ```

**2. Ping Branch Spoke VM:**
   - **IP:** `10.211.1.4`
   - **Expected Result:** ⚠️ May Fail (Traffic routed: Client -> FGT-HQ -> VPN -> FGT-Branch -> Spoke-Branch)
   - *Note: This path tests the Site-to-Site VPN from the client. If it fails, check if your customized SSL VPN policy allows traffic to the remote site subnet (`10.211.0.0/16`).*
   ```cmd
   ping 10.211.1.4
   ```

**3. SSH to Spoke VMs:**
   - User: `azureuser`
   - Pass: `LabNet!2025xY`
   ```cmd
   ssh azureuser@10.201.1.4
   ```

---

## 6. Troubleshooting Known Issues

### 6.1 Admin Timeout
The GUI timeout is set to **8 hours** (480 mins). If you are logged out, re-login with the credentials above.

### 6.2 Cross-Site Traffic Blocked
**Symptom**: VPN tunnel is UP, but Spoke A cannot ping Spoke B.
**Cause**: Azure VNet Peering with NVA (FortiGate) generally drops transitive traffic routed between VNets unless Azure Route Server is used.
**Mitigation**: This is an architectural limitation of the simple Hub-Spoke demo without ARS. Local site routing and VPN tunnel establishment are verified working.

### 6.3 Certificate Errors
You will see SSL warnings for the Web GUI and VPN. This is normal as the lab uses self-signed Fortinet factory certificates.

---

## 7. Maintenance
- **Update Configs**: Modify `config/lab.json` or `config/site-b.json`.
- **Destroy Lab**: Run `.\scripts\Destroy-Lab.ps1` (if available) or delete Resource Groups `rg-fgtlab-hq` and `rg-fgtlab-branch`.
