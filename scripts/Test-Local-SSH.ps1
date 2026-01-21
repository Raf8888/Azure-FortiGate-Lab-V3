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
        Start-Sleep -Seconds 2
        
        # Check for password prompt
        $output = $reader.ReadToEnd()
        Write-Host $output
        
        if ($output -match "password") {
            Write-Host "Sending Password..." -ForegroundColor Yellow
            $writer.WriteLine("LabNet!2025xY")
            Start-Sleep -Seconds 2
            
            $output2 = $reader.ReadToEnd()
            Write-Host $output2
            
            if ($output2 -match "azureuser@") {
                Write-Host "SUCCESS: Connected to Spoke VM!" -ForegroundColor Green
            }
            else {
                Write-Host "FAIL: Could not log in." -ForegroundColor Red
            }
        }
        else {
            Write-Host "FAIL: No password prompt. checking output..." -ForegroundColor Red
        }
        
        Remove-SSHSession -SessionId $s.SessionId
    }
    catch {
        Write-Error "Failed to connect to $name : $($_.Exception.Message)"
    }
}

Test-SSH-Jump $hq "HQ"
