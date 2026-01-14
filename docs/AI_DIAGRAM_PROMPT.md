# AI Diagram Prompt - Azure FortiGate Lab V3

Use this prompt with diagram generation tools (e.g., Mermaid, Draw.io AI, Lucidchart AI) to create architecture diagrams.

---

## 📊 Network Architecture Diagram Prompt

```
Create a professional network architecture diagram for an Azure FortiGate VPN lab with the following specifications:

TOPOLOGY:
- Two Azure Resource Groups representing two sites (HQ and Branch)
- Each site has a Hub-Spoke VNet topology
- Sites are connected via IPsec Site-to-Site VPN

SITE A (HQ) - rg-fgtlab-hq:
- Hub VNet: 10.0.0.0/16 with subnets:
  - External: 10.0.1.0/24 (FortiGate WAN, Public IP)
  - Internal: 10.0.2.0/24 (FortiGate LAN)
  - HA-Sync: 10.0.3.0/24
  - Mgmt: 10.0.4.0/24 (Management Public IP)
- Spoke VNet: 10.1.0.0/16
  - Workload: 10.1.1.0/24 (Linux VM)
- FortiGate VM: fgt-hq-01 (Standard_F4s_v2, 4 NICs)
- VNet Peering between Hub and Spoke
- SSL VPN enabled on port 8443

SITE B (Branch) - rg-fgtlab-branch:
- Hub VNet: 10.200.0.0/16 with subnets:
  - External: 10.200.1.0/24
  - Internal: 10.200.2.0/24
  - HA-Sync: 10.200.3.0/24
  - Mgmt: 10.200.4.0/24
- Spoke VNet: 10.201.0.0/16
  - Workload: 10.201.1.0/24 (Linux VM)
- FortiGate VM: fgt-branch-01

CONNECTIVITY:
- IPsec VPN tunnel between HQ (10.0.1.x) and Branch (10.200.1.x)
- AES128-SHA256 encryption
- Traffic flows: HQ Spoke <-> HQ FortiGate <-> VPN <-> Branch FortiGate <-> Branch Spoke

ROUTING:
- Spoke VMs route all traffic through FortiGate (0.0.0.0/0 -> FGT LAN IP)
- FortiGates have static routes to remote site via VPN tunnel

VISUAL STYLE:
- Use Azure icons for VNets, VMs, and network components
- Show FortiGate with firewall icon
- Use dashed lines for VPN tunnel
- Use solid lines for peering
- Color code: HQ = Blue, Branch = Green, VPN = Orange
- Include IP addresses in labels
```

---

## 📋 Table Summary Prompt

```
Create a comprehensive table summarizing the Azure FortiGate Lab V3 environment:

| Site | Resource Group | VNet | Address Space | Key Resources |
|------|----------------|------|---------------|---------------|
| HQ | rg-fgtlab-hq | vnet-hq-hub | 10.0.0.0/16 | FortiGate, 4 subnets |
| HQ | rg-fgtlab-hq | vnet-hq-spoke | 10.1.0.0/16 | Linux workload VM |
| Branch | rg-fgtlab-branch | vnet-branch-hub | 10.200.0.0/16 | FortiGate, 4 subnets |
| Branch | rg-fgtlab-branch | vnet-branch-spoke | 10.201.0.0/16 | Linux workload VM |

CREDENTIALS TABLE:
| Resource | Username | Password | Purpose |
|----------|----------|----------|---------|
| FortiGate | fgtadmin | LabNet!2025xY | Admin access |
| Linux VMs | azureuser | LabNet!2025xY | SSH access |
| SSL VPN | vpnuser | VpnUser123! | Remote access |

SUBNET DETAIL TABLE (HQ):
| Subnet | CIDR | Purpose | Connected NIC |
|--------|------|---------|---------------|
| snet-hq-external | 10.0.1.0/24 | FortiGate WAN | port1 |
| snet-hq-internal | 10.0.2.0/24 | FortiGate LAN | port2 |
| snet-hq-hasync | 10.0.3.0/24 | HA Sync | port3 |
| snet-hq-mgmt | 10.0.4.0/24 | Management | port4 |
| snet-hq-workload | 10.1.1.0/24 | Spoke VM | - |
```

---

## 🔄 Flow Diagram Prompt

```
Create a data flow diagram showing traffic between HQ Spoke VM and Branch Spoke VM:

FLOW PATH (HQ to Branch):
1. HQ Spoke VM (10.1.1.4) sends packet to 10.201.1.4
2. Packet hits UDR (route table) -> Next hop: 10.0.2.4 (FortiGate LAN)
3. FortiGate HQ receives on port2
4. FortiGate applies policy "VPN-to-Branch"
5. Matches route: 10.201.0.0/16 via "to-branch" interface
6. Packet encrypted with IPsec (AES128-SHA256)
7. Sent over internet via port1 to Branch public IP
8. FortiGate Branch receives, decrypts
9. Applies policy "HQ-to-LAN"
10. Routes to port2 -> 10.201.1.4
11. Branch Spoke VM receives packet

Show this as a step-by-step flow with network boundaries and encryption points highlighted.
```

---

## 🎨 Mermaid Diagram Code

```mermaid
graph TB
    subgraph "Azure Region: East US"
        subgraph "rg-fgtlab-hq [Site HQ]"
            HUB_A[Hub VNet<br/>10.0.0.0/16]
            FGT_A[FortiGate HQ<br/>fgt-hq-01]
            SPOKE_A[Spoke VNet<br/>10.1.0.0/16]
            VM_A[vm-hq-workload<br/>10.1.1.x]
            
            HUB_A --> FGT_A
            HUB_A <-.Peering.-> SPOKE_A
            SPOKE_A --> VM_A
        end
        
        subgraph "rg-fgtlab-branch [Site Branch]"
            HUB_B[Hub VNet<br/>10.200.0.0/16]
            FGT_B[FortiGate Branch<br/>fgt-branch-01]
            SPOKE_B[Spoke VNet<br/>10.201.0.0/16]
            VM_B[vm-branch-workload<br/>10.201.1.x]
            
            HUB_B --> FGT_B
            HUB_B <-.Peering.-> SPOKE_B
            SPOKE_B --> VM_B
        end
    end
    
    FGT_A <==IPsec VPN==> FGT_B
    
    CLIENT((SSL VPN Client)) -.-> FGT_A
```
