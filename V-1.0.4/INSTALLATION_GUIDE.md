# Aarkam Kdouja Installation & Deployment Guide (Version V-1.0.4)

This guide covers the deployment of **Aarkam Kdouja** (Server Daemon and CLI) on Linux and Windows platforms with automatic environment PATH configuration, **zero .NET runtime prerequisites** (self-contained `.NET 10` bundles), and **Aarkam V2 Unified Port Matrix (`N=7`)** bindings (**HTTP `7777` / HTTPS `57777`**).

---

## 🌐 Default Port Allocation (Aarkam V2 Unified Port Matrix — `N=7`)

| Endpoint | Default Port | Protocol | Purpose |
| :--- | :---: | :--- | :--- |
| **HTTP** | **`7777`** | HTTP/1.1 | Health probes (`/healthz`), CLI Bridge (`/api/v1/*`), metadata (`/`) |
| **HTTPS** | **`57777`** | HTTP/1.1 & HTTP/2 (TLS) | High-throughput gRPC (`KeyValueService`, `StorageService`) & HTTPS API |

> **Zero Default Ports Policy:** Kdouja never binds ports `80`, `443`, `8080`, `5000`, `5001`, or `Aarkam.IO`'s port `57771`. When no custom TLS certificate is supplied (or if an inherited machine-level cert is unreadable), `kdoujad` automatically provisions a persistent self-signed certificate at `{BaseDirectory}/certs/kdoujad-selfsigned.pfx`.

---

## 🚀 Quick Automated Installation

### 1. Windows Installation (PowerShell)

Run PowerShell as Administrator (or standard user for user-space install):

```powershell
# Extract release archive:
Expand-Archive -Path .\kdouja-v1.0.4-win-x64.zip -DestinationPath .\kdouja-install

# Run the automated installer (upgrades existing KdoujaServer service from 57771 -> 7777/57777 automatically):
cd .\kdouja-install
.\install-kdouja.ps1
```

#### What the Windows Installer Does:
1. **Installs Binaries**: Deploys both Server Daemon (`kdoujad.exe`) and CLI (`kdouja.exe` / `kdouja-cli.exe`) to `C:\Program Files\Aarkam\Kdouja` (or `%LOCALAPPDATA%\Aarkam\Kdouja` if non-admin).
2. **Configures PATH & Environment**: Permanently prepends the installation directory to Machine/User `Path`, and configures `KDOUJA_BASE_DIRECTORY` and `KDOUJA_ENDPOINT=http://localhost:7777`.
3. **Instant Shell Recognition**: Broadcasts `WM_SETTINGCHANGE` so all active and future Windows terminal windows recognize `kdouja` and `kdouja-cli` immediately.
4. **Initializes & Migrates Config**: Sets up a non-OS NVMe/SSD data directory (or `C:\ProgramData\Aarkam\Kdouja\data`) and writes `appsettings.json` with `HttpPort: 7777` and `HttpsPort: 57777` (automatically migrating legacy `57771` configs).
5. **Generates Daemon Launcher**: Creates `start-kdoujad.cmd` bound to HTTP `7777` and HTTPS `57777`.
6. **Registers Windows Service**: Automatically creates/updates and starts `KdoujaServer` when running as Administrator (pass `-SkipService` to opt out).

---

### 2. Linux Installation (Bash)

Supported Distributions: Ubuntu 22.04/24.04 LTS, Debian 12+, RHEL/Rocky/AlmaLinux 9+ (x86_64).

```bash
# Extract release archive:
unzip kdouja-v1.0.4-linux-x64.zip -d kdouja-install
cd kdouja-install

# Run the automated installer with root/sudo:
sudo ./install-kdouja.sh --service
```

#### What the Linux Installer Does:
1. **Installs Binaries**: Copies `kdoujad` and `kdouja` into `/usr/local/bin` with `0755` permissions.
2. **Configures PATH & Endpoint Environment**:
   - Creates `/etc/profile.d/kdouja.sh` exporting `PATH`, `KDOUJA_BASE_DIRECTORY`, and `KDOUJA_ENDPOINT="http://localhost:7777"`.
   - Adds exports to user profiles (`~/.bashrc`, `~/.zshrc`, `~/.profile`).
   - Creates symlink `kdouja-cli -> kdouja`.
3. **Sets Up Data Directory**: Auto-selects the optimal non-OS NVMe/SSD mount or falls back to `/var/lib/kdouja`.
4. **Provisions systemd Service**: Creates `/etc/systemd/system/kdoujad.service` with `KDOUJA_HTTP_PORT=7777`, `KDOUJA_HTTPS_PORT=57777`, `KDOUJA_ENABLE_HTTPS=true`, `LimitNOFILE=65536`, and `LimitMEMLOCK=infinity`.
5. **Starts Daemon**: Enables and starts `kdoujad.service` when `--service` is provided.

---

## 🛠️ Verification & CLI Usage

Once installed, verify that both the CLI and dual-port daemon are healthy:

```bash
# Verify CLI version:
kdouja --version
# Expected: 1.0.4

# Verify HTTP & HTTPS health probes:
curl -s http://localhost:7777/healthz
curl -sk https://localhost:57777/healthz

# Inspect daemon metadata & bound ports:
curl -s http://localhost:7777/

# Display system information & hardware capabilities:
kdouja info --json
```

---

## 🔑 Licensing & Node Hardware Fingerprinting

Kdouja operates air-gapped on-node without internet or phone-home telemetry.

### 1. Extract Node Fingerprint
```bash
kdouja license fingerprint --table
# or JSON:
kdouja license fingerprint --json
```

### 2. Apply Activation Bundle
```bash
kdouja license apply --file /path/to/kdouja.arkbundle
```

### 3. Check License & Evaluation Status
```bash
kdouja license status --table
```

---

## 🌐 Running the Autonomous Server Daemon (`kdoujad`)

### On Linux (systemd)
```bash
sudo systemctl status kdoujad
sudo systemctl restart kdoujad
sudo journalctl -u kdoujad -f
```

### On Windows
* **Windows Service**: `Start-Service KdoujaServer` / `Restart-Service KdoujaServer`
* **Interactive Launcher**: Run `start-kdoujad.cmd` in `C:\Program Files\Aarkam\Kdouja`.

### Standalone Command Line
```bash
# Default durable binding (HTTP :7777 + HTTPS :57777):
kdoujad

# Custom port override via environment variables:
KDOUJA_HTTP_PORT=7777 KDOUJA_HTTPS_PORT=57777 kdoujad
```

---

## 🐳 Docker Container Deployment

```bash
# Pull official release image:
docker pull aarkam/aarkam.kdouja:v1.0.4

# Run background daemon container:
docker run -d \
  --name kdouja-server \
  -p 7777:7777 \
  -p 57777:57777 \
  -v kdouja_data:/var/lib/kdouja \
  -e KDOUJA_HTTP_PORT="7777" \
  -e KDOUJA_HTTPS_PORT="57777" \
  -e KDOUJA_BASE_DIRECTORY="/var/lib/kdouja" \
  -e KDOUJA_ENABLE_DIRECT_IO="false" \
  aarkam/aarkam.kdouja:v1.0.4

# Execute CLI commands in container:
docker run --rm -v kdouja_data:/var/lib/kdouja aarkam/aarkam.kdouja:v1.0.4 info --table
```
