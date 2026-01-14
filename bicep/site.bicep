// site.bicep
// Orchestrates complete site deployment matching Azure-FortiGate-Bicep-Lab
// Deployed at Resource Group scope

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

// 2. FortiGate (2 NICs, 1 PIP)
module fortigate 'modules/fortigate.bicep' = {
  name: 'fortigate'
  dependsOn: [hubNetwork]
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
  }
}

// 3. Spoke Network + VM
module spokeNetwork 'modules/network-spoke.bicep' = {
  name: 'spoke-network'
  dependsOn: [fortigate]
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
  dependsOn: [spokeNetwork]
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
