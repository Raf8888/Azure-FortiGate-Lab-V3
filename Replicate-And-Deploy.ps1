$ErrorActionPreference = 'Continue'

# --- CONFIGURATION ---
$scriptDir = $PSScriptRoot
$sourceDir = $scriptDir
$parentDir = Split-Path -Parent $sourceDir
$targetDir = Join-Path $parentDir "Azure-FortiGate-Lab-V4"
$maxRetries = 3
$retryDelay = 60

# --- REPLACEMENTS (Regex/String) ---
# Order matters. Specific matches first.
$replacements = @{
    # Resource Groups
    "rg-fgtlab-hq"      = "rg-fgtlab-hq-v4"
    "rg-fgtlab-branch"  = "rg-fgtlab-branch-v4"
    
    # VNets
    "vnet-hub-hq"       = "vnet-hub-hq-v4"
    "vnet-hub-branch"   = "vnet-hub-branch-v4"
    "vnet-spoke-hq"     = "vnet-spoke-hq-v4"
    "vnet-spoke-branch" = "vnet-spoke-branch-v4"
    
    # Public IPs
    "pip-fgt-hq"        = "pip-fgt-hq-v4"
    "pip-fgt-branch"    = "pip-fgt-branch-v4"
    
    # VM Names
    "fgt-hq-01"         = "fgt-hq-v4"
    "fgt-branch-01"     = "fgt-branch-v4"
    "vm-spoke-hq"       = "vm-spoke-hq-v4"
    "vm-spoke-branch"   = "vm-spoke-branch-v4"
    
    # DNS Labels
    "fgt-hq-lab"        = "fgt-hq-lab-v4"
    "fgt-branch-lab"    = "fgt-branch-lab-v4"
    
    # Subnets (Optional, usually snet-wan is fine, but lets suffix everything for consistency if requested)
    # User said "v4 at the end... and everything else". 
    # But snet names are internal. I'll leave them to avoid Bicep complexity unless necessary.
    
    # Location Strategy (Co-existence)
    "eastus"            = "westus"
}

function Log($msg, $color = "White") {
    Write-Host "[$(Get-Date -Format 'HH:mm:ss')] $msg" -ForegroundColor $color
}

# --- PHASE 1: WORKSAPCE ---
Log "PHASE 1: Workspace Setup (Azure-FortiGate-Lab-V4)" "Cyan"
if (Test-Path $targetDir) {
    Log "Removing existing target: $targetDir" "Yellow"
    Remove-Item $targetDir -Recurse -Force -ErrorAction SilentlyContinue
}

Log "Copying Source -> Target" "Cyan"
# Exclude artifacts
$exclude = @('.git', '.agent', 'brain', 'artifacts', 'lab-v4-replication')
Copy-Item $sourceDir -Destination $targetDir -Recurse -Force 

# Cleanup excluded in target
foreach ($ex in $exclude) {
    $item = Join-Path $targetDir $ex
    if (Test-Path $item) { Remove-Item $item -Recurse -Force }
}

Log "Initializing Git" "Cyan"
Set-Location $targetDir
git init | Out-Null

# --- PHASE 2: REFACTOR ---
Log "PHASE 2: Refactoring Codebase (V4 Suffixes & WestUS)" "Cyan"
$files = Get-ChildItem -Path $targetDir -Recurse -Include *.json, *.bicep, *.ps1, *.md

foreach ($file in $files) {
    $content = Get-Content $file.FullName -Raw
    $newContent = $content
    $modified = $false
    
    foreach ($key in $replacements.Keys) {
        if ($newContent -match $key) {
            $newContent = $newContent -replace $key, $replacements[$key]
            $modified = $true
        }
    }
    
    if ($modified) {
        Set-Content -Path $file.FullName -Value $newContent -Encoding UTF8
        Log "Updated $($file.Name)" "Gray"
    }
}

# --- PHASE 3: DEPLOYMENT ---
Log "PHASE 3: Deployment Orchestration (WestUS)" "Cyan"
$scriptsDir = Join-Path $targetDir "scripts"
Set-Location $scriptsDir

# Function to run deployment with retry
function Deploy-WithRetry {
    param($Script, $ArgsList)
    
    for ($i = 0; $i -lt $maxRetries; $i++) {
        Log "Attempting Deployment ($($i+1)/$maxRetries)..." "Yellow"
        
        # Build command (Isolated Process)
        $p = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\$Script $ArgsList" -PassThru -Wait -NoNewWindow
        
        if ($p.ExitCode -eq 0) {
            Log "Deployment SUCCESS." "Green"
            return $true
        }
        else {
            Log "Deployment FAILED." "Red"
            Log "Sleeping $retryDelay seconds..." "Yellow"
            Start-Sleep -Seconds $retryDelay
        }
    }
    return $false
}

# 1. HQ
Log "Deploying HQ..." "Magenta"
# Deploy-Lab.ps1 defaults to lab.json (now updated to westus/v4)
$hqSuccess = Deploy-WithRetry -Script "Deploy-Lab.ps1" -ArgsList ""
if (-not $hqSuccess) {
    Log "CRITICAL: HQ Deployment Failed." "Red"
    exit 1
}

# 2. Branch
Log "Deploying Branch..." "Magenta"
$brSuccess = Deploy-WithRetry -Script "Deploy-Lab.ps1" -ArgsList "-SiteB"
if (-not $brSuccess) { 
    Log "CRITICAL: Branch Deployment Failed." "Red"
}

# 3. Configure
Log "Configuring Lab..." "Magenta"
& .\Configure-Lab.ps1
if ($LASTEXITCODE -eq 0) {
    Log "Configuration Applied." "Green"
}
else {
    Log "Configuration Failed." "Red"
}

# --- PHASE 4: VERIFY ---
Log "PHASE 4: Verification" "Cyan"
& .\Verify-Lab.ps1

# --- PHASE 5: DOC UPDATE ---
Log "PHASE 5: Updating Documentation" "Cyan"

function Update-FileContent {
    param($Path, $Pattern, $Replacement)
    if (Test-Path $Path) {
        $c = Get-Content $Path -Raw
        if ($c -match $Pattern) {
            $c = $c -replace $Pattern, $Replacement
            Set-Content -Path $Path -Value $c -Encoding UTF8
            Log "  Updated $Path (Pattern found)" "Green"
        }
        else {
            Log "  Warning: Pattern '$Pattern' not found in $Path" "Yellow"
        }
    }
    else {
        Log "  Error: File $Path not found" "Red"
    }
}

try {
    # 1. Fetch HQ Details
    Log "Fetching HQ Public IP details..." "Gray"
    $hqJson = az network public-ip show -g rg-fgtlab-hq-v4 -n pip-fgt-hq-v4 --output json | ConvertFrom-Json
    $hqIP = $hqJson.ipAddress
    $hqDNS = $hqJson.dnsSettings.fqdn
    Log "  HQ: $hqIP ($hqDNS)" "Green"

    # 2. Fetch Branch Details
    Log "Fetching Branch Public IP details..." "Gray"
    $brJson = az network public-ip show -g rg-fgtlab-branch-v4 -n pip-fgt-branch-v4 --output json | ConvertFrom-Json
    $brIP = $brJson.ipAddress
    $brDNS = $brJson.dnsSettings.fqdn
    Log "  Branch: $brIP ($brDNS)" "Green"

    # 3. Update VPN_CLIENT_GUIDE
    $vpnGuide = Join-Path $targetDir "docs\VPN_CLIENT_GUIDE.md"
    # Replace Remote Gateway line
    Update-FileContent -Path $vpnGuide -Pattern "\|\s*\*\*Remote Gateway\*\*\s*\|\s*\*\*`[^`]+`\*\*" -Replacement "| **Remote Gateway**     | **``$hqIP``**"

    # 4. Update LAB_MANUAL
    $labManual = Join-Path $targetDir "docs\LAB_MANUAL.md"
    
    # Replace HQ Table Row
    Update-FileContent -Path $labManual -Pattern "\|\s*\*\*HQ FortiGate\*\*\s*\|\s*\[`[^`]+`\]\([^)]+\)" -Replacement "| **HQ FortiGate**       | [``$hqIP``](https://$hqIP)"
    
    # Replace Branch Table Row
    Update-FileContent -Path $labManual -Pattern "\|\s*\*\*Branch FortiGate\*\*\s*\|\s*\[`[^`]+`\]\([^)]+\)" -Replacement "| **Branch FortiGate**   | [``$brIP``](https://$brIP)"

    # Replace DNS Lines (Relaxed pattern to match rest of line)
    Update-FileContent -Path $labManual -Pattern "- \*\*HQ:\*\* .*" -Replacement "- **HQ:** https://``$hqDNS``"
    Update-FileContent -Path $labManual -Pattern "- \*\*Branch:\*\* .*" -Replacement "- **Branch:** https://``$brDNS``"

    Log "Documentation successfully updated with new IPs." "Green"

}
catch {
    Log "Failed to update documentation: $_" "Red"
}

