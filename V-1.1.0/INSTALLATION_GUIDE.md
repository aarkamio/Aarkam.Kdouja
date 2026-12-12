# Aarkam Kdouja Installation & Deployment Guide (Version V-1.1.0)

This guide covers the production deployment, installer shell parameters, service hardening, and **Sovereign License Registration** of **Aarkam Kdouja `V-1.1.0`** across **Standalone Server Daemon (`kdoujad`)**, **Enterprise CLI (`kdouja` / `kdouja-cli`)**, **Docker**, and **Embedded .NET SDK (`Aarkam.Kdouja.SDK.Embedded 1.0.9`, built on Engine 1.0.9)**.

All standalone binary archives are **self-contained `.NET 10` bundles** (zero host .NET runtime prerequisites) pre-configured for the **Aarkam V2 Unified Port Matrix (`N=7`)**: **HTTP `7777`** and **HTTPS / gRPC `57777`**.

---

## 🌐 1. Default Port Allocation & Security Defaults (`v1.1.0`)

| Endpoint | Default Port | Default Bind (`v1.1.0`) | Protocol | Purpose |
| :--- | :---: | :---: | :--- | :--- |
| **HTTP** | **`7777`** | `127.0.0.1` *(or `0.0.0.0` when `KDOUJA_API_KEY` is set)* | HTTP/1.1 | Health probes (`/healthz`), CLI Daemon Bridge (`/api/v1/*`), License API (`/api/v1/license/*`), metadata (`/`) |
| **HTTPS** | **`57777`** | `127.0.0.1` *(or `0.0.0.0` when `KDOUJA_API_KEY` is set)* | HTTP/1.1 & HTTP/2 (TLS) | High-throughput gRPC (`KeyValueService`, `StorageService`) & HTTPS API |

> **Security Default in `v1.1.0`:** `kdoujad` binds strictly to loopback (`127.0.0.1`) by default. Set `KDOUJA_API_KEY` (verified via constant-time comparison across HTTP `/`, `/api/*`, and all gRPC services) to bind `0.0.0.0` securely for remote clients. `/healthz` remains open for container and load-balancer probes. gRPC reflection is disabled by default in Production (`KDOUJA_ENABLE_GRPC_REFLECTION=false`).

> **New in `v1.1.0` — check before upgrading:**
> - With an API key set, `/` and `/api/*` answer **403 over plain HTTP from the network**; use `https://<host>:57777`, or keep clients on loopback. `KDOUJA_ALLOW_INSECURE_HTTP=true` restores the old behaviour (for example behind a TLS-terminating proxy).
> - **Scoped API keys:** `KDOUJA_API_KEYS_FILE` points at a JSON file of SHA-256-hashed keys with scopes `read`, `write`, `admin`, `license`. The single `KDOUJA_API_KEY` still works and has every scope.
> - **`AddVolume`** needs the `admin` scope and a directory under `KDOUJA_VOLUME_ROOTS`; without that variable it is refused.
> - **WAL key:** `KDOUJA_WAL_KEY_FILE` keeps the key outside the data directory. Pre-`v1.0.7` stores get a new key on their first start (`KDOUJA_WAL_KEY_ROTATE_LEGACY=false` postpones this). Start such a store once in its original folder before moving it.
> - **`KDOUJA_MEMTABLE_FLUSH_MB`** must be 1–1024; any other value stops start-up. Values up to 512 MB are supported; keys longer than 32,754 bytes are rejected.
> - The Docker compose file publishes `7777` on `127.0.0.1` only.
>
> Full list and upgrade steps: `RELEASE_NOTES.md` in this folder.

---

## 🚀 2. Windows Installation (`install-kdouja.ps1`)

Supported OS: **Windows Server 2022 / 2025** and **Windows 10 / 11 (`x64`)**.

### Quick Start

```powershell
# 1. Verify archive integrity (compare with SHA256SUMS.txt)
Get-FileHash .\kdouja-v1.1.0-win-x64.zip -Algorithm SHA256

# 2. Extract the self-contained release archive
Expand-Archive -Path .\kdouja-v1.1.0-win-x64.zip -DestinationPath .\kdouja-install

# 3. Run the automated production installer (Run PowerShell as Administrator)
cd .\kdouja-install
.\install-kdouja.ps1
```

### Complete PowerShell Parameters (`install-kdouja.ps1`)

| Parameter | Alias | Type | Default | Description |
| :--- | :--- | :--- | :--- | :--- |
| `-InstallDir` | — | `string` | `C:\Program Files\Aarkam\Kdouja` *(Admin)* or `%LOCALAPPDATA%\Aarkam\Kdouja` *(User)* | Target directory where `kdoujad.exe`, `kdouja.exe`, `kdouja-cli.exe`, `appsettings.json`, and `start-kdoujad.cmd` are deployed. |
| `-DataDir` | — | `string` | *(Auto-selected non-OS drive)* or `C:\ProgramData\Aarkam\Kdouja\data` | Persistent storage base directory (`wal/`, `sstables/`, `pages/*.aarkam`, `kdouja.license`). Automatically picks the highest-ranked non-OS drive with ≥ 10 GB free when omitted. |
| `-SourcePath` | — | `string` | Script root (`$PSScriptRoot`) | Path to either an extracted folder or directly to `kdouja-v1.1.0-win-x64.zip` (auto-extracts `.zip` archives). |
| `-HttpPort` | `-Port` | `int` | `7777` | Daemon HTTP listening port (CLI Bridge, `/healthz`, metadata). Exported to `KDOUJA_ENDPOINT=http://localhost:<HttpPort>`. |
| `-HttpsPort` | — | `int` | `57777` | Daemon HTTPS & gRPC TLS listening port. |
| `-StoragePreference` | — | `Performance` \| `Capacity` | `Performance` | Drive-ranking strategy when `-DataDir` is omitted: `Performance` ranks `NVMe → SSD → Virtual → HDD`; `Capacity` ranks `HDD → Virtual → SSD → NVMe`. |
| `-InstallServerService` | — | `switch` | Enabled when Admin | Explicitly registers and starts `kdoujad.exe` as the `KdoujaServer` Windows Service (automatic startup). |
| `-SkipService` | — | `switch` | `false` | Deploys binaries, PATH, and config without registering or starting the `KdoujaServer` Windows Service. |
| `-UserOnly` | — | `switch` | `false` | Installs exclusively for the current user (`%LOCALAPPDATA%\Aarkam\Kdouja`, user `PATH`) without requiring Administrator elevation. Automatically enabled if not running elevated. |

### Windows Installer Examples

```powershell
# Standard system-wide install with Windows Service (NVMe/SSD prioritized)
.\install-kdouja.ps1

# Install directly from the zip archive onto a dedicated storage volume with custom ports
.\install-kdouja.ps1 -SourcePath .\kdouja-v1.1.0-win-x64.zip -DataDir "F:\Aarkam\Kdouja\data" -HttpPort 7777 -HttpsPort 57777

# Prioritize high-capacity archival HDDs over NVMe when auto-selecting a data drive
.\install-kdouja.ps1 -StoragePreference Capacity

# Deploy CLI + binaries only (do not register/start the Windows Service)
.\install-kdouja.ps1 -SkipService

# Non-admin developer / workstation install
.\install-kdouja.ps1 -UserOnly
```

### What `install-kdouja.ps1` Does Automatically
1. **Architecture & Privilege Check**: Verifies 64-bit Windows (`x64`) and gracefully falls back to `-UserOnly` when invoked without Administrator elevation.
2. **Smart Storage Placement**: Inspects physical drives (`NVMe / SSD / Virtual / HDD`) and selects the optimal non-OS volume with ≥ 10 GB free space (`-StoragePreference`), creating `<DataDir>\wal`, `sstables`, and `pages`.
3. **Deploys Self-Contained Binaries**: Installs `kdoujad.exe`, `kdouja.exe`, and `kdouja-cli.exe` (and creates `start-kdoujad.cmd`).
4. **Configures Environment & PATH**: Permanently updates Machine/User `Path`, sets `KDOUJA_BASE_DIRECTORY` and `KDOUJA_ENDPOINT=http://localhost:<HttpPort>`, and broadcasts `WM_SETTINGCHANGE` for instant recognition in open shells.
5. **Writes & Migrates `appsettings.json`**: Generates or updates daemon settings (`HTTP 7777` / `HTTPS 57777`, migrating legacy port `57771` configs automatically).
6. **Registers `KdoujaServer` Service**: Installs and starts the Windows Service (unless `-SkipService` or `-UserOnly` is passed) and verifies `kdouja --version` and `kdouja license fingerprint --table`.

### Enabling Authenticated Remote Access on Windows

```powershell
# Set a strong API key at Machine scope and restart the KdoujaServer service
[Environment]::SetEnvironmentVariable("KDOUJA_API_KEY", "your-strong-secret-api-key", "Machine")
Restart-Service -Name "KdoujaServer"

# Optional: open Windows Firewall ports for internal cluster subnet
New-NetFirewallRule -DisplayName "Aarkam Kdouja HTTP (7777)"  -Direction Inbound -Protocol TCP -LocalPort 7777  -Action Allow
New-NetFirewallRule -DisplayName "Aarkam Kdouja HTTPS (57777)" -Direction Inbound -Protocol TCP -LocalPort 57777 -Action Allow
```

---

## 🐧 3. Linux Installation (`install-kdouja.sh`)

Supported Distributions: **Ubuntu 22.04 / 24.04 LTS**, **Debian 12+**, **RHEL / Rocky / AlmaLinux 9+** (`x86_64` / `amd64`).

### Quick Start

```bash
# 1. Verify archive integrity
sha256sum -c SHA256SUMS.txt

# 2. Extract the self-contained release archive
unzip kdouja-v1.1.0-linux-x64.zip -d kdouja-install
cd kdouja-install
chmod +x install-kdouja.sh

# 3. Install system-wide with systemd service enabled
sudo ./install-kdouja.sh --service
```

### Complete Bash Parameters (`install-kdouja.sh`)

| Option | Alias | Type | Default | Description |
| :--- | :--- | :--- | :--- | :--- |
| `--source <path>` | — | `path` | Script directory | Path to pre-extracted binaries directory or `kdouja-v1.1.0-linux-x64.zip` archive. |
| `--install-dir <path>` | — | `path` | `/usr/local/bin` *(root)* or `~/.local/bin` *(`--user-only`)* | Target directory for `kdoujad`, `kdouja`, and `kdouja-cli` executables. |
| `--data-dir <path>` | — | `path` | *(Auto-selected non-OS mount)* or `/var/lib/kdouja` | Persistent storage base directory (`wal/`, `sstables/`, `pages/*.aarkam`, `kdouja.license`). Auto-selects the highest-ranked non-OS mount with ≥ 10 GiB free when omitted. |
| `--http-port <number>` | `--port` | `int` | `7777` | Daemon HTTP listening port (CLI Bridge, `/healthz`, metadata). |
| `--https-port <number>` | — | `int` | `57777` | Daemon HTTPS & gRPC TLS listening port. |
| `--storage-preference <mode>` | — | `performance` \| `capacity` | `performance` | Non-OS mount ranking when `--data-dir` is omitted: `performance` (`NVMe → SSD → Unknown → HDD`) or `capacity` (`HDD → Unknown → SSD → NVMe`). |
| `--service` | — | `flag` | `false` | Creates, enables, and starts the `kdoujad.service` systemd unit with `LimitNOFILE=65536` and hardened defaults. |
| `--user-only` | — | `flag` | `false` | Installs into `${HOME}/.local/bin`, `${HOME}/.kdouja/data`, and `${HOME}/.config/aarkam/kdouja` without requiring `root`/`sudo`. |
| `--help` | `-h` | `flag` | — | Prints full CLI usage and examples, then exits. |

### Linux Installer Examples

```bash
# Standard production install with systemd service and NVMe/SSD auto-selection
sudo ./install-kdouja.sh --service

# Install directly from the zip bundle onto a dedicated XFS/ext4 NVMe mount
sudo ./install-kdouja.sh \
  --source ./kdouja-v1.1.0-linux-x64.zip \
  --data-dir /mnt/nvme/aarkam/kdouja \
  --http-port 7777 \
  --https-port 57777 \
  --service

# Prefer high-capacity HDD mounts over NVMe when auto-selecting storage
sudo ./install-kdouja.sh --storage-preference capacity --service

# Non-root user installation (no sudo required)
./install-kdouja.sh --user-only
```

### Enabling Authenticated Remote Access on Linux (`systemd`)

```bash
sudo systemctl edit kdoujad.service
# Add:
# [Service]
# Environment="KDOUJA_API_KEY=your-strong-secret-api-key"
# Environment="KDOUJA_ENABLE_DIRECT_IO=true"

sudo systemctl daemon-reload
sudo systemctl restart kdoujad.service
sudo systemctl status kdoujad.service
```

---

## 🔐 4. Sovereign License Registration & Activation (Standalone & Embedded)

Kdouja enforces **100% offline / air-gapped sovereign licensing** (`RSA-4096 / SHA-512 PSS`, `V3` canonical `AES-256-GCM` + `V2` `AES-256-CBC` envelopes, private machine-bound `HMAC-V3` audit seals, multi-store OS/Registry anti-reset anchoring, offline `kdouja.crl` revocation, and pre-write capacity/node quotas) with **zero phone-home telemetry**.

- **Unified Aarkam V2 Node Fingerprint (`ARK-{15-char-Base36}-{HEX8}-{HEX8}-{HEX8}`)**: Identical across **Kdouja**, **Rokka (`rokka-coordinator`)**, **AM CLI (`am`)**, **Abodi**, **Aarkam.IO**, and the **Aarkam Customer Portal**—enabling single-fingerprint registration and cross-product activation across **`Kdouja`**, **`Rokka`**, **`Rokka.SAT`**, **`Aarkam.SAT`**, **`Aarkam`**, **`Aarkam.IO`**, **`Aarkam.SCT`**, and **`All`** bundles (plus multi-cluster `AuthorizedClusters`).
- **30-Day Machine-Wide Community Evaluation Trial**: Granted automatically once per fresh machine (up to 10 TB, 1 node). Deleting or reinstalling Kdouja does **not** reset the trial.
- **Upgrade Security Note (`.kdouja_init`)**: Installers intentionally **never delete** `.kdouja_init` or `.kdouja_audit`. Legacy pre-`v1.0.9` trial markers (`v1.0.4` format) fail closed (`TrialFailed_TamperedSeal`) to block trial-reset attacks—apply an Aarkam-signed `.arkbundle` / `.arklic` to activate cleanly.
- **Read-Only Fallback on Expiry**: Expired or invalid licenses block all writes while keeping **read operations open** so operators can safely inspect, export, and back up data.

### A. Standalone Daemon (`kdoujad`) Activation

```bash
# 1. Extract Node Fingerprint on the deployment host (no login required)
kdouja license fingerprint --table
# Example: ARK-T7YO6FP145WWK2Z-9FFE0180-65E78C90-46AB5FFE

# 2. Inspect your Aarkam-signed bundle offline before applying
kdouja license inspect --bundle /etc/aarkam/kdouja.arkbundle

# 3. Apply & seal the activation bundle to the daemon's data directory
kdouja license apply --bundle /etc/aarkam/kdouja.arkbundle --dir /var/lib/kdouja

# 4. Verify Active status & HMAC-V3 audit seal
kdouja license status --dir /var/lib/kdouja --table

# 5. Or query / apply remotely via authenticated HTTP API (since v1.0.9 — zero restart)
curl -s -H "x-api-key: $KDOUJA_API_KEY" http://localhost:7777/api/v1/license/status
curl -s -X POST -H "x-api-key: $KDOUJA_API_KEY" -H "Content-Type: application/json" \
  -d "$(jq -Rs '{bundleContent: .}' /etc/aarkam/kdouja.arkbundle)" \
  http://localhost:7777/api/v1/license/apply
```

### B. Embedded .NET Applications (`Aarkam.Kdouja.SDK.Embedded 1.0.9`)

Install the self-contained NuGet packages (`net8.0` & `net10.0` — zero private feed dependencies). The SDK packages stay at `1.0.9` in this release; `Aarkam.Kdouja.Engine`, `Abstractions` and `Client` are `1.1.0`:

```bash
dotnet add package Aarkam.Kdouja.SDK --version 1.0.9
dotnet add package Aarkam.Kdouja.SDK.Embedded --version 1.0.9
dotnet add package Aarkam.Kdouja.SDK.AspNetCore --version 1.0.9
```

1. **Extract Node Fingerprint on the target host:**
   ```csharp
   using Aarkam.Kdouja.SDK.Embedded;

   string fp = EmbeddedKdoujaExtensions.GetNodeFingerprint();
   Console.WriteLine($"Node Fingerprint: {fp}");
   // Example: ARK-T7YO6FP145WWK2Z-9FFE0180-65E78C90-46AB5FFE
   ```
2. **Register via Fluent Startup API (`Program.cs`) — Recommended:**
   ```csharp
   using Aarkam.Kdouja.SDK;
   using Aarkam.Kdouja.SDK.AspNetCore;
   using Aarkam.Kdouja.SDK.Embedded;

   builder.Services.AddKdouja(builder.Configuration)
       .UseEmbedded()
       .WithActivation("/etc/kdouja/license.arkbundle", requireActivation: true)
       .WithTelemetry();

   builder.Services.AddHealthChecks()
       .AddKdoujaHealthCheck(); // Reports Unhealthy when license-locked
   ```
3. **Or via `appsettings.json` (`Kdouja:Activation`):**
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
4. **Or via `KDOUJA_LICENSE_FILE` environment variable** (Kubernetes Secrets / Docker):
   Resolution priority: `Kdouja:Activation:LicenseBundlePath` → `Kdouja:Embedded:LicenseBundlePath` → `KDOUJA_LICENSE_FILE` → previously sealed `kdouja.license` in `BaseDirectory`.

### C. Offline Revocation Lists (`kdouja.crl`)
Place an Aarkam-signed `kdouja.crl` in `<BaseDirectory>` (or `%ProgramData%\Aarkam\Kdouja\kdouja.crl` on Windows / `/var/lib/aarkam/kdouja/kdouja.crl` on Linux) to enforce offline revocation by license key or signing certificate SHA-256.

---

## 🛠️ 5. Post-Installation Verification

```bash
# 1. Verify CLI version
kdouja --version
# Expected: 1.1.0

# 2. Verify HTTP & HTTPS health probes
curl -s http://localhost:7777/healthz
curl -sk https://localhost:57777/healthz

# 3. Inspect daemon metadata (pass x-api-key if KDOUJA_API_KEY is configured)
curl -s -H "x-api-key: $KDOUJA_API_KEY" http://localhost:7777/

# 4. Bootstrap initial operator session & inspect diagnostics
kdouja auth login --username admin
kdouja health --json
kdouja info --json
```

> 📖 **Full CLI Reference:** See [COMMANDS_GUIDE.md](./COMMANDS_GUIDE.md) for every `kdouja` command, flag, auth rule, exit code, and automation recipe.

---

## 🐳 6. Docker Container Deployment (`v1.1.0`)

See [DOCKER_README.md](./DOCKER_README.md) for the complete container, Direct I/O, and Docker Compose guide. Quick start:

```bash
docker pull aarkam/aarkam.kdouja:v1.1.0

docker run -d \
  --name kdouja-server \
  -p 7777:7777 \
  -p 57777:57777 \
  --ulimit nofile=65536:65536 \
  -v /mnt/nvme/aarkam/kdouja:/var/lib/kdouja \
  -v /host/licenses/kdouja.arkbundle:/etc/kdouja/license.arkbundle:ro \
  -e KDOUJA_API_KEY="your-strong-secret-api-key" \
  -e KDOUJA_HTTP_PORT="7777" \
  -e KDOUJA_HTTPS_PORT="57777" \
  -e KDOUJA_BASE_DIRECTORY="/var/lib/kdouja" \
  -e KDOUJA_ENABLE_DIRECT_IO="true" \
  aarkam/aarkam.kdouja:v1.1.0

# Activate inside the container volume (one-time per host)
docker exec kdouja-server kdouja license apply --bundle /etc/kdouja/license.arkbundle --dir /var/lib/kdouja
docker exec kdouja-server kdouja license status --dir /var/lib/kdouja
```
