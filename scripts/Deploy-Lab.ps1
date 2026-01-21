# Deploy-Lab.ps1
# Deploys Azure FortiGate Lab V3
# 
# Purpose: Orchestrates the deployment of Bicep templates for HQ or Branch sites.
# Usage: .\Deploy-Lab.ps1 [-ConfigPath <path>] [-SiteB]
# Dependencies: Azure CLI, PowerShell
# Author: Azure FortiGate Lab V3
# Date: 2026-01-15

param(
    [string]$ConfigPath,
    [switch]$SiteB
)

$ErrorActionPreference = 'Stop'
$scriptDir = $PSScriptRoot

# Select config file
if ([string]::IsNullOrWhiteSpace($ConfigPath)) {
    if ($SiteB) {
        $ConfigPath = "$scriptDir\..\config\site-b.json"
    }
    else {
        $ConfigPath = "$scriptDir\..\config\lab.json"
    }
}

$bicepPath = "$scriptDir\..\bicep\site.bicep"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Azure FortiGate Lab V3 - Deployment  " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. Read Config
if (-not (Test-Path $ConfigPath)) { throw "Config file not found: $ConfigPath" }
$lab = Get-Content $ConfigPath -Raw | ConvertFrom-Json

$location = $lab.location
$rgName = $lab.resourceGroup

Write-Host "`nConfiguration:" -ForegroundColor Green
Write-Host "  Config File: $ConfigPath"
Write-Host "  Location: $location"
Write-Host "  Resource Group: $rgName"
Write-Host "  FortiGate: $($lab.fortigate.vmName) ($($lab.fortigate.size))"

# 2. Check Az Login
$acc = az account show -o json 2>$null | ConvertFrom-Json
if (-not $acc) {
    Write-Host "Not logged in. Running 'az login'..." -ForegroundColor Yellow
    az login
    $acc = az account show -o json | ConvertFrom-Json
}
Write-Host "  Subscription: $($acc.name)" -ForegroundColor Gray

# 3. Create Resource Group
Write-Host "`nCreating Resource Group: $rgName" -ForegroundColor Cyan
az group create -n $rgName -l $location -o none

# 4. Create Parameters File
$paramsFile = "$scriptDir\..\bicep\params-temp.json"
$params = @{
    '$schema'      = "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#"
    contentVersion = "1.0.0.0"
    parameters     = @{
        location    = @{ value = $location }
        hubConfig   = @{ value = $lab.hub }
        fgtConfig   = @{ value = $lab.fortigate }
        spokeConfig = @{ value = $lab.spoke }
    }
}
$params | ConvertTo-Json -Depth 10 | Set-Content $paramsFile -Encoding UTF8
Write-Host "  Generated params file: $paramsFile" -ForegroundColor Gray

# 5. Deploy
$deploymentName = "fgtlab-deploy-" + (Get-Date -Format "yyyyMMdd-HHmmss")

Write-Host "Starting Bicep deployment... (10-15 minutes)" -ForegroundColor Cyan

az deployment group create `
    --name $deploymentName `
    --resource-group $rgName `
    --template-file $bicepPath `
    --parameters "@$paramsFile" `
    -o table

$exitCode = $LASTEXITCODE

# Cleanup temp file
Remove-Item $paramsFile -ErrorAction SilentlyContinue

if ($exitCode -eq 0) {
    Write-Host "`nDeployment Successful!" -ForegroundColor Green
    
    # Fetch Outputs
    $outputs = az deployment group show -g $rgName --name $deploymentName --query properties.outputs -o json | ConvertFrom-Json
    
    Write-Host "`n========================================" -ForegroundColor White
    Write-Host "  LAB DETAILS" -ForegroundColor White
    Write-Host "========================================" -ForegroundColor White
    Write-Host "  FGT Public IP: $($outputs.fgtPublicIp.value)"
    Write-Host "  FGT GUI URL:   https://$($outputs.fgtFqdn.value)"
    Write-Host "  FGT LAN IP:    $($outputs.fgtLanIp.value)"
    Write-Host "  Spoke VM IP:   $($outputs.spokeVmIp.value)"
    Write-Host "  Admin User:    $($lab.fortigate.adminUsername)"
    Write-Host "  Admin Pass:    (see config)"
    Write-Host "========================================" -ForegroundColor White
}
else {
    Write-Error "Deployment failed. Check Azure Portal or logs above."
}
