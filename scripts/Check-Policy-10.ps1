$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hq = "172.206.195.150"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$cred = New-Object PSCredential($user, (ConvertTo-SecureString $pass -AsPlainText -Force))

try {
    $s = New-SSHSession -ComputerName $hq -Credential $cred -AcceptKey -Force -ErrorAction Stop
    $r = Invoke-SSHCommand -SessionId $s.SessionId -Command "show firewall policy 10"
    Write-Host $r.Output
    Remove-SSHSession -SessionId $s.SessionId
}
catch {
    Write-Error "Failed: $($_.Exception.Message)"
}
