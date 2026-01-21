$ErrorActionPreference = 'Stop'
Import-Module Posh-SSH -Force

$hq = "172.206.195.150"
$br = "20.83.190.212"
$user = "fgtadmin"
$pass = "LabNet!2025xY"
$cred = New-Object PSCredential($user, (ConvertTo-SecureString $pass -AsPlainText -Force))

$cmds_hq = @(
    "config firewall policy",
    "edit 10",
    "set name S2S-Outbound",
    "set srcintf port2",
    "set dstintf to_site_b",
    "set action accept",
    "set srcaddr all",
    "set dstaddr all",
    "set schedule always",
    "set service ALL",
    "set logtraffic all",
    "set nat enable",
    "next",
    "edit 11",
    "set name S2S-Inbound",
    "set srcintf to_site_b",
    "set dstintf port2",
    "set action accept",
    "set srcaddr all",
    "set dstaddr all",
    "set schedule always",
    "set service ALL",
    "set logtraffic all",
    "set nat enable",
    "end"
)

$cmds_br = @(
    "config firewall policy",
    "edit 10",
    "set name S2S-Outbound",
    "set srcintf port2",
    "set dstintf to_site_a",
    "set action accept",
    "set srcaddr all",
    "set dstaddr all",
    "set schedule always",
    "set service ALL",
    "set logtraffic all",
    "set nat enable",
    "next",
    "edit 11",
    "set name S2S-Inbound",
    "set srcintf to_site_a",
    "set dstintf port2",
    "set action accept",
    "set srcaddr all",
    "set dstaddr all",
    "set schedule always",
    "set service ALL",
    "set logtraffic all",
    "set nat enable",
    "end"
)

function Apply-Config ($ip, $name, $cmds) {
    Write-Host "`n--- Applying Policies to $name ($ip) ---" -ForegroundColor Cyan
    try {
        $s = New-SSHSession -ComputerName $ip -Credential $cred -AcceptKey -Force -ErrorAction Stop
        foreach ($line in $cmds) {
            Invoke-SSHCommand -SessionId $s.SessionId -Command $line
        }
        Remove-SSHSession -SessionId $s.SessionId
        Write-Host "Success." -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to connect to $name : $($_.Exception.Message)"
    }
}

Apply-Config $hq "HQ" $cmds_hq
Apply-Config $br "Branch" $cmds_br
