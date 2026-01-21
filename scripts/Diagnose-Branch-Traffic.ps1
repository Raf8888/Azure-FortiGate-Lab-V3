$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$branch = Get-Content "..\config\site-b.json" -Raw | ConvertFrom-Json
$branchPip = az network public-ip show -g $branch.resourceGroup -n $branch.fortigate.publicIpName --query ipAddress -o tsv
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$secPass = ConvertTo-SecureString $pass -AsPlainText -Force
$cred = New-Object PSCredential($user, $secPass)

Write-Host "Connecting to Branch ($branchPip)..." -ForegroundColor Cyan
$s = New-SSHSession -ComputerName $branchPip -Credential $cred -AcceptKey -Force

Write-Host "`n[CHECK 1] Routing Table (Looking for 10.200.200.0 and 10.201.0.0)" -ForegroundColor Magenta
Invoke-SSHCommand -SessionId $s.SessionId -Command "get router info routing-table all" | Select-Object -ExpandProperty Output

Write-Host "`n[CHECK 2] Firewall Policies" -ForegroundColor Magenta
Invoke-SSHCommand -SessionId $s.SessionId -Command "show firewall policy" | Select-Object -ExpandProperty Output

Write-Host "`n[CHECK 3] VPN Status" -ForegroundColor Magenta
Invoke-SSHCommand -SessionId $s.SessionId -Command "diagnose vpn ike status" | Select-Object -ExpandProperty Output

Write-Host "`n[CHECK 4] Sniffer (Ping 10.211.1.4 now...)" -ForegroundColor Magenta
# Run sniffer for 10 seconds, looking for ICMP
$stream = New-SSHShellStream -SessionId $s.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
$stream.WriteLine("diagnose sniffer packet any 'icmp' 4 0 l")
Start-Sleep -Seconds 10
$stream.WriteLine("") # Ctrl+C
$output = $stream.Read()
Write-Host $output -ForegroundColor Gray

Remove-SSHSession -SessionId $s.SessionId
