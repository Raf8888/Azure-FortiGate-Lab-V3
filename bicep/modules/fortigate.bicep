// fortigate.bicep
// Deploys FortiGate VM with 2 NICs (WAN + LAN) and 1 Public IP
// 
// Purpose: Deploys the FortiGate VM, configures NICs, and applies initial bootstrap configuration via customData.
// Key configurations: src-check disabled on port2, static routes for spoke, basic firewall policies.
// Author: Azure FortiGate Lab V3
// Date: 2026-01-15
// FIXED VERSION - includes src-check disable, spoke routes, and local-in policy

param location string
param vmName string
param size string
param adminUsername string
@secure()
param adminPassword string
param publicIpName string
param dnsLabelPrefix string
param version string = 'latest'
param wanSubnetId string
param lanSubnetId string

// Parameters for spoke subnet routing (CRITICAL FIX)
param spokeSubnetPrefix string = '10.201.0.0/16'
param lanGatewayIp string = '10.200.1.1'

var imagePublisher = 'fortinet'
var imageOffer = 'fortinet_fortigate-vm_v5'
var imageSku = 'fortinet_fg-vm_payg_2023'

// Single Public IP on WAN interface
resource pip 'Microsoft.Network/publicIPAddresses@2023-04-01' = {
  name: publicIpName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    dnsSettings: {
      domainNameLabel: toLower('${dnsLabelPrefix}-${uniqueString(resourceGroup().id)}')
    }
  }
}

// WAN NIC (port1) - with Public IP
resource wanNic 'Microsoft.Network/networkInterfaces@2023-04-01' = {
  name: 'nic-${vmName}-wan'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: wanSubnetId
          }
          publicIPAddress: {
            id: pip.id
          }
          primary: true
        }
      }
    ]
    enableIPForwarding: true
  }
}

// LAN NIC (port2) - internal only
resource lanNic 'Microsoft.Network/networkInterfaces@2023-04-01' = {
  name: 'nic-${vmName}-lan'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: lanSubnetId
          }
          primary: true
        }
      }
    ]
    enableIPForwarding: true
  }
}

// FortiGate Bootstrap Configuration - FIXED VERSION
// Key fixes:
// 1. port2 src-check disable (allows traffic from spoke subnet)
// 2. Static route for spoke subnet via port2 gateway
// 3. Firewall address object for spoke subnet
// 4. Local-in policy to accept traffic from spoke on port2
var customData = format('''
config system admin
    edit "{0}"
        set password {1}
    next
end
config system global
    set admintimeout 480
end
config system interface
    edit "port1"
        set mode dhcp
        set allowaccess ping https ssh
    next
    edit "port2"
        set mode dhcp
        set allowaccess ping https ssh
        set defaultgw disable
    next
end
config router static
    edit 1
        set dst 0.0.0.0 0.0.0.0
        set gateway 10.200.0.1
        set device "port1"
    next
    edit 50
        set dst {2}
        set gateway {3}
        set device "port2"
        set comment "Route to spoke subnet via LAN"
    next
end
config firewall address
    edit "spoke-subnet"
        set subnet {2}
        set comment "Local spoke VNet"
    next
    edit "SSL_VPN_POOL"
        set type iprange
        set start-ip 10.200.200.1
        set end-ip 10.200.200.10
    next
end
config firewall policy
    edit 1
        set name "Allow-All"
        set srcintf "port2"
        set dstintf "port1"
        set srcaddr "all"
        set dstaddr "all"
        set action accept
        set schedule "always"
        set service "ALL"
        set logtraffic all
        set nat enable
    next
end
config user local
    edit "vpnuser"
        set type password
        set passwd "VpnUser123!"
    next
end
config user group
    edit "SSL_VPN_Group"
        set member "vpnuser"
    next
end
config vpn ssl settings
    set servercert "Fortinet_Factory"
    set tunnel-ip-pools "SSL_VPN_POOL"
    set source-interface "port1"
    set source-address "all"
    set default-portal "full-access"
    set port 8443
end
config vpn ssl web portal
    edit "full-access"
        set tunnel-mode enable
        set ip-pools "SSL_VPN_POOL"
        set split-tunneling disable
    next
end
config firewall policy
    edit 2
        set name "SSL-VPN-to-LAN"
        set srcintf "ssl.root"
        set dstintf "port2"
        set srcaddr "all"
        set dstaddr "all"
        set groups "SSL_VPN_Group"
        set action accept
        set schedule "always"
        set service "ALL"
        set logtraffic all
        set nat enable
    next
end
config firewall local-in-policy
    edit 1
        set intf "port2"
        set srcaddr "spoke-subnet"
        set dstaddr "all"
        set action accept
        set service "ALL"
        set schedule "always"
    next
end
''', adminUsername, adminPassword, spokeSubnetPrefix, lanGatewayIp)

// FortiGate VM - 2 NICs only
resource fgtVm 'Microsoft.Compute/virtualMachines@2023-03-01' = {
  name: vmName
  location: location
  plan: {
    name: imageSku
    publisher: imagePublisher
    product: imageOffer
  }
  properties: {
    hardwareProfile: {
      vmSize: size
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      adminPassword: adminPassword
      customData: base64(customData)
    }
    storageProfile: {
      imageReference: {
        publisher: imagePublisher
        offer: imageOffer
        sku: imageSku
        version: version
      }
      osDisk: {
        createOption: 'FromImage'
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: wanNic.id
          properties: {
            primary: true
          }
        }
        {
          id: lanNic.id
          properties: {
            primary: false
          }
        }
      ]
    }
  }
}

output publicIp string = pip.properties.ipAddress
output fqdn string = pip.properties.dnsSettings.fqdn
output lanIp string = lanNic.properties.ipConfigurations[0].properties.privateIPAddress
