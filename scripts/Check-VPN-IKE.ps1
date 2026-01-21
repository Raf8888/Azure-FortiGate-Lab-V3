$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hq = "172.206.195.150"
$br = "20.83.190.212"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$cred = New-Object PSCredential($user, (ConvertTo-SecureString $pass -AsPlainText -Force))

function Check-VPN ($ip, $name) {
    Write-Host "`n--- VPN Status for $name ($ip) ---" -ForegroundColor Cyan
    try {
        $s = New-SSHSession -ComputerName $ip -Credential $cred -AcceptKey -Force -ErrorAction Stop
        
        Write-Host "--- IKE Gateway List ---" -ForegroundColor Yellow
        $ike = Invoke-SSHCommand -SessionId $s.SessionId -Command "diagnose vpn ike gateway list"
        Write-Host $ike.Output

        Write-Host "--- IPsec Tunnel List ---" -ForegroundColor Yellow
        $ipsec = Invoke-SSHCommand -SessionId $s.SessionId -Command "diagnose vpn tunnel list"
        Write-Host $ipsec.Output
        
        Remove-SSHSession -SessionId $s.SessionId
    }
    catch {
        Write-Error "Failed to connect to $name : $($_.Exception.Message)"
    }
}

Check-VPN $hq "HQ"
Check-VPN $br "Branch"
