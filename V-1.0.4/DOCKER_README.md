<div align="center">

# Aarkam Kdouja — Sovereign LSM & Direct-I/O Storage Engine
### Autonomous Log-Structured Merge Storage Engine, Direct NVMe PageStore & High-Throughput Substrate

[![Version](https://img.shields.io/badge/version-v1.0.4--GA-blue.svg?style=for-the-badge&logo=semver)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Docker Image](https://img.shields.io/badge/docker-aarkam%2Faarkam.kdouja-2496ED.svg?style=for-the-badge&logo=docker)](https://hub.docker.com/r/aarkam/aarkam.kdouja)
[![Target OS](https://img.shields.io/badge/platform-Linux%20x64%20%7C%20Windows%20x64-333333.svg?style=for-the-badge&logo=linux)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Architecture](https://img.shields.io/badge/arch-x86__64%20(AVX2)-orange.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Compliance](https://img.shields.io/badge/compliance-NCA%20ECC--2%3A2024%20%7C%20FIPS%20140--3-darkgreen.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Air-Gapped](https://img.shields.io/badge/network-100%25%20Air--Gapped%20Zero--Egress-critical.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)

</div>

---

## 1. What is Kdouja?

**Aarkam Kdouja** is the high-performance autonomous storage engine of the **Aarkam Sovereign Data Fabric**. Operating directly on bare-metal NVMe drives and containerized enterprise substrates, Kdouja delivers sub-millisecond point lookups, zero-allocation LSM memory structures, hardware-level Direct I/O block allocation, and native AES-256 Write-Ahead Log (WAL) durability across sovereign cloud environments.

Kdouja serves as the foundational storage substrate for:
1. **Aarkam Rokka**: Powers local object catalog indexing, bucket metadata tables, and high-frequency SSTable deduplication.
2. **Aarkam Abodi**: Powers unbuffered 66,048-byte physical block allocations, Cauchy shard placement, and direct NVMe queue saturation.
3. **Autonomous Edge Nodes**: Operates as a zero-dependency, self-contained embedded storage engine or network daemon (`kdoujad`) with dedicated inspection tooling (`kdouja`).

Engineered strictly for **zero-egress, air-gapped sovereign datacenters**, Kdouja operates with complete autonomy—requiring zero external database dependencies (no Redis, no ZooKeeper), zero third-party internet callbacks, and zero native C++ redistributable packages.

---

## 2. Quick Start

### Pull the Image

```bash
docker pull aarkam/aarkam.kdouja:latest
# or explicit version
docker pull aarkam/aarkam.kdouja:v1.0.4
```

---

## 3. Usage Modes

### Mode A: Autonomous Storage Daemon (`kdoujad`) — Direct I/O Production Setup

Run Kdouja as an autonomous background daemon exposing HTTP management/health on port **7777** and high-throughput HTTPS/gRPC services (`KeyValueService` and `StorageService`) on port **57777** (Aarkam V2 Unified Port Matrix `N=7`).

> **Performance Best Practice (Direct I/O & Non-OS NVMe):** Always bind-mount `/var/lib/kdouja` directly onto a **dedicated non-OS NVMe/SSD partition** (`ext4`/`xfs` on Linux, NTFS on Windows) and raise `nofile`/`memlock` ulimits. Avoid Docker's default container overlayfs or OS-drive volumes for production workloads.

```bash
# Linux (dedicated NVMe mount at /mnt/nvme/aarkam/kdouja)
docker run -d \
  --name kdouja-server \
  -p 7777:7777 \
  -p 57777:57777 \
  --ulimit nofile=65536:65536 \
  --ulimit memlock=-1:-1 \
  -v /mnt/nvme/aarkam/kdouja:/var/lib/kdouja \
  -e KDOUJA_HTTP_PORT="7777" \
  -e KDOUJA_HTTPS_PORT="57777" \
  -e KDOUJA_BASE_DIRECTORY="/var/lib/kdouja" \
  -e KDOUJA_MEMTABLE_FLUSH_MB="64" \
  -e KDOUJA_PAGE_SIZE_BYTES="4096" \
  -e KDOUJA_ENABLE_DIRECT_IO="true" \
  -e KDOUJA_ENABLE_WAL_FSYNC="true" \
  aarkam/aarkam.kdouja:v1.0.4
```

```powershell
# Windows (Docker Desktop — dedicated non-OS NVMe drive F:\)
docker run -d `
  --name kdouja-server `
  -p 7777:7777 `
  -p 57777:57777 `
  -v "F:\Aarkam\Kdouja\data:/var/lib/kdouja" `
  -e KDOUJA_HTTP_PORT="7777" `
  -e KDOUJA_HTTPS_PORT="57777" `
  -e KDOUJA_ENABLE_DIRECT_IO="true" `
  -e KDOUJA_MEMTABLE_FLUSH_MB="64" `
  aarkam/aarkam.kdouja:v1.0.4
```

Check server health:
```bash
curl http://localhost:7777/healthz
# or over HTTPS:
curl -k https://localhost:57777/healthz
```

---

### Mode B: Enterprise CLI & Inspector (`kdouja`)

Use the bundled `kdouja` tool to query keys, inspect SSTables, view metrics, trigger compactions, manage authentication and licenses, or run the interactive shell. Note that `--dir` automatically defaults to `/var/lib/kdouja` (`KDOUJA_BASE_DIRECTORY`).

> 📖 **Full CLI Reference:** See the [**Kdouja CLI Commands Guide (`COMMANDS_GUIDE.md`)**](./COMMANDS_GUIDE.md) for every command, flag, exit code, environment variable, and Docker automation recipe.

```bash
# Display engine diagnostics in structured JSON
docker run --rm \
  -v kdouja_data:/var/lib/kdouja \
  aarkam/aarkam.kdouja info --json

# Store a key-value record (direct shorthand or 'kv put')
docker run --rm \
  -v kdouja_data:/var/lib/kdouja \
  aarkam/aarkam.kdouja put "config:mode" "sovereign"

# Read a record
docker run --rm \
  -v kdouja_data:/var/lib/kdouja \
  aarkam/aarkam.kdouja get "config:mode"

# Trigger manual SSTable compaction pass
docker run --rm \
  -v kdouja_data:/var/lib/kdouja \
  aarkam/aarkam.kdouja compact --json

# Launch interactive administrative REPL shell
docker run -it --rm \
  -v kdouja_data:/var/lib/kdouja \
  aarkam/aarkam.kdouja repl
```

---

## 4. Why Kdouja Wins Against Competitors

| Metric / Capability | **Aarkam Kdouja** | **RocksDB** (Meta) | **Pebble** (CockroachDB) | **BadgerDB** (Dgraph) |
| :--- | :--- | :--- | :--- | :--- |
| **Architecture** | **Hybrid LSM + Direct-I/O PageStore** | Pure LSM-Tree | Pure LSM-Tree | LSM + Value Log (WiscKey) |
| **Kernel Cache Bypassing** | **Yes** (`O_DIRECT` / Unbuffered) | Complex manual setup | No (OS Page Cache) | No (OS Page Cache) |
| **Write Amplification (WAF)** | **Low** (1.2–3.5x on payloads) | High (10–30x) | High (10–25x) | **Low** (2–4x) |
| **Built-in Daemon** | **Native gRPC** (`kdoujad`) | None (Library only) | None (Library only) | None (Library only) |
| **Runtime Dependencies** | **Zero** (.NET 8/10 Managed) | C++17 runtime libs | Go runtime | Go runtime |
| **Hardware Encryption** | **Native AES-256 WAL** | Custom plugin required | None | Native AES-256 |

---

## 5. Environment Variables

| Variable | Default | Description |
| :--- | :--- | :--- |
| `KDOUJA_HTTP_PORT` | `7777` | Daemon HTTP listening port (Aarkam V2 Port Matrix `N=7`) |
| `KDOUJA_HTTPS_PORT` | `57777` | Daemon HTTPS/gRPC listening port (Aarkam V2 Port Matrix `N=7`) |
| `KDOUJA_ENABLE_HTTPS` | `true` | Enable HTTPS TLS listener (auto-provisions self-signed cert if none supplied) |
| `KDOUJA_TLS_CERT_PATH` | *(Auto self-signed)* | Optional path to PFX or PEM TLS certificate |
| `KDOUJA_BASE_DIRECTORY` | `/var/lib/kdouja` | Path to persistent database directory |
| `KDOUJA_MEMTABLE_FLUSH_MB` | `64` | Size threshold in MB to flush MemTable to L0 SSTable |
| `KDOUJA_MAX_L0_FILES` | `4` | Number of L0 SSTables before triggering compaction |
| `KDOUJA_ENABLE_DIRECT_IO` | `true` | Enable write-through / Direct I/O on PageStore segments (`.aarkam`) |
| `KDOUJA_PAGE_SIZE_BYTES` | `4096` | Direct I/O 4KB sector-aligned page allocation size in bytes |
| `KDOUJA_ENABLE_WAL_FSYNC` | `true` | Force hardware fsync barrier on every commit |
| `KDOUJA_WAL_KEY` | *(Auto-generated)* | 64-character hex AES-256 key for WAL at-rest encryption |
| `DOTNET_gcServer` | `1` | Enables high-throughput .NET Server GC for concurrent storage workloads |
| `DOTNET_CLI_TELEMETRY_OPTOUT`| `1` | Disables telemetry for hardened air-gapped environments |

---

## 6. Persistent Volumes

| Mount Path | Description | Recommended Usage |
| :--- | :--- | :--- |
| `/var/lib/kdouja` | Database data directory (SSTables, WAL, PageStore) | Mount high-speed NVMe block volume |
| `/etc/kdouja` | Static configuration overrides | Mount custom `appsettings.json` |

---

## 7. Docker Compose Example (Direct I/O & Non-OS NVMe)

See [`docker-compose.yml`](./docker-compose.yml):

```yaml
services:
  kdouja:
    image: aarkam/aarkam.kdouja:v1.0.4
    container_name: aarkam-kdouja
    restart: unless-stopped
    ports:
      - "7777:7777"
      - "57777:57777"
    ulimits:
      nofile:
        soft: 65536
        hard: 65536
      memlock:
        soft: -1
        hard: -1
    environment:
      - KDOUJA_HTTP_PORT=7777
      - KDOUJA_HTTPS_PORT=57777
      - KDOUJA_ENABLE_HTTPS=true
      - KDOUJA_BASE_DIRECTORY=/var/lib/kdouja
      - KDOUJA_ENABLE_DIRECT_IO=true
      - KDOUJA_PAGE_SIZE_BYTES=4096
      - KDOUJA_MEMTABLE_FLUSH_MB=64
      - KDOUJA_ENABLE_WAL_FSYNC=true
      - DOTNET_gcServer=1
      - DOTNET_GCConserveMemory=0
      - DOTNET_TieredPGO=1
    volumes:
      # Bind-mount directly to a non-OS NVMe/SSD partition (override via KDOUJA_HOST_DATA_DIR)
      - ${KDOUJA_HOST_DATA_DIR:-/mnt/nvme/aarkam/kdouja}:/var/lib/kdouja
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:7777/healthz"]
      interval: 10s
      timeout: 3s
      retries: 3
```

---

## 8. Security & Sovereign Compliance

- **Saudi NCA ECC-2:2024 & FIPS 140-3**: Cryptographic isolation, authenticated memory bounds, and native AES-256 WAL encryption at rest.
- **100% Air-Gapped**: Runs entirely offline in disconnected data centers.
- **Zero Kernel Thrashing**: Sector-aligned Direct I/O eliminates dirty-page memory leaks on long-running nodes.
- **Documentation**: [https://github.com/aarkamio/Aarkam.Kdouja](https://github.com/aarkamio/Aarkam.Kdouja)
- **CLI Commands Guide**: [`COMMANDS_GUIDE.md`](./COMMANDS_GUIDE.md)
