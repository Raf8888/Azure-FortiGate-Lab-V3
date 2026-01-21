import os
import shutil
import re
import subprocess
import time
import json
import socket

# --- CONFIGURATION ---
SOURCE_DIR = os.getcwd()
PARENT_DIR = os.path.dirname(SOURCE_DIR)
TARGET_DIR = os.path.join(PARENT_DIR, "lab-v4-replication")
MAX_RETRIES = 5
RETRY_DELAY = 60 # seconds

# Replacement Rules (Order matters!)
REPLACEMENTS = [
    (r"rg-fgtlab-", "rg-fgtlab-v4-"),
    (r"vnet-hub-", "vnet-hub-v4-"),
    (r"vnet-spoke-", "vnet-spoke-v4-"),
    (r"pip-fgt-", "pip-fgt-v4-"),
    (r"fgt-hq-01", "fgt-hq-v4"),
    (r"fgt-branch-01", "fgt-branch-v4"),
    (r"fgt-hq-lab", "fgt-hq-lab-v4"),
    (r"fgt-branch-lab", "fgt-branch-lab-v4"),
    (r"vm-spoke-", "vm-spoke-v4-"),
    # Add -v3 to -v4 general replacement if found
    (r"-v3", "-v4"),
]

def log(msg, color="white"):
    print(f"[{time.strftime('%H:%M:%S')}] {msg}")

def setup_workspace():
    log("PHASE 1: Workspace Setup")
    if os.path.exists(TARGET_DIR):
        log(f"Removing existing target: {TARGET_DIR}")
        shutil.rmtree(TARGET_DIR)
    
    log(f"Copying {SOURCE_DIR} -> {TARGET_DIR}")
    
    def ignore_patterns(path, names):
        return [n for n in names if n in ['.git', '.agent', 'brain', 'artifacts', 'v4_migration_log.md', 'night_shift_report.md']]

    shutil.copytree(SOURCE_DIR, TARGET_DIR, ignore=ignore_patterns)
    
    # Git Init
    subprocess.run(["git", "init"], cwd=TARGET_DIR, check=False)
    log("Workspace verified.")

def refactor_codebase():
    log("PHASE 2: Refactoring Codebase (Renaming to v4)")
    
    extensions = ['.json', '.bicep', '.ps1', '.md']
    
    for root, dirs, files in os.walk(TARGET_DIR):
        for file in files:
            if any(file.endswith(ext) for ext in extensions):
                filepath = os.path.join(root, file)
                
                with open(filepath, 'r', encoding='utf-8', errors='ignore') as f:
                    content = f.read()
                
                new_content = content
                changes = 0
                for pattern, replace in REPLACEMENTS:
                    if re.search(pattern, new_content):
                        new_content = re.sub(pattern, replace, new_content)
                        changes += 1
                
                if changes > 0:
                    with open(filepath, 'w', encoding='utf-8') as f:
                        f.write(new_content)
                    log(f"Updated {file} ({changes} changes)")

def execute_powershell(script_name, cwd):
    # Wrapper to run PS1 scripts
    cmd = ["powershell", "-ExecutionPolicy", "Bypass", "-File", script_name]
    result = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)
    return result

def deploy_orchestration():
    log("PHASE 3: Deployment Orchestration (Zero-Touch)")
    
    scripts_dir = os.path.join(TARGET_DIR, "scripts")
    
    # 1. Deploy HQ
    retries = 0
    while retries < MAX_RETRIES:
        log(f"Deploying HQ (Attempt {retries+1}/{MAX_RETRIES})...")
        # Deploy-Lab.ps1 defaults to lab.json, which is now refactored.
        res = execute_powershell("Deploy-Lab.ps1", scripts_dir)
        
        if res.returncode == 0:
            log("HQ Deployment SUCCESS.")
            break
        else:
            log(f"HQ Deployment FAILED.\nError Snippet: {res.stderr[:200]}")
            if "Quota" in res.stderr or "Quota" in res.stdout:
                log("Quota Limit Detected. Sleeping 60s...")
            else:
                log("Generic Error. Sleeping 60s...")
            
            time.sleep(RETRY_DELAY)
            retries += 1
    
    if retries == MAX_RETRIES:
        log("CRITICAL: HQ Deployment failed after max retries.")
        # Proceed? No, abort.
        return False

    # 2. Deploy Branch
    retries = 0
    while retries < MAX_RETRIES:
        log(f"Deploying Branch (Attempt {retries+1}/{MAX_RETRIES})...")
        cmd = ["pwsh", "-ExecutionPolicy", "Bypass", "-File", "Deploy-Lab.ps1", "-SiteB"]
        res = subprocess.run(cmd, cwd=scripts_dir, capture_output=True, text=True)
        
        if res.returncode == 0:
            log("Branch Deployment SUCCESS.")
            break
        else:
            log(f"Branch Deployment FAILED.\nError: {res.stderr[:200]}")
            time.sleep(RETRY_DELAY)
            retries += 1

    # 3. Configure
    log("Configuring Labs (VPN/Routes/Policies)...")
    res = execute_powershell("Configure-Lab.ps1", scripts_dir)
    if res.returncode == 0:
        log("Configuration Applied Successfully.")
    else:
        log("Configuration Script Failed (Check Logs).")
        # Continue to verify anyway

    return True

def verification_loop():
    log("PHASE 4: Autonomous Verification")
    scripts_dir = os.path.join(TARGET_DIR, "scripts")
    
    # Run Verify-Lab.ps1
    log("Running Verification Script...")
    res = execute_powershell("Verify-Lab.ps1", scripts_dir)
    print(res.stdout)
    
    if "PASS" in res.stdout and "FAIL" not in res.stdout:
         log("✅ LAB V4 IS FULLY OPERATIONAL")
    else:
         log("⚠️ Verification found issues. Review output above.")

if __name__ == "__main__":
    log("🚀 STARTING V4 REPLICATION & DEPLOYMENT")
    try:
        setup_workspace()
        refactor_codebase()
        success = deploy_orchestration()
        if success:
            verification_loop()
        else:
            log("❌ Deployment Aborted.")
    except Exception as e:
        log(f"FATAL ERROR: {str(e)}")
        
