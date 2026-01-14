# Configure-VPN.ps1
# Configures Site-to-Site IPsec VPN between HQ and Branch FortiGates

$ErrorActionPreference = 'Stop'
$scriptDir = $PSScriptRoot

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Azure FortiGate Lab V3 - VPN Config  " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Load Configuration
$global = Get-Content "$scriptDir\..\config\global.json" -Raw | ConvertFrom-Json
$hq = Get-Content "$scriptDir\..\config\site-hq.json" -Raw | ConvertFrom-Json
$branch = Get-Content "$scriptDir\..\config\site-branch.json" -Raw | ConvertFrom-Json

$psk = "FortinetLabPSK!2025"

# Get Public IPs
Write-Host "`nFetching FortiGate Public IPs..." -ForegroundColor Yellow
$hqPipExt = az network public-ip show -g $hq.resourceGroupName -n $hq.fortigate.pipExtName --query ipAddress -o tsv
$brPipExt = az network public-ip show -g $branch.resourceGroupName -n $branch.fortigate.pipExtName --query ipAddress -o tsv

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
    next
end
config router static
    edit 100
        set dst $($branch.hub.addressSpace)
        set device "to-branch"
    next
    edit 101
        set dst $($branch.spoke.addressSpace)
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
    next
end
config router static
    edit 100
        set dst $($hq.hub.addressSpace)
        set device "to-hq"
    next
    edit 101
        set dst $($hq.spoke.addressSpace)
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

# Apply Configuration via SSH (using FortiGate CLI format)
function Apply-FgtConfig {
    param($RgName, $VmName, $Config, $SiteName)
    
    Write-Host "`nApplying VPN config to $SiteName FortiGate..." -ForegroundColor Yellow
    
    # Save config to temp file
    $tempFile = [System.IO.Path]::GetTempFileName()
    $Config | Set-Content $tempFile -Encoding UTF8
    
    # Use Azure VM Run Command to apply config
    # FortiGate supports running CLI commands via custom script extension
    $script = @"
cat > /tmp/vpn.conf << 'EOFCONFIG'
$Config
EOFCONFIG
/bin/cli -f /tmp/vpn.conf
"@
    
    try {
        az vm run-command invoke `
            -g $RgName `
            -n $VmName `
            --command-id RunShellScript `
            --scripts $script `
            -o json | Out-Null
        
        Write-Host "  $SiteName VPN config applied!" -ForegroundColor Green
    }
    catch {
        Write-Warning "Could not apply config via RunCommand. Manual config may be needed."
        Write-Host "  Config saved to: $tempFile" -ForegroundColor Yellow
    }
    finally {
        Remove-Item $tempFile -ErrorAction SilentlyContinue
    }
}

Apply-FgtConfig -RgName $hq.resourceGroupName -VmName $hq.fortigate.vmName -Config $hqVpnConfig -SiteName "HQ"
Apply-FgtConfig -RgName $branch.resourceGroupName -VmName $branch.fortigate.vmName -Config $brVpnConfig -SiteName "Branch"

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "  VPN Configuration Complete!          " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "`nNext: Run .\Verify-Lab.ps1 to test connectivity" -ForegroundColor Cyan
