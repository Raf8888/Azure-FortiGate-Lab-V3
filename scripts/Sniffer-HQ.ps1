$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hq = "172.206.195.150"
$br = "20.83.190.212"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$cred = New-Object PSCredential($user, (ConvertTo-SecureString $pass -AsPlainText -Force))

function Run-Sniffer ($ip, $name) {
    Write-Host "`n--- Sniffer on $name ($ip) ---" -ForegroundColor Cyan
    try {
        $s = New-SSHSession -ComputerName $ip -Credential $cred -AcceptKey -Force -ErrorAction Stop
        
        # Run sniffer for 10 packets or timeout
        $cmd = "diagnose sniffer packet any 'icmp' 4 10 l"
        $r = Invoke-SSHCommand -SessionId $s.SessionId -Command $cmd -Timeout 15
        Write-Host $r.Output
        
        Remove-SSHSession -SessionId $s.SessionId
    }
    catch {
        Write-Error "Failed to connect to $name : $($_.Exception.Message)"
    }
}

# Run sniffer on HQ in background (simulated) or just run sequentially and hope to catch stray packets?
# Better: Start Ping loop on background, then run sniffer.
# But I can't easily background a remote Azure command from here without losing it.
# I will run Sniffer on HQ, and assume the 'Verify' script (which sends 5 pings) will intersect if I time it right.
# Actually, I'll allow the user to start the ping, or I'll just run valid traffic myself via valid means?
# I'll rely on the fact that I can run the ping via Azure CLI in a separate thread?
# Yes.

Run-Sniffer $hq "HQ"
