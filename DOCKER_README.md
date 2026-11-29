<div align="center">

# Aarkam Kdouja — Sovereign LSM & Direct-I/O Storage Engine
### Autonomous Log-Structured Merge Storage Engine, Direct NVMe PageStore & High-Throughput Substrate

[![Version](https://img.shields.io/badge/version-v1.0.6--GA-blue.svg?style=for-the-badge&logo=semver)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Docker Image](https://img.shields.io/badge/docker-aarkam%2Faarkam.kdouja-2496ED.svg?style=for-the-badge&logo=docker)](https://hub.docker.com/r/aarkam/aarkam.kdouja)
[![Target OS](https://img.shields.io/badge/platform-Linux%20x64%20%7C%20Windows%20x64-333333.svg?style=for-the-badge&logo=linux)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Architecture](https://img.shields.io/badge/arch-x86__64%20(AVX2)-orange.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Compliance](https://img.shields.io/badge/compliance-NCA%20ECC--2%3A2024%20%7C%20FIPS%20140--3-darkgreen.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Air-Gapped](https://img.shields.io/badge/network-100%25%20Air--Gapped%20Zero--Egress-critical.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)

</div>

---

## 1. What is Kdouja?

**Aarkam Kdouja (`v1.0.6`)** is the high-performance autonomous storage engine of the **Aarkam Sovereign Data Fabric**. Operating directly on bare-metal NVMe drives and containerized enterprise substrates, Kdouja delivers sub-millisecond point lookups, zero-allocation LSM memory structures, hardware-level Direct I/O block allocation, native AES-256 Write-Ahead Log (WAL) durability, and hardened air-gapped sovereign licensing.

---

## 2. Quick Start

```bash
docker pull aarkam/aarkam.kdouja:latest
# or explicit version
docker pull aarkam/aarkam.kdouja:v1.0.6
```

---

## 3. Usage Modes

### Mode A: Autonomous Storage Daemon (`kdoujad`) — Hardened Direct I/O Production Setup

> **Security Default (`v1.0.6`):** `kdoujad` binds to `127.0.0.1` unless `KDOUJA_API_KEY` is configured (or `KDOUJA_ALLOW_UNAUTHENTICATED_REMOTE=true` is explicitly set). Setting `KDOUJA_API_KEY` automatically binds `0.0.0.0` and enforces constant-time API-key verification on HTTP `/` + `/api/*` and all gRPC RPCs while keeping `/healthz` open.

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
  aarkam/aarkam.kdouja:v1.0.6
```

### Registering Your License in Docker

```bash
# 1. Extract Node Fingerprint from the container host
docker exec kdouja-server kdouja license fingerprint --table

# 2. Apply & seal the signed .arkbundle / .arklic to /var/lib/kdouja
docker exec kdouja-server kdouja license apply --file /etc/kdouja/license.arkbundle --dir /var/lib/kdouja

# 3. Verify active license & HMAC-V3 audit seal
docker exec kdouja-server kdouja license status --dir /var/lib/kdouja
```

### Mode B: Enterprise CLI & Inspector (`kdouja`)

```bash
docker run --rm -v kdouja_data:/var/lib/kdouja aarkam/aarkam.kdouja:v1.0.6 info --json
docker run --rm -v kdouja_data:/var/lib/kdouja aarkam/aarkam.kdouja:v1.0.6 put "config:mode" "sovereign"
docker run --rm -v kdouja_data:/var/lib/kdouja aarkam/aarkam.kdouja:v1.0.6 get "config:mode"
docker run --rm -v kdouja_data:/var/lib/kdouja aarkam/aarkam.kdouja:v1.0.6 compact --json
docker run -it --rm -v kdouja_data:/var/lib/kdouja aarkam/aarkam.kdouja:v1.0.6 repl
```

---

## 4. Environment Variables

| Variable | Default | Description |
| :--- | :--- | :--- |
| `KDOUJA_API_KEY` | *(none)* | Enables constant-time API key auth (`x-api-key` / `Authorization: Bearer`) on HTTP & gRPC and binds `0.0.0.0` |
| `KDOUJA_BIND_ADDRESS` | `127.0.0.1` | Explicit bind address override (`0.0.0.0` auto-selected when `KDOUJA_API_KEY` is set) |
| `KDOUJA_HTTP_PORT` | `7777` | Daemon HTTP listening port (Aarkam V2 Port Matrix `N=7`) |
| `KDOUJA_HTTPS_PORT` | `57777` | Daemon HTTPS/gRPC listening port (Aarkam V2 Port Matrix `N=7`) |
| `KDOUJA_ENABLE_HTTPS` | `true` | Enable HTTPS TLS listener (auto-provisions self-signed cert if none supplied) |
| `KDOUJA_TLS_CERT_PATH` | *(Auto self-signed)* | Optional path to PFX or PEM TLS certificate |
| `KDOUJA_ENABLE_GRPC_REFLECTION` | `false` | Disabled in Production by default; set `true` only if gRPC reflection is needed |
| `KDOUJA_BASE_DIRECTORY` | `/var/lib/kdouja` | Path to persistent database directory |
| `KDOUJA_MEMTABLE_FLUSH_MB` | `64` | Size threshold in MB to flush MemTable to L0 SSTable |
| `KDOUJA_MAX_L0_FILES` | `4` | Number of L0 SSTables before triggering compaction |
| `KDOUJA_ENABLE_DIRECT_IO` | `true` | Enable write-through / Direct I/O on PageStore segments (`.aarkam`) |
| `KDOUJA_PAGE_SIZE_BYTES` | `4096` | Direct I/O 4KB sector-aligned page allocation size in bytes |
| `KDOUJA_ENABLE_WAL_FSYNC` | `true` | Force hardware fsync barrier on every commit |
| `KDOUJA_WAL_KEY` | *(Auto-generated)* | 64-character hex AES-256 key for WAL at-rest encryption |

---

## 5. Docker Compose Example

```yaml
services:
  kdouja:
    image: aarkam/aarkam.kdouja:v1.0.6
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
      - KDOUJA_API_KEY=${KDOUJA_API_KEY:?Set KDOUJA_API_KEY}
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
      - ${KDOUJA_HOST_DATA_DIR:-/mnt/nvme/aarkam/kdouja}:/var/lib/kdouja
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:7777/healthz"]
      interval: 10s
      timeout: 3s
      retries: 3
```
