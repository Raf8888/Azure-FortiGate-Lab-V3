# Azure FortiGate Lab V3

Automated Azure FortiGate lab with Hub-Spoke topology and Site-to-Site VPN.

## 🚀 Quick Start

```powershell
# Login to Azure
az login

# Deploy HQ (Site A)
cd Azure-FortiGate-Lab-V3\scripts
.\Deploy-Lab.ps1

# Deploy Branch (Site B)
.\Deploy-Lab.ps1 -SiteB

# Configure VPN between sites
.\Configure-VPN.ps1

# Verify connectivity
.\Verify-Lab.ps1
```

## 📁 Structure

```
Azure-FortiGate-Lab-V3/
├── config/
│   ├── lab.json      # HQ site config
│   └── site-b.json   # Branch site config
├── bicep/
│   ├── site.bicep    # Site orchestrator
│   └── modules/      # Reusable modules
├── scripts/
│   ├── Deploy-Lab.ps1
│   ├── Configure-VPN.ps1
│   └── Verify-Lab.ps1
└── docs/
```

## 🔑 Credentials

| Resource | Username | Password |
|----------|----------|----------|
| FortiGate | `fgtadmin` | `LabNet!2025xY` |
| Linux VMs | `azureuser` | `LabNet!2025xY` |
| SSL VPN | `vpnuser` | `VpnUser123!` |

## 🌐 Network

| Site | Hub VNet | Spoke VNet |
|------|----------|------------|
| HQ | `10.200.0.0/16` | `10.201.0.0/16` |
| Branch | `10.210.0.0/16` | `10.211.0.0/16` |

## � Architecture

- **2 NICs per FortiGate** (WAN + LAN)
- **1 Public IP** per FortiGate
- **2 NSGs** per site (WAN + LAN)
- **Hub-Spoke peering** with UDR routing
- **S2S VPN** between sites
