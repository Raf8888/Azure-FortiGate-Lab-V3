$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hq = "172.206.195.150"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$cred = New-Object PSCredential($user, (ConvertTo-SecureString $pass -AsPlainText -Force))

$cmds = @"
config firewall policy
edit 5
set tcp-mss-sender 1350
set tcp-mss-receiver 1350
next
edit 6
set tcp-mss-sender 1350
set tcp-mss-receiver 1350
next
edit 3
set tcp-mss-sender 1350
set tcp-mss-receiver 1350
next
edit 4
set tcp-mss-sender 1350
set tcp-mss-receiver 1350
next
end
"@

function Apply-Config ($ip, $name) {
    Write-Host "`n--- Tuning MTU on $name ($ip) ---" -ForegroundColor Cyan
    try {
        $s = New-SSHSession -ComputerName $ip -Credential $cred -AcceptKey -Force -ErrorAction Stop
        
        $stream = $s.Session.CreateShellStream("vt100", 80, 24, 800, 600, 1024)
        $writer = New-Object System.IO.StreamWriter($stream)
        $reader = New-Object System.IO.StreamReader($stream)
        $writer.AutoFlush = $true
        
        $lines = $cmds -split "`n"
        foreach ($line in $lines) {
            $writer.WriteLine($line)
            Start-Sleep -Milliseconds 100
        }
        
        Start-Sleep -Seconds 2
        while ($stream.DataAvailable) {
            Write-Host $reader.ReadLine()
        }
        
        Remove-SSHSession -SessionId $s.SessionId
        Write-Host "Success." -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to connect to $name : $($_.Exception.Message)"
    }
}

Apply-Config $hq "HQ"
