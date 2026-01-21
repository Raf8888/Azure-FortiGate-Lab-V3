$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$branch = Get-Content "..\config\site-b.json" -Raw | ConvertFrom-Json
$branchPip = az network public-ip show -g $branch.resourceGroup -n $branch.fortigate.publicIpName --query ipAddress -o tsv
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$secPass = ConvertTo-SecureString $pass -AsPlainText -Force
$cred = New-Object PSCredential($user, $secPass)

Write-Host "Checking SSH to Branch ($branchPip)..." -ForegroundColor Cyan

for ($i = 1; $i -le 10; $i++) {
    try {
        $s = New-SSHSession -ComputerName $branchPip -Credential $cred -AcceptKey -Force -ErrorAction Stop
        Write-Host "Success! Branch is online." -ForegroundColor Green
        Remove-SSHSession -SessionId $s.SessionId
        exit 0
    }
    catch {
        Write-Host "Attempt $i : Unreachable ($($_.Exception.Message)). Waiting 10s..." -ForegroundColor Red
        Start-Sleep -Seconds 10
    }
}
exit 1
