<#
.SYNOPSIS
    Configure-Lab.ps1 - Post-deployment configuration for FortiGate Lab V3
    
.DESCRIPTION
    This script automates the configuration of FortiGate firewalls after Bicep deployment.
    It performs the following:
    1. Installs/Imports Posh-SSH module
    2. Retrieves Public IPs of deployed FortiGates
    3. Disables 'src-check' on LAN interfaces (Critical for Azure routing)
    4. Configures Site-to-Site VPN using IKEv2 (Reference Architecture)
    5. Configures Static Routes and Firewall Policies
    6. Triggers traffic to establish VPN tunnels
    
.PARAMETER SkipVpn
    Skip VPN configuration and only apply interface settings.
    
.PARAMETER Force
    Force SSH connection without prompt (Accept Key).
#>

param(
    [switch]$SkipVpn,
    [switch]$Force
)

$ErrorActionPreference = 'Continue'
$scriptDir = $PSScriptRoot

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  FortiGate Lab V3 - Post-Deploy Config" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Load configs
$hq = Get-Content "$scriptDir\..\config\lab-v4.json" -Raw | ConvertFrom-Json
$branch = Get-Content "$scriptDir\..\config\site-b-v4.json" -Raw | ConvertFrom-Json

# Check Posh-SSH
if (-not (Get-Module -ListAvailable -Name Posh-SSH)) {
    Write-Host "[INFO] Installing Posh-SSH module..." -ForegroundColor Yellow
    Install-Module -Name Posh-SSH -Force -Scope CurrentUser
}
Import-Module Posh-SSH -ErrorAction Stop

# Get Public IPs
Write-Host "`nFetching FortiGate Public IPs..." -ForegroundColor Yellow
$hqPip = az network public-ip show -g $hq.resourceGroup -n $hq.fortigate.publicIpName --query ipAddress -o tsv 2>$null
$brPip = az network public-ip show -g $branch.resourceGroup -n $branch.fortigate.publicIpName --query ipAddress -o tsv 2>$null

if (-not $hqPip) {
    Write-Host "[ERROR] HQ FortiGate not found. Deploy first with Deploy-Lab.ps1" -ForegroundColor Red
    exit 1
}
Write-Host "  HQ: $hqPip" -ForegroundColor Green

if (-not $brPip) {
    Write-Host "[WARN] Branch FortiGate not found. Skipping VPN config." -ForegroundColor Yellow
    $SkipVpn = $true
}
else {
    Write-Host "  Branch: $brPip" -ForegroundColor Green
}

# Create credential
$cred = New-Object PSCredential($hq.fortigate.adminUsername, (ConvertTo-SecureString $hq.fortigate.adminPassword -AsPlainText -Force))
$psk = "Fortinet123!"

# Function to run FortiGate commands via SSH
function Invoke-FgtConfig {
    param($Ip, $Credential, $Commands, $Description)
    
    Write-Host "  Applying: $Description..." -ForegroundColor Cyan
    try {
        $session = New-SSHSession -ComputerName $Ip -Credential $Credential -AcceptKey -Force -ErrorAction Stop
        
        # Use Shell Stream for reliable multi-line execution
        $stream = New-SSHShellStream -SessionId $session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        Start-Sleep -Seconds 1
        $null = $stream.Read()
        
        foreach ($cmd in $Commands) {
            $stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 300
        }
        
        Start-Sleep -Seconds 1
        $output = $stream.Read()
        $stream.Close()
        Remove-SSHSession -SessionId $session.SessionId | Out-Null
        
        return $true
    }
    catch {
        Write-Host "    [ERROR] $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
}

# ============================================
# PHASE 1: Apply critical settings (src-check disable, admin timeout)
# ============================================
Write-Host "`n[PHASE 1] Applying critical interface settings & admin timeout..." -ForegroundColor Magenta

$port2Fix = @(
    "config system global",
    "set admintimeout 480",
    "end",
    "config system interface",
    "edit port2",
    "set src-check disable",
    "end"
)

$hqOk = Invoke-FgtConfig -Ip $hqPip -Credential $cred -Commands $port2Fix -Description "HQ port2 src-check disable"

if ($brPip) {
    $brOk = Invoke-FgtConfig -Ip $brPip -Credential $cred -Commands $port2Fix -Description "Branch port2 src-check disable"
}

# ============================================
# PHASE 2: Configure Site-to-Site VPN (Reference Style)
# ============================================
if (-not $SkipVpn -and $brPip) {
    Write-Host "`n[PHASE 2] Configuring Site-to-Site VPN (IKEv2)..." -ForegroundColor Magenta
    
    # HQ VPN Config
    $hqVpn = @(
        # Cleanup old
        "config vpn ipsec phase1-interface",
        "delete to-branch",
        "end",
        
        # Phase 1
        "config vpn ipsec phase1-interface",
        "edit to_site_b",
        "set interface port1",
        "set ike-version 2",
        "set peertype any",
        "set net-device disable",
        "set proposal aes128-sha256",
        "set dhgrp 14",
        "set remote-gw $brPip",
        "set psksecret $psk",
        "next",
        "end",
        
        # Phase 2
        "config vpn ipsec phase2-interface",
        "edit to_site_b",
        "set phase1name to_site_b",
        "set proposal aes128-sha256",
        "set dhgrp 14",
        "set auto-negotiate enable",
        "next",
        "end",
        
        # Routes
        "config router static",
        "edit 3",
        "set dst 10.210.0.0 255.255.0.0",
        "set device to_site_b",
        "next",
        "edit 4",
        "set dst 10.211.0.0 255.255.0.0",
        "set device to_site_b",
        "next",
        "end",
        
        # Policies
        "config firewall policy",
        "edit 3",
        "set name S2S-Inbound",
        "set srcintf to_site_b",
        "set dstintf port2",
        "set action accept",
        "set srcaddr all",
        "set dstaddr all",
        "set schedule always",
        "set service ALL",
        "set logtraffic all",
        "set nat enable",
        "set tcp-mss-sender 1350",
        "set tcp-mss-receiver 1350",
        "next",
        "edit 4",
        "set name S2S-Outbound",
        "set srcintf port2",
        "set dstintf to_site_b",
        "set action accept",
        "set srcaddr all",
        "set dstaddr all",
        "set schedule always",
        "set service ALL",
        "set logtraffic all",
        "set nat enable",
        "set tcp-mss-sender 1350",
        "set tcp-mss-receiver 1350",
        "next",
        "edit 5",
        "set name SSL-VPN-to-LAN",
        "set srcintf ssl.root",
        "set dstintf port2",
        "set action accept",
        "set srcaddr all",
        "set dstaddr all",
        "set groups SSL_VPN_Group",
        "set schedule always",
        "set service ALL",
        "set logtraffic all",
        "set nat enable",
        "set tcp-mss-sender 1350",
        "set tcp-mss-receiver 1350",
        "next",
        "edit 6",
        "set name SSL-VPN-to-Branch",
        "set srcintf ssl.root",
        "set dstintf to_site_b",
        "set action accept",
        "set srcaddr all",
        "set dstaddr all",
        "set groups SSL_VPN_Group",
        "set schedule always",
        "set service ALL",
        "set logtraffic all",
        "set nat disable",
        "set tcp-mss-sender 1350",
        "set tcp-mss-receiver 1350",
        "next",
        "end"
    )

    # Branch VPN Config
    $brVpn = @(
        # Cleanup old
        "config vpn ipsec phase1-interface",
        "delete to-hq",
        "end",

        # Phase 1
        "config vpn ipsec phase1-interface",
        "edit to_site_a",
        "set interface port1",
        "set ike-version 2",
        "set peertype any",
        "set net-device disable",
        "set proposal aes128-sha256",
        "set dhgrp 14",
        "set remote-gw $hqPip",
        "set psksecret $psk",
        "next",
        "end",
        
        # Phase 2
        "config vpn ipsec phase2-interface",
        "edit to_site_a",
        "set phase1name to_site_a",
        "set proposal aes128-sha256",
        "set dhgrp 14",
        "set auto-negotiate enable",
        "next",
        "end",
        
        # Routes
        "config router static",
        "edit 3",
        "set dst 10.200.0.0 255.255.0.0",
        "set device to_site_a",
        "next",
        "edit 4",
        "set dst 10.201.0.0 255.255.0.0",
        "set device to_site_a",
        "next",
        "edit 5",
        "set dst 10.200.200.0 255.255.255.0",
        "set device to_site_a",
        "next",
        "end",
        
        # Policies
        "config firewall policy",
        "edit 3",
        "set name S2S-Inbound",
        "set srcintf to_site_a",
        "set dstintf port2",
        "set action accept",
        "set srcaddr all",
        "set dstaddr all",
        "set schedule always",
        "set service ALL",
        "set logtraffic all",
        "set nat enable",
        "set tcp-mss-sender 1350",
        "set tcp-mss-receiver 1350",
        "next",
        "edit 4",
        "set name S2S-Outbound",
        "set srcintf port2",
        "set dstintf to_site_a",
        "set action accept",
        "set srcaddr all",
        "set dstaddr all",
        "set schedule always",
        "set service ALL",
        "set logtraffic all",
        "set nat enable",
        "set tcp-mss-sender 1350",
        "set tcp-mss-receiver 1350",
        "next",
        "end"
    )

    Invoke-FgtConfig -Ip $hqPip -Credential $cred -Commands $hqVpn -Description "HQ VPN (IKEv2)"
    Invoke-FgtConfig -Ip $brPip -Credential $cred -Commands $brVpn -Description "Branch VPN (IKEv2)"
    
    # ============================================
    # PHASE 3: Trigger Tunnel
    # ============================================
    Write-Host "`n[PHASE 3] Triggering Tunnel Establishment..." -ForegroundColor Magenta
    
    $triggerCmds = @(
        "diagnose vpn ike gateway clear name to_site_b", # Flush to restart
        "execute ping-options source auto",
        "execute ping 10.210.1.4" # Ping remote LAN
    )
    
    $triggerCmdsBr = @(
        "diagnose vpn ike gateway clear name to_site_a",
        "execute ping-options source auto",
        "execute ping 10.200.1.4"
    )
    
    Invoke-FgtConfig -Ip $hqPip -Credential $cred -Commands $triggerCmds -Description "Triggering from HQ"
    Invoke-FgtConfig -Ip $brPip -Credential $cred -Commands $triggerCmdsBr -Description "Triggering from Branch"
}

# ============================================
# PHASE 4: Verify
# ============================================
Write-Host "`n[PHASE 4] Verifying configuration..." -ForegroundColor Magenta

$session = New-SSHSession -ComputerName $hqPip -Credential $cred -AcceptKey -Force
$vpnStatus = Invoke-SSHCommand -SessionId $session.SessionId -Command "diagnose vpn ike status"
Remove-SSHSession -SessionId $session.SessionId | Out-Null

Write-Host "`n--- HQ VPN Status ---" -ForegroundColor Yellow
Write-Host $vpnStatus.Output

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "  Configuration Complete!              " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "`nNext: Run .\Verify-Lab.ps1 to test connectivity"
