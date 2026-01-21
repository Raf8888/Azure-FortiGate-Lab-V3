$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hq = "172.206.195.150"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$cred = New-Object PSCredential($user, (ConvertTo-SecureString $pass -AsPlainText -Force))

function Test-SSH-Jump ($ip, $name) {
    Write-Host "`n--- Testing SSH Jump from $name ($ip) to Spoke (10.201.1.4) ---" -ForegroundColor Cyan
    try {
        $s = New-SSHSession -ComputerName $ip -Credential $cred -AcceptKey -Force -ErrorAction Stop
        
        $stream = $s.Session.CreateShellStream("vt100", 80, 24, 800, 600, 1024)
        $writer = New-Object System.IO.StreamWriter($stream)
        $reader = New-Object System.IO.StreamReader($stream)
        $writer.AutoFlush = $true
        
        # Initiate SSH from FortiGate to Spoke
        $writer.WriteLine("execute ssh azureuser@10.201.1.4")
        
        # Wait for potential prompts
        $buffer = ""
        $timeout = [DateTime]::Now.AddSeconds(10)
        
        while ([DateTime]::Now -lt $timeout) {
            if ($stream.DataAvailable) {
                $chunk = $reader.Read() # Read char by char or chunks
                # PoshSSH Read() reads what's available
                # But Reader is text.
                # Easier: ReadLine? No, prompts don't have newlines.
                # Use $stream.Read() which returns string of available data.
                $txt = $stream.Read()
                $buffer += $txt
                Write-Host $txt -NoNewline
                
                if ($buffer -match "\(yes\/no\)\?") {
                    Write-Host "`n[Auto-Reply] YES" -ForegroundColor Yellow
                    $writer.WriteLine("yes")
                    $buffer = "" # Reset
                    $timeout = [DateTime]::Now.AddSeconds(10) # Extend
                }
                
                if ($buffer -match "password:") {
                    Write-Host "`n[Auto-Reply] Password" -ForegroundColor Yellow
                    $writer.WriteLine("LabNet!2025xY")
                    # Break loop and read result
                    Start-Sleep -Seconds 2
                    Write-Host $reader.ReadToEnd()
                    break
                }
            }
            Start-Sleep -Milliseconds 100
        }
        
        Remove-SSHSession -SessionId $s.SessionId
    }
    catch {
        Write-Error "Failed to connect to $name : $($_.Exception.Message)"
    }
}

Test-SSH-Jump $hq "HQ"
