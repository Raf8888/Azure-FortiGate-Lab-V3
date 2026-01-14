# Verify-Lab.ps1
# Verifies connectivity and attempts self-healing if issues detected

$ErrorActionPreference = 'Stop'
$scriptDir = $PSScriptRoot

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Azure FortiGate Lab V3 - Verification" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Load Configuration
$hq = Get-Content "$scriptDir\..\config\site-hq.json" -Raw | ConvertFrom-Json
$branch = Get-Content "$scriptDir\..\config\site-branch.json" -Raw | ConvertFrom-Json

# Get VM IPs
Write-Host "`nFetching VM information..." -ForegroundColor Yellow

$hqVmNic = az network nic show -g $hq.resourceGroupName -n "$($hq.spokeVm.vmName)-nic" --query ipConfigurations[0].privateIpAddress -o tsv
$brVmNic = az network nic show -g $branch.resourceGroupName -n "$($branch.spokeVm.vmName)-nic" --query ipConfigurations[0].privateIpAddress -o tsv

Write-Host "  HQ Spoke VM: $hqVmNic" -ForegroundColor Green
Write-Host "  Branch Spoke VM: $brVmNic" -ForegroundColor Green

# Test Connectivity
function Test-SiteConnectivity {
    param($SourceRg, $SourceVm, $TargetIp, $Description)
    
    Write-Host "`nTesting: $Description" -ForegroundColor Yellow
    Write-Host "  Source: $SourceVm --> Target: $TargetIp"
    
    try {
        $result = az vm run-command invoke `
            -g $SourceRg `
            -n $SourceVm `
            --command-id RunShellScript `
            --scripts "ping -c 3 $TargetIp" `
            -o json | ConvertFrom-Json
        
        $output = $result.value[0].message
        
        if ($output -match "0% packet loss") {
            Write-Host "  [PASS] Connectivity OK!" -ForegroundColor Green
            return $true
        }
        else {
            Write-Host "  [FAIL] Packet loss detected" -ForegroundColor Red
            return $false
        }
    }
    catch {
        Write-Host "  [ERROR] Could not run ping test: $_" -ForegroundColor Red
        return $false
    }
}

# Self-Healing Function
function Invoke-SelfHealing {
    param($FgtRg, $FgtVm, $TunnelName)
    
    Write-Host "`n[SELF-HEAL] Attempting to bring up VPN tunnel..." -ForegroundColor Yellow
    
    $healScript = @"
diagnose vpn ike gateway flush
diagnose vpn tunnel up $TunnelName
"@
    
    try {
        az vm run-command invoke `
            -g $FgtRg `
            -n $FgtVm `
            --command-id RunShellScript `
            --scripts $healScript `
            -o json | Out-Null
        
        Write-Host "  Tunnel restart command sent. Waiting 10 seconds..." -ForegroundColor Yellow
        Start-Sleep -Seconds 10
        return $true
    }
    catch {
        Write-Host "  [ERROR] Self-healing failed: $_" -ForegroundColor Red
        return $false
    }
}

# Run Tests
Write-Host "`n--- Connectivity Tests ---" -ForegroundColor Magenta

$hqToBranch = Test-SiteConnectivity `
    -SourceRg $hq.resourceGroupName `
    -SourceVm $hq.spokeVm.vmName `
    -TargetIp $brVmNic `
    -Description "HQ VM --> Branch VM"

$branchToHq = Test-SiteConnectivity `
    -SourceRg $branch.resourceGroupName `
    -SourceVm $branch.spokeVm.vmName `
    -TargetIp $hqVmNic `
    -Description "Branch VM --> HQ VM"

# Self-Healing if needed
if (-not $hqToBranch -or -not $branchToHq) {
    Write-Host "`n[WARNING] Connectivity issues detected. Attempting self-healing..." -ForegroundColor Yellow
    
    Invoke-SelfHealing -FgtRg $hq.resourceGroupName -FgtVm $hq.fortigate.vmName -TunnelName "to-branch"
    Invoke-SelfHealing -FgtRg $branch.resourceGroupName -FgtVm $branch.fortigate.vmName -TunnelName "to-hq"
    
    # Retry Tests
    Write-Host "`n--- Retrying Connectivity Tests ---" -ForegroundColor Magenta
    
    $hqToBranch = Test-SiteConnectivity `
        -SourceRg $hq.resourceGroupName `
        -SourceVm $hq.spokeVm.vmName `
        -TargetIp $brVmNic `
        -Description "HQ VM --> Branch VM (Retry)"
    
    $branchToHq = Test-SiteConnectivity `
        -SourceRg $branch.resourceGroupName `
        -SourceVm $branch.spokeVm.vmName `
        -TargetIp $hqVmNic `
        -Description "Branch VM --> HQ VM (Retry)"
}

# Final Summary
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  Verification Summary                 " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

$overallSuccess = $hqToBranch -and $branchToHq

if ($overallSuccess) {
    Write-Host "`n  [SUCCESS] All connectivity tests PASSED!" -ForegroundColor Green
    Write-Host "  Lab is fully operational." -ForegroundColor Green
}
else {
    Write-Host "`n  [FAILURE] Some tests failed." -ForegroundColor Red
    Write-Host "  Manual investigation required." -ForegroundColor Red
    Write-Host "`n  Troubleshooting commands:" -ForegroundColor Yellow
    Write-Host "    FortiGate: diagnose vpn ike status"
    Write-Host "    FortiGate: diagnose vpn tunnel list"
    Write-Host "    FortiGate: get router info routing-table all"
}

exit $(if ($overallSuccess) { 0 } else { 1 })
