// network-spoke.bicep
// Creates Spoke VNet with workload subnet, route table, peering, and VM
//
// Purpose: Deploys the spoke infrastructure including the workload VM and UDRs.
// Key configurations: UDR 0.0.0.0/0 -> FortiGate LAN.
// Author: Azure FortiGate Lab V3
// Date: 2026-01-15

param location string
param vnetName string
param addressPrefix string
param subnetName string
param subnetPrefix string
param hubVnetId string
param fgtLanIp string
param adminUsername string
@secure()
param adminPassword string
param vmName string
param vmSize string

// Optional: Remote spoke subnet for cross-VPN routing (set in site.bicep based on site config)
param remoteSpokePrefix string = ''

// Route table to send all traffic through FortiGate
resource rtSpoke 'Microsoft.Network/routeTables@2023-04-01' = {
  name: 'rt-spoke'
  location: location
  properties: {
    disableBgpRoutePropagation: true
    routes: concat([
      {
        name: 'Default'
        properties: {
          addressPrefix: '0.0.0.0/0'
          nextHopType: 'VirtualAppliance'
          nextHopIpAddress: fgtLanIp
        }
      }
    ], remoteSpokePrefix != '' ? [
      {
        name: 'ToRemoteSpoke'
        properties: {
          addressPrefix: remoteSpokePrefix
          nextHopType: 'VirtualAppliance'
          nextHopIpAddress: fgtLanIp
        }
      }
    ] : [])
  }
}

// Spoke VNet
resource spokeVnet 'Microsoft.Network/virtualNetworks@2023-04-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [addressPrefix]
    }
    subnets: [
      {
        name: subnetName
        properties: {
          addressPrefix: subnetPrefix
          routeTable: {
            id: rtSpoke.id
          }
        }
      }
    ]
  }
}

// Peering: Spoke -> Hub
resource peeringSpokeToHub 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2023-04-01' = {
  parent: spokeVnet
  name: 'spoke-to-hub'
  properties: {
    remoteVirtualNetwork: {
      id: hubVnetId
    }
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: true
    // For NVA transit, we don't need useRemoteGateways
    useRemoteGateways: false
  }
}

// Spoke VM NIC
resource spokeNic 'Microsoft.Network/networkInterfaces@2023-04-01' = {
  name: 'nic-${vmName}'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: spokeVnet.properties.subnets[0].id
          }
        }
      }
    ]
  }
}

// Spoke Linux VM
resource spokeVm 'Microsoft.Compute/virtualMachines@2023-03-01' = {
  name: vmName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    storageProfile: {
      imageReference: {
        publisher: 'Canonical'
        offer: '0001-com-ubuntu-server-jammy'
        sku: '22_04-lts-gen2'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: spokeNic.id
        }
      ]
    }
  }
}

output vnetId string = spokeVnet.id
output vmPrivateIp string = spokeNic.properties.ipConfigurations[0].properties.privateIPAddress
