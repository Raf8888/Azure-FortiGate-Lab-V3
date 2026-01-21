// site.bicep
// Main orchestration module for a single site (HQ or Branch)
//
// Purpose: Deploys all resources for a site: Hub VNet, FortiGate VM, Spoke VNet, and Peerings.
// Parameters: Standardized config objects for Hub, FortiGate, and Spoke.
// Author: Azure FortiGate Lab V3
// Date: 2026-01-15

param location string
param hubConfig object
param fgtConfig object
param spokeConfig object

// 1. Hub Network (2 subnets, 2 NSGs)
module hubNetwork 'modules/network-hub.bicep' = {
  name: 'hub-network'
  params: {
    location: location
    vnetName: hubConfig.vnetName
    addressPrefix: hubConfig.addressPrefix
    subnets: hubConfig.subnets
  }
}

// 2. FortiGate (2 NICs, 1 PIP) - FIXED: pass spoke subnet for routing
module fortigate 'modules/fortigate.bicep' = {
  name: 'fortigate'
  dependsOn: []
  params: {
    location: location
    vmName: fgtConfig.vmName
    size: fgtConfig.size
    version: fgtConfig.version
    adminUsername: fgtConfig.adminUsername
    adminPassword: fgtConfig.adminPassword
    publicIpName: fgtConfig.publicIpName
    dnsLabelPrefix: fgtConfig.dnsLabelPrefix
    wanSubnetId: hubNetwork.outputs.wanSubnetId
    lanSubnetId: hubNetwork.outputs.lanSubnetId
    // CRITICAL: Pass spoke subnet for FortiGate routing config
    spokeSubnetPrefix: spokeConfig.addressPrefix
    // FIXED: cidrHost(prefix, 0) returns first host (.1) which is Azure gateway
    lanGatewayIp: cidrHost(hubConfig.subnets.lan.prefix, 0)
  }
}

// 3. Spoke Network + VM
module spokeNetwork 'modules/network-spoke.bicep' = {
  name: 'spoke-network'
  dependsOn: []
  params: {
    location: location
    vnetName: spokeConfig.vnetName
    addressPrefix: spokeConfig.addressPrefix
    subnetName: spokeConfig.subnet.name
    subnetPrefix: spokeConfig.subnet.prefix
    hubVnetId: hubNetwork.outputs.vnetId
    fgtLanIp: fortigate.outputs.lanIp
    vmName: spokeConfig.vm.name
    vmSize: spokeConfig.vm.size
    adminUsername: spokeConfig.vm.adminUsername
    adminPassword: fgtConfig.adminPassword
  }
}

// 4. Hub-to-Spoke Peering (reverse direction)
module hubToSpokePeering 'modules/peering.bicep' = {
  name: 'hub-to-spoke-peering'
  dependsOn: []
  params: {
    hubVnetName: hubConfig.vnetName
    spokeVnetId: spokeNetwork.outputs.vnetId
  }
}

// Outputs
output fgtPublicIp string = fortigate.outputs.publicIp
output fgtFqdn string = fortigate.outputs.fqdn
output fgtLanIp string = fortigate.outputs.lanIp
output spokeVmIp string = spokeNetwork.outputs.vmPrivateIp
