<div align="center">

# Aarkam Kdouja — Sovereign LSM & Direct-I/O Storage Engine (`v1.1.0`)
### Autonomous Log-Structured Merge Storage Engine, Direct NVMe PageStore & High-Throughput Substrate

[![Version](https://img.shields.io/badge/version-v1.1.0--GA-blue.svg?style=for-the-badge&logo=semver)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Docker Image](https://img.shields.io/badge/docker-aarkam%2Faarkam.kdouja-2496ED.svg?style=for-the-badge&logo=docker)](https://hub.docker.com/r/aarkam/aarkam.kdouja)
[![Target OS](https://img.shields.io/badge/platform-Linux%20x64%20%7C%20Windows%20x64-333333.svg?style=for-the-badge&logo=linux)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Architecture](https://img.shields.io/badge/arch-x86__64%20(AVX2)-orange.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Compliance](https://img.shields.io/badge/compliance-NCA%20ECC--2%3A2024%20%7C%20FIPS%20140--3-darkgreen.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Air-Gapped](https://img.shields.io/badge/network-100%25%20Air--Gapped%20Zero--Egress-critical.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)

</div>

---

## 1. What is Kdouja (`v1.1.0`)?

**Aarkam Kdouja (`v1.1.0`)** is the high-performance autonomous storage engine of the **Aarkam Sovereign Data Fabric**. Operating directly on bare-metal NVMe drives and containerized enterprise substrates, Kdouja delivers sub-millisecond point lookups, zero-allocation LSM memory structures, hardware-level Direct I/O block allocation (`O_DIRECT` / `FILE_FLAG_NO_BUFFERING`), native AES-256 Write-Ahead Log (WAL) durability, and hardened air-gapped sovereign licensing.

Kdouja serves as the foundational storage substrate for:
1. **Aarkam Rokka**: Powers local object catalog indexing, bucket metadata tables, and high-frequency SSTable deduplication.
2. **Aarkam Abodi**: Powers unbuffered physical block allocations, Cauchy shard placement, and direct NVMe queue saturation.
3. **Autonomous Edge & Application Nodes**: Operates as a zero-dependency embedded engine (`Aarkam.Kdouja.SDK.Embedded 1.1.0`) or standalone network daemon (`kdoujad`) with dedicated enterprise CLI tooling (`kdouja`).

Engineered strictly for **zero-egress, air-gapped sovereign datacenters**—requiring zero external database dependencies (no Redis, no ZooKeeper), zero third-party internet callbacks, and zero native C++ redistributables.

---

## 2. Quick Start

```bash
docker pull aarkam/aarkam.kdouja:latest
# or explicit version
docker pull aarkam/aarkam.kdouja:v1.1.0
```

---

## 3. Usage Modes

### Mode A: Autonomous Storage Daemon (`kdoujad`) — Hardened Direct I/O Production Setup

Exposes HTTP management, CLI Bridge, and `/healthz` on port **`7777`** and HTTPS/gRPC (`KeyValueService`, `StorageService`) on port **`57777`** (Aarkam V2 Unified Port Matrix `N=7`).

> **Security Default (`v1.1.0`):** `kdoujad` binds to loopback (`127.0.0.1`) unless `KDOUJA_API_KEY` is configured (or `KDOUJA_ALLOW_UNAUTHENTICATED_REMOTE=true` is explicitly opted in). Setting `KDOUJA_API_KEY` automatically binds `0.0.0.0` and enforces constant-time API-key verification (`x-api-key`, `x-rokka-node-key`, or `Authorization: Bearer`) on HTTP `/` + `/api/*` and all gRPC services while keeping `/healthz` open. gRPC reflection is disabled in Production by default (`KDOUJA_ENABLE_GRPC_REFLECTION=false`).

> **Security changes in `v1.1.0`:**
> - **HTTPS-only API from the network.** With an API key configured, a plain-HTTP request that does not arrive on loopback (or the IPC socket/pipe) may reach only `/healthz`; `/` and `/api/*` answer `403`. Use `https://<host>:57777`. Local tools (the CLI bridge, `docker exec … kdouja …`) keep using `http://localhost:7777`. Behind a TLS-terminating proxy, or to restore the old behaviour, set `KDOUJA_ALLOW_INSECURE_HTTP=true` (a warning is logged at startup).
> - **Scoped API keys.** `KDOUJA_API_KEYS_FILE` points at a JSON file of keys, each stored only as a SHA-256 hash with scopes `read`, `write`, `admin` and/or `license`. A known key without the needed scope gets `403` / `PermissionDenied`; a missing or unknown key `401` / `Unauthenticated`. The single `KDOUJA_API_KEY` keeps working unchanged with every scope, so `v1.0.8`/`v1.0.9` clients need no change.
> - **AddVolume** needs the `admin` scope and a directory under `KDOUJA_VOLUME_ROOTS`; without that variable it is refused. Paths using `..` or passing through a symlink/junction that leaves the roots are rejected, and every volume change is logged.
> - **WAL key.** `KDOUJA_WAL_KEY_FILE` reads the WAL key (64 hex characters) or passphrase from a file, ideally on a separate read-only mount. A startup warning is logged while the key lives in the data directory (`.kdouja_wal.key`). Stores still using a pre-`v1.0.7` key (`SHA256(path)` or an unsalted passphrase) are flushed and moved to a fresh random key (or salted PBKDF2) on the first clean start; `v1.0.8`/`v1.0.9` read the new key file, so rolling back keeps working. Opt out with `KDOUJA_WAL_KEY_ROTATE_LEGACY=false`.

Scoped key file example (`printf %s "$KEY" | sha256sum` gives the hash):

```json
{
  "keys": [
    { "id": "app",       "sha256": "<sha256 of the app key>",   "scopes": ["read", "write"] },
    { "id": "dashboard", "sha256": "<sha256 of the read key>",  "scopes": ["read"] },
    { "id": "ops",       "sha256": "<sha256 of the ops key>",   "scopes": ["admin", "license"] }
  ]
}
```

| Scope | gRPC | HTTP |
| :--- | :--- | :--- |
| `read` | `KeyValueService` Get/Scan/GetMetrics/GetLatestSequence, `RetrieveChunk`, `ReadPage`, `GetPageStoreInfo`, `GetLicenseStatus` | `GET /`, `/api/v1/kv/get`, `/api/v1/kv/scan`, `/api/v1/metrics`, `/api/v1/license/status` |
| `write` | Put/Delete/WriteBatch, `StoreChunk`, `AllocatePage(s)`, `WritePage`, `ReleasePage` | `POST /api/v1/kv/put`, `/api/v1/kv/delete` |
| `admin` | `AdminService` Flush/Compact/PrepareHandover/GetStorageHealth/GetVolumes/AddVolume/SetVolumeReadOnly | `POST /api/v1/compact`, `/api/v1/prepare-handover` |
| `license` | — | `POST /api/v1/license/apply` |

> **Performance Best Practice (Direct I/O & Non-OS NVMe):** Always bind-mount `/var/lib/kdouja` directly onto a **dedicated non-OS NVMe/SSD partition** (`ext4`/`xfs` on Linux, NTFS on Windows) and raise `nofile`/`memlock` ulimits. Avoid Docker container overlayfs for production workloads.

> **Since `v1.0.9` (Unified Cross-Product Licensing & HTTP License API):** `SovereignLicenseVerifier` now accepts `Rokka`, `Rokka.SAT`, and `Aarkam.SCT` activation bundles directly on Kdouja nodes (alongside `Kdouja`, `Aarkam.SAT`, `Aarkam`, `Aarkam.IO`, and `All`), and `kdoujad` exposes authenticated `GET /api/v1/license/status` and `POST /api/v1/license/apply` endpoints for zero-restart remote sealing. Also includes all `v1.0.8` **Scalability Mode & Multi-Volume NVMe-oF** capabilities (`KDOUJA_WAL_DIRECTORY`, `KDOUJA_SSTABLES_DIRECTORY`, `PageStoreVolumes`, proactive 3-tier disk-space watermarks with `KDOUJA_ENABLE_DISK_SPACE_GUARD=true`, bounded LRU handle caching, and 4Kn Direct I/O via `PageAlignmentMode: Aligned4K`).

```bash
# Linux (dedicated NVMe mount at /mnt/nvme/aarkam/kdouja)
docker run -d \
  --name kdouja-server \
  -p 7777:7777 \
  -p 57777:57777 \
  --ulimit nofile=65536:65536 \
  --ulimit memlock=-1:-1 \
  -v /mnt/nvme/aarkam/kdouja:/var/lib/kdouja \
  -v /etc/aarkam/kdouja.arkbundle:/etc/kdouja/license.arkbundle:ro \
  -e KDOUJA_API_KEY="your-strong-secret-api-key" \
  -e KDOUJA_HTTP_PORT="7777" \
  -e KDOUJA_HTTPS_PORT="57777" \
  -e KDOUJA_BASE_DIRECTORY="/var/lib/kdouja" \
  -e KDOUJA_MEMTABLE_FLUSH_MB="64" \
  -e KDOUJA_PAGE_SIZE_BYTES="4096" \
  -e KDOUJA_ENABLE_DIRECT_IO="true" \
  -e KDOUJA_ENABLE_WAL_FSYNC="true" \
  aarkam/aarkam.kdouja:v1.1.0
```

```powershell
# Windows (Docker Desktop — dedicated non-OS NVMe drive F:\)
docker run -d `
  --name kdouja-server `
  -p 7777:7777 `
  -p 57777:57777 `
  -v "F:\Aarkam\Kdouja\data:/var/lib/kdouja" `
  -v "F:\Aarkam\Licenses\kdouja.arkbundle:/etc/kdouja/license.arkbundle:ro" `
  -e KDOUJA_API_KEY="your-strong-secret-api-key" `
  -e KDOUJA_HTTP_PORT="7777" `
  -e KDOUJA_HTTPS_PORT="57777" `
  -e KDOUJA_ENABLE_DIRECT_IO="false" `
  -e KDOUJA_MEMTABLE_FLUSH_MB="64" `
  aarkam/aarkam.kdouja:v1.1.0
```

Verify server health & authenticated metadata:
```bash
curl -s http://localhost:7777/healthz
curl -sk https://localhost:57777/healthz
curl -s -H "x-api-key: your-strong-secret-api-key" http://localhost:7777/
```

---

### Mode B: Sovereign License Activation in Docker (`v1.1.0`)

Kdouja `v1.1.0` uses the unified Aarkam V2 Node Fingerprint (`ARK-{15-char-Base36}-{HEX8}-{HEX8}-{HEX8}`) with full support for single-node bundles, multi-cluster `AuthorizedClusters` bundles, cross-product scopes (`Kdouja`, `Rokka`, `Rokka.SAT`, `Aarkam.SAT`, `Aarkam`, `Aarkam.IO`, `Aarkam.SCT`, `All`), offline `kdouja.crl` revocation, and remote HTTP activation (`GET /api/v1/license/status`, `POST /api/v1/license/apply`).

```bash
# 1. Extract Node Fingerprint (no authentication required)
docker exec kdouja-server kdouja license fingerprint --table

# 2. Inspect signed bundle offline before sealing
docker exec kdouja-server kdouja license inspect --bundle /etc/kdouja/license.arkbundle

# 3. Apply & seal the signed .arkbundle / .arklic to /var/lib/kdouja (CLI)
docker exec kdouja-server kdouja license apply --bundle /etc/kdouja/license.arkbundle --dir /var/lib/kdouja

# 4. Verify active license & HMAC-V3 audit seal
docker exec kdouja-server kdouja license status --dir /var/lib/kdouja --table

# Or query / apply remotely over authenticated HTTP (since v1.0.9 — zero restart):
curl -s -H "x-api-key: your-strong-secret-api-key" http://localhost:7777/api/v1/license/status
curl -s -X POST -H "x-api-key: your-strong-secret-api-key" -H "Content-Type: application/json" \
  -d "$(jq -Rs '{bundleContent: .}' /etc/aarkam/kdouja.arkbundle)" \
  http://localhost:7777/api/v1/license/apply
```

---

### Mode C: Enterprise CLI & Inspector (`kdouja`)

> 📖 **Full CLI Reference:** See [**COMMANDS_GUIDE.md**](./COMMANDS_GUIDE.md) for every command, flag, auth rule, exit code, and automation recipe.

In `v1.1.0`, headless CLI automation verifies `KDOUJA_TOKEN` against `KDOUJA_API_KEY` in constant time:

```bash
export KDOUJA_API_KEY="your-strong-secret-api-key"
export KDOUJA_TOKEN="$KDOUJA_API_KEY"

# Diagnostics & health
docker exec -e KDOUJA_TOKEN -e KDOUJA_API_KEY kdouja-server kdouja health --json
docker exec -e KDOUJA_TOKEN -e KDOUJA_API_KEY kdouja-server kdouja info --json

# Key-value CRUD & compaction (automatically uses Daemon Bridge when kdoujad is running)
docker exec -e KDOUJA_TOKEN -e KDOUJA_API_KEY kdouja-server kdouja put "config:mode" "sovereign" --json
docker exec -e KDOUJA_TOKEN -e KDOUJA_API_KEY kdouja-server kdouja get "config:mode" --json
docker exec -e KDOUJA_TOKEN -e KDOUJA_API_KEY kdouja-server kdouja compact --json

# Integrity audit & SHA-256 verified backup
docker exec -e KDOUJA_TOKEN -e KDOUJA_API_KEY kdouja-server kdouja verify --deep --json

# Interactive administrative REPL shell
docker exec -it -e KDOUJA_TOKEN -e KDOUJA_API_KEY kdouja-server kdouja repl
```

---

## 4. Environment Variables (`v1.1.0`)

| Variable | Default | Description |
| :--- | :--- | :--- |
| `KDOUJA_API_KEY` | *(none)* | Enables constant-time API key auth (`x-api-key` / `x-rokka-node-key` / `Authorization: Bearer`) on HTTP & gRPC and binds `0.0.0.0`. Also validates headless `KDOUJA_TOKEN` CLI invocations. |
| `KDOUJA_BIND_ADDRESS` | `127.0.0.1` | Explicit bind address override (`0.0.0.0` auto-selected when `KDOUJA_API_KEY` is set). |
| `KDOUJA_ALLOW_UNAUTHENTICATED_REMOTE` | `false` | Explicit opt-in to bind `0.0.0.0` without `KDOUJA_API_KEY` (not recommended in production). |
| `KDOUJA_HTTP_PORT` | `7777` | Daemon HTTP listening port (Aarkam V2 Port Matrix `N=7`). |
| `KDOUJA_HTTPS_PORT` | `57777` | Daemon HTTPS/gRPC listening port (Aarkam V2 Port Matrix `N=7`). |
| `KDOUJA_ENABLE_HTTPS` | `true` | Enable HTTPS TLS listener (auto-provisions self-signed cert if none supplied). |
| `KDOUJA_TLS_CERT_PATH` | *(Auto self-signed)* | Optional path to PFX or PEM TLS certificate. |
| `KDOUJA_ENABLE_GRPC_REFLECTION` | `false` | Disabled in Production by default; set `true` only when reflection is required. |
| `KDOUJA_API_KEYS_FILE` | *(none)* | `v1.1.0`: JSON file of scoped API keys (SHA-256 hashes; scopes `read`/`write`/`admin`/`license`). Also enables auth and the `0.0.0.0` bind. An invalid file stops startup. |
| `KDOUJA_ALLOW_INSECURE_HTTP` | `false` | `v1.1.0`: serve `/` and `/api/*` over plain HTTP from the network even with API keys (e.g. behind a TLS-terminating proxy). Logs a security warning. |
| `KDOUJA_VOLUME_ROOTS` | *(none)* | `v1.1.0`: directories AddVolume may create volumes under (`:`-separated on Linux, `;` on Windows). Unset = AddVolume refused. |
| `KDOUJA_WAL_KEY_FILE` | *(none)* | `v1.1.0`: file holding the WAL key (64 hex) or passphrase, e.g. a read-only secret mount. Must match `KDOUJA_WAL_KEY` if both are set. |
| `KDOUJA_WAL_KEY_ROTATE_LEGACY` | `true` | `v1.1.0`: rotate pre-`v1.0.7` WAL keys (`SHA256(path)`, unsalted passphrase) after a clean flush on startup. |
| `KDOUJA_BASE_DIRECTORY` | `/var/lib/kdouja` | Path to persistent database directory (`wal/`, `sstables/`, `pages/`, `kdouja.license`). |
| `KDOUJA_MEMTABLE_FLUSH_MB` | `64` | Size threshold in MiB to flush active MemTable to L0 SSTable (1–1024; any other value stops start-up). |
| `KDOUJA_MAX_L0_FILES` | `4` | Number of L0 SSTables before triggering background compaction. |
| `KDOUJA_ENABLE_DIRECT_IO` | `true` | Enable write-through / Direct I/O on `.aarkam` PageStore segments. |
| `KDOUJA_PAGE_SIZE_BYTES` | `4096` | Direct I/O 4 KB sector-aligned page allocation size in bytes. |
| `KDOUJA_ENABLE_WAL_FSYNC` | `true` | Force hardware `fsync` barrier on every WAL commit. |
| `KDOUJA_WAL_KEY` | *(Auto-generated)* | 64-character hex AES-256 key for WAL at-rest encryption. |
| `KDOUJA_TOKEN` | *(none)* | Headless CLI session token (verified in constant time against `KDOUJA_API_KEY`). |

---

## 5. Docker Compose Example (`v1.1.0`)

```yaml
services:
  kdouja:
    image: aarkam/aarkam.kdouja:v1.1.0
    container_name: aarkam-kdouja
    restart: unless-stopped
    ports:
      - "127.0.0.1:7777:7777"   # plain HTTP: host-local only
      - "57777:57777"           # HTTPS / gRPC for remote clients
    ulimits:
      nofile:
        soft: 65536
        hard: 65536
      memlock:
        soft: -1
        hard: -1
    environment:
      - KDOUJA_API_KEY=${KDOUJA_API_KEY:?Set KDOUJA_API_KEY}
      - KDOUJA_HTTP_PORT=7777
      - KDOUJA_HTTPS_PORT=57777
      - KDOUJA_ENABLE_HTTPS=true
      - KDOUJA_ENABLE_GRPC_REFLECTION=false
      - KDOUJA_BASE_DIRECTORY=/var/lib/kdouja
      - KDOUJA_ENABLE_DIRECT_IO=true
      - KDOUJA_PAGE_SIZE_BYTES=4096
      - KDOUJA_MEMTABLE_FLUSH_MB=64
      - KDOUJA_ENABLE_WAL_FSYNC=true
      # - KDOUJA_API_KEYS_FILE=/run/secrets/kdouja_api_keys.json
      # - KDOUJA_WAL_KEY_FILE=/run/secrets/kdouja_wal_key
      # - KDOUJA_VOLUME_ROOTS=/mnt/volumes
      - DOTNET_gcServer=1
      - DOTNET_GCConserveMemory=0
      - DOTNET_TieredPGO=1
    volumes:
      - ${KDOUJA_HOST_DATA_DIR:-/mnt/nvme/aarkam/kdouja}:/var/lib/kdouja
      - ${KDOUJA_LICENSE_HOST_PATH:-/etc/aarkam/kdouja.arkbundle}:/etc/kdouja/license.arkbundle:ro
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:7777/healthz"]
      interval: 10s
      timeout: 3s
      retries: 3
```
