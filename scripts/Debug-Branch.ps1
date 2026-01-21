$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$pip = "172.191.41.148"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$secPass = ConvertTo-SecureString $pass -AsPlainText -Force
$cred = New-Object PSCredential($user, $secPass)

Write-Host "Connecting to Branch ($pip)..." -ForegroundColor Cyan
try {
    $s = New-SSHSession -ComputerName $pip -Credential $cred -AcceptKey -Force -ErrorAction Stop
    $out = Invoke-SSHCommand -SessionId $s.SessionId -Command "get system status"
    Write-Host "Connected! Version: $($out.Output)" -ForegroundColor Green
    
    $vpn = Invoke-SSHCommand -SessionId $s.SessionId -Command "diagnose vpn ike gateway list"
    Write-Host "VPN Status: $($vpn.Output)" -ForegroundColor Yellow
    
    Remove-SSHSession -SessionId $s.SessionId
}
catch {
    Write-Host "SSH Failed: $($_.Exception.Message)" -ForegroundColor Red
}
