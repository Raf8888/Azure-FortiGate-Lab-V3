$ip = "172.191.41.148"
Write-Host "Polling SSH on $ip..." -ForegroundColor Cyan
for ($i = 1; $i -le 24; $i++) {
    $r = Test-NetConnection -ComputerName $ip -Port 22 -WarningAction SilentlyContinue
    if ($r.TcpTestSucceeded) {
        Write-Host "Success! SSH is Open." -ForegroundColor Green
        exit 0
    }
    Write-Host "Attempt $i : Port 22 Closed. Waiting 5s..." -ForegroundColor Gray
    Start-Sleep -Seconds 5
}
Write-Host "Timeout waiting for SSH." -ForegroundColor Red
exit 1
