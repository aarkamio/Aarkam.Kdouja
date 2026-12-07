# Aarkam Kdouja Release Notes (Version kdouja-v1.0.9)

| Release Metadata | Specification |
| :--- | :--- |
| **Release Version** | `kdouja-v1.0.9 (Unified Cross-Product Licensing, Remote License API & Heavy-Scale Resilience)` |
| **Release Date** | December 2026 |
| **Product Line** | Aarkam Sovereign Data Fabric & Storage Engine Substrate |
| **Classification** | Official Engineering Release Notes |
| **Compliance Level** | Saudi NCA ECC-2:2024, FIPS 140-3 Zero-Trust Architecture |
| **Default Ports (Matrix `N=7`)** | HTTP **`7777`** / HTTPS & gRPC **`57777`** *(Loopback default; `0.0.0.0` with `KDOUJA_API_KEY`)* |
| **Target Distribution** | Zero-Egress Air-Gapped Datacenters (Linux x64, Windows Server x64, Docker, NuGet) |
| **Verification Baseline** | Core Integration (200/200) + Gateway Capacity E2E (5/5) + SAT Licensing Security (44/45) + SDK Unit/Contract (358/358 across .NET 8.0 & 10.0) |
| **Official Repository** | `https://github.com/aarkamio/Aarkam.Kdouja` |
| **Official Docker Image** | `https://hub.docker.com/r/aarkam/aarkam.kdouja:v1.0.9` |

---

## 1. What's New in `kdouja-v1.0.9`

**Aarkam Kdouja Version `kdouja-v1.0.9`** extends sovereign cross-product licensing compatibility across the Aarkam SAT / SCT / Rokka deployment ecosystem and exposes authenticated HTTP license-management endpoints on `kdoujad` for zero-restart remote bundle activation, while carrying forward all `v1.0.8` Heavy-Scale / Multi-Volume NVMe-oF / 4Kn Direct I/O capabilities with 100% backward compatibility.

### Unified Cross-Product License Scopes (`SovereignLicenseVerifier`)
- **Expanded Authorized Product Scopes**: `SovereignLicenseVerifier` now accepts **`Rokka`**, **`Rokka.SAT`**, and **`Aarkam.SCT`** activation bundles directly on Kdouja nodes alongside `Kdouja`, `Aarkam.SAT`, `Aarkam`, `Aarkam.IO`, and `All`.
- **Single-Bundle Sovereign Activation**: Nodes running Rokka SAT or Aarkam SCT stacks sharing the unified Aarkam V2 Node Fingerprint (`ARK-{15B36}-{HEX8}-{HEX8}-{HEX8}`) can activate their underlying Kdouja engine and daemon using the same signed `.arkbundle` / `.arklic` without needing a separate Kdouja-only license file, while unrecognized third-party single-product bundles remain strictly rejected.

### Authenticated HTTP License Management API (`kdoujad`)
- **`GET /api/v1/license/status`**: Returns structured live license evaluation metadata for the daemon's `BaseDirectory` (`status`, `tierName`, `planDescription`, `licenseKey`, `isFreeTrial`, `isWriteAllowed`, `daysRemaining`, `expiresAtUtc`, `nodeFingerprint`).
- **`POST /api/v1/license/apply`**: Accepts `{ "bundleContent": "..." }` (an Aarkam-signed `.arkbundle` or `.arklic` PEM/JSON payload), cryptographically verifies the signature and node binding, seals `kdouja.license` + `HMAC-V3` `.kdouja_audit`, and returns updated activation status without restarting `kdoujad`.
- **Zero-Trust Protection**: Both endpoints sit behind `kdoujad`'s constant-time `KDOUJA_API_KEY` middleware (`x-api-key`, `x-rokka-node-key`, or `Authorization: Bearer`) and loopback-by-default binding policy.

### Heavy-Scale & Multi-Volume Resilience (Carried Forward from `v1.0.8`)
- **3-Tier Proactive Disk-Space Guard & ENOSPC Resilience**: `DiskSpaceMonitor` (`Warning` 80%, `WriteRejected` 90%, `CriticalReadOnly` 95%, capped headroom 20 GB) rejects new user writes with typed `StorageExhaustedException` (gRPC `StatusCode.ResourceExhausted` + `x-kdouja-*` trailers, HTTP `507 Insufficient Storage`) while preserving reserved headroom for deletes, MemTable flushes, and compaction; `StorageExceptionTranslator` maps raw OS `ENOSPC` / `EDQUOT` / `ERROR_DISK_FULL` errors cleanly and `Manifest` / `SSTableBuilder` enforce atomic `.tmp` + `fsync` + rename durability.
- **Multi-Volume `PageStore` (`IMultiVolumePageStore`) & Bounded LRU Handle Cache**: Split hot `WalDirectory` / `SstablesDirectory` on local NVMe while spilling 256 MB `.aarkam` PageStore segments across tiered `LocalNvme` → `LocalJbod` → `RemoteNvmeOf` pools with zero-restart `AddVolume(...)` / `SetVolumeReadOnly(...)` and a reference-counted `SegmentHandleCache` (`MaxOpenSegmentHandles`).
- **True OS Direct I/O (`O_DIRECT` / `FILE_FLAG_NO_BUFFERING`) & 4Kn Alignment**: Unmanaged `NativeMemory.AlignedAlloc` buffer pools with `CryptographicOperations.ZeroMemory` scrubbing, optional 256 MB upfront extent pre-allocation (`PreallocateSegments`), graceful `WriteThrough` fallback (`StrictDirectIO = false`), and opt-in `PageAlignmentMode.Aligned4K` (8,192 B encrypted physical pages for 4Kn NVMe / NVMe-oF namespaces; `Legacy512` remains the default for 100% compatibility).
- **Unified .NET SDK `v1.0.9` — Optional Scalability Mode**: Progressive-disclosure `.WithScalability(KdoujaScalabilityProfile.Standard | HeavyScale)`, Native AOT-safe `appsettings.json` binding under `Kdouja:Embedded:Scalability`, DI `IKdoujaVolumeManager`, unified `KdoujaStorageExhaustedException` across Embedded & Remote, and disk-pressure-aware `/healthz` probes (`Aarkam.Kdouja.SDK.AspNetCore`).

---

## 2. NuGet Packages (`v1.0.9` — Repository: `https://github.com/aarkamio/Aarkam.Kdouja`)

### Primitives, Core Engine & CLI Packages
- `Aarkam.Kdouja.Primitives.1.0.7.nupkg` *(unchanged)*
- `Aarkam.Kdouja.Abstractions.1.0.9.nupkg`
- `Aarkam.Kdouja.Engine.1.0.9.nupkg`
- `Aarkam.Kdouja.Client.1.0.9.nupkg`
- `Aarkam.Kdouja.Cli.1.0.9.nupkg`

### Unified .NET SDK Packages
- `Aarkam.Kdouja.SDK.1.0.9.nupkg`
- `Aarkam.Kdouja.SDK.Embedded.1.0.9.nupkg` *(self-contained — bundles Abstractions 1.0.9, Engine 1.0.9 & Primitives 1.0.7)*
- `Aarkam.Kdouja.SDK.Remote.1.0.9.nupkg`
- `Aarkam.Kdouja.SDK.AspNetCore.1.0.9.nupkg`

---

## 3. Binary & Container Distribution (`V-1.0.9`)
- **Windows x64 Release:** `kdouja-v1.0.9-win-x64.zip` + `install-kdouja.ps1`
- **Linux x64 Release:** `kdouja-v1.0.9-linux-x64.zip` + `install-kdouja.sh`
- **Docker Hub Image:** `docker pull aarkam/aarkam.kdouja:v1.0.9`
- **Integrity Manifest:** `SHA256SUMS.txt`
