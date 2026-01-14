# 🌐 Environment Dashboard

This document serves as the central reference for the Azure FortiGate Lab V3 environment.

---

## 🔑 Credentials Reference

| Resource | Username | Password | Purpose |
|----------|----------|----------|---------|
| **FortiGate Admin** | `fgtadmin` | `LabNet!2025xY` | Web GUI & SSH |
| **Spoke VMs** | `azureuser` | `LabNet!2025xY` | SSH Access |
| **SSL VPN User** | `vpnuser` | `VpnUser123!` | Remote Access |

---

## 🏗️ Site A (HQ)

**Resource Group:** `rg-fgtlab-hq`  
**Location:** East US (`eastus`)

### Access Links
| Resource | URL/IP |
|----------|--------|
| FortiGate GUI | `https://<pip-fgt-hq-mgmt>` |
| FortiGate SSH | `ssh fgtadmin@<pip-fgt-hq-mgmt>` |
| Spoke VM SSH | `ssh azureuser@10.1.1.x` (via VPN/Jumpbox) |

### Network Map
| Component | Address Space |
|-----------|---------------|
| Hub VNet | `10.0.0.0/16` |
| - External Subnet | `10.0.1.0/24` |
| - Internal Subnet | `10.0.2.0/24` |
| - HA Sync Subnet | `10.0.3.0/24` |
| - Mgmt Subnet | `10.0.4.0/24` |
| Spoke VNet | `10.1.0.0/16` |
| - Workload Subnet | `10.1.1.0/24` |

---

## 🏢 Site B (Branch)

**Resource Group:** `rg-fgtlab-branch`  
**Location:** East US (`eastus`)

### Access Links
| Resource | URL/IP |
|----------|--------|
| FortiGate GUI | `https://<pip-fgt-branch-mgmt>` |
| FortiGate SSH | `ssh fgtadmin@<pip-fgt-branch-mgmt>` |
| Spoke VM SSH | `ssh azureuser@10.201.1.x` (via VPN) |

### Network Map
| Component | Address Space |
|-----------|---------------|
| Hub VNet | `10.200.0.0/16` |
| - External Subnet | `10.200.1.0/24` |
| - Internal Subnet | `10.200.2.0/24` |
| - HA Sync Subnet | `10.200.3.0/24` |
| - Mgmt Subnet | `10.200.4.0/24` |
| Spoke VNet | `10.201.0.0/16` |
| - Workload Subnet | `10.201.1.0/24` |

---

## 🔗 Site-to-Site VPN

| Parameter | Value |
|-----------|-------|
| Tunnel Status | ⏳ Pending Deployment |
| Encryption | AES128-SHA256 |
| PSK | `FortinetLabPSK!2025` |

### Connectivity Test
```bash
# From HQ Spoke VM
ping 10.201.1.x

# From Branch Spoke VM
ping 10.1.1.x
```

---

## 📐 Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           AZURE FORTIGATE LAB V3                            │
├─────────────────────────────────┬───────────────────────────────────────────┤
│         SITE A (HQ)             │          SITE B (BRANCH)                  │
│         rg-fgtlab-hq            │          rg-fgtlab-branch                 │
├─────────────────────────────────┼───────────────────────────────────────────┤
│  ┌─────────────────────────┐    │    ┌─────────────────────────┐            │
│  │ Hub VNet 10.0.0.0/16    │    │    │ Hub VNet 10.200.0.0/16  │            │
│  │  ┌─────────────────────┐│    │    │  ┌─────────────────────┐│            │
│  │  │ External: 10.0.1.0  ││◄═══╬════╬══►│ External: 10.200.1.0││            │
│  │  │ Internal: 10.0.2.0  ││  IPsec   │  │ Internal: 10.200.2.0││            │
│  │  │ HA-Sync:  10.0.3.0  ││  VPN     │  │ HA-Sync:  10.200.3.0││            │
│  │  │ Mgmt:     10.0.4.0  ││    │    │  │ Mgmt:     10.200.4.0 ││            │
│  │  └─────────────────────┘│    │    │  └─────────────────────┘│            │
│  │    [FortiGate HQ-01]    │    │    │   [FortiGate Branch-01] │            │
│  └───────────┬─────────────┘    │    └───────────┬─────────────┘            │
│              │ Peering          │                │ Peering                  │
│  ┌───────────▼─────────────┐    │    ┌───────────▼─────────────┐            │
│  │ Spoke VNet 10.1.0.0/16  │    │    │ Spoke VNet 10.201.0.0/16│            │
│  │  Workload: 10.1.1.0/24  │    │    │  Workload: 10.201.1.0/24│            │
│  │      [vm-hq-workload]   │    │    │   [vm-branch-workload]  │            │
│  └─────────────────────────┘    │    └─────────────────────────┘            │
└─────────────────────────────────┴───────────────────────────────────────────┘
```

---

## 🛡️ Firewall Policies

### HQ FortiGate
| ID | Name | Src | Dst | Action |
|----|------|-----|-----|--------|
| 1 | Allow-All | any | any | ACCEPT (NAT) |
| 10 | SSL-VPN-to-LAN | ssl.root | port2 | ACCEPT |
| 20 | VPN-to-Branch | port2 | to-branch | ACCEPT |
| 21 | Branch-to-LAN | to-branch | port2 | ACCEPT |

### Branch FortiGate
| ID | Name | Src | Dst | Action |
|----|------|-----|-----|--------|
| 1 | Allow-All | any | any | ACCEPT (NAT) |
| 20 | VPN-to-HQ | port2 | to-hq | ACCEPT |
| 21 | HQ-to-LAN | to-hq | port2 | ACCEPT |
