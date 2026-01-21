$rgs = @("rg-fgtlab-hq", "rg-fgtlab-branch")
Write-Host "Waiting for RGs to be deleted..." -ForegroundColor Cyan
while ($true) {
    $found = $false
    foreach ($rg in $rgs) {
        $exists = az group exists -n $rg
        if ($exists -eq 'true') {
            Write-Host "  $rg still exists..." -ForegroundColor Gray
            $found = $true
        }
    }
    if (-not $found) {
        Write-Host "All RGs deleted!" -ForegroundColor Green
        break
    }
    Start-Sleep -Seconds 10
}
