$ErrorActionPreference = 'Stop'

# 1. Destroy V3 (To free quota)
Write-Host "--- DESTROYING V3 (Freeing Quota) ---" -ForegroundColor Red
.\Destroy-Lab.ps1 -Force
.\Destroy-Lab.ps1 -SiteB -Force

# 2. Clean Failed V4 RGs
Write-Host "--- Cleaning Failed V4 RGs ---" -ForegroundColor Yellow
az group delete -n rg-fgtlab-v4-hq --yes --no-wait
az group delete -n rg-fgtlab-v4-branch --yes --no-wait

# Wait for deletion?
# Destroy-Lab.ps1 is async? No, usually blocks.
# Check Deploy-Lab script... usually WaitFor-Delete needed?
# I'll add a wait loop for Quota availability.

Write-Host "--- Waiting for Quota ---" -ForegroundColor Cyan
do {
    $usage = az vm list-usage -l eastus --query "[?localName=='Total Regional vCPUs'].currentValue" -o tsv
    Write-Host "Current Usage: $usage / 10"
    Start-Sleep -Seconds 10
} while ([int]$usage -gt 0)

# 3. Deploy V4
Write-Host "--- DEPLOYING V4 (Sequential) ---" -ForegroundColor Green
# HQ
.\Deploy-Lab.ps1 -ConfigPath "..\config\lab-v4.json"
# Branch
.\Deploy-Lab.ps1 -ConfigPath "..\config\site-b-v4.json" -SiteB # -SiteB might be redundant but safe

# 4. Configure V4
Write-Host "--- CONFIGURING V4 ---" -ForegroundColor Magenta
.\Configure-Lab-V4.ps1

# 5. Verify
Write-Host "--- VERIFYING V4 ---" -ForegroundColor Cyan
.\Verify-Lab-V4.ps1 
# Verify-Lab.ps1 uses `Get-Content lab.json`. It needs to read -V4 configs.
# I'll create Verify-Lab-V4.ps1.
