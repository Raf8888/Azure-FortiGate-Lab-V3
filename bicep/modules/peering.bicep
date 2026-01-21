// peering.bicep
// Creates VNet Peering relationship
//
// Purpose: Establishes peering between two VNets with traffic forwarding enabled.
// Author: Azure FortiGate Lab V3
// Date: 2026-01-15
// Creates Hub-to-Spoke peering (reverse direction)

param hubVnetName string
param spokeVnetId string

resource hubVnet 'Microsoft.Network/virtualNetworks@2023-04-01' existing = {
  name: hubVnetName
}

resource peerHubToSpoke 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2023-04-01' = {
  parent: hubVnet
  name: 'hub-to-spoke'
  properties: {
    remoteVirtualNetwork: {
      id: spokeVnetId
    }
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: true
    allowGatewayTransit: false
  }
}
