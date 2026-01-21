# Verify-Lab.ps1
# Verification suite for FortiGate Lab V3
#
# Purpose: Validates connectivity paths including WAN ping, VPN status, and Spoke traffic.
# Usage: .\Verify-Lab.ps1 [-FixOnFail]
# Author: Azure FortiGate Lab V3
# Date: 2026-01-15

param(
    [switch]$FixOnFail,
    [int]$RetryCount = 3
)

$ErrorActionPreference = 'Continue'
$scriptDir = $PSScriptRoot

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  FortiGate Lab V3 - Verification      " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Load configs
$hq = Get-Content "$scriptDir\..\config\lab-v4.json" -Raw | ConvertFrom-Json
$branch = Get-Content "$scriptDir\..\config\site-b-v4.json" -Raw | ConvertFrom-Json

# Get IPs
Write-Host "`nFetching resource IPs..." -ForegroundColor Yellow
$hqPip = az network public-ip show -g $hq.resourceGroup -n $hq.fortigate.publicIpName --query ipAddress -o tsv 2>$null
$brPip = az network public-ip show -g $branch.resourceGroup -n $branch.fortigate.publicIpName --query ipAddress -o tsv 2>$null

if (-not $hqPip -or -not $brPip) {
    Write-Host "[ERROR] One or both sites not deployed." -ForegroundColor Red
    exit 1
}

Write-Host "  HQ FortiGate: $hqPip"
Write-Host "  Branch FortiGate: $brPip"
Write-Host "  HQ Spoke VM: 10.201.1.4"
Write-Host "  Branch Spoke VM: 10.211.1.4"

$results = @{}

# Test 1: FortiGate WAN Ping (Public IP)
Write-Host "`n[TEST 1] FortiGate WAN Ping..." -ForegroundColor Magenta
$ping1 = Test-Connection -ComputerName $hqPip -Count 3 -Quiet
$ping2 = Test-Connection -ComputerName $brPip -Count 3 -Quiet
$results["FGT_WAN_HQ"] = $ping1
$results["FGT_WAN_Branch"] = $ping2
Write-Host "  HQ: $(if ($ping1) {'PASS'} else {'FAIL'})"
Write-Host "  Branch: $(if ($ping2) {'PASS'} else {'FAIL'})"

# Test 2: FortiGate VPN Status (via SSH)
Write-Host "`n[TEST 2] VPN Tunnel Status (SSH)..." -ForegroundColor Magenta
Import-Module Posh-SSH -ErrorAction SilentlyContinue
$cred = New-Object PSCredential($hq.fortigate.adminUsername, (ConvertTo-SecureString $hq.fortigate.adminPassword -AsPlainText -Force))

try {
    $session = New-SSHSession -ComputerName $hqPip -Credential $cred -AcceptKey -Force
    $vpnStatus = Invoke-SSHCommand -SessionId $session.SessionId -Command "diagnose vpn ike status"
    Remove-SSHSession -SessionId $session.SessionId | Out-Null
    
    if ($vpnStatus.Output -match "established (\d+)/(\d+)") {
        $established = [int]$Matches[1]
        $total = [int]$Matches[2]
        if ($established -ge 2) {
            Write-Host "  HQ VPN: PASS (IKE $established/$total established)" -ForegroundColor Green
            $results["VPN_HQ"] = $true
        }
        else {
            Write-Host "  HQ VPN: PARTIAL ($established/$total)" -ForegroundColor Yellow
            $results["VPN_HQ"] = $false
        }
    }
    else {
        Write-Host "  HQ VPN: UNKNOWN" -ForegroundColor Yellow
        $results["VPN_HQ"] = $false
    }
}
catch {
    Write-Host "  HQ VPN: ERROR - $($_.Exception.Message)" -ForegroundColor Red
    $results["VPN_HQ"] = $false
}

# Test 3: Spoke VM Cross-Site Connectivity
Write-Host "`n[TEST 3] Cross-Site Connectivity (Spoke-to-Spoke)..." -ForegroundColor Magenta

$pingTest = az vm run-command invoke -g $hq.resourceGroup -n $hq.spoke.vm.name --command-id RunShellScript --scripts "ping -c 5 10.211.1.4" -o json 2>$null | ConvertFrom-Json
$pingOutput = $pingTest.value[0].message

if ($pingOutput -match "(\d+) received") {
    $received = [int]$Matches[1]
    if ($received -gt 0) {
        Write-Host "  HQ→Branch: PASS ($received/5 packets)" -ForegroundColor Green
        $results["CrossSite_HQ_to_Branch"] = $true
    }
    else {
        Write-Host "  HQ→Branch: FAIL (0/5 packets)" -ForegroundColor Red
        $results["CrossSite_HQ_to_Branch"] = $false
    }
}
else {
    Write-Host "  HQ→Branch: ERROR" -ForegroundColor Red
    $results["CrossSite_HQ_to_Branch"] = $false
}

# Test 4: Spoke to FortiGate LAN
Write-Host "`n[TEST 4] Spoke to FortiGate LAN..." -ForegroundColor Magenta

$lanTest = az vm run-command invoke -g $hq.resourceGroup -n $hq.spoke.vm.name --command-id RunShellScript --scripts "ping -c 3 10.200.1.4" -o json 2>$null | ConvertFrom-Json
$lanOutput = $lanTest.value[0].message

if ($lanOutput -match "(\d+) received") {
    $received = [int]$Matches[1]
    if ($received -gt 0) {
        Write-Host "  Spoke→FGT LAN: PASS ($received/3 packets)" -ForegroundColor Green
        $results["Spoke_to_FGT_LAN"] = $true
    }
    else {
        Write-Host "  Spoke→FGT LAN: FAIL (0/3 packets)" -ForegroundColor Red
        $results["Spoke_to_FGT_LAN"] = $false
    }
}
else {
    Write-Host "  Spoke→FGT LAN: ERROR" -ForegroundColor Red
    $results["Spoke_to_FGT_LAN"] = $false
}

# Summary
Write-Host "`n========================================" -ForegroundColor White
Write-Host "  VERIFICATION SUMMARY                 " -ForegroundColor White
Write-Host "========================================" -ForegroundColor White

$passed = ($results.Values | Where-Object { $_ -eq $true }).Count
$total = $results.Count

foreach ($test in $results.Keys) {
    $status = if ($results[$test]) { "PASS" } else { "FAIL" }
    $color = if ($results[$test]) { "Green" } else { "Red" }
    Write-Host "  $test : $status" -ForegroundColor $color
}

Write-Host "`nResult: $passed/$total tests passed"

if ($passed -eq $total) {
    Write-Host "`n✅ LAB FULLY OPERATIONAL" -ForegroundColor Green
    exit 0
}
else {
    Write-Host "`n⚠️ SOME TESTS FAILED" -ForegroundColor Yellow
    if ($FixOnFail) {
        Write-Host "Attempting auto-fix..." -ForegroundColor Cyan
        & "$scriptDir\Configure-Lab.ps1"
    }
    exit 1
}
