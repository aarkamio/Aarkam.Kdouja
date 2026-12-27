<div align="center">

# Aarkam Kdouja — Multi-Model LSM Storage Engine (`v1.5.3`)
### Key-value, streams, collections, time series and vector search in one daemon

[![Version](https://img.shields.io/badge/version-v1.5.3-blue.svg?style=for-the-badge&logo=semver)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Docker Image](https://img.shields.io/badge/docker-aarkam%2Faarkam.kdouja-2496ED.svg?style=for-the-badge&logo=docker)](https://hub.docker.com/r/aarkam/aarkam.kdouja)
[![Target OS](https://img.shields.io/badge/platform-Linux%20x64%20%7C%20Windows%20x64-333333.svg?style=for-the-badge&logo=linux)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Architecture](https://img.shields.io/badge/arch-x86__64%20(AVX2)-orange.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)

</div>

---

## 1. What is Kdouja?

**Aarkam Kdouja** is the storage engine of the Aarkam Sovereign Data Fabric: an LSM-tree engine with an encrypted write-ahead log, a Direct I/O page store, and, in one process and one data folder:

- **Keys and values** with types, expiry, counters, compare-and-swap and streamed values up to 512 MiB.
- **Streams** with consumer groups, **hashes, sorted sets and lists**, **time series** with bucketed queries, and **vector search** (quantized, exact and graph-based, with ACL filters).
- **Bulk ingest and export** (NDJSON, CSV, Parquet), online **backups**, a **change feed**, and **encryption at rest**.
- **Replication, shards and an erasure-coded page store** as a preview.

It runs as this container, as the `kdoujad` daemon on Windows or Linux, or inside a .NET application (`Aarkam.Kdouja.SDK.Embedded`). It needs no external services and makes no outbound connections.

---

## 2. Quick Start

```bash
docker pull aarkam/aarkam.kdouja:v1.5.3

docker run -d --name kdouja-server \
  -p 127.0.0.1:7777:7777 -p 57777:57777 \
  -v kdouja-data:/var/lib/kdouja \
  -e KDOUJA_API_KEY="<a long random secret>" \
  aarkam/aarkam.kdouja:v1.5.3

curl -s http://127.0.0.1:7777/healthz
docker exec kdouja-server kdouja --version     # 1.5.3
```

---

## 3. Usage Modes

### Mode A: The Daemon (`kdoujad`) in Production

Port **`7777`** serves HTTP (`/healthz`, `/readyz`, `/metrics`, the management API); port **`57777`** serves HTTPS and every gRPC service.

> **Security defaults:** the daemon listens on loopback inside the container unless an API key is set (`KDOUJA_API_KEY` or `KDOUJA_API_KEYS_FILE`), which binds `0.0.0.0` and requires the key (`x-api-key` or `Authorization: Bearer`) on `/`, `/api/*` and every gRPC call; `/healthz` stays open. From the network, `/` and `/api/*` answer only over HTTPS. gRPC reflection is off.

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

> **Storage:** mount `/var/lib/kdouja` on a dedicated NVMe or SSD volume (ext4 or XFS) and raise `nofile`; the container's overlay filesystem is for trials only. Keep the WAL key on a separate read-only mount.

```bash
# Linux: data on a dedicated NVMe mount, WAL key on a secret mount, streams and encryption at rest on
docker run -d --name kdouja-server \
  -p 127.0.0.1:7777:7777 -p 57777:57777 \
  --ulimit nofile=65536:65536 --ulimit memlock=-1:-1 \
  -v /mnt/nvme/aarkam/kdouja:/var/lib/kdouja \
  -v /etc/aarkam/kdouja-keys:/run/kdouja-keys:ro \
  -e KDOUJA_API_KEY="<a long random secret>" \
  -e KDOUJA_WAL_KEY_FILE=/run/kdouja-keys/wal.key \
  -e Kdouja__EnableStreams=true \
  -e Kdouja__EncryptFilesAtRest=true \
  -e Kdouja__ManifestFormatVersion=6 \
  -e KDOUJA_ENABLE_DIRECT_IO=true \
  aarkam/aarkam.kdouja:v1.5.3
```

```powershell
# Windows (Docker Desktop): data on a dedicated drive F:
docker run -d --name kdouja-server `
  -p 127.0.0.1:7777:7777 -p 57777:57777 `
  -v "F:\Aarkam\Kdouja\data:/var/lib/kdouja" `
  -e KDOUJA_API_KEY="<a long random secret>" `
  -e KDOUJA_ENABLE_DIRECT_IO="false" `
  aarkam/aarkam.kdouja:v1.5.3
```

Check it:

```bash
curl -s http://localhost:7777/healthz
curl -sk https://localhost:57777/healthz
curl -s -H "x-api-key: $KDOUJA_API_KEY" http://localhost:7777/
```

---

### Mode B: Licence Activation in Docker

A new installation runs as a 30-day evaluation. To activate a purchased licence, mount the signed bundle read-only (`-v /etc/aarkam/kdouja.arkbundle:/etc/kdouja/license.arkbundle:ro`) and:

```bash
docker exec kdouja-server kdouja license fingerprint --table      # send this to Aarkam
docker exec kdouja-server kdouja license inspect --bundle /etc/kdouja/license.arkbundle
docker exec kdouja-server kdouja license apply --bundle /etc/kdouja/license.arkbundle --dir /var/lib/kdouja
docker exec kdouja-server kdouja license status --dir /var/lib/kdouja --table

# or over the authenticated HTTP API, without a restart
curl -s -H "x-api-key: $KDOUJA_API_KEY" http://localhost:7777/api/v1/license/status
```

---

### Mode C: The CLI (`kdouja`)

The image routes `kdouja` commands to the CLI, which talks to the running daemon:

```bash
export KDOUJA_TOKEN="$KDOUJA_API_KEY"
alias kd='docker exec -e KDOUJA_TOKEN -e KDOUJA_API_KEY kdouja-server kdouja'

kd health --json
kd put "config:mode" "production"
kd get "config:mode"

kd stream append orders '{"total":42}' --key order-1
kd hash set user:42 name Ada
kd ts add "cpu{host=web-1}" 0.42
kd vector search docs 0.1,0.2,0.3 -k 5

kd backups create --repo nightly
kd verify --deep --json
```

> Every command, option and exit code: [COMMANDS_GUIDE.md](./COMMANDS_GUIDE.md).

---

## 4. Environment Variables (`v1.5.3`)

| Variable | Default | Description |
| :--- | :--- | :--- |
| `KDOUJA_API_KEY` | *(none)* | API key required on HTTP (except `/healthz`) and gRPC (`x-api-key` or `Authorization: Bearer`); setting it binds `0.0.0.0`. |
| `KDOUJA_API_KEYS_FILE` | *(none)* | JSON file of scoped API keys (stored as SHA-256 hashes; scopes `read`, `write`, `admin`, `license`). Also turns on authentication. |
| `KDOUJA_BIND_ADDRESS` | `127.0.0.1` | Bind address (`0.0.0.0` when an API key is set). |
| `KDOUJA_ALLOW_UNAUTHENTICATED_REMOTE` | `false` | Bind `0.0.0.0` without an API key (not for production). |
| `KDOUJA_ALLOW_INSECURE_HTTP` | `false` | Serve `/` and `/api/*` over plain HTTP from the network with keys set (behind a TLS-terminating proxy only). |
| `KDOUJA_HTTP_PORT` / `KDOUJA_HTTPS_PORT` | `7777` / `57777` | Listening ports. |
| `KDOUJA_ENABLE_HTTPS` | `true` | HTTPS listener (a self-signed certificate is made if none is given). |
| `KDOUJA_TLS_CERT_PATH` | *(self-signed)* | PFX or PEM certificate. |
| `KDOUJA_ENABLE_GRPC_REFLECTION` | `false` | gRPC reflection. |
| `KDOUJA_BASE_DIRECTORY` | `/var/lib/kdouja` | The store's data directory. |
| `KDOUJA_WAL_KEY_FILE` | *(none)* | File holding the WAL key (64 hex characters) or a passphrase, ideally on a read-only mount apart from the data. Required for encryption at rest unless `Kdouja__AllowWalKeyInDataDirectory=true`. |
| `KDOUJA_WAL_KEY` | *(generated)* | The WAL key itself (64 hex characters); must match `KDOUJA_WAL_KEY_FILE` if both are set. |
| `KDOUJA_WAL_KEY_ROTATE_LEGACY` | `true` | Move stores created before `v1.0.7` to a new WAL key on their first clean start. |
| `Kdouja__ManifestFormatVersion` | `0` | Store format: `2` for typed values, collections, time series and vectors; `3` blob files; `4` time windows; `5` erasure coding; `6` encryption at rest (each includes the lower ones). One way: older releases then refuse the store. |
| `Kdouja__EnableStreams` | `false` | Streams and consumer groups (`kdouja stream`, `StreamService`). |
| `Kdouja__EnableChangeFeed` | `false` | The change feed (`Watch`); on whenever replication is configured. |
| `Kdouja__EncryptFilesAtRest` | `false` | Encrypt tables and blob files. Needs `Kdouja__ManifestFormatVersion=6` and `KDOUJA_WAL_KEY_FILE` (or `KDOUJA_WAL_KEY`). |
| `Kdouja__AllowWalKeyInDataDirectory` | `false` | Accept the generated WAL key inside the data directory with encryption at rest (only on an encrypted volume). |
| `KDOUJA_MEMTABLE_FLUSH_MB` | `64` | MemTable size that triggers a flush, in MiB (1 to 1024). |
| `KDOUJA_MAX_L0_FILES` | `4` | Level-0 tables before compaction starts. |
| `KDOUJA_ENABLE_DIRECT_IO` | `true` | Direct I/O on the page store. |
| `KDOUJA_PAGE_SIZE_BYTES` | `4096` | Page size of the page store. |
| `KDOUJA_ENABLE_WAL_FSYNC` | `true` | `fsync` on every WAL commit. |
| `KDOUJA_VOLUME_ROOTS` | *(none)* | Directories new page-store volumes may be added under (`:`-separated). Unset: adding volumes is refused. |
| `KDOUJA_BACKUP_ROOT` | *(none)* | Directory backups requested over the API are written under. |
| `KDOUJA_INGEST_ROOT` | *(none)* | Directory the daemon may read ingest files from (`kdouja ingest --server`). Unset: only uploaded files are ingested. |
| `KDOUJA_EXPORT_ROOT` | *(none)* | Directory the daemon may write exports into (`POST /api/v1/export`). Unset: exports only stream to the caller. |
| `KDOUJA_TOKEN` | *(none)* | Session token for the CLI in scripts (the same value as `KDOUJA_API_KEY`). |
| `KDOUJA_REPLICATION_NODE_ID`, `KDOUJA_REPLICATION_NODES`, `KDOUJA_REPLICATION_INITIAL_ROLE`, `KDOUJA_REPLICATION_REQUIRED_ACKS`, `KDOUJA_REPLICATION_API_KEY` | *(none)* | **Preview**: replication group settings (this node's id, every node as `id=https-address`, `leader` or `follower`, acknowledgements, the key nodes present to each other). |

---

## 5. Docker Compose (`v1.5.3`)

The repository root has `docker-compose.yml`. Set `KDOUJA_API_KEY` (and `KDOUJA_HOST_DATA_DIR`) in `.env` or the shell, then:

```bash
docker compose up -d
docker compose ps
docker compose logs -f kdouja
```

---

## 6. Upgrading the Container

1. `docker exec -e KDOUJA_TOKEN -e KDOUJA_API_KEY kdouja-server kdouja backups create --repo pre-1.5.3` (with `KDOUJA_BACKUP_ROOT` set), or snapshot the volume.
2. `docker pull aarkam/aarkam.kdouja:v1.5.3`, then recreate the container with the same volumes and variables.
3. If you used `Kdouja__EncryptFilesAtRest=true` with the key inside the data volume, mount the key from a secret volume (`KDOUJA_WAL_KEY_FILE`) or set `Kdouja__AllowWalKeyInDataDirectory=true`; otherwise the daemon stops at start (since `1.5.2`) with a message saying so and exit code 78 (`docker inspect -f '{{.State.ExitCode}}' kdouja-server`).
