# Aarkam Kdouja Release Notes (Version kdouja-v1.5.3)

| Release Metadata | Specification |
| :--- | :--- |
| **Release Version** | `kdouja-v1.5.3` (Vectors, Streams, Time Series, Bulk Data, Encryption at Rest, Replication Preview) |
| **Release Date** | 2026-12-27 |
| **Product Line** | Aarkam Sovereign Data Fabric & Storage Engine Substrate |
| **Classification** | Official Engineering Release Notes |
| **Default Ports** | HTTP **`7777`** / HTTPS & gRPC **`57777`** *(loopback by default; `0.0.0.0` only with an API key)* |
| **Target Distribution** | Linux x64, Windows x64, Docker, NuGet |
| **Runtimes** | Self-contained .NET 10 binaries (no .NET install needed); NuGet packages for .NET 8 (LTS) and .NET 10 |
| **Official Repository** | `https://github.com/aarkamio/Aarkam.Kdouja` |
| **Official Docker Image** | `aarkam/aarkam.kdouja:v1.5.3` |

---

## 1. Highlights

Kdouja `1.5.3` turns the key-value engine of `1.1.0` into a multi-model store, while keeping one process, one data folder and one backup:

- **Data models** in one engine: typed values, counters and compare-and-swap, hashes, sorted sets, lists, append-only streams with consumer groups, compressed time series with queries, and **vector search** (quantized, exact and graph-based).
- **Bulk data**: sorted files ingested straight into the tree (no write path), and parallel export to NDJSON or Parquet.
- **Encryption at rest** for tables and large values, in addition to the WAL, change log and streams that were already encrypted.
- **Replication, shards and erasure coding** as a **preview** for evaluation (see section 4).
- **A full .NET SDK** (`Aarkam.Kdouja.SDK 1.5.3`) with a typed client for every data model, embedded or remote.

`1.5.3` is a maintenance release on top of `1.5.2`: when the daemon refuses to start (a setting out of range, encryption at rest without its store format or with the key in the data folder), it now prints one line with the reason and exits with code **78**, instead of an unhandled error. The SDK packages now carry the Kdouja version: `Aarkam.Kdouja.SDK 1.5.3`.

Every store written by `1.1.0` opens in `1.5.3` as it is. New on-disk formats are opt-in, and a release that cannot read one refuses the store without changing it (section 5).

---

## 2. What's New Since `kdouja-v1.1.0`, by Area

### 2.1 Data models

- **Typed values (`1.3.2`)**: a value carries its type (bytes, UTF-8 text, JSON, int64, float64, Protobuf, MessagePack or an application-defined type) and its expiry.
- **Counters and compare-and-swap (`1.3.3`)**: atomic `Increment` / `Decrement` on 8-byte counters, and `CompareAndSwap` for create-if-absent, replace-if-equal and delete-if-equal (locks, leases, optimistic updates).
- **Large values (`1.2.4`, `1.3.4`)**: values up to 512 MiB streamed in and out (`PutStream` / `GetStream`); values above 64 KB kept in blob files of their own so that compaction does not rewrite them.
- **Change feed (`1.3.5`)**: every put and delete in sequence order, from any point it still holds, filtered by key prefix, then live (`Watch`). Opt-in: `Kdouja:EnableChangeFeed`.
- **Streams (`1.3.6`)**: append-only, encrypted streams with dense offsets, size and age retention, and consumer groups with acknowledgement, claim of stalled work and pending lists (at-least-once delivery). Opt-in: `Kdouja:EnableStreams`.
- **Collections (`1.3.8`)**: hashes, sorted sets and lists, each stored under one key and changed atomically.
- **Time series (`1.3.9`, `1.4.1`)**: points stored in compressed blocks whose headers hold count, min, max, sum, first and last, so aggregates over whole blocks need no decoding. Queries over one series, or every series of a metric whose tags match, bucketed by a step (downsampling) with count, sum, min, max, average, first and last. On the test machine (section 7), a daily aggregate over 90 days of a series with a point every 10 seconds (777,600 points) took 62-66 ms.
- **Vector search (`1.4.4` - `1.4.7`)**:
  - Collections of vectors with cosine, dot-product or Euclidean distance; each upsert or delete is atomic.
  - Search by product-quantization or binary codes scanned with SIMD on every core, then re-ranked by exact distance; exact search; and a disk-resident **graph index** (Vamana / DiskANN style) whose nodes live in the page store, for collections larger than memory.
  - Filters during the search: an id prefix, a metadata predicate, or an **ACL read as of the search's snapshot**, so a search returns only what the caller may see.
  - A document, its ACL and its vector can be written in **one batch**: they are seen together or not at all, after a crash too.
  - On the test machine, 10 million vectors of 128 components loaded at 53,000-56,000 vectors/s, and a search for the 10 nearest found 98.7% of the true 10 in 31-37 ms on average.

### 2.2 Bulk data and data lifecycle

- **Bulk ingest (`1.4.2`)**: sorted NDJSON, CSV or Parquet (`1.4.3`) files built into tables by parallel builders and installed in one step, without the WAL, the MemTable or compaction. On the test machine, 5 million records took 3.8-4.2 s to ingest, against 77-84 s with ordinary writes.
- **Bulk export (`1.4.3`)**: a key range or the whole store exported from one snapshot to NDJSON or Parquet, in parallel parts, with value types and expiries kept, so an export ingests back unchanged.
- **Time-window compaction (`1.4.0`)**: key ranges named by a prefix are kept in tables per time window, and a window past its retention is dropped by deleting its files. Dropping 600,000 keys took 28-34 ms and wrote nothing, against 8-17 s and 4 MB of tombstones when deleting them one by one.

### 2.3 Storage, performance and operations

- **Multi-drive page store (`1.3.7`)**: volumes ranked by media (NVMe, SSD, HDD), segments striped across them, and a volume drained or removed online (`kdouja volumes`).
- **Write and read path (`1.1.5` - `1.3.0`)**: lock-free MemTable reads, WAL group commit with pipelined fsync, a single-pass SSTable writer, subcompactions, parallel WAL replay with hardware-accelerated decryption, and memory budgets.
- **Backups (`1.2.5`)**: online full and incremental backups and parallel restore; a restore works offline.
- **Operations (`1.1.4`, `1.3.1`)**: readiness and liveness probes, Prometheus `/metrics`, OTLP export, structured JSON logs, a Grafana dashboard, graceful drain on stop (systemd `Type=notify`), connection and stream limits, and `Scan` paging (10,000 records a call by default).

### 2.4 Security

- **Encryption at rest for tables and blob files (`1.5.0`)**: opt-in with `Kdouja:EncryptFilesAtRest` (store format 6). Every table block, filter and index and every blob is sealed with AES-256-GCM under a key of its own file; damage, a wrong key and tampering are each reported as such. A store moves to the format in place: older files stay readable and are rewritten encrypted by compaction. Measured cost on the test machine: random reads at 0.71-0.99 times the speed without it, full scans at 0.79-0.95 times (100-byte values); files grow about 0.4%.
- **Key handling (`1.5.2`)**: further hardening of how the WAL is encrypted (no format change). With encryption at rest on, the daemon now **refuses to start when the WAL key is stored inside the data directory**, since a copy of that folder would then include its key: keep the key on another mount (`KDOUJA_WAL_KEY_FILE`), pass it (`KDOUJA_WAL_KEY`) or use a passphrase. To accept the key in the data folder on purpose (for example on an encrypted volume), set `Kdouja:AllowWalKeyInDataDirectory=true`.
- The WAL, the change log and streams remain encrypted in every configuration.

### 2.5 Clustering (preview)

- **Replication (`1.4.8`)**: a leader and followers fed by the change feed, writes acknowledged once enough followers hold them, and **manual** promotion with fencing so that a former leader cannot acknowledge a write afterwards (`kdouja replication status | promote`).
- **Shards (`1.4.9`)**: keys placed on a fixed set of shards (each a replication group) by rendezvous hashing; the .NET cluster client routes each call to its shard's leader and follows a failover.
- **Erasure-coded page store (`1.4.9`)**: pages kept as stripes of k data and m parity blocks (Reed-Solomon) on k + m volumes, read through the loss of any m volumes and rebuilt online.

### 2.6 Platform

- **Clear start-up refusals (`1.5.3`)**: a start the daemon refuses ends with `kdoujad did not start: <reason>` on the error output (a JSON line with `KDOUJA_LOG_FORMAT=json`) and exit code **78**; a port in use or a folder it may not write ends with exit code 1 and its message. The systemd unit installed by `install-kdouja.sh` does not restart on 78 (`RestartPreventExitStatus=78`), so a wrong setting is reported once instead of retried every few seconds.
- Linux: the daemon and CLI run correctly as an ordinary (non-root) user, including in containers and for service accounts without a prepared home folder (`1.5.1`).

---

## 3. NuGet Packages (`v1.5.3`)

### Engine, client and CLI
- `Aarkam.Kdouja.Primitives.1.0.7.nupkg` *(unchanged)*
- `Aarkam.Kdouja.Abstractions.1.5.3.nupkg`
- `Aarkam.Kdouja.Engine.1.5.3.nupkg`
- `Aarkam.Kdouja.Client.1.5.3.nupkg`
- `Aarkam.Kdouja.Cli.1.5.3.nupkg`

### Unified .NET SDK (`Aarkam.Kdouja.SDK 1.5.3`)
- From this release the SDK packages carry the Kdouja version they bundle or speak to (`1.1.0` was followed by `1.5.3`).
- `Aarkam.Kdouja.SDK.1.5.3.nupkg`: new typed clients `Streams`, `Collections`, `TimeSeries`, `Vectors`, `ChangeFeed`, plus `IncrementAsync`, `CompareAndSwapAsync` and typed values. Backward compatible with code written for `1.1.0`.
- `Aarkam.Kdouja.SDK.Embedded.1.5.3.nupkg`: bundles Engine `1.5.3`.
- `Aarkam.Kdouja.SDK.Remote.1.5.3.nupkg`: the `1.5.3` gRPC contract.
- `Aarkam.Kdouja.SDK.AspNetCore.1.5.3.nupkg`

---

## 4. Supported Configurations

| Configuration | Status in `1.5.3` |
| :--- | :--- |
| **Single server** (one `kdoujad` or one embedded engine), every data model, backups, encryption at rest, bulk ingest and export | **Supported for production** |
| Linux x64 (glibc) and Windows x64, self-contained binaries; Docker (Linux image) | **Supported** |
| .NET 8 and .NET 10 applications through the NuGet packages | **Supported** |
| Replication (leader and followers, manual promotion) | **Preview**: for evaluation and staging |
| Shards (fixed shard map) | **Preview** |
| Erasure-coded page store | **Preview** |

### Not covered by this release
- **Automatic failover**: promotion is a manual step (`kdouja replication promote`).
- **Resharding**: the shard map is fixed by configuration; keys are not rebalanced when it changes.
- **Replication of every data type**: keys, batches, collections, time series and vectors are replicated; streams, the page store and ingested tables are not (followers refuse stream writes, and replicated stores refuse ingest).
- **Backups of every file**: backups hold tables, blob files and plain page-store segments; they do not hold streams, the change log, erasure-coded page segments or vector graph files (graphs are rebuilt after a restore).
- **Encryption at rest of every file**: vector index and graph files and page-store pages are not covered by `EncryptFilesAtRest`. Use volume encryption (BitLocker, LUKS) where those must be encrypted too.
- **Long-duration and multi-machine soak**: the 72-hour soak and validation of clusters across several physical machines are still to be run. Clustering features were validated with several daemons on one host (section 7).

---

## 5. Compatibility & Upgrade Notes

1. **In-place upgrade from `1.1.0` - `1.5.2`**: stores open as they are; nothing is converted. Store formats 2 (typed values, collections, time series, vectors), 3 (blob files), 5 (erasure-coded page store) and 6 (encryption at rest) are opt-in, set with `Kdouja:ManifestFormatVersion` (`EngineOptions.ManifestFormatVersion` when embedded).
2. **Rollback**: a store kept in its old format opens in its old release. A store moved to a newer format is refused, without being changed, by releases before it. `1.5.2` and `1.5.3` change no format: a WAL written by `1.5.2` replays in `1.5.1` and the reverse, and `1.5.3` and `1.5.2` open each other's stores.
3. **Encryption at rest and the WAL key (`1.5.2`)**: a daemon of `1.5.0` or `1.5.1` running with `Kdouja:EncryptFilesAtRest` and the generated key in its data folder **stops at start** after the upgrade, with a message naming the settings. Move the key to another mount and point `KDOUJA_WAL_KEY_FILE` at it, or set `Kdouja:AllowWalKeyInDataDirectory=true`. Daemons without encryption at rest are unaffected.
4. **Exit code of a refused start (`1.5.3`)**: `78`, where earlier releases ended with an unhandled error (exit code 134 on Linux). Service managers and scripts that check the code should treat 78 as "fix the configuration", not as a crash.
5. **Opt-in features**: streams (`Kdouja:EnableStreams`) and the change feed (`Kdouja:EnableChangeFeed`) are off by default.
6. **SDK**: `Aarkam.Kdouja.SDK 1.5.3` works against daemons from `1.3.9`; each typed client needs a daemon that has its service (streams 1.3.6, collections 1.3.8, time series 1.3.9, vectors 1.4.4).

---

## 6. Binary & Container Distribution (`V-1.5.3`)
- **Windows x64:** `kdouja-v1.5.3-win-x64.zip` + `install-kdouja.ps1`
- **Linux x64:** `kdouja-v1.5.3-linux-x64.zip` + `install-kdouja.sh`
- **Docker image:** `aarkam/aarkam.kdouja:v1.5.3` (built from `Dockerfile.release`)
- **Integrity manifest:** `SHA256SUMS.txt`
- **Guides:** `INSTALLATION_GUIDE.md`, `COMMANDS_GUIDE.md`, `DOCKER_README.md`

---

## 7. How This Release Was Tested

| Item | Specification |
| :--- | :--- |
| Processor | Intel Core i7-10510U, 4 cores / 8 threads, AVX2 and AES-NI |
| Memory | 32 GB |
| Storage | 1 TB NVMe SSD (QLC) and 1 TB 2.5" HDD |
| Operating systems | Windows 11 Pro; Ubuntu 26.04 LTS (Linux 6.18) under WSL 2 |
| .NET | 8.0 and 10.0 |

- **Automated tests**: for this release, 1,235 unit tests on .NET 8 and on .NET 10, and the integration suite (real daemons over gRPC and HTTP), on Windows and on Linux.
- **Crash testing**: for this release, 100 cycles of killing the process during writes in each of five modes (plain, bulk ingest, vectors, erasure-coded page store, encryption at rest with blob files), each followed by a check that no acknowledged write was lost.
- **SDK**: 394 tests of `Aarkam.Kdouja.SDK 1.5.3` on .NET 8 and on .NET 10, every typed client against a real engine and over gRPC.
- **Release archives**: the Linux archive unpacked and run as a fresh installation (daemon, CLI, every data model, integrity check, encryption at rest).
- **Rollback**: each format change checked against the real previous release, in both directions where the format allows.
- **Clustering**: a soak of ten daemons on one host, in phases of 30 seconds, showing that shard placement, failover and replacement of a node hold under load. On 4 cores, three shards served 1.50-1.84 times the calls of one; scale-out across machines is still to be measured.
- Figures quoted in these notes were measured on this machine; production servers with faster storage and more cores will differ.
