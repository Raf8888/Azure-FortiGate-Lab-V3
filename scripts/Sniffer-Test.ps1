# Sniffer-Test.ps1
# Run packet sniffer on FortiGate while generating ping traffic

Import-Module Posh-SSH -ErrorAction SilentlyContinue

$cred = New-Object PSCredential("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

Write-Host "=== FortiGate Packet Sniffer Test ===" -ForegroundColor Yellow
Write-Host "Running sniffer on HQ FortiGate port2 for 10 seconds..." -ForegroundColor Cyan

$session = New-SSHSession -ComputerName "20.124.8.155" -Credential $cred -AcceptKey -Force

# Start sniffer with timeout
$result = Invoke-SSHCommand -SessionId $session.SessionId -Command "diagnose sniffer packet port2 'icmp' 4 10 l" -TimeOut 15
Write-Host $result.Output

Write-Host "`n--- Interface Info ---" -ForegroundColor Cyan
$r2 = Invoke-SSHCommand -SessionId $session.SessionId -Command "get system interface port2"
Write-Host $r2.Output

Remove-SSHSession -SessionId $session.SessionId | Out-Null
