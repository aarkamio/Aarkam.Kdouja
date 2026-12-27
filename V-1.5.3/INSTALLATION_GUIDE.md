# Aarkam Kdouja Installation & Deployment Guide (Version V-1.5.3)

This guide installs **Aarkam Kdouja `1.5.3`** step by step on **Windows**, **Linux** and **Docker**: the server daemon (`kdoujad`), the command-line tool (`kdouja`, also installed as `kdouja-cli`), and the .NET SDK for embedding the engine in an application.

The release archives are **self-contained .NET 10 bundles**: the target machine needs no .NET runtime. The daemon listens on **HTTP `7777`** and **HTTPS / gRPC `57777`**.

---

## 0. Before You Start

| Requirement | Windows | Linux |
| :--- | :--- | :--- |
| Operating system | Windows Server 2022 / 2025, Windows 10 / 11 (x64) | Ubuntu 22.04+, Debian 12+, RHEL / Rocky / AlmaLinux 9+ (x86_64) |
| Rights | Administrator for a machine-wide install and the Windows service; none for `-UserOnly` | `root` / `sudo` for a system install and the systemd service; none for `--user-only` |
| Disk | 10 GB free or more on the data volume; a dedicated NVMe or SSD volume is recommended | Same; XFS or ext4 recommended |
| Tools | PowerShell 5.1 or 7 | `bash`, `unzip`, `sha256sum`, `curl` |
| Network | Nothing by default (loopback only); open `7777` / `57777` only for remote clients | Same |

Files in this folder:

| File | Purpose |
| :--- | :--- |
| `kdouja-v1.5.3-win-x64.zip` | Windows binaries (`kdoujad.exe`, `kdouja.exe`, `kdouja-cli.exe`, `appsettings.json`) and the guides |
| `kdouja-v1.5.3-linux-x64.zip` | Linux binaries (`kdoujad`, `kdouja`, `kdouja-cli`, `appsettings.json`) and the guides |
| `install-kdouja.ps1` / `install-kdouja.sh` | Installers (also inside each archive) |
| `SHA256SUMS.txt` | Checksums of every file |

---

## 1. Default Ports & Security Defaults

| Endpoint | Port | Default bind | Purpose |
| :--- | :---: | :--- | :--- |
| HTTP | `7777` | `127.0.0.1` (`0.0.0.0` once an API key is set) | `/healthz`, `/readyz`, `/metrics`, the management API (`/api/v1/*`) used by the CLI |
| HTTPS | `57777` | `127.0.0.1` (`0.0.0.0` once an API key is set) | gRPC (every service) and the HTTPS API |

- Without an API key the daemon answers on loopback only. Set `KDOUJA_API_KEY` (one key with every scope) or `KDOUJA_API_KEYS_FILE` (hashed keys with the scopes `read`, `write`, `admin`, `license`) before exposing it.
- With an API key set, `/` and `/api/*` answer only over HTTPS from the network; `/healthz` stays open for probes.
- The WAL is always encrypted. Keep its key apart from the data with `KDOUJA_WAL_KEY_FILE` (a file of 64 hex characters on another mount) or `KDOUJA_WAL_KEY`; without either, the daemon generates a key in the data directory.

---

## 2. Windows Installation

### Step 1: Check the download

```powershell
Get-FileHash .\kdouja-v1.5.3-win-x64.zip -Algorithm SHA256
# Compare the hash with the line for kdouja-v1.5.3-win-x64.zip in SHA256SUMS.txt
```

### Step 2: Extract the archive

```powershell
Expand-Archive -Path .\kdouja-v1.5.3-win-x64.zip -DestinationPath .\kdouja-install
cd .\kdouja-install
```

### Step 3: Run the installer

Open PowerShell **as Administrator** for a machine-wide install with the `KdoujaServer` Windows service:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\install-kdouja.ps1
```

Common variants:

```powershell
# Data on a dedicated volume, explicit ports
.\install-kdouja.ps1 -DataDir "F:\Aarkam\Kdouja\data" -HttpPort 7777 -HttpsPort 57777

# Prefer large HDDs over NVMe when the installer picks the data drive
.\install-kdouja.ps1 -StoragePreference Capacity

# Binaries, PATH and configuration only; no Windows service
.\install-kdouja.ps1 -SkipService

# Current user only, no Administrator rights
.\install-kdouja.ps1 -UserOnly
```

| Parameter | Default | Meaning |
| :--- | :--- | :--- |
| `-InstallDir` | `C:\Program Files\Aarkam\Kdouja` (Administrator) or `%LOCALAPPDATA%\Aarkam\Kdouja` (user) | Where the binaries and `appsettings.json` go |
| `-DataDir` | best non-system drive with 10 GB free, else `C:\ProgramData\Aarkam\Kdouja\data` | The store's data directory |
| `-SourcePath` | the script's folder | An extracted folder or the `.zip` itself |
| `-HttpPort` / `-Port` | `7777` | HTTP port |
| `-HttpsPort` | `57777` | HTTPS / gRPC port |
| `-StoragePreference` | `Performance` | `Performance` (NVMe, SSD, then HDD) or `Capacity` (HDD first) when choosing the data drive |
| `-InstallServerService` | on as Administrator | Register and start the `KdoujaServer` service |
| `-SkipService` | off | Do not register the service |
| `-UserOnly` | off (on when not elevated) | Install for the current user only |

The installer copies the binaries, adds them to `PATH`, sets `KDOUJA_BASE_DIRECTORY` and `KDOUJA_ENDPOINT`, writes `appsettings.json`, registers and starts the service, and runs `kdouja --version`.

### Step 4: Allow remote clients (optional)

```powershell
[Environment]::SetEnvironmentVariable("KDOUJA_API_KEY", "<a long random secret>", "Machine")
Restart-Service -Name "KdoujaServer"

New-NetFirewallRule -DisplayName "Aarkam Kdouja HTTPS (57777)" -Direction Inbound -Protocol TCP -LocalPort 57777 -Action Allow
# Only if HTTP probes must be reachable from the network:
New-NetFirewallRule -DisplayName "Aarkam Kdouja HTTP (7777)" -Direction Inbound -Protocol TCP -LocalPort 7777 -Action Allow
```

Continue with section 5 (verification).

---

## 3. Linux Installation

### Step 1: Check the download

```bash
sha256sum -c SHA256SUMS.txt --ignore-missing
```

### Step 2: Extract the archive

```bash
unzip kdouja-v1.5.3-linux-x64.zip -d kdouja-install
cd kdouja-install
chmod +x install-kdouja.sh kdoujad kdouja kdouja-cli
```

### Step 3: Run the installer

System-wide, with the `kdoujad` systemd service:

```bash
sudo ./install-kdouja.sh --service
```

Common variants:

```bash
# Data on a dedicated NVMe mount, explicit ports
sudo ./install-kdouja.sh --data-dir /mnt/nvme/aarkam/kdouja --http-port 7777 --https-port 57777 --service

# Prefer large HDD mounts when the installer picks the data mount
sudo ./install-kdouja.sh --storage-preference capacity --service

# Current user only, no sudo (binaries in ~/.local/bin, data in ~/.kdouja/data)
./install-kdouja.sh --user-only
```

| Option | Default | Meaning |
| :--- | :--- | :--- |
| `--source <path>` | the script's folder | An extracted folder or the `.zip` itself |
| `--install-dir <path>` | `/usr/local/bin` (root) or `~/.local/bin` (user) | Where the binaries go |
| `--data-dir <path>` | best non-system mount with 10 GiB free, else `/var/lib/kdouja` | The store's data directory |
| `--http-port <n>` / `--port <n>` | `7777` | HTTP port |
| `--https-port <n>` | `57777` | HTTPS / gRPC port |
| `--storage-preference <mode>` | `performance` | `performance` or `capacity` when choosing the data mount |
| `--service` | off | Create, enable and start `kdoujad.service` (`LimitNOFILE=65536`) |
| `--user-only` | off | Install for the current user, without root |
| `--help` / `-h` | | Usage and examples |

The daemon runs as an ordinary user as well as root, so `--user-only` installs and service accounts work without extra preparation.

### Step 4: Allow remote clients (optional)

```bash
sudo systemctl edit kdoujad.service
# In the editor, add:
# [Service]
# Environment="KDOUJA_API_KEY=<a long random secret>"

sudo systemctl daemon-reload
sudo systemctl restart kdoujad.service
sudo systemctl status kdoujad.service

# Firewall (firewalld example); open 7777 only if probes must be reachable from the network
sudo firewall-cmd --permanent --add-port=57777/tcp && sudo firewall-cmd --reload
```

Continue with section 5 (verification).

---

## 4. Docker Installation

### Step 1: Get the image

```bash
docker pull aarkam/aarkam.kdouja:v1.5.3
# or build it from this repository: docker build -f Dockerfile.release -t aarkam/aarkam.kdouja:v1.5.3 .
```

### Step 2: Prepare a data folder (and, optionally, a key folder)

```bash
sudo mkdir -p /mnt/nvme/aarkam/kdouja      # the store
sudo mkdir -p /etc/aarkam/kdouja-keys       # the WAL key, kept apart from the store
openssl rand -hex 32 | sudo tee /etc/aarkam/kdouja-keys/wal.key > /dev/null
sudo chmod 600 /etc/aarkam/kdouja-keys/wal.key
```

### Step 3: Run the container

```bash
docker run -d --name kdouja-server \
  -p 127.0.0.1:7777:7777 -p 57777:57777 \
  --ulimit nofile=65536:65536 \
  -v /mnt/nvme/aarkam/kdouja:/var/lib/kdouja \
  -v /etc/aarkam/kdouja-keys:/run/kdouja-keys:ro \
  -e KDOUJA_API_KEY="<a long random secret>" \
  -e KDOUJA_WAL_KEY_FILE=/run/kdouja-keys/wal.key \
  aarkam/aarkam.kdouja:v1.5.3
```

Or with Compose, using `docker-compose.yml` from the repository root:

```bash
docker compose up -d
docker compose logs -f kdouja
```

### Step 4: Check it

```bash
curl -s http://127.0.0.1:7777/healthz
docker exec kdouja-server kdouja --version
```

Every setting, Direct I/O on a dedicated volume and the Compose file: [DOCKER_README.md](./DOCKER_README.md).

---

## 5. Verify the Installation

```bash
# 1. The CLI's version
kdouja --version
# Expected: 1.5.3

# 2. Health probes
curl -s http://localhost:7777/healthz
curl -sk https://localhost:57777/healthz

# 3. Sign in once as the operator, then look at the store
kdouja auth login --username admin
kdouja health --json
kdouja info --json

# 4. A first write and read
kdouja put hello world
kdouja get hello
```

**If the daemon does not start**, it says why in one line, `kdoujad did not start: <reason>`, and exits:

| Exit code | Meaning | What to do |
| :--- | :--- | :--- |
| `78` | A setting was refused (out of range, encryption at rest without `ManifestFormatVersion=6` or with the WAL key in the data folder, a store in a newer format) | Fix the setting named in the message, then start again |
| `1` | The machine refused (a port in use, a folder it may not write) or an unexpected error | Free the port or fix the folder's rights; report anything else with the full message |

On Linux the message is in `journalctl -u kdoujad`; on Windows in the console, or in the service's output when run as a service. systemd does not restart the service after exit code 78.

---

## 6. Turning On Features

Every feature below is off by default. A new store starts in the oldest format, so that it stays readable by older releases: raise `ManifestFormatVersion` to use the data models that need a newer one. Set it in `appsettings.json` (next to the daemon) under `"Kdouja"`, or as an environment variable (`Kdouja__<Name>`, two underscores), and restart the daemon.

| Feature | `appsettings.json` | Environment variable | Notes |
| :--- | :--- | :--- | :--- |
| Store format | `"Kdouja": { "ManifestFormatVersion": 2 }` | `Kdouja__ManifestFormatVersion=2` | `2`: typed values, counters, hashes, sorted sets, lists, time series, vectors; `3`: blob files; `4`: time windows; `5`: erasure-coded page store; `6`: encryption at rest. Each includes the ones below it. One way: releases before the format refuse the store |
| Streams | `"Kdouja": { "EnableStreams": true }` | `Kdouja__EnableStreams=true` | `kdouja stream ...`, SDK `client.Streams` |
| Change feed | `"Kdouja": { "EnableChangeFeed": true }` | `Kdouja__EnableChangeFeed=true` | gRPC `Watch`, SDK `client.ChangeFeed`; on for replication |
| Encryption at rest (tables, blob files) | `"Kdouja": { "EncryptFilesAtRest": true, "ManifestFormatVersion": 6 }` | `Kdouja__EncryptFilesAtRest=true` and `Kdouja__ManifestFormatVersion=6` | Needs the WAL key outside the data directory (below) |
| WAL key file | | `KDOUJA_WAL_KEY_FILE=/path/on/another/mount/wal.key` | 64 hex characters; back it up apart from the data |
| Accept the key in the data directory | `"Kdouja": { "AllowWalKeyInDataDirectory": true }` | `Kdouja__AllowWalKeyInDataDirectory=true` | Only where the data volume is itself encrypted |
| Direct I/O | | `KDOUJA_ENABLE_DIRECT_IO=true` | Dedicated NVMe / SSD volumes |

### Encryption at rest, step by step

1. Create a key on a volume other than the data volume: `openssl rand -hex 32 > /etc/aarkam/kdouja-keys/wal.key` (PowerShell 7: `[Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(32)) | Set-Content F:\kdouja-keys\wal.key`), and restrict it to the daemon's account.
2. For an existing store that already has a generated key in its data directory, copy that key's contents into the new file instead, so the store's WAL stays readable.
3. Set `KDOUJA_WAL_KEY_FILE` to the new file, `Kdouja:EncryptFilesAtRest=true` and `Kdouja:ManifestFormatVersion=6`, then restart. (Releases before `1.5.0` cannot open the store from then on.)
4. New tables are written encrypted at once; older ones are rewritten encrypted as compaction reaches them (`kdouja compact` hurries this).
5. Back up the key file separately from the data and from the backups: without it the store cannot be read.

---

## 7. Licence Activation

A fresh installation runs as a 30-day evaluation (up to 10 TB, 1 node). To activate a purchased licence:

```bash
# 1. Read this machine's node fingerprint and send it to Aarkam
kdouja license fingerprint --table

# 2. Check the signed bundle you receive
kdouja license inspect --bundle /etc/aarkam/kdouja.arkbundle

# 3. Apply it to the daemon's data directory
kdouja license apply --bundle /etc/aarkam/kdouja.arkbundle --dir /var/lib/kdouja

# 4. Confirm
kdouja license status --dir /var/lib/kdouja --table
```

The licence can also be read and applied over the authenticated HTTP API, without a restart:

```bash
curl -s -H "x-api-key: $KDOUJA_API_KEY" http://localhost:7777/api/v1/license/status
```

When a licence or evaluation ends, writes are refused and reads stay open, so data can still be exported and backed up. Licensing guide: [aarkam.io/wiki](https://aarkam.io/wiki/installation/sovereign-licensing-arkbundle-vs-arklic).

---

## 8. Embedding Kdouja in a .NET Application

```bash
dotnet add package Aarkam.Kdouja.SDK --version 1.5.3
dotnet add package Aarkam.Kdouja.SDK.Embedded --version 1.5.3   # the engine inside your process
dotnet add package Aarkam.Kdouja.SDK.Remote --version 1.5.3     # or: a client of kdoujad
```

```csharp
builder.Services.AddKdoujaEmbedded(
    opts => opts.BaseDirectory = "/var/lib/myapp/kdouja",
    engine => { engine.ManifestFormatVersion = 2; engine.EnableStreams = true; engine.EnableChangeFeed = true; });

var client = app.Services.GetRequiredService<IKdoujaClient>();
await client.PutStringAsync("greeting", "hello");
long visits = await client.IncrementAsync("visits");
await client.Vectors.CreateAsync("docs", dimension: 384);
```

The SDK's README lists every typed client (streams, collections, time series, vectors, change feed) with examples.

---

## 9. Upgrading From an Earlier Release

1. Back up the store: `kdouja backups create --repo pre-1.5.3` (the daemon writes it under its backup root, `KDOUJA_BACKUP_ROOT`), or copy the stopped data directory.
2. Stop the daemon (`Stop-Service KdoujaServer` / `sudo systemctl stop kdoujad`).
3. Run the `1.5.3` installer with the same `-DataDir` / `--data-dir`; it replaces the binaries and keeps the data and `appsettings.json`.
4. Start the daemon and run section 5.

- Stores of `1.1.0` and later open as they are; no format changes unless you opt in.
- **Encryption at rest users of `1.5.0` / `1.5.1`**: if the WAL key is in the data directory, the daemon stops at start (since `1.5.3`) with a message and exit code 78. Move the key (section 6) or set `Kdouja:AllowWalKeyInDataDirectory=true`.
- To go back, reinstall the previous release: a store opens in it unless you opted into a newer format, in which case the older release refuses it without changing it.

---

## 10. Uninstalling

- **Windows**: `Stop-Service KdoujaServer; sc.exe delete KdoujaServer`, then delete the install folder and remove it from `PATH`.
- **Linux**: `sudo systemctl disable --now kdoujad && sudo rm /etc/systemd/system/kdoujad.service && sudo systemctl daemon-reload`, then delete the binaries from the install directory.
- The data directory is never deleted by these steps; remove it yourself once it is no longer needed.

> Full CLI reference: [COMMANDS_GUIDE.md](./COMMANDS_GUIDE.md). What changed: [RELEASE_NOTES.md](./RELEASE_NOTES.md).
