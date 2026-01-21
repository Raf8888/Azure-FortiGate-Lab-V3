# Azure FortiGate Lab V3

Automated Azure FortiGate lab with Hub-Spoke topology and Site-to-Site VPN.

## 🚀 Quick Start

```powershell
# Login to Azure
az login

# 1. Deploy HQ (Site A)
cd Azure-FortiGate-Lab-V3\scripts
.\Deploy-Lab.ps1

# 2. Deploy Branch (Site B)
.\Deploy-Lab.ps1 -SiteB

# 3. Configure EVERYTHING (Interfaces + VPN + Routes)
.\Configure-Lab.ps1

# 4. Verify connectivity
.\Verify-Lab.ps1
```

## 📖 Documentation
- [📘 Lab Manual (Deployment & Ops)](docs/LAB_MANUAL.md) <- **Start Here**
- [🔐 FortiClient VPN Guide](docs/VPN_CLIENT_GUIDE.md) <- **For End Users**

## 📁 Repository Structure

```
Azure-FortiGate-Lab-V3/
├── config/
│   ├── lab.json      # HQ site configuration
│   └── site-b.json   # Branch site configuration
├── bicep/
│   ├── site.bicep    # Main site orchestrator
│   └── modules/      # Reusable Bicep modules
│       ├── fortigate.bicep
│       ├── network-hub.bicep
│       ├── network-spoke.bicep
│       └── peering.bicep
├── scripts/
│   ├── Deploy-Lab.ps1    # Deploys Bicep templates
│   ├── Configure-Lab.ps1 # Post-deployment config (SSH based)
│   └── Verify-Lab.ps1    # Comprehensive verification suite
└── docs/
```

## 🔑 Credentials

| Resource | Username | Password |
|----------|----------|----------|
| FortiGate | `fgtadmin` | `LabNet!2025xY` |
| Linux VMs | `azureuser` | `LabNet!2025xY` |

## 🌐 Network Topology

| Site | Hub VNet | Spoke VNet | FGT WAN | FGT LAN |
|------|----------|------------|---------|---------|
| HQ | `10.200.0.0/16` | `10.201.0.0/16` | `10.200.0.4` | `10.200.1.4` |
| Branch | `10.210.0.0/16` | `10.211.0.0/16` | `10.210.0.4` | `10.210.1.4` |

## ⚠️ Known Limitations

**Cross-Site Spoke-to-Spoke Connectivity**
- The Site-to-Site VPN tunnel establishes correctly (IKEv2).
- Local access (Spoke -> Local FGT) works.
- Cross-site traffic (Spoke A -> Spoke B) may stay blocked due to Azure NVA transit limitations with VNet Peering.
- **Workaround:** For production, use Azure Route Server or a single VNet topology.

## 🛠️ Maintenance

- **Update Config:** Edit `config/lab.json` or `config/site-b.json`.
- **Troubleshoot:** Use `Verify-Lab.ps1` to check status of all components.
