<#
.SYNOPSIS
    Deep-Diagnose.ps1 - Comprehensive traffic flow analysis
    
.DESCRIPTION
    Runs multiple diagnostic checks simultaneously to understand
    why cross-site VPN traffic is failing despite VPN tunnel being up.
#>

Import-Module Posh-SSH -ErrorAction SilentlyContinue

$cred = New-Object PSCredential("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))
$hqPip = "172.206.201.41"
$brPip = "4.246.183.181"

Write-Host "=== Deep Traffic Diagnosis ===" -ForegroundColor Yellow

# HQ FortiGate checks
$session = New-SSHSession -ComputerName $hqPip -Credential $cred -AcceptKey -Force

Write-Host "`n--- HQ VPN Tunnel List ---" -ForegroundColor Cyan
$r1 = Invoke-SSHCommand -SessionId $session.SessionId -Command "diagnose vpn tunnel list"
# Check for traffic counters
if ($r1.Output -match "stat: rxp=(\d+) txp=(\d+)") {
    Write-Host "  VPN Stats: RX=$($Matches[1]) TX=$($Matches[2]) packets"
}

Write-Host "`n--- HQ Routing Table ---" -ForegroundColor Cyan
$r2 = Invoke-SSHCommand -SessionId $session.SessionId -Command "get router info routing-table static"
Write-Host $r2.Output

Write-Host "`n--- HQ FortiGate Self-Ping to Branch Spoke ---" -ForegroundColor Cyan
$r3 = Invoke-SSHCommand -SessionId $session.SessionId -Command "execute ping 10.211.1.4" -TimeOut 20
Write-Host $r3.Output

Write-Host "`n--- HQ Firewall Session Count ---" -ForegroundColor Cyan
$r4 = Invoke-SSHCommand -SessionId $session.SessionId -Command "diagnose sys session stat"
Write-Host $r4.Output

Remove-SSHSession -SessionId $session.SessionId | Out-Null

# Branch checks
Write-Host "`n--- Branch FortiGate Self-Ping to HQ Spoke ---" -ForegroundColor Cyan
$session2 = New-SSHSession -ComputerName $brPip -Credential $cred -AcceptKey -Force
$r5 = Invoke-SSHCommand -SessionId $session2.SessionId -Command "execute ping 10.201.1.4" -TimeOut 20
Write-Host $r5.Output
Remove-SSHSession -SessionId $session2.SessionId | Out-Null

Write-Host "`nDone!"
