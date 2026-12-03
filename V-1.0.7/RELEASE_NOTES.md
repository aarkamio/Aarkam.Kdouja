# Aarkam Kdouja Release Notes (Version kdouja-v1.0.7)

| Release Metadata | Specification |
| :--- | :--- |
| **Release Version** | `kdouja-v1.0.7 (General Availability — Production Hardening & Exabyte Engine)` |
| **Release Date** | December 2026 |
| **Product Line** | Aarkam Sovereign Data Fabric & Storage Engine Substrate |
| **Classification** | Official Engineering GA Release Notes |
| **Compliance Level** | Saudi NCA ECC-2:2024, FIPS 140-3 Zero-Trust Architecture |
| **Default Ports (Matrix `N=7`)** | HTTP **`7777`** / HTTPS & gRPC **`57777`** *(Loopback default; `0.0.0.0` with `KDOUJA_API_KEY`)* |
| **Target Distribution** | Zero-Egress Air-Gapped Datacenters (Linux x64, Windows Server x64, Docker, NuGet) |
| **Verification Baseline** | 369/369 LSM Primitives + 549/549 SAT Unit Tests + 365/365 SDK Tests Passing (100% across .NET 8.0 & 10.0) |
| **Official Repository** | `https://github.com/aarkamio/Aarkam.Kdouja` |
| **Official Docker Image** | `https://hub.docker.com/r/aarkam/aarkam.kdouja:v1.0.7` |

---

## 1. What's New in `kdouja-v1.0.7`

**Aarkam Kdouja Version `kdouja-v1.0.7`** delivers deep production security remediation, memory-safety fixes, high-throughput LSM/PageStore concurrency engineering, and unified `aarkamio/Aarkam.Kdouja` package metadata across all NuGet packages, binaries, and Docker artifacts.

### Licensing & Anti-Tampering Hardening
- **Per-Cluster Multi-Cluster Quotas Enforced**: `NodeHardwareProfiler.TryMatchLicenseBinding` returns the matched `AuthorizedClusterBinding` so `KdoujaLicenseManager` clamps `MaxCapacityBytes` and `MaxStorageNodes` to the tightest per-cluster and global bounds.
- **Offline CRL Fail-Closed + Linux System Path**: `kdouja.crl` is now scanned in `<DataDir>`, `<CommonAppData>\Aarkam\Kdouja`, and `/etc/aarkam/kdouja/kdouja.crl` (Linux). Any corrupted, truncated, or invalidly signed `kdouja.crl` fails closed instead of being ignored.
- **Complete Re-Audit & Database Artifact Anchors**: Added CLR hook, pre-release clock, and wall-clock freeze guards to `ReauditLicenseInternal`; expanded database artifact scanning to include `wal/*.log`, `manifest/MANIFEST*`, and `manifest/CURRENT`.
- **Fail-Safe Quota Accounting**: Fixed `PageStore.AllocatePages(count)` total pending-byte checks, prevented transient I/O errors from resetting tracked storage to `0`, and tracked per-segment high-water file lengths so in-place page overwrites never falsely inflate storage quotas.
- **CLI License Inspect & Daemon Bridge Error Reporting**: `kdouja license inspect` checks offline CRLs, respects `AllowFloating`, and displays matched `AuthorizedClusters` entries. `DaemonBridgeClient` now parses HTTP `403`/`401`/`400` JSON responses from `kdoujad` and surfaces exact `LICENSE_VIOLATION` / `DAEMON_AUTH_REQUIRED` details and remediation commands.

### Security, Cryptography & CI/CD Hardening
- **Deflate Zip-Bomb OOM Protection (`Aarkam.Kdouja.Primitives 1.0.7`)**: Replaced unbounded `DeflateStream.CopyTo` with strictly bounded reads + overflow probing using `ArrayPool<byte>.Shared`; stripped test `InternalsVisibleTo` from Release builds.
- **CSPRNG WAL Keys + Salted PBKDF2-HMAC-SHA512**: Introduced `WalKeyResolver` across `kdoujad`, `kdouja`, and `Aarkam.Kdouja.SDK.Embedded` — fresh databases automatically provision a 256-bit CSPRNG key in `.kdouja_wal.key` (`0600` POSIX / hidden Windows) and derive passphrases with PBKDF2-HMAC-SHA512 (210,000 iterations + `.kdouja_wal.salt`), while preserving automatic legacy fallback for existing WAL databases.
- **CLI `AuthGuard` Option-Value Bypass Closed**: Hardened `AuthGuard` to inspect the parsed `System.CommandLine` command hierarchy/action (`HelpAction`/`VersionAction`) and skip value-taking global options (`-o`, `-l`, `-t`, `--format`) and post-`--` arguments.
- **Per-Host Random TLS PFX Passwords**: Replaced the hardcoded self-signed PFX password in `TlsCertificateProvider` with per-host CSPRNG passwords and `0700`/`0600` POSIX permissions (preserving legacy upgrade compatibility).
- **Server DoS & Input Validation**: Clamped HTTP `/api/v1/kv/scan` `limit` to `[1, 10_000]`, returned HTTP `400` on invalid Base64 payloads, validated `Guid.TryParse` in `StorageServiceImpl.RetrieveChunk`, and rejected negative scan limits in gRPC `KeyValueServiceImpl.Scan`.
- **Atomic SHA-256 Restore & Memory Hygiene**: `kdouja restore` extracts to temp files with strict manifest size caps + SHA-256 verification before atomic `File.Move` and OS-aware Zip-Slip validation; sensitive key and plaintext buffers are zeroed via `CryptographicOperations.ZeroMemory` and `ArrayPool.Return(..., clearArray: true)`.
- **CI/CD, Docker & Supply Chain**: Eliminated GitHub Actions shell interpolation injection, added `SHA256SUMS.txt` verification and `entrypoint.sh` staging in `docker-publish.yml`, added `KDOUJA_API_KEY` to `docker-compose.yml`, stripped `*.pdb` symbols from release artifacts/containers, and enabled `<NuGetAudit>true</NuGetAudit>` (`high`).

### Concurrency, Memory-Safety & High-Throughput Engine Engineering
- **Ref-Counted 64-Shard `BlockCache` + Lock-Free `SSTableReader`**: Eliminated pooled-buffer use-after-free races under concurrent eviction and removed global reader/cache locks using ref-counted `BlockCacheLease` + 64 lock-striped LRU shards + stateless `RandomAccess.Read`.
- **Fixed `ReaderWriterLockSlim` `await` Deadlock**: Eliminated `await` inside `_rwLock.EnterWriteLock()` in `KeyValueEngine.FilterMemTableAndRollWalAsync`.
- **Streaming `O(N log K)` Compaction, Multi-SSTable Splitting & MVCC Preservation**: Replaced full-level memory materialization with a `PriorityQueue` k-way merge writing split SSTables (64 MB target on user-key boundaries) while preserving versions visible to active snapshots (`SnapshotTracker.GetMinActiveSnapshotSequence()`).
- **Bounded Handle Caches, Pooled AEAD & Non-Blocking Watchdog**: Added ref-counted bounded `PageStore` segment handle LRU (`MaxOpenSegmentHandles = 2048`), pooled `AesGcm`/`ChaCha20Poly1305` cipher instances with rented buffers, and non-blocking background 60s license/storage watchdog refreshes.
- **WAL & MemTable Hot-Path Tuning**: Plumbed `EngineOptions.MemTableFlushThresholdBytes` into `MemTable` and `EngineOptions.EnableWalFsync` into `WriteAheadLog`/`WALWriter`, removed redundant double-fsyncs, batched `WriteBatchAsync` into a single group commit, and added monotonic sequence suffixes to WAL segment filenames to eliminate same-millisecond collisions.

---

## 2. NuGet Packages (`v1.0.7` — Repository: `https://github.com/aarkamio/Aarkam.Kdouja`)

### Primitives, Core Engine & CLI Packages
- `Aarkam.Kdouja.Primitives.1.0.7.nupkg`
- `Aarkam.Kdouja.Abstractions.1.0.7.nupkg`
- `Aarkam.Kdouja.Engine.1.0.7.nupkg`
- `Aarkam.Kdouja.Client.1.0.7.nupkg`
- `Aarkam.Kdouja.Cli.1.0.7.nupkg`

### Unified .NET SDK Packages
- `Aarkam.Kdouja.SDK.1.0.7.nupkg`
- `Aarkam.Kdouja.SDK.Embedded.1.0.7.nupkg` *(self-contained — bundles Abstractions, Engine & Primitives 1.0.7)*
- `Aarkam.Kdouja.SDK.Remote.1.0.7.nupkg`
- `Aarkam.Kdouja.SDK.AspNetCore.1.0.7.nupkg`

---

## 3. Binary & Container Distribution (`V-1.0.7`)
- **Windows x64 Release:** `kdouja-v1.0.7-win-x64.zip` + `install-kdouja.ps1`
- **Linux x64 Release:** `kdouja-v1.0.7-linux-x64.zip` + `install-kdouja.sh`
- **Docker Hub Image:** `docker pull aarkam/aarkam.kdouja:v1.0.7`
- **Integrity Manifest:** `SHA256SUMS.txt`
