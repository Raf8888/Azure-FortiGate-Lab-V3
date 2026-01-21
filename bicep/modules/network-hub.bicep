// network-hub.bicep
// Creates Hub VNet with WAN and LAN subnets
//
// Purpose: Deploys the central Hub VNet where the FortiGate resides.
// Outputs: Subnet IDs for FortiGate NICs.
// Author: Azure FortiGate Lab V3
// Date: 2026-01-15

param location string
param vnetName string
param addressPrefix string
param subnets object // { wan: { name, prefix }, lan: { name, prefix } }

// WAN NSG - allows HTTPS, SSH, SSL-VPN, ICMP, IKE
resource wanNsg 'Microsoft.Network/networkSecurityGroups@2023-04-01' = {
  name: 'nsg-wan'
  location: location
  properties: {
    securityRules: [
      {
        name: 'Allow-HTTPS'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '443'
        }
      }
      {
        name: 'Allow-SSH'
        properties: {
          priority: 110
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '22'
        }
      }
      {
        name: 'Allow-SSL-VPN'
        properties: {
          priority: 115
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '8443'
        }
      }
      {
        name: 'Allow-ICMP'
        properties: {
          priority: 120
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Icmp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
      {
        name: 'Allow-IKE'
        properties: {
          priority: 130
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Udp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '500'
        }
      }
      {
        name: 'Allow-IKE-NATT'
        properties: {
          priority: 131
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Udp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '4500'
        }
      }
    ]
  }
}

// LAN NSG - allows all internal traffic
resource lanNsg 'Microsoft.Network/networkSecurityGroups@2023-04-01' = {
  name: 'nsg-lan'
  location: location
  properties: {
    securityRules: [
      {
        name: 'Allow-All-Inbound'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

// Hub VNet with 2 subnets
resource hubVnet 'Microsoft.Network/virtualNetworks@2023-04-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [addressPrefix]
    }
    subnets: [
      {
        name: subnets.wan.name
        properties: {
          addressPrefix: subnets.wan.prefix
          networkSecurityGroup: {
            id: wanNsg.id
          }
        }
      }
      {
        name: subnets.lan.name
        properties: {
          addressPrefix: subnets.lan.prefix
          networkSecurityGroup: {
            id: lanNsg.id
          }
        }
      }
    ]
  }
}

output vnetId string = hubVnet.id
output wanSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnets.wan.name)
output lanSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnets.lan.name)
