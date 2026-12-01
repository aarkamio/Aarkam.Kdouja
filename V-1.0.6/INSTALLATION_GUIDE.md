# Aarkam Kdouja Installation & Deployment Guide (Version V-1.0.6)

This guide covers the deployment and **Sovereign License Registration** of **Aarkam Kdouja `V-1.0.6`** across **Standalone Server Daemon (`kdoujad`)**, **Enterprise CLI (`kdouja`)**, **Docker**, and **Embedded .NET SDK (`Aarkam.Kdouja.SDK.Embedded`)** — with **zero .NET runtime prerequisites** for binary archives (self-contained `.NET 10` bundles) and **Aarkam V2 Unified Port Matrix (`N=7`)** bindings (**HTTP `7777` / HTTPS `57777`**).

---

## 🌐 Default Port Allocation & Security Defaults (v1.0.6)

| Endpoint | Default Port | Bind Default (v1.0.6) | Protocol | Purpose |
| :--- | :---: | :---: | :--- | :--- |
| **HTTP** | **`7777`** | `127.0.0.1` *(or `0.0.0.0` with `KDOUJA_API_KEY`)* | HTTP/1.1 | Health probes (`/healthz`), CLI Bridge (`/api/v1/*`), metadata (`/`) |
| **HTTPS** | **`57777`** | `127.0.0.1` *(or `0.0.0.0` with `KDOUJA_API_KEY`)* | HTTP/1.1 & HTTP/2 (TLS) | High-throughput gRPC (`KeyValueService`, `StorageService`) & HTTPS API |

> **Security Default in `v1.0.6`:** `kdoujad` binds to loopback (`127.0.0.1`) by default. Set `KDOUJA_API_KEY` (enforced via constant-time comparison on HTTP `/` + `/api/*` and all gRPC services) to bind `0.0.0.0` securely for remote clients. `/healthz` remains open for orchestrator probes.

---

## 🚀 Quick Automated Installation (Standalone Server & CLI)

### 1. Windows Installation (PowerShell)

Run PowerShell as Administrator (or standard user with `-UserOnly`):

```powershell
# Verify archive integrity first (optional):
Get-FileHash .\kdouja-v1.0.6-win-x64.zip -Algorithm SHA256

# Extract release archive:
Expand-Archive -Path .\kdouja-v1.0.6-win-x64.zip -DestinationPath .\kdouja-install

# Run the automated installer:
cd .\kdouja-install
.\install-kdouja.ps1
```

#### What the Windows Installer Does:
1. **Installs Self-Contained Binaries**: Deploys `kdoujad.exe`, `kdouja.exe`, and `kdouja-cli.exe` to `C:\Program Files\Aarkam\Kdouja` (or `%LOCALAPPDATA%\Aarkam\Kdouja` if non-admin).
2. **Configures PATH & Environment**: Permanently prepends the installation directory to Machine/User `Path`, and configures `KDOUJA_BASE_DIRECTORY` and `KDOUJA_ENDPOINT=http://localhost:7777`.
3. **Instant Shell Recognition**: Broadcasts `WM_SETTINGCHANGE` so active and new terminals recognize `kdouja` and `kdouja-cli` immediately.
4. **Initializes Config & Windows Service**: Auto-selects the best non-OS NVMe/SSD data partition, writes `appsettings.json` (`HTTP 7777` / `HTTPS 57777`), creates `start-kdoujad.cmd`, and registers/starts the `KdoujaServer` Windows Service (pass `-SkipService` to opt out).

---

### 2. Linux Installation (Bash)

Supported Distributions: Ubuntu 22.04/24.04 LTS, Debian 12+, RHEL/Rocky/AlmaLinux 9+ (`x86_64`).

```bash
# Verify archive integrity:
sha256sum -c SHA256SUMS.txt

# Extract release archive:
unzip kdouja-v1.0.6-linux-x64.zip -d kdouja-install
cd kdouja-install

# Run the automated installer with root/sudo:
sudo ./install-kdouja.sh --service
```

---

## 🔐 License Registration & Activation Guide (Standalone & Embedded)

Kdouja enforces offline sovereign licensing (`RSA-4096 / SHA-512 PSS` + private machine-bound `HMAC-V3` seals + anti-reset OS/Registry anchoring + offline `kdouja.crl` revocation + pre-write capacity/node quotas) with **zero phone-home telemetry**.

- **30-Day Machine-Wide Community Evaluation Trial**: Automatically granted once per fresh machine (up to 10 TB, 1 node). Deleting the data directory does **not** reset the trial.
- **Commercial / Sovereign License**: Hardware-locked to the host's deterministic fingerprint (`ARK-{15-char-Base36}-{HEX8}-{HEX8}-{HEX8}`) via an Aarkam-signed `.arkbundle` or `.arklic` file.
- **Read-Only Fallback on Expiry**: If a trial or license expires, write operations are blocked while **read operations remain allowed** so operators can safely inspect, back up, and recover data.

---

### A. Registering a License for **Embedded .NET Applications** (`Aarkam.Kdouja.SDK.Embedded 1.0.6`)

Install the self-contained SDK packages:

```bash
dotnet add package Aarkam.Kdouja.SDK --version 1.0.6
dotnet add package Aarkam.Kdouja.SDK.Embedded --version 1.0.6
dotnet add package Aarkam.Kdouja.SDK.AspNetCore --version 1.0.6
```

#### Step 1 — Extract the Target Host's Node Fingerprint (`ARK-{15-char-Base36}-{HEX8}-{HEX8}-{HEX8}`)

Run on the exact deployment server/VM:

```csharp
using Aarkam.Kdouja.SDK.Embedded;

string fp = EmbeddedKdoujaExtensions.GetNodeFingerprint();
Console.WriteLine($"Node Fingerprint: {fp}");
// Example: ARK-T7YO6FP145WWK2Z-9FFE0180-65E78C90-46AB5FFE
```

*(Or run `kdouja license fingerprint --table` on the host.)*

#### Step 2 — Register & Seal the `.arkbundle` / `.arklic` in Embedded Mode (Choose Any Method)

1. **Fluent Startup API (`Program.cs`) — Recommended for Production:**
   ```csharp
   using Aarkam.Kdouja.SDK;
   using Aarkam.Kdouja.SDK.AspNetCore;
   using Aarkam.Kdouja.SDK.Embedded;

   builder.Services.AddKdouja(builder.Configuration)
       .UseEmbedded()
       // Applies & seals the bundle at startup; requireActivation: true disables the 30-day trial
       // and fails fast via KdoujaEmbeddedStartupValidator if invalid or missing.
       .WithActivation("/etc/kdouja/license.arkbundle", requireActivation: true)
       .WithTelemetry();

   builder.Services.AddHealthChecks()
       .AddKdoujaHealthCheck(); // Reports Unhealthy if license-locked
   ```

2. **`appsettings.json` (`Kdouja:Activation` Section):**
   ```json
   {
     "Kdouja": {
       "Mode": "Embedded",
       "Activation": {
         "LicenseBundlePath": "/etc/kdouja/license.arkbundle",
         "RequireActivation": true,
         "FailFastOnStartup": true
       },
       "Embedded": {
         "BaseDirectory": "/var/lib/myapp/kdouja_data",
         "EnableWalFsync": true
       }
     }
   }
   ```

3. **Environment Variable (Containers / Kubernetes Secrets):**
   ```bash
   export KDOUJA_LICENSE_FILE="/run/secrets/kdouja-license.arkbundle"
   ```
   Resolution priority: `Kdouja:Activation:LicenseBundlePath` → `Kdouja:Embedded:LicenseBundlePath` → `KDOUJA_LICENSE_FILE` → previously sealed `kdouja.license` in `BaseDirectory`.

4. **Programmatic Activation or Offline CLI Pre-Sealing:**
   ```csharp
   EmbeddedKdoujaExtensions.ApplyLicenseBundle("/var/lib/myapp/kdouja_data", "/etc/kdouja/license.arkbundle");
   KdoujaLicenseInfo status = EmbeddedKdoujaExtensions.GetLicenseStatus("/var/lib/myapp/kdouja_data");
   ```
   ```bash
   kdouja license apply --file /etc/kdouja/license.arkbundle --dir /var/lib/myapp/kdouja_data
   ```

---

### B. Registering a License for **Standalone Daemon (`kdoujad`)**

```bash
# 1. Extract Node Fingerprint on the server host
kdouja license fingerprint --table

# 2. Apply & seal your Aarkam-signed .arkbundle / .arklic to the daemon's data directory
kdouja license apply --file /path/to/kdouja.arkbundle --dir /var/lib/kdouja

# 3. Verify active license & HMAC-V3 audit seal
kdouja license status --dir /var/lib/kdouja --table
```

### Offline Revocation Lists (`kdouja.crl`)
Place an Aarkam-signed `kdouja.crl` inside `BaseDirectory` (or `%ProgramData%\Aarkam\Kdouja\kdouja.crl` on Windows, `/var/lib/aarkam/kdouja/kdouja.crl` on Linux) to enforce offline revocation of compromised licenses or signing certificates.

---

## 🛠️ Verification & CLI Usage

```bash
# Verify CLI version:
kdouja --version
# Expected: 1.0.6

# Verify HTTP & HTTPS health probes:
curl -s http://localhost:7777/healthz
curl -sk https://localhost:57777/healthz

# Inspect daemon metadata (pass x-api-key if KDOUJA_API_KEY is configured):
curl -s -H "x-api-key: $KDOUJA_API_KEY" http://localhost:7777/

# Display system information & hardware capabilities:
kdouja info --json
```

---

## 🐳 Docker Container Deployment

```bash
docker pull aarkam/aarkam.kdouja:v1.0.6

docker run -d \
  --name kdouja-server \
  -p 7777:7777 \
  -p 57777:57777 \
  -v kdouja_data:/var/lib/kdouja \
  -v /host/licenses/kdouja.arkbundle:/etc/kdouja/license.arkbundle:ro \
  -e KDOUJA_API_KEY="your-strong-secret-api-key" \
  -e KDOUJA_HTTP_PORT="7777" \
  -e KDOUJA_HTTPS_PORT="57777" \
  -e KDOUJA_BASE_DIRECTORY="/var/lib/kdouja" \
  -e KDOUJA_ENABLE_DIRECT_IO="false" \
  aarkam/aarkam.kdouja:v1.0.6

# Activate inside container volume (one-time per host)
docker exec kdouja-server kdouja license apply --file /etc/kdouja/license.arkbundle --dir /var/lib/kdouja
docker exec kdouja-server kdouja license status --dir /var/lib/kdouja
```
