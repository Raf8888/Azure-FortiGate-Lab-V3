# Verify-FortiGate-SSH.ps1
# Verifies FortiGate configuration via SSH using Posh-SSH module

param(
    [string]$HqIp,
    [string]$BranchIp,
    [string]$Username = "fgtadmin",
    [string]$Password = "LabNet!2025xY"
)

$ErrorActionPreference = 'Continue'

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  FortiGate SSH Verification           " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Get IPs from config if not provided
if (-not $HqIp) {
    $hqConfig = Get-Content "$PSScriptRoot\..\config\lab.json" -Raw | ConvertFrom-Json
    $HqIp = az network public-ip show -g $hqConfig.resourceGroup -n $hqConfig.fortigate.publicIpName --query ipAddress -o tsv
}
if (-not $BranchIp) {
    $brConfig = Get-Content "$PSScriptRoot\..\config\site-b.json" -Raw | ConvertFrom-Json
    $BranchIp = az network public-ip show -g $brConfig.resourceGroup -n $brConfig.fortigate.publicIpName --query ipAddress -o tsv
}

Write-Host "`nFortiGate IPs:" -ForegroundColor Yellow
Write-Host "  HQ: $HqIp"
Write-Host "  Branch: $BranchIp"

# Check if Posh-SSH is installed
$poshSSH = Get-Module -ListAvailable -Name Posh-SSH
if (-not $poshSSH) {
    Write-Host "`n[INFO] Posh-SSH not installed. Installing..." -ForegroundColor Yellow
    Install-Module -Name Posh-SSH -Force -Scope CurrentUser
}
Import-Module Posh-SSH

# Create credential
$securePass = ConvertTo-SecureString $Password -AsPlainText -Force
$cred = New-Object System.Management.Automation.PSCredential($Username, $securePass)

# Function to run commands on FortiGate
function Invoke-FortiGateCommand {
    param($Ip, $Credential, $Commands)
    
    Write-Host "`nConnecting to $Ip..." -ForegroundColor Gray
    
    try {
        $session = New-SSHSession -ComputerName $Ip -Credential $Credential -AcceptKey -Force
        
        foreach ($cmd in $Commands) {
            Write-Host "  > $cmd" -ForegroundColor Cyan
            $result = Invoke-SSHCommand -SessionId $session.SessionId -Command $cmd
            Write-Host $result.Output -ForegroundColor Gray
        }
        
        Remove-SSHSession -SessionId $session.SessionId | Out-Null
        return $true
    }
    catch {
        Write-Host "  [ERROR] $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
}

# Verification commands
$verifyCommands = @(
    "diagnose vpn ike status",
    "get router info routing-table static"
)

Write-Host "`n--- HQ FortiGate ---" -ForegroundColor Magenta
$hqResult = Invoke-FortiGateCommand -Ip $HqIp -Credential $cred -Commands $verifyCommands

Write-Host "`n--- Branch FortiGate ---" -ForegroundColor Magenta
$brResult = Invoke-FortiGateCommand -Ip $BranchIp -Credential $cred -Commands $verifyCommands

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "  Verification Complete                " -ForegroundColor Green
Write-Host "========================================"
Write-Host "  HQ: $(if ($hqResult) { 'OK' } else { 'FAILED' })"
Write-Host "  Branch: $(if ($brResult) { 'OK' } else { 'FAILED' })"
