$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hqPip = "172.206.201.41"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$secPass = ConvertTo-SecureString $pass -AsPlainText -Force
$cred = New-Object PSCredential($user, $secPass)

Write-Host "Connecting to HQ ($hqPip)..." -ForegroundColor Cyan
$s = New-SSHSession -ComputerName $hqPip -Credential $cred -AcceptKey -Force

# 1. Check VPN Tunnel Status
Write-Host "`n[TEST 1] Checking VPN Tunnel to Branch..." -ForegroundColor Magenta
$vpn = Invoke-SSHCommand -SessionId $s.SessionId -Command "diagnose vpn ike gateway list name to_site_b"
Write-Host $vpn.Output

# 2. Ping Branch LAN Interface (Tunnel Endpoint)
Write-Host "`n[TEST 2] Pinging Branch LAN (10.210.1.4) across VPN..." -ForegroundColor Magenta
$ping1 = Invoke-SSHCommand -SessionId $s.SessionId -Command "execute ping 10.210.1.4"
Write-Host $ping1.Output

# 3. Ping Branch Spoke VM (Target)
Write-Host "`n[TEST 3] Pinging Branch Spoke (10.211.1.4) across VPN..." -ForegroundColor Magenta
$ping2 = Invoke-SSHCommand -SessionId $s.SessionId -Command "execute ping 10.211.1.4"
Write-Host $ping2.Output

Remove-SSHSession -SessionId $s.SessionId
