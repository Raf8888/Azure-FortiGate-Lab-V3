$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$branch = Get-Content "..\config\site-b.json" -Raw | ConvertFrom-Json
$branchPip = az network public-ip show -g $branch.resourceGroup -n $branch.fortigate.publicIpName --query ipAddress -o tsv
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$secPass = ConvertTo-SecureString $pass -AsPlainText -Force
$cred = New-Object PSCredential($user, $secPass)

Write-Host "Checking Routing Table on Branch ($branchPip)..." -ForegroundColor Cyan
$s = New-SSHSession -ComputerName $branchPip -Credential $cred -AcceptKey -Force

# Check for 10.200.200.0
$route = Invoke-SSHCommand -SessionId $s.SessionId -Command "get router info routing-table details 10.200.200.1"
Write-Host $route.Output

if ($route.Output -match "via to_site_a") {
    Write-Host "`nSUCCESS: Route for SSL VPN (10.200.200.0/24) via to_site_a found!" -ForegroundColor Green
}
else {
    Write-Host "`nFAILURE: Route missing!" -ForegroundColor Red
}

Remove-SSHSession -SessionId $s.SessionId
