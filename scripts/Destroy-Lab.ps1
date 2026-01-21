# Destroy-Lab.ps1
# Cleanup script for Azure FortiGate Lab V3
#
# Purpose: Deletes the Resource Groups for HQ and Branch sites.
# Usage: .\Destroy-Lab.ps1 [-SiteB] [-Force]
# Author: Azure FortiGate Lab V3
# Date: 2026-01-15

param(
    [switch]$Force,
    [switch]$SiteBOnly
)

$ErrorActionPreference = 'Stop'
$scriptDir = $PSScriptRoot

Write-Host "========================================" -ForegroundColor Red
Write-Host "  Azure FortiGate Lab V3 - DESTROY     " -ForegroundColor Red
Write-Host "========================================" -ForegroundColor Red

# Load Configuration
$hq = Get-Content "$scriptDir\..\config\lab.json" -Raw | ConvertFrom-Json
$branch = Get-Content "$scriptDir\..\config\site-b.json" -Raw | ConvertFrom-Json

if ($SiteBOnly) {
    $resourceGroups = @($branch.resourceGroup)
}
else {
    $resourceGroups = @($hq.resourceGroup, $branch.resourceGroup)
}

Write-Host "`nThe following Resource Groups will be DELETED:" -ForegroundColor Yellow
$resourceGroups | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }

if (-not $Force) {
    $confirm = Read-Host "`nAre you sure? Type 'DELETE' to confirm"
    if ($confirm -ne 'DELETE') {
        Write-Host "Aborted." -ForegroundColor Yellow
        exit 0
    }
}

foreach ($rg in $resourceGroups) {
    Write-Host "`nDeleting $rg..." -ForegroundColor Yellow
    $exists = az group exists -n $rg
    if ($exists -eq 'true') {
        az group delete -n $rg --yes --no-wait
        Write-Host "  Deletion initiated (async)" -ForegroundColor Green
    }
    else {
        Write-Host "  Resource Group does not exist, skipping." -ForegroundColor Gray
    }
}

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "  Cleanup initiated!                   " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "Resource Groups are being deleted in the background." -ForegroundColor Gray
Write-Host "Check Azure Portal for status." -ForegroundColor Gray
