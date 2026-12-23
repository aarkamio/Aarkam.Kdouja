# Aarkam Kdouja Release Notes (Version kdouja-v1.3.9)

| Release Metadata | Specification |
| :--- | :--- |
| **Release Version** | `kdouja-v1.3.9 (Unified Values, Multi-Drive PageStore & Sovereign Licensing 1.0.1)` |
| **Release Date** | 2026-12-23 |
| **Product Line** | Aarkam Sovereign Data Fabric & Storage Engine Substrate |
| **Classification** | Official Engineering Release Notes |
| **Default Ports** | HTTP **`7777`** / HTTPS & gRPC **`57777`** *(loopback default; `0.0.0.0` with an API key)* |
| **Target Distribution** | Linux x64, Windows x64, Docker, NuGet |
| **Licensing & Identity** | `Aarkam.Fingerprint 1.0.1` (SMBIOS/DMI firmware anchor + `SiliconHardwareHash`) & `Aarkam.License.Validator 1.0.1` (hardware transfer modes + machine-wide anchor) |
| **Official Repository** | `https://github.com/aarkamio/Aarkam.Kdouja` |
| **Official Docker Image** | `https://hub.docker.com/r/aarkam/aarkam.kdouja:v1.3.9` |

---

## 1. What's New Since `kdouja-v1.1.0` (`v1.1.1` → `v1.3.9`)

### Unified Values & Data Models (`v1.3.2` – `v1.3.9`)
- **Time Series (`v1.3.9`)**: Gorilla micro-blocks (default 1,024 points/block) with 48-byte rollup headers (`count`, `min`, `max`, `sum`, `first`, `last`) so whole-block aggregates answer without decompression. Includes `TimeSeriesService` gRPC (`Append`, `Seal`, `Range`, `Aggregate`, `Info`), `KdoujaClient.TimeSeries*`, and `kdouja ts` CLI.
- **Composite Collections (`v1.3.8`)**: Atomic **Hash**, **Sorted Set (ZSet)**, and **List** collections backed by LSM keys (opt-in Store Format 2), `CollectionService` gRPC (17 RPCs), `kdouja hash | zset | list` CLI, and MemTable seek optimization (~100x faster short range scans).
- **Multi-Drive `PageStore` (`v1.3.7`)**: Automatic media/tier ranking (`NVMe → SSD → HDD`), segment striping (`PageStoreStripeWidth`), crash-safe online volume drain (`DrainVolume` / `ResumeVolume` / `RemoveVolume`), `IVolumeProvider` health hook, and `kdouja volumes` CLI.
- **Streams & Consumer Groups (`v1.3.6`)**: Opt-in (`EnableStreams`) encrypted append-only streams under `streams/` with dense offsets, retention bounds, and at-least-once consumer groups (`StreamService` + `kdouja stream`).
- **Watch / CDC Change Feed (`v1.3.5`)**: Opt-in (`EnableChangeFeed`) ordered in-memory + encrypted disk change log (`changes/`) with `KeyValueService.Watch` and gap detection (`CHANGE_FEED_GAP`).
- **Blob Offload (`v1.3.4`)**: Opt-in Store Format 3 (`ManifestFormatVersion = 3`) offloading values >64 KB to reference-counted append-only blob files under `blobs/`, plus batched `PageStore.ReadPagesAsync`.
- **Atomic Counters & CAS (`v1.3.3`)**: Key-striped atomic `IncrementAsync` / `DecrementAsync` and `CompareAndSwapAsync` (engine, gRPC, client).
- **Typed Values (`v1.3.2`)**: Opt-in Store Format 2 (`ManifestFormatVersion = 2`) storing a 1-byte `KdoujaValueType` (`Bytes`, `Utf8`, `Json`, `Int64`, `Float64`, `Protobuf`, `MessagePack`, or custom 128–254) alongside expiry.

### Performance, Operations & Observability (`v1.1.4` – `v1.3.1`)
- **Graceful Drain & Limits (`v1.3.1`)**: SIGTERM / service-stop readiness delay, in-flight call draining, systemd `Type=notify`, Kestrel connection & HTTP/2 stream limits, and default 10,000-record `Scan` paging with continuation trailers.
- **WAL & MemTable Performance (`v1.1.5` – `v1.3.0`)**: Lock-free MemTable reads, WAL group commit with pipelined fsync, streaming single-pass SSTable writer, subcompactions, parallel WAL validation/replay with optional SIMD AES-NI decryption (`WalNativeAesGcm`), memory budgets, and daemon buffer pooling.
- **Streaming Large Values & Online Backups (`v1.2.4` – `v1.2.5`)**: `PutStream` / `GetStream` up to 512 MiB, online full & incremental backups with parallel restore.
- **Observability (`v1.1.4`)**: Readiness/liveness probes, Prometheus `/metrics`, OTLP export, structured JSON logs, and Grafana dashboard (`deploy/grafana/kdouja-overview.json`).

### Sovereign Licensing & Identity (`Aarkam.Fingerprint 1.0.1` + `Aarkam.License.Validator 1.0.1`)
- **Unified Hardware Identity**: Upgraded to `Aarkam.Fingerprint 1.0.1` (SMBIOS/DMI firmware UUID anchoring, `SiliconHardwareHash`, `IsFirmwareAnchored`) and `Aarkam.License.Validator 1.0.1` (hardware transfer modes `SameSiliconOsReinstall`, `VerifiedDeactivation`, `DisasterRecovery`, and transfer anti-rollback).
- **Machine-Wide Trial & Anti-Rollback Anchor**: `.aarkam_trial` and `.aarkam_hwm` are anchored machine-wide (`C:\ProgramData\Aarkam\Kdouja` on Windows, `/var/lib/aarkam/kdouja` on Linux) so creating a fresh `--dir` cannot reset the 30-day evaluation trial or bypass monotonic certificate/transfer tracking.
- **Dedicated CLI gRPC Service**: `kdouja_cli.proto` exposes `silicon_hardware_hash`, `is_firmware_anchored`, `hardware_transfer_generation`, and `transfer_mode` in `kdouja license fingerprint` and `kdouja license inspect`.

---

## 2. NuGet Packages (`v1.3.9`)

### Core Engine, Client & CLI Packages (`Aarkam.Kdouja.SAT`)
- `Aarkam.Kdouja.Primitives.1.0.7.nupkg` *(unchanged)*
- `Aarkam.Kdouja.Abstractions.1.3.9.nupkg`
- `Aarkam.Kdouja.Engine.1.3.9.nupkg` *(depends on `Aarkam.Fingerprint 1.0.1`, `Aarkam.License.Validator 1.0.1`)*
- `Aarkam.Kdouja.Client.1.3.9.nupkg`
- `Aarkam.Kdouja.Cli.1.3.9.nupkg`

### Unified .NET SDK Packages (`Aarkam.Kdouja.SDK 1.1.0`)
- `Aarkam.Kdouja.SDK.1.1.0.nupkg`
- `Aarkam.Kdouja.SDK.Embedded.1.1.0.nupkg` *(bundles `Aarkam.Kdouja.Abstractions 1.3.9` + `Aarkam.Kdouja.Engine 1.3.9` + `Aarkam.Fingerprint 1.0.1` + `Aarkam.License.Validator 1.0.1`)*
- `Aarkam.Kdouja.SDK.Remote.1.1.0.nupkg` *(synced with `1.3.9` `kdouja.proto`)*
- `Aarkam.Kdouja.SDK.AspNetCore.1.1.0.nupkg`

---

## 3. Compatibility & Upgrade Notes

1. **In-Place Upgrades (`v1.0.x` / `v1.1.0` → `v1.3.9`)**: Existing stores open directly without mandatory conversion. Store Format 2 (typed values, collections, time series) and Store Format 3 (blob offload) are strictly **opt-in** via `ManifestFormatVersion`.
2. **Rollback**: Stores kept in Format 0 or 1 remain backward-compatible. Stores migrated to Format 2 or 3 are safely refused without modification by pre-1.3.2 / pre-1.3.4 binaries.
3. **Docker Containers**: Mount `/var/lib/aarkam/kdouja` alongside `/var/lib/kdouja` if you want the machine-wide license/trial anchor persisted across container recreations.
4. **gRPC `Scan` Paging**: Unbounded `Scan` calls now default to 10,000 records per call (`Kdouja:Scan:DefaultLimit`; set `0` to restore unbounded scans). `KdoujaClient.ScanAsync` automatically follows continuation trailers.

---

## 4. Binary & Container Distribution (`V-1.3.9`)
- **Windows x64 Release:** `kdouja-v1.3.9-win-x64.zip` + `install-kdouja.ps1`
- **Linux x64 Release:** `kdouja-v1.3.9-linux-x64.zip` + `install-kdouja.sh`
- **Docker Hub Image:** `docker pull aarkam/aarkam.kdouja:v1.3.9`
- **Integrity Manifest:** `SHA256SUMS.txt`
