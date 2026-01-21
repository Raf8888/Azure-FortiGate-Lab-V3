$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hq = "172.206.195.150"
$br = "20.83.190.212"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$cred = New-Object PSCredential($user, (ConvertTo-SecureString $pass -AsPlainText -Force))

function Dump-Policies ($ip, $name) {
    Write-Host "`n--- Policies for $name ($ip) ---" -ForegroundColor Cyan
    try {
        $s = New-SSHSession -ComputerName $ip -Credential $cred -AcceptKey -Force -ErrorAction Stop
        $stream = $s.Session.CreateShellStream("vt100", 80, 24, 800, 600, 1024)
        $writer = New-Object System.IO.StreamWriter($stream)
        $reader = New-Object System.IO.StreamReader($stream)
        $writer.AutoFlush = $true
        
        $writer.WriteLine("config system console")
        $writer.WriteLine("set output standard")
        $writer.WriteLine("end")
        $writer.WriteLine("show firewall policy")
        $writer.WriteLine("exit")
        
        Start-Sleep -Seconds 1
        while ($stream.DataAvailable) {
            Write-Host $reader.ReadToEnd()
        }
        
        Remove-SSHSession -SessionId $s.SessionId
    }
    catch {
        Write-Error "Failed: $($_.Exception.Message)"
    }
}

Dump-Policies $hq "HQ"
Dump-Policies $br "Branch"
