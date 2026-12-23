# Aarkam.Kdouja (Storage Engine v1.3.9)

> **⚠️ BETA RELEASE (`v1.3.9-beta`) — INCLUDES 30-DAY FREE EVALUATION TRIAL**
>
> **Aarkam.Kdouja** is currently in **Public Beta (`v1.3.9`)**. Fresh installations automatically include a **30-day, machine-wide Community Evaluation Trial** (up to **10 TB** storage, **1 node**, 100% offline with zero phone-home telemetry).
>
> For commercial activation, `.arkbundle` / `.arklic` provisioning, and air-gapped cluster deployment, see the **[Official Aarkam Wiki — Sovereign Licensing & Activation Guide](https://aarkam.io/wiki/installation/sovereign-licensing-arkbundle-vs-arklic)**.

[![Status: Beta](https://img.shields.io/badge/Status-Public%20Beta%20v1.3.9-orange.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Free Trial: 30 Days](https://img.shields.io/badge/Free%20Trial-30%20Days%20%7C%2010%20TB-00A86B.svg?style=for-the-badge)](https://aarkam.io/wiki/installation/sovereign-licensing-arkbundle-vs-arklic)
[![Version](https://img.shields.io/badge/version-kdouja--v1.3.9-blue.svg?style=for-the-badge&logo=semver)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Docker Image](https://img.shields.io/badge/docker-aarkam%2Faarkam.kdouja-2496ED.svg?style=for-the-badge&logo=docker)](https://hub.docker.com/r/aarkam/aarkam.kdouja)
[![GitHub Repo](https://img.shields.io/badge/github-aarkamio%2FAarkam.Kdouja-181717.svg?style=for-the-badge&logo=github)](https://github.com/aarkamio/Aarkam.Kdouja)
[![.NET Multi-Target](https://img.shields.io/badge/.NET-8.0%20(LTS)%20%7C%2010.0-512BD4.svg?style=for-the-badge&logo=dotnet)](https://dotnet.microsoft.com/)
[![Engine Layer](https://img.shields.io/badge/Layer-Standalone%20LSM%20%26%20Direct%20I%2FO-blue.svg?style=for-the-badge)]()
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Linux%20%7C%20macOS-teal.svg?style=for-the-badge&logo=linux)]()
[![Durability](https://img.shields.io/badge/Durability-Hardware%20Fsync%20%26%20AES--256-success.svg?style=for-the-badge)]()
[![Security](https://img.shields.io/badge/Licensing-RSA--4096%20%2B%20Aarkam.Fingerprint%201.0.1-darkred.svg?style=for-the-badge)]()

**Aarkam.Kdouja** is an enterprise-grade, high-performance standalone Log-Structured Merge-tree (LSM-tree) and physical Direct I/O block storage engine engineered in C# for modern .NET runtimes (.NET 8.0 LTS and .NET 10.0).

Designed to be consumed both as an **in-process embedded storage engine** (analogous to RocksDB, Pebble, or SQLite) and as an **autonomous daemon** (`kdoujad`) with dedicated administrative tooling (`kdouja`) and a production Docker container (`aarkam/aarkam.kdouja:v1.3.9`).

> **v1.3.9 Documentation:** [Installation & Installer Parameters Guide](./V-1.3.9/INSTALLATION_GUIDE.md) · [Complete CLI Commands Guide](./COMMANDS_GUIDE.md) · [Docker Deployment Guide](./DOCKER_README.md) · [v1.3.9 Release Notes](./V-1.3.9/RELEASE_NOTES.md)

---

## ✨ What's New in `v1.3.9` — Unified Values, Multi-Drive PageStore & Sovereign Licensing 1.0.1

- **Time Series (`v1.3.9`)**: Gorilla micro-blocks (1,024 points/block) with 48-byte rollup headers (`count`, `min`, `max`, `sum`, `first`, `last`) answering whole-block aggregates without decompression, plus `TimeSeriesService` gRPC and `kdouja ts` CLI.
- **Composite Collections (`v1.3.8`)**: Atomic **Hash**, **Sorted Set (ZSet)**, and **List** collections backed by LSM keys (Store Format 2), plus ~100x faster MemTable range-scan seeking.
- **Multi-Drive `PageStore` (`v1.3.7`)**: Media/tier ranking (`NVMe → SSD → HDD`), striping (`PageStoreStripeWidth`), crash-safe online volume drain (`DrainVolume` / `ResumeVolume` / `RemoveVolume`), `IVolumeProvider` health hook, and `kdouja volumes` CLI.
- **Streams & Consumer Groups (`v1.3.6`)**: Encrypted append-only streams (`EnableStreams`), dense offsets, retention bounds, at-least-once consumer groups (`StreamService` + `kdouja stream`).
- **Watch / CDC Change Feed (`v1.3.5`)**: Ordered in-memory + encrypted disk change log (`EnableChangeFeed`, `KeyValueService.Watch`) with gap detection.
- **Blob Offload (`v1.3.4`), Atomic INCR/DECR/CAS (`v1.3.3`), Typed Values (`v1.3.2`)**: Opt-in Store Formats 2 & 3, 64 KB+ value separation into reference-counted blob files, and key-striped atomic counters/CAS.
- **Operations & Performance (`v1.1.4`–`v1.3.1`)**: Graceful SIGTERM/service drain, connection/HTTP2 limits, paged scans, streaming `PutStream`/`GetStream` up to 512 MiB, online/incremental backups, Prometheus `/metrics`, OTLP export, lock-free MemTable reads, and WAL group commit + SIMD AES-NI replay.
- **Sovereign Licensing & Fingerprint `1.0.1`**: `Aarkam.Fingerprint 1.0.1` (SMBIOS/DMI firmware anchoring + `SiliconHardwareHash`), `Aarkam.License.Validator 1.0.1` (hardware transfer modes & anti-rollback), and machine-wide `.aarkam_trial`/`.aarkam_hwm` anchoring (`C:\ProgramData\Aarkam\Kdouja` / `/var/lib/aarkam/kdouja`).
- **Unified .NET SDK (`Aarkam.Kdouja.SDK 1.1.0`)**: Bundles `Aarkam.Kdouja.Engine 1.3.9` with `Aarkam.Fingerprint 1.0.1` and `Aarkam.License.Validator 1.0.1`.

---

## ✨ Earlier: `v1.0.9` — Unified Cross-Product Licensing, Remote License API & Heavy-Scale Resilience

- **Unified Cross-Product License Scopes (`v1.0.9`)**: `SovereignLicenseVerifier` now accepts **`Rokka`**, **`Rokka.SAT`**, and **`Aarkam.SCT`** activation bundles directly on Kdouja nodes alongside `Kdouja`, `Aarkam.SAT`, `Aarkam`, `Aarkam.IO`, and `All`.
- **Authenticated HTTP License Management API (`v1.0.9`)**: `kdoujad` exposes `GET /api/v1/license/status` and `POST /api/v1/license/apply` (`{ "bundleContent": "..." }`) behind constant-time `KDOUJA_API_KEY` authentication for zero-restart remote bundle sealing.
- **3-Tier Proactive Disk-Space Guard & ENOSPC Safety**: Monitors all volumes (`Warning` 80%, `WriteRejected` 90%, `CriticalReadOnly` 95%, capped headroom 20 GB), rejecting new writes cleanly with `StorageExhaustedException` (gRPC `StatusCode.ResourceExhausted` + `x-kdouja-*` trailers, HTTP `507`) while reserving headroom for deletes, flushes, and compaction.
- **Multi-Volume `PageStore` (`IMultiVolumePageStore`) & Bounded LRU Handle Cache**: Supports split `WalDirectory` / `SstablesDirectory` on fast local NVMe while spilling 256 MB page segments across tiered `LocalNvme` → `LocalJbod` → `RemoteNvmeOf` pools, runtime `AddVolume` / `SetVolumeReadOnly`, and a reference-counted LRU descriptor cache (`MaxOpenSegmentHandles`).
- **True OS Direct I/O & 4Kn Alignment**: Native `FILE_FLAG_NO_BUFFERING` / `O_DIRECT` / `F_NOCACHE` with `NativeMemory.AlignedAlloc` buffer pools, `PageAlignmentMode.Aligned4K` (8,192 B encrypted pages for native 4Kn NVMe / NVMe-oF namespaces), optional 256 MB extent pre-allocation, and graceful `WriteThrough` fallback when `StrictDirectIO = false`.
- **Optional SDK Scalability Mode (`Aarkam.Kdouja.SDK 1.0.9`)**: Fluent `.WithScalability(KdoujaScalabilityProfile.HeavyScale)`, AOT-safe `appsettings.json` binding, `IKdoujaVolumeManager`, unified `KdoujaStorageExhaustedException`, and disk-pressure-aware `/healthz` probes.

---

## 🏆 Competitive Benchmark: Kdouja vs. Popular Storage Engines

| Feature / Metric | **Aarkam Kdouja** | **RocksDB** (Meta) | **Pebble** (CockroachDB) | **BadgerDB** (Dgraph) | **LMDB** (Symas) | **SQLite (WAL)** |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Language** | Modern C# (.NET 8/10) | C++17/20 | Go | Go | C | C |
| **Primary Architecture** | **Hybrid: LSM-Tree + Direct-I/O PageStore** | Pure LSM-Tree (BlobDB opt-in) | Pure LSM-Tree | LSM-Tree (Keys) + Value Log (WiscKey) | Memory-Mapped B+ Tree | B-Tree with Write-Ahead Log |
| **Direct I/O Support** | **Native** (`FILE_FLAG_NO_BUFFERING` / `O_DIRECT`) | Opt-in (Complex config) | No (Relies on OS page cache) | No (Relies on OS page cache) | No (Uses `mmap` page cache) | No (Relies on OS page cache) |
| **Large Value Handling** | **Yes** (256MB Direct-I/O PageStore) | Yes (BlobDB / Integrated) | Experimental (Pebble Blobs) | **Yes** (Value Log files) | No (Inlined in B-Tree pages) | No (Overflow pages in DB file) |
| **Write Amplification (WAF)** | **Low** (1.2–3.5 for payloads) | High (10–30x in Leveled) | Medium-High (10–25x) | **Low** (2–4x due to WiscKey) | High (Copy-On-Write re-writes) | Medium |
| **Compaction Strategy** | Leveled / Size-Tiered + Background Worker | Leveled, Universal, FIFO | Leveled (optimized for Cockroach) | Leveled (LSM keys only) | **None** (B-Tree freelist reuse) | None (B-Tree rebalance) |
| **Bloom Filters** | SIMD xxHash64 Block-level | Block-based & Full Bloom Filter | Block-based Bloom Filter | Block-based Bloom Filter | **None** | None |
| **Built-in Daemon Mode** | **Yes** (`kdoujad` via binary gRPC + HTTPS) | No (Library only; needs proxy) | No (Library only) | No (Library only) | No (Library only) | No (Library only) |
| **Hardware Encryption** | **Native WAL AES-256** | Custom Env/Crypto plugin | None | Native AES-256 | None | Custom (SEE / SQLCipher) |
| **Primary Ecosystem** | Sovereign Storage, NVMe Saturation, Chunk Streams | Cockroach, Kafka, TiKV, Ceph | CockroachDB | Dgraph, IPFS | OpenLDAP, Matrix, Monero | Mobile, Embedded, Browsers |

---

## 💡 Why & When Kdouja Wins

```
  Kdouja Dual-Engine Write Path:

  Incoming Put(Key, Value)
           │
           ├───────────────────────────────┐
           ▼                               ▼
    [Small Value / Key]             [Large Binary Chunk (>64KB)]
           │                               │
    • Write-Ahead Log (WAL)         • Direct I/O (Bypasses OS Page Cache)
      (Hardware Fsync + AES-256)    • 4KB-aligned Page Allocation
           │                        • Stored in 256MB PageStore Blocks
           ▼                               │
    • Active MemTable (In-Memory)          │
           │                               │
           ▼                               ▼
    • L0..L6 Block-Indexed SSTables  ◄─────┘ (Stores Block Offset / Pointer)
      (SIMD xxHash64 Bloom Filters)
```

1. **Dual-Substrate Architecture (LSM-Tree + Direct-I/O PageStore)**: WiscKey value separation keeps keys and small values in the LSM-tree while streaming large payloads directly to 256 MB PageStore blocks (WAF 1.2x–3.5x).
2. **True Hardware Direct I/O**: `FILE_FLAG_NO_BUFFERING` (Windows) and `O_DIRECT` (Linux) bypass kernel page-cache double buffering.
3. **100% Managed .NET 8 & .NET 10**: Zero Cgo/P/Invoke overhead, SIMD xxHash64 Bloom filters, native AOT & trimming ready.
4. **Hardware-Accelerated WAL AES-256 Encryption**: Data at rest is encrypted before hitting disk (Saudi NCA ECC-2:2024 / FIPS 140-3 compliant).
5. **Hardened Air-Gapped Sovereign Licensing (v1.0.7)**: RSA-4096 / SHA-512 PSS activation bundles, private machine-bound HMAC-V3 seals, Windows Registry + OS multi-store anchoring, monotonic clock-rollback protection, anti-downgrade locks, offline RSA-signed CRL (`kdouja.crl`), and pre-write capacity/node quota enforcement.

---

## 📦 Solution Architecture

```
Aarkam.Kdouja.SAT/
├── src/
│   ├── Aarkam.Kdouja.Abstractions/     # Core database interfaces, options, licensing contracts
│   ├── Aarkam.Kdouja.Engine/           # Embedded LSM-Tree engine, Direct I/O PageStore & Sovereign Licensing
│   ├── Aarkam.Kdouja.Server/           # Standalone gRPC & HTTP server daemon (kdoujad)
│   ├── Aarkam.Kdouja.Cli/              # Inspection, compaction, licensing & benchmarking CLI (kdouja)
│   └── Aarkam.Kdouja.Client/           # High-throughput client SDK for remote connections
├── tests/
│   ├── Aarkam.Kdouja.Tests.Common/     # Shared test infrastructure & temporary directories
│   └── Aarkam.Kdouja.Tests.Unit/       # Automated unit & licensing security tests (net8.0 + net10.0)
├── nuget/                              # Generated NuGet packages (v1.1.0)
└── Aarkam.Kdouja.slnx                  # Solution descriptor
```

---

## 🚀 1. In-Process Embedded Engine Usage

> **Recommended for .NET Applications:** Use the self-contained **`Aarkam.Kdouja.SDK.Embedded`** (`1.0.9`) package for clean DI registration, optional `.WithScalability(...)`, fluent `.WithActivation(...)`, `appsettings.json` binding, OpenTelemetry, and `/healthz` integration. Or reference **`Aarkam.Kdouja.Engine`** (`1.0.9`) directly for low-level engine control.

### Option A — Via `Aarkam.Kdouja.SDK.Embedded` (Recommended)

```bash
dotnet add package Aarkam.Kdouja.SDK --version 1.0.9
dotnet add package Aarkam.Kdouja.SDK.Embedded --version 1.0.9
```

```csharp
using Aarkam.Kdouja.SDK;
using Aarkam.Kdouja.SDK.Embedded;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddKdouja(builder.Configuration)
    .WithScalability(KdoujaScalabilityProfile.HeavyScale) // Optional v1.0.8 multi-volume / 4Kn Direct I/O preset
    .UseEmbedded()
    .WithActivation("/etc/kdouja/license.arkbundle", requireActivation: true)
    .WithTelemetry();
```

### Option B — Direct `Aarkam.Kdouja.Engine` Usage

```xml
<PackageReference Include="Aarkam.Kdouja.Engine" Version="1.1.0" />
```

```csharp
using Aarkam.Kdouja.Abstractions.CommonOptions;
using Aarkam.Kdouja.Engine.Core;
using Aarkam.Kdouja.Engine.Licensing;
using System.Text;

var dataDir = @"/var/lib/kdouja_data";

// 1. Register / seal your node-bound license bundle once (or on startup)
string bundleContent = File.ReadAllText(@"/etc/kdouja/kdouja-license.arkbundle");
var (applied, licenseEval, message) = KdoujaLicenseManager.ApplyBundle(dataDir, bundleContent);
if (!applied)
    throw new InvalidOperationException($"License activation failed: {message}");

// 2. Configure and open the KeyValueEngine
var options = new EngineOptions
{
    BaseDirectory = dataDir,
    MemTableFlushThresholdBytes = 32 * 1024 * 1024, // 32 MB MemTable flush
    MaxL0FilesBeforeCompaction = 4,
    EnableDirectIO = true,                          // Unbuffered Direct I/O
    PageSizeBytes = 4096,                           // 4 KB physical block size
    EnableWalFsync = true                           // Hardware flush on commit
};

using var engine = new KeyValueEngine(options);

// 3. Put, Get, WriteBatch, Scan
var key = Encoding.UTF8.GetBytes("user:1001");
var val = Encoding.UTF8.GetBytes("{\"name\":\"Alice\",\"tier\":\"Enterprise\"}");
await engine.PutAsync(key, val);

byte[]? retrieved = await engine.GetAsync(key);
```

---

## 🛠️ 2. Standalone CLI Tooling (`kdouja`)

```bash
# Launch interactive administrative REPL shell
kdouja repl

# Display database stats, sequence number, and SSTable distribution in JSON
kdouja info --json

# Read and write records directly
kdouja put "sensor:temp" "24.5C" --json
kdouja get "sensor:temp" --table
kdouja delete "sensor:temp"
kdouja scan --start "sensor:" --limit 100 --json

# Trigger manual SSTable compaction & benchmark
kdouja compact --json
kdouja bench --ops 50000 --threads 8

# Inspect physical SSTable metadata and bloom filters
kdouja dump-sst ./kdouja_data/sstables/sst_000001.sst --json

# Sovereign licensing commands
kdouja license fingerprint --table
kdouja license apply --file /path/to/license.arkbundle --dir /var/lib/kdouja
kdouja license status --dir /var/lib/kdouja
kdouja license reaudit --dir /var/lib/kdouja
```

---

## 🌐 3. Standalone Server Daemon (`kdoujad`)

Run Kdouja as an autonomous database daemon (Aarkam V2 Port Matrix `N=7`: HTTP `7777` / HTTPS `57777`):

```bash
# Security default in v1.0.7: binds to 127.0.0.1 (loopback) unless KDOUJA_API_KEY is set.
# To expose on 0.0.0.0 with authenticated HTTP & gRPC:
export KDOUJA_API_KEY="your-strong-secret-api-key"
export KDOUJA_BASE_DIRECTORY="/var/lib/kdouja"
./kdoujad
```

| Environment Variable | Default | Purpose |
| :--- | :--- | :--- |
| `KDOUJA_BASE_DIRECTORY` | `./kdouja_data` | Data directory for WAL, SSTables, PageStore, and `kdouja.license` |
| `KDOUJA_API_KEY` | *(none)* | Enables constant-time API key auth (`x-api-key`, `x-rokka-node-key`, or `Authorization: Bearer`) on HTTP `/` + `/api/*` and gRPC, and binds `0.0.0.0` |
| `KDOUJA_BIND_ADDRESS` | `127.0.0.1` | Explicit bind IP override (`0.0.0.0` auto-enabled when `KDOUJA_API_KEY` is set) |
| `KDOUJA_HTTP_PORT` / `KDOUJA_HTTPS_PORT` | `7777` / `57777` | Unified Aarkam V2 Port Matrix (`N=7`) |
| `KDOUJA_ENABLE_GRPC_REFLECTION` | `false` | Disabled in Production by default; set `true` only when needed |

Exposed endpoints:
* **`aarkam.kdouja.KeyValueService`** (gRPC): `Get`, `Put`, `Delete`, `WriteBatch`, `Scan`, `GetMetrics`.
* **`aarkam.kdouja.StorageService`** (gRPC): `StoreChunk`, `RetrieveChunk`.
* **Health Probe**: `GET /healthz` (always open for Kubernetes/Docker liveness probes).
* **License Management API (since `v1.0.9`)**: `GET /api/v1/license/status` and `POST /api/v1/license/apply` (protected by `KDOUJA_API_KEY`).

---

## 🐳 4. Docker Container Deployment

```bash
docker run -d \
  --name kdouja \
  -p 7777:7777 \
  -p 57777:57777 \
  -v kdouja_data:/var/lib/kdouja \
  -v /host/licenses/kdouja.arkbundle:/etc/kdouja/license.arkbundle:ro \
  -e KDOUJA_BASE_DIRECTORY="/var/lib/kdouja" \
  -e KDOUJA_API_KEY="your-strong-secret-api-key" \
  -e KDOUJA_ENABLE_DIRECT_IO="false" \
  aarkam/aarkam.kdouja:v1.1.0

# Apply license inside the container volume (one-time per node)
docker exec kdouja kdouja license apply --file /etc/kdouja/license.arkbundle --dir /var/lib/kdouja
docker exec kdouja kdouja license status --dir /var/lib/kdouja
```

---

## 🔐 5. Sovereign Licensing & Registration Guide (Embedded & Standalone)

Kdouja operates **100% offline / air-gapped** with zero phone-home telemetry. Every instance—whether **Standalone (`kdoujad`)** or **Embedded (`Aarkam.Kdouja.SDK.Embedded` / `Aarkam.Kdouja.Engine`)**—enforces the same cryptographic licensing core.

### How Evaluation vs. Production Activation Works

| State | Duration | Quotas | Behavior |
| :--- | :--- | :--- | :--- |
| **Community Evaluation Trial** | **30 Days (Machine-Wide)** | Up to 10 TB, 1 Storage Node | Starts automatically on first run on a fresh machine. Deleting the database folder does **not** reset the trial (anchored across OS data stores & Windows `HKCU` Registry with private HMAC-V3 seals). |
| **Commercial / Sovereign License** | **Quarterly / Annual / Multi-Year** | Tier-defined capacity & storage nodes | Cryptographically bound to the host's deterministic hardware fingerprint (`ARK-{15-char-Base36}-{HEX8}-{HEX8}-{HEX8}`) via RSA-4096 / SHA-512 PSS `.arkbundle` / `.arklic`. |
| **Expired / Tampered / Revoked** | Immediate lock | **Reads allowed**, **Writes blocked** | `PutAsync`, `DeleteAsync`, `WriteBatchAsync`, `CompactAsync`, and `PageStore` writes throw `LicenseViolationException` (`KdoujaLicenseException` in SDK). Read operations stay open so operators can inspect, back up, and recover data. |

---

### How to Register a License — Embedded Mode (Step-by-Step)

When your .NET application embeds Kdouja (via `Aarkam.Kdouja.SDK.Embedded` or `Aarkam.Kdouja.Engine`), follow these 4 steps:

#### Step 1: Extract the Target Machine's Node Fingerprint (`ARK-{15-char-Base36}-{HEX8}-{HEX8}-{HEX8}`)

Run this **on the exact server / VM / machine** where your app will execute:

* **Option 1 — In C# using `Aarkam.Kdouja.SDK.Embedded`:**
  ```csharp
  using Aarkam.Kdouja.SDK.Embedded;

  string nodeFp = EmbeddedKdoujaExtensions.GetNodeFingerprint();
  Console.WriteLine($"Node Fingerprint: {nodeFp}");
  // Example: ARK-T7YO6FP145WWK2Z-9FFE0180-65E78C90-46AB5FFE
  ```
* **Option 2 — In C# using `Aarkam.Kdouja.Engine` directly:**
  ```csharp
  using Aarkam.Kdouja.Engine.Licensing;

  string nodeFp = NodeHardwareProfiler.GetNodeFingerprint();
  ```
* **Option 3 — Via CLI (`kdouja`):**
  ```bash
  kdouja license fingerprint --table
  ```

#### Step 2: Issue the Node-Bound Activation Bundle (`.arkbundle` / `.arklic`)

Provide the `ARK-{15-char-Base36}-{HEX8}-{HEX8}-{HEX8}` fingerprint to your Aarkam account representative or sovereign licensing portal to receive your RSA-4096 signed `.arkbundle` (or `.arklic`) file.

#### Step 3: Register the License in Your Embedded Application

Choose **any one** of the 4 supported registration paths:

1. **Fluent Startup API (`Program.cs`) — Recommended for Production:**
   ```csharp
   using Aarkam.Kdouja.SDK;
   using Aarkam.Kdouja.SDK.Embedded;

   builder.Services.AddKdouja(builder.Configuration)
       .UseEmbedded()
       // Applies & seals the bundle on startup; requireActivation: true disables the 30-day trial
       // and fails fast at host startup if the license is missing, expired, or bound to another node.
       .WithActivation("/etc/kdouja/license.arkbundle", requireActivation: true);
   ```

2. **Via `appsettings.json` (Zero Code Changes Across Environments):**
   ```json
   {
     "Kdouja": {
       "Mode": "Embedded",
       "Activation": {
         "LicenseBundlePath": "/etc/kdouja/license.arkbundle",
         "RequireActivation": true,
         "FailFastOnStartup": true
       },
       "Embedded": {
         "BaseDirectory": "/var/lib/myapp/kdouja_data",
         "EnableWalFsync": true
       }
     }
   }
   ```

3. **Via Environment Variable (Containers, Kubernetes Secrets, CI/CD):**
   ```bash
   export KDOUJA_LICENSE_FILE="/run/secrets/kdouja-license.arkbundle"
   ```
   Resolution priority in `Aarkam.Kdouja.SDK.Embedded`:
   `Kdouja:Activation:LicenseBundlePath` → `Kdouja:Embedded:LicenseBundlePath` → `KDOUJA_LICENSE_FILE` → previously sealed `kdouja.license` inside `BaseDirectory`.

4. **Programmatically (Admin API / Provisioning Job) or via CLI (One-Time Pre-Sealing):**
   ```csharp
   // Programmatic activation into BaseDirectory (writes kdouja.license + HMAC-V3 .kdouja_audit seal)
   EmbeddedKdoujaExtensions.ApplyLicenseBundle("/var/lib/myapp/kdouja_data", "/etc/kdouja/license.arkbundle");
   ```
   ```bash
   # Or pre-seal the app's BaseDirectory offline using the CLI:
   kdouja license apply --file /etc/kdouja/license.arkbundle --dir /var/lib/myapp/kdouja_data
   ```

#### Step 4: Verify Activation Status & Health at Runtime

```csharp
// Via injected IKdoujaClient
KdoujaLicenseInfo? info = kdoujaClient.GetLicenseInfo();
Console.WriteLine($"Status={info?.Status}, Tier={info?.TierName}, DaysLeft={info?.DaysRemaining}, Trial={info?.IsFreeTrial}");

// Or statically for any directory
KdoujaLicenseInfo dirInfo = EmbeddedKdoujaExtensions.GetLicenseStatus("/var/lib/myapp/kdouja_data");
```

If you also use `Aarkam.Kdouja.SDK.AspNetCore`, `.AddKdoujaHealthCheck()` automatically exposes `license_status`, `license_tier`, and `license_write_allowed` on `/healthz` and reports `Unhealthy` if the node becomes license-locked.

---

### How to Register a License — Standalone Daemon (`kdoujad`)

```bash
# 1. Extract Node Fingerprint on the target server
kdouja license fingerprint --table

# 2. Apply & seal the signed .arkbundle / .arklic to the daemon's data directory
kdouja license apply --file /path/to/kdouja-license.arkbundle --dir /var/lib/kdouja

# 3. Verify active license & cryptographic audit seal
kdouja license status --dir /var/lib/kdouja
```

### Offline Revocation Lists (`kdouja.crl`) & Security Guarantees (v1.0.7)

* **Offline CRL**: Place an Aarkam-signed `kdouja.crl` file inside `BaseDirectory` (or `%ProgramData%/Aarkam/Kdouja/kdouja.crl` / `/var/lib/aarkam/kdouja/kdouja.crl`) to revoke compromised license IDs or signing certificates completely offline.
* **Anti-Reset & Anti-Downgrade**: Once a machine activates a commercial license, it cannot downgrade back to a free trial (`TrialFailed_PriorCommercialActivation`). Rolling back the system clock beyond 24 hours or freezing the clock triggers `ClockRollbackDetected`.
* **Automatic Upgrade Re-Audit**: When upgrading the engine binary (e.g., `1.0.5` → `1.0.7`), Kdouja automatically re-verifies the node fingerprint and reseals `.kdouja_audit`.

---

## 🧪 6. Building & Testing

```bash
# Build Release binaries (strips all test hooks & test InternalsVisibleTo)
dotnet build Aarkam.Kdouja.slnx -c Release

# Run full unit & licensing security test suite on .NET 8.0 and .NET 10.0
dotnet test tests/Aarkam.Kdouja.Tests.Unit -c Debug -f net8.0
dotnet test tests/Aarkam.Kdouja.Tests.Unit -c Debug -f net10.0
```

---

## 📜 License

This software is governed by the **Aarkam Sovereign Commercial Enterprise Software License Agreement (ASCEL-v1.0)**. See `LICENSE` for details. For commercial licensing inquiries, contact [support@aarkam.io](mailto:support@aarkam.io).
