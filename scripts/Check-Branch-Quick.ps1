$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$pip = "4.246.183.181" # Current known IP
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$secPass = ConvertTo-SecureString $pass -AsPlainText -Force
$cred = New-Object PSCredential($user, $secPass)

Write-Host "Checking SSH to Branch ($pip)..." -ForegroundColor Cyan
try {
    $s = New-SSHSession -ComputerName $pip -Credential $cred -AcceptKey -Force -ErrorAction Stop
    Write-Host "Success! Branch is reachable." -ForegroundColor Green
    Remove-SSHSession -SessionId $s.SessionId
    exit 0
}
catch {
    Write-Host "Unreachable: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
