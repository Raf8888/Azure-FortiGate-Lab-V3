$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hq = "172.206.195.150"
$br = "20.83.190.212"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$cred = New-Object PSCredential($user, (ConvertTo-SecureString $pass -AsPlainText -Force))

$cmds_hq = @"
config firewall policy
edit 10
set name S2S-Outbound
set srcintf port2
set dstintf to_site_b
set action accept
set srcaddr all
set dstaddr all
set schedule always
set service ALL
set logtraffic all
set nat enable
next
edit 11
set name S2S-Inbound
set srcintf to_site_b
set dstintf port2
set action accept
set srcaddr all
set dstaddr all
set schedule always
set service ALL
set logtraffic all
set nat enable
end
"@

$cmds_br = @"
config firewall policy
edit 10
set name S2S-Outbound
set srcintf port2
set dstintf to_site_a
set action accept
set srcaddr all
set dstaddr all
set schedule always
set service ALL
set logtraffic all
set nat enable
next
edit 11
set name S2S-Inbound
set srcintf to_site_a
set dstintf port2
set action accept
set srcaddr all
set dstaddr all
set schedule always
set service ALL
set logtraffic all
set nat enable
end
"@

function Apply-Config ($ip, $name, $cmds) {
    Write-Host "`n--- Applying Policies to $name ($ip) ---" -ForegroundColor Cyan
    try {
        $s = New-SSHSession -ComputerName $ip -Credential $cred -AcceptKey -Force -ErrorAction Stop
        
        # Send as Stream
        $stream = $s.Session.CreateShellStream("vt100", 80, 24, 800, 600, 1024)
        $reader = New-Object System.IO.StreamReader($stream)
        $writer = New-Object System.IO.StreamWriter($stream)
        $writer.AutoFlush = $true
        
        $lines = $cmds -split "`n"
        foreach ($line in $lines) {
            $writer.WriteLine($line)
            Start-Sleep -Milliseconds 100
        }
        
        # Output drain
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

Apply-Config $hq "HQ" $cmds_hq
Apply-Config $br "Branch" $cmds_br
