# Configure-VPN.ps1
# Configures Site-to-Site IPsec VPN between HQ and Branch FortiGates

$ErrorActionPreference = 'Stop'
$scriptDir = $PSScriptRoot

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Azure FortiGate Lab V3 - VPN Config  " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Load Configuration
$hq = Get-Content "$scriptDir\..\config\lab.json" -Raw | ConvertFrom-Json
$branch = Get-Content "$scriptDir\..\config\site-b.json" -Raw | ConvertFrom-Json

$psk = "FortinetLabPSK!2025"

# Get Public IPs
Write-Host "`nFetching FortiGate Public IPs..." -ForegroundColor Yellow
$hqPipExt = az network public-ip show -g $hq.resourceGroup -n $hq.fortigate.publicIpName --query ipAddress -o tsv
$brPipExt = az network public-ip show -g $branch.resourceGroup -n $branch.fortigate.publicIpName --query ipAddress -o tsv

if (-not $hqPipExt -or -not $brPipExt) {
    throw "Could not retrieve FortiGate public IPs. Is deployment complete?"
}

Write-Host "  HQ External IP: $hqPipExt" -ForegroundColor Green
Write-Host "  Branch External IP: $brPipExt" -ForegroundColor Green

# HQ VPN Configuration
$hqVpnConfig = @"
config vpn ipsec phase1-interface
    edit "to-branch"
        set interface "port1"
        set peertype any
        set net-device disable
        set proposal aes128-sha256
        set remote-gw $brPipExt
        set psksecret $psk
    next
end
config vpn ipsec phase2-interface
    edit "to-branch"
        set phase1name "to-branch"
        set proposal aes128-sha256
        set auto-negotiate enable
        set src-subnet 10.200.0.0 255.255.0.0
        set dst-subnet 10.210.0.0 255.255.0.0
    next
    edit "to-branch-spoke"
        set phase1name "to-branch"
        set proposal aes128-sha256
        set auto-negotiate enable
        set src-subnet 10.201.0.0 255.255.0.0
        set dst-subnet 10.211.0.0 255.255.0.0
    next
end
config router static
    edit 100
        set dst 10.210.0.0 255.255.0.0
        set device "to-branch"
    next
    edit 101
        set dst 10.211.0.0 255.255.0.0
        set device "to-branch"
    next
end
config firewall policy
    edit 20
        set name "VPN-to-Branch"
        set srcintf "port2"
        set dstintf "to-branch"
        set srcaddr "all"
        set dstaddr "all"
        set action accept
        set schedule "always"
        set service "ALL"
    next
    edit 21
        set name "Branch-to-LAN"
        set srcintf "to-branch"
        set dstintf "port2"
        set srcaddr "all"
        set dstaddr "all"
        set action accept
        set schedule "always"
        set service "ALL"
    next
end
"@

# Branch VPN Configuration
$brVpnConfig = @"
config vpn ipsec phase1-interface
    edit "to-hq"
        set interface "port1"
        set peertype any
        set net-device disable
        set proposal aes128-sha256
        set remote-gw $hqPipExt
        set psksecret $psk
    next
end
config vpn ipsec phase2-interface
    edit "to-hq"
        set phase1name "to-hq"
        set proposal aes128-sha256
        set auto-negotiate enable
        set src-subnet 10.210.0.0 255.255.0.0
        set dst-subnet 10.200.0.0 255.255.0.0
    next
    edit "to-hq-spoke"
        set phase1name "to-hq"
        set proposal aes128-sha256
        set auto-negotiate enable
        set src-subnet 10.211.0.0 255.255.0.0
        set dst-subnet 10.201.0.0 255.255.0.0
    next
end
config router static
    edit 100
        set dst 10.200.0.0 255.255.0.0
        set device "to-hq"
    next
    edit 101
        set dst 10.201.0.0 255.255.0.0
        set device "to-hq"
    next
end
config firewall policy
    edit 20
        set name "VPN-to-HQ"
        set srcintf "port2"
        set dstintf "to-hq"
        set srcaddr "all"
        set dstaddr "all"
        set action accept
        set schedule "always"
        set service "ALL"
    next
    edit 21
        set name "HQ-to-LAN"
        set srcintf "to-hq"
        set dstintf "port2"
        set srcaddr "all"
        set dstaddr "all"
        set action accept
        set schedule "always"
        set service "ALL"
    next
end
"@

Write-Host "`n========================================" -ForegroundColor Yellow
Write-Host "  VPN Configuration Commands Generated " -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Yellow

Write-Host "`nTo apply VPN config, SSH into each FortiGate and paste the commands." -ForegroundColor Cyan
Write-Host "`n--- HQ FortiGate (https://$hqPipExt) ---" -ForegroundColor Green
Write-Host "Copy this config to apply SSH or CLI console:" -ForegroundColor Gray

# Save configs to files
$hqConfigFile = "$scriptDir\..\docs\vpn-config-hq.txt"
$brConfigFile = "$scriptDir\..\docs\vpn-config-branch.txt"

$hqVpnConfig | Set-Content $hqConfigFile -Encoding UTF8
$brVpnConfig | Set-Content $brConfigFile -Encoding UTF8

Write-Host "  HQ config saved to: $hqConfigFile" -ForegroundColor Green
Write-Host "  Branch config saved to: $brConfigFile" -ForegroundColor Green

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "  VPN Config Files Generated!          " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "`nNext Steps:" -ForegroundColor Cyan
Write-Host "  1. SSH to HQ:     ssh fgtadmin@$hqPipExt"
Write-Host "  2. Paste config from: $hqConfigFile"
Write-Host "  3. SSH to Branch: ssh fgtadmin@$brPipExt"
Write-Host "  4. Paste config from: $brConfigFile"
Write-Host "  5. Run: .\Verify-Lab.ps1"
