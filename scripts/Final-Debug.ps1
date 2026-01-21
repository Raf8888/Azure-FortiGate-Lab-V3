# Final-Debug.ps1
# Final comprehensive debug to understand VPN issue

Import-Module Posh-SSH -ErrorAction SilentlyContinue

$cred = New-Object PSCredential("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))
$hqPip = "172.206.201.41"

Write-Host "=== Final Debug ===" -ForegroundColor Yellow

$session = New-SSHSession -ComputerName $hqPip -Credential $cred -AcceptKey -Force

# Check if interface is correct
Write-Host "`n--- Interface Addresses ---" -ForegroundColor Cyan
$r1 = Invoke-SSHCommand -SessionId $session.SessionId -Command "diagnose ip address list"
Write-Host $r1.Output

# Check routing for 10.211.1.4
Write-Host "`n--- Route Lookup for 10.211.1.4 ---" -ForegroundColor Cyan
$r2 = Invoke-SSHCommand -SessionId $session.SessionId -Command "diagnose ip rtcache lookup 10.211.1.4"
Write-Host $r2.Output

# Check policy lookup
Write-Host "`n--- Policy Lookup port2->to-branch ---" -ForegroundColor Cyan
$r3 = Invoke-SSHCommand -SessionId $session.SessionId -Command "diagnose firewall iprope lookup 10.201.1.4 10.211.1.4 1 5 port2"
Write-Host $r3.Output

# Check VPN interface details
Write-Host "`n--- VPN Interface Info ---" -ForegroundColor Cyan
$r4 = Invoke-SSHCommand -SessionId $session.SessionId -Command "show system interface to-branch"
Write-Host $r4.Output

Remove-SSHSession -SessionId $session.SessionId | Out-Null
