# Aarkam Kdouja Release Notes (Version kdouja-v1.0.8)

| Release Metadata | Specification |
| :--- | :--- |
| **Release Version** | `kdouja-v1.0.8 (Scalability Mode — Disk-Space Guard, Multi-Volume NVMe-oF Pools & 4Kn Direct I/O)` |
| **Release Date** | December 2026 |
| **Product Line** | Aarkam Sovereign Data Fabric & Storage Engine Substrate |
| **Classification** | Official Engineering Release Notes |
| **Compliance Level** | Saudi NCA ECC-2:2024, FIPS 140-3 Zero-Trust Architecture |
| **Default Ports (Matrix `N=7`)** | HTTP **`7777`** / HTTPS & gRPC **`57777`** *(Loopback default; `0.0.0.0` with `KDOUJA_API_KEY`)* |
| **Target Distribution** | Zero-Egress Air-Gapped Datacenters (Linux x64, Windows Server x64, Docker, NuGet) |
| **Verification Baseline** | Core Integration (200/200) + Gateway Capacity E2E (5/5) + SDK Unit/Contract (358/358 across .NET 8.0 & 10.0) |
| **Official Repository** | `https://github.com/aarkamio/Aarkam.Kdouja` |
| **Official Docker Image** | `https://hub.docker.com/r/aarkam/aarkam.kdouja:v1.0.8` |

---

## 1. What's New in `kdouja-v1.0.8`

**Aarkam Kdouja Version `kdouja-v1.0.8`** closes the single-device capacity ceiling for heavy multi-terabyte workloads with three backward-compatible architectural pillars plus an opt-in **Scalability Mode** across the unified `.NET 8 / .NET 10` SDK suite. All existing `v1.0.7` single-directory databases and callers continue working with zero breaking changes.

### Pillar 1 — 3-Tier Proactive Disk-Space Guard & ENOSPC Resilience
- **Proactive Watermark Admission (`DiskSpaceMonitor` & `IStorageHealthProvider`)**: Caches OS free-space probes (1s interval / 16 MB write delta) across all volumes and enforces three pressure tiers:
  - **Warning (80%)**: Raises `PressureChanged` events and transitions `/healthz` probes to **`Degraded`**.
  - **WriteRejected (90%)**: Rejects new user writes immediately with typed **`StorageExhaustedException`** while preserving reserved headroom (capped at 20 GB on multi-TB drives) so **deletes, MemTable flushes, and compaction continue safely**.
  - **CriticalReadOnly (95%)**: Halts all mutations before OS disk exhaustion can corrupt WAL or Manifest state.
- **OS `ENOSPC` / `EDQUOT` / `ERROR_DISK_FULL` Translation**: `StorageExceptionTranslator` intercepts raw `IOException` disk-full errors across WAL, SSTable, Manifest, and PageStore paths and translates them into typed `StorageExhaustedException` with `BytesAvailable`, `BytesRequired`, `PressureLevel`, and `VolumePath`.
- **Atomic Crash & ENOSPC-Safe Durability**:
  - `Manifest` writes `CURRENT` atomically via `.tmp` + `fsync` + `File.Move`, preventing 0-byte truncation on disk full.
  - `SSTableBuilder` writes to `.sst.tmp` + `fsync` + atomic rename, cleaning up partial files on failure.
  - `KeyValueEngine.FlushAsync` retries frozen `_immutableMemTable` instances cleanly after transient `ENOSPC` failures and cleans up uncommitted SSTables if manifest persistence fails.
  - Fixed MemTable tombstone shadowing in `KeyValueEngine.GetAsync` so deleted keys never resurrect from L0 SSTables prior to flush.
- **End-to-End gRPC & HTTP Capacity Signaling**: `kdoujad` (`LicenseExceptionInterceptor`) and `Kdouja.Gateway` map `StorageExhaustedException` to gRPC **`StatusCode.ResourceExhausted`** with structured trailers (`x-kdouja-bytes-available`, `x-kdouja-bytes-required`, `x-kdouja-pressure`, `x-kdouja-volume`) and HTTP **`507 Insufficient Storage`**.

### Pillar 2 — Multi-Volume `PageStore` (JBOD / NVMe-oF Overflow) & Bounded LRU Handle Cache
- **Split Hot/Cold Directories**: Configure dedicated `WalDirectory` and `SstablesDirectory` on fast local NVMe while spilling 256 MB `PageStore` segments across an ordered pool of mounted volumes (`PageStoreVolumes`).
- **Tiered Spillover & Runtime Hot-Add (`IMultiVolumePageStore`)**:
  - Automatic placement priority: `LocalNvme` → `LocalJbod` → `RemoteNvmeOf` (weighted by available capacity and optional `MaxCapacityBytes` soft caps).
  - Hot-attach newly mounted JBOD or NVMe-oF (RoCEv2 / RDMA / TCP) volumes at runtime via `AddVolume(...)` and drain drives via `SetVolumeReadOnly(volumeId, true)` with zero restart.
  - Preserves 100% compatibility with existing `IPageStore` callers (e.g. `Aarkam.Abodi`).
- **Bounded Reference-Counted Segment LRU Cache (`SegmentHandleCache`)**: Caps open OS segment `SafeFileHandle` descriptors (`MaxOpenSegmentHandles`, default `1024` / `2048` in `HeavyScale`) with atomic ref-counted leases so evicted handles never close mid-flight I/O and multi-terabyte stores never hit `EMFILE`.
- **Streaming Multi-Volume Defragmenter**: Rewrote `PageStoreDefragmenter` as a bounded-memory streaming pass operating seamlessly across all registered volumes.

### Pillar 3 — True OS Direct I/O (`O_DIRECT` / `FILE_FLAG_NO_BUFFERING`) & 4Kn Physical Layout
- **True Page-Cache Bypass (`DirectIoFileOpener`)**: Activates native `FILE_FLAG_NO_BUFFERING` (Windows), `O_DIRECT` (Linux x86_64/ARM64), and `F_NOCACHE` (macOS) with optional 256 MB upfront extent pre-allocation (`PreallocateSegments`) and graceful fallback to `FileOptions.WriteThrough` on unsupported filesystems (e.g. `tmpfs`), or fail-fast with `StrictDirectIO = true`.
- **Unmanaged Sector-Aligned Buffer Pool (`AlignedBufferPool`)**: Pools 4 KB-aligned native slabs via `NativeMemory.AlignedAlloc` wrapped in a `SafeHandle` (`NativeAlignedHandle`) with `CryptographicOperations.ZeroMemory` scrubbing for encrypted pages.
- **4Kn-Ready Encrypted Alignment (`PageAlignmentMode`)**:
  - `Legacy512` *(default)*: 4,608 B encrypted physical pages preserving 100% binary compatibility with existing `v1.0.x` databases.
  - `Aligned4K` *(opt-in / `HeavyScale` default)*: 8,192 B encrypted physical pages matching native 4Kn NVMe and NVMe-oF sector boundaries (unencrypted 4 KB pages remain exact 4,096 B in both modes).

### Unified .NET SDK `v1.0.8` — Optional Scalability Mode
- **Progressive-Disclosure `.WithScalability(...)` API**: Enable `KdoujaScalabilityProfile.Standard` or `HeavyScale` fluently on `KdoujaSdkBuilder` or via Native AOT-safe `appsettings.json` binding under `Kdouja:Embedded:Scalability` (including `Volumes` arrays).
- **DI Volume Management (`IKdoujaVolumeManager`)**: Inject `IKdoujaVolumeManager` in Embedded applications to hot-add overflow volumes, drain volumes, inspect capacities, and subscribe to `PressureChanged` (sharing the exact singleton engine even under `.WithTelemetry()`).
- **Unified `KdoujaStorageExhaustedException`**: Normalized across **both** `Aarkam.Kdouja.SDK.Embedded` and `Aarkam.Kdouja.SDK.Remote` (parsing gRPC `ResourceExhausted` trailers).
- **Capacity-Aware `/healthz` (`Aarkam.Kdouja.SDK.AspNetCore`)**: Exposes `disk_pressure`, `volume_count`, `open_segment_handles`, `direct_io_active`, and per-volume free bytes — returning `Degraded` on `Warning` and `Unhealthy` on `WriteRejected` / `CriticalReadOnly`.

---

## 2. NuGet Packages (`v1.0.8` — Repository: `https://github.com/aarkamio/Aarkam.Kdouja`)

### Primitives, Core Engine & CLI Packages
- `Aarkam.Kdouja.Primitives.1.0.7.nupkg` *(unchanged)*
- `Aarkam.Kdouja.Abstractions.1.0.8.nupkg`
- `Aarkam.Kdouja.Engine.1.0.8.nupkg`
- `Aarkam.Kdouja.Client.1.0.8.nupkg`
- `Aarkam.Kdouja.Cli.1.0.8.nupkg`

### Unified .NET SDK Packages
- `Aarkam.Kdouja.SDK.1.0.8.nupkg`
- `Aarkam.Kdouja.SDK.Embedded.1.0.8.nupkg` *(self-contained — bundles Abstractions 1.0.8, Engine 1.0.8 & Primitives 1.0.7)*
- `Aarkam.Kdouja.SDK.Remote.1.0.8.nupkg`
- `Aarkam.Kdouja.SDK.AspNetCore.1.0.8.nupkg`

---

## 3. Binary & Container Distribution (`V-1.0.8`)
- **Windows x64 Release:** `kdouja-v1.0.8-win-x64.zip` + `install-kdouja.ps1`
- **Linux x64 Release:** `kdouja-v1.0.8-linux-x64.zip` + `install-kdouja.sh`
- **Docker Hub Image:** `docker pull aarkam/aarkam.kdouja:v1.0.8`
- **Integrity Manifest:** `SHA256SUMS.txt`
