# Aarkam Kdouja Release Notes (Version kdouja-v1.1.0)

| Release Metadata | Specification |
| :--- | :--- |
| **Release Version** | `kdouja-v1.1.0 (Correctness & Security Release)` |
| **Release Date** | 2026-12-12 |
| **Product Line** | Aarkam Sovereign Data Fabric & Storage Engine Substrate |
| **Classification** | Official Engineering Release Notes |
| **Default Ports** | HTTP **`7777`** / HTTPS & gRPC **`57777`** *(loopback default; `0.0.0.0` with an API key)* |
| **Target Distribution** | Linux x64, Windows x64, Docker, NuGet |
| **Verification Baseline** | Unit 720/720 on .NET 8.0 and .NET 10.0 · Integration 18 passed, 3 skipped per framework · real-daemon end-to-end test passed · 5 Release builds with warnings as errors |
| **Official Repository** | `https://github.com/aarkamio/Aarkam.Kdouja` |
| **Official Docker Image** | `https://hub.docker.com/r/aarkam/aarkam.kdouja:v1.1.0` |

---

## 1. What's New in `kdouja-v1.1.0`

A correctness and security release. It fixes data-loss, visibility and isolation bugs found in the December 2026 review, two MemTable crashes, and the daemon's main security gaps. Stores written by 1.0.x open without conversion. **Read the behaviour changes and upgrade notes (sections 2 and 4) before rolling it out.**

### Storage engine
- **Consistent reads:** snapshots pin a read version (MemTables and SSTables), and readers see a sequence only after every lower one is applied.
- **No lost writes:** WAL purge keeps every segment a live MemTable still needs; `FlushAsync` waits for every accepted append; `WriteBatch` is atomic in the WAL (recovery applies a batch fully or not at all); WAL rotation never closes a writer with appends in flight.
- **Transactions** are snapshot-isolated; write-write conflicts abort the commit.
- **Compaction:** tombstones are dropped only when no deeper level can hold the key; L1+ outputs never overlap; disk headroom is reserved before writing and a failed compaction keeps its inputs; L0 compaction takes at most 8 files per run (`MaxL0CompactionInputFiles`).
- **Recovery:** manifest records are validated, a torn tail is truncated and a damaged manifest falls back to its backup; the open fails if a listed SSTable is missing or has the wrong size; unknown WAL record types and malformed keys raise `DataCorruptionException`.
- **MemTable fixes:**
  - A crash under write load (`ArgumentOutOfRangeException`) when a node ended exactly on a 4 MB arena block is fixed.
  - Values larger than about 4 MB used to fail and leave the MemTable unusable until restart. Values above 256 KB are now kept outside the arena, so every value up to **512 MB** works through put, get, flush, compaction, scan and recovery.
  - The MemTable flush threshold is capped at 1 GB.
- **Faster lookups:** binary search on sorted L1+ levels.

### Daemon (`kdoujad`) and security
- **HTTPS or loopback:** with an API key configured, `/` and `/api/*` are served only over HTTPS or on loopback / IPC (`/healthz` stays open).
- **Scoped API keys** (`read`, `write`, `admin`, `license`) from `KDOUJA_API_KEYS_FILE`, stored as SHA-256 hashes and checked in constant time. Every gRPC method and HTTP route has a required scope. The single `KDOUJA_API_KEY` still works and has every scope.
- **`AddVolume`** requires `admin` and a path under `KDOUJA_VOLUME_ROOTS` (absolute, no `..`, links resolved inside the roots). Volume changes are logged with the caller's key id.
- **WAL key:** `KDOUJA_WAL_KEY_FILE` keeps the key outside the data directory. Pre-1.0.7 path-derived and unsalted-passphrase keys are rotated at start-up; the rotation is crash-safe.
- **Handover / cutover:** writes are held, the MemTable flushed, the WAL rolled and purged, and a checkpoint written. An incomplete handover is now an error (`HANDOVER_INCOMPLETE`, gRPC `FailedPrecondition`, HTTP 409).
- **New RPC `AdminService.GetVolumes`** (`admin` scope): page-store volumes with capacity and pressure.

---

## 2. Behaviour Changes

- **Keys longer than 32,754 bytes are rejected** (`ArgumentException`). Before, keys up to about 64 KB were accepted and could corrupt SSTable key fields.
- **Values up to 512 MB** are supported; larger values are refused before they reach the WAL. For larger objects, use the `StoreChunk` / `RetrieveChunk` RPCs.
- **`KDOUJA_MEMTABLE_FLUSH_MB` must be 1–1024.** Any other value (including a non-number) stops start-up. `Kdouja:MemTableFlushThresholdBytes` must be 1 byte–1 GB.
- With an API key set, **remote plain-HTTP calls get `403`** unless `KDOUJA_ALLOW_INSECURE_HTTP=true`. A key without the needed scope gets `403` (HTTP) / `PermissionDenied` (gRPC).
- **`AddVolume` fails** until `KDOUJA_VOLUME_ROOTS` is set.
- A handover that cannot purge the WAL **now fails** instead of reporting success.
- An engine **refuses to open** when the manifest has no usable copy or a listed SSTable is missing or has the wrong size.
- Malformed internal keys and damaged SSTable blocks raise `DataCorruptionException`.
- A legacy WAL key is replaced on the first start (a `.kdouja_wal.key` or `.kdouja_wal.salt` file appears). **1.0.6 and older cannot open the store afterwards.**
- `docker-compose.yml` publishes port `7777` on `127.0.0.1` only.

### New configuration

| Variable | Config key | Default | Meaning |
| :-- | :-- | :-- | :-- |
| `KDOUJA_API_KEYS_FILE` | `Kdouja:ApiKeysFile` | — | JSON file of hashed, scoped API keys. |
| `KDOUJA_ALLOW_INSECURE_HTTP` | `Kdouja:AllowInsecureHttp` | `false` | Allow keyed API calls over remote plain HTTP. |
| `KDOUJA_VOLUME_ROOTS` | `Kdouja:VolumeRoots` | — | Directories `AddVolume` may use (path-separator list). |
| `KDOUJA_WAL_KEY_FILE` | `Kdouja:WalKeyFile` | — | File holding the WAL key or passphrase (must match `KDOUJA_WAL_KEY` if both are set). |
| `KDOUJA_WAL_KEY_ROTATE_LEGACY` | — | `true` | Rotate pre-1.0.7 WAL keys at start-up. |
| — | `EngineOptions.MaxL0CompactionInputFiles` | `8` | L0 files per compaction. |
| — | `EngineOptions.CompactionDiskHeadroomFactor` | `1.1` | Free space reserved per input byte before compacting. |

---

## 3. NuGet Packages (`v1.1.0` — Repository: `https://github.com/aarkamio/Aarkam.Kdouja`)

### Primitives, Core Engine & CLI Packages
- `Aarkam.Kdouja.Primitives.1.0.7.nupkg` *(unchanged)*
- `Aarkam.Kdouja.Abstractions.1.1.0.nupkg`
- `Aarkam.Kdouja.Engine.1.1.0.nupkg`
- `Aarkam.Kdouja.Client.1.1.0.nupkg`
- `Aarkam.Kdouja.Cli.1.1.0.nupkg`

### Unified .NET SDK Packages
- The SDK packages (`Aarkam.Kdouja.SDK`, `.Embedded`, `.Remote`, `.AspNetCore`) stay at `1.0.9` in this release. `Aarkam.Kdouja.SDK.Embedded 1.0.9` bundles Engine 1.0.9, so it does not include the fixes above; use `Aarkam.Kdouja.Engine 1.1.0` directly for embedded use until an SDK release on Engine 1.1.0.

---

## 4. Upgrade Notes for Operators

1. Back up the data directory (`kdouja backup`) and stop the 1.0.x daemon cleanly (or run `kdouja prepare-cutover`).
2. If you use an API key, either serve clients over HTTPS (port 57777) or keep them on loopback; otherwise set `KDOUJA_ALLOW_INSECURE_HTTP=true` until they move. Consider replacing the single key with a `KDOUJA_API_KEYS_FILE` and per-client scopes.
3. Set `KDOUJA_VOLUME_ROOTS` before using `AddVolume`.
4. Check `KDOUJA_MEMTABLE_FLUSH_MB` (1–1024) and `Kdouja:MemTableFlushThresholdBytes` (at most 1 GB).
5. **Start pre-1.0.7 stores in place first** (do not move them before the first 1.1.0 start): the old key is derived from the path and is rotated on that start. Set `KDOUJA_WAL_KEY_ROTATE_LEGACY=false` to postpone rotation.
6. Rolling back to 1.0.8 / 1.0.9 works for stores that were not rotated and whose keys are within 32,754 bytes. **Before starting the old binary, run `kdouja prepare-cutover --legacy-manifest-paths --dir <store>` with 1.1.0.** Starting the old binary first makes it delete the SSTables 1.1.0 wrote, and 1.1.0 then refuses to open the store. 1.1.1 removes this trap.
7. Docker: the compose file now binds `127.0.0.1:7777`; publish another address explicitly if clients connect from other hosts.

---

## 5. Binary & Container Distribution (`V-1.1.0`)
- **Windows x64 Release:** `kdouja-v1.1.0-win-x64.zip` + `install-kdouja.ps1`
- **Linux x64 Release:** `kdouja-v1.1.0-linux-x64.zip` + `install-kdouja.sh`
- **Docker Hub Image:** `docker pull aarkam/aarkam.kdouja:v1.1.0`
- **Integrity Manifest:** `SHA256SUMS.txt`
