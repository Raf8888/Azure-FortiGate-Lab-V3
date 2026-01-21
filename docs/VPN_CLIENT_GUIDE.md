# 🔐 FortiClient VPN Configuration Guide
<!--
  File: docs/VPN_CLIENT_GUIDE.md
  Purpose: End-user instructions for configuring FortiClient VPN to connect to the lab.
  Author: Azure FortiGate Lab V3
  Date: 2026-01-15
-->

This guide explains how to configure the FortiClient VPN app to connect to the Azure FortiGate Lab.

---

## 1. Download & Install
Download the **FortiClient VPN** (free version) from the official website:
- [Download FortiClient VPN](https://www.fortinet.com/support/product-downloads)
- Select the installer for your OS (Windows/Mac/Linux)

---

## 2. Configuration Details

Use the following settings to configure your connection:

| Setting                | Value                  |
|------------------------|------------------------|
| **VPN Type**           | SSL-VPN                |
| **Connection Name**    | `Azure Lab VPN`        |
| **Description**        | Access to Azure Lab    |
| **Remote Gateway**     | **`172.206.195.150`**  |
| **Customize Port**     | **8443** (Checked)     |
| **Client Certificate** | None                   |
| **Authentication**     | Prompt on Login        |

> **Note:** You can find the `<HQ-FortiGate-Public-IP>` by running `.\scripts\Verify-Lab.ps1` or looking at the deployment output.

---

## 3. Login Credentials

Use the pre-configured VPN user:

- **Username:** `vpnuser`
- **Password:** `VpnUser123!`

---

## 4. Step-by-Step Instructions

1.  Open **FortiClient Console**.
2.  Click **"Configure VPN"**.
3.  Select **SSL-VPN** tab.
4.  Enter the **Connection Name**: `Azure Lab VPN`.
5.  Enter **Remote Gateway**: Input the Public IP of your HQ FortiGate.
6.  Check **Customize Port** and enter **8443**.
7.  Click **Save**.
8.  Select your new connection, enter username `vpnuser` and password `VpnUser123!`.
9.  Click **Connect**.
10. Accept the **Self-Signed Certificate Warning** (Click Yes/Continue).

---

## 5. Verification

Once connected, you should be able to reach internal resources:

### Test Connectivity
Open Command Prompt or Terminal and ping the FortiGate LAN IP to verify traffic is tunneling:
```cmd
ping 10.200.1.4
```

### Access Internal Resources
You can now access:
- **FortiGate Web GUI:** `https://10.200.1.4` (Internal IP access)
- **SSH to FortiGate:** `ssh fgtadmin@10.200.1.4`
- **SSH to Spoke VM:** `ssh azureuser@10.201.1.4` (Directly!)

---

## 🔧 Troubleshooting

- **Certificate Error:** This is normal for lab environments using self-signed certificates. Always accept/proceed.
- **Connection Timeout:** 
  - Verify you are using port **8443**.
  - Check if the FortiGate Public IP has changed (Azure Dynamic IP).
  - Ensure the **Network Security Group (NSG)** on Azure allows inbound TCP 8443 (default deployment does).
- **Authentication Failed:** Verify password is exactly `VpnUser123!`.
- **SSH Host Key Error:** If you see `WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!`, it means the lab was redeployed. Run:
  ```cmd
  ssh-keygen -R <IP-Address>
  ```
  Or manually delete the entry in `%USERPROFILE%\.ssh\known_hosts`.
