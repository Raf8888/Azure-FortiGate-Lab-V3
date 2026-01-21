$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hq = "172.206.195.150"
$br = "20.83.190.212"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$cred = New-Object PSCredential($user, (ConvertTo-SecureString $pass -AsPlainText -Force))

function Get-Routes ($ip, $name) {
    Write-Host "`n--- Routes for $name ($ip) ---" -ForegroundColor Cyan
    try {
        $s = New-SSHSession -ComputerName $ip -Credential $cred -AcceptKey -Force -ErrorAction Stop
        $r = Invoke-SSHCommand -SessionId $s.SessionId -Command "get router info routing-table all"
        Write-Host $r.Output
        
        $p = Invoke-SSHCommand -SessionId $s.SessionId -Command "get router info routing-table database"
        Write-Host $p.Output
        
        Remove-SSHSession -SessionId $s.SessionId
    }
    catch {
        Write-Error "Failed to connect to $name : $($_.Exception.Message)"
    }
}

Get-Routes $hq "HQ"
Get-Routes $br "Branch"
