$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hq = "172.206.195.150"
$br = "20.83.190.212"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$cred = New-Object PSCredential($user, (ConvertTo-SecureString $pass -AsPlainText -Force))

$cmds = @"
config firewall policy
delete 10
delete 11
edit 3
set nat enable
next
edit 4
set nat enable
end
"@

function Apply-Config ($ip, $name) {
    Write-Host "`n--- Updating Policies on $name ($ip) ---" -ForegroundColor Cyan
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
Apply-Config $br "Branch"
