# Aarkam Kdouja Embedded (`v1.5.5`) — Complete Developer & Operations Guide

[![NuGet Version](https://img.shields.io/nuget/v/Aarkam.Kdouja.SDK.Embedded.svg?style=for-the-badge&color=0078D4&logo=nuget)](https://www.nuget.org/packages/Aarkam.Kdouja.SDK.Embedded)
[![NuGet Downloads](https://img.shields.io/nuget/dt/Aarkam.Kdouja.SDK.Embedded.svg?style=for-the-badge&color=00A86B&logo=nuget)](https://www.nuget.org/packages/Aarkam.Kdouja.SDK.Embedded)
[![.NET 8 & 10](https://img.shields.io/badge/.NET-8.0%20(LTS)%20%7C%2010.0-512BD4.svg?style=for-the-badge&logo=dotnet)](https://dotnet.microsoft.com/)
[![Native AOT](https://img.shields.io/badge/Native%20AOT%20%26%20Trimming-Supported-success.svg?style=for-the-badge)](https://learn.microsoft.com/en-us/dotnet/core/deploying/native-aot/)

### Official NuGet Packages & Downloads

| Package | NuGet Gallery Link | Latest Version | Purpose |
| :--- | :--- | :---: | :--- |
| **`Aarkam.Kdouja.SDK.Embedded`** | [NuGet Gallery \| Aarkam.Kdouja.SDK.Embedded](https://www.nuget.org/packages/Aarkam.Kdouja.SDK.Embedded) | `1.5.5` *(supersedes `1.5.4`)* | Self-contained in-process Kdouja engine (zero private NuGet feeds) |
| **`Aarkam.Kdouja.SDK`** | [NuGet Gallery \| Aarkam.Kdouja.SDK](https://www.nuget.org/packages/Aarkam.Kdouja.SDK) | `1.5.5` | Core `IKdoujaClient` contracts, multi-model types, DI & telemetry |
| **`Aarkam.Kdouja.SDK.AspNetCore`** | [NuGet Gallery \| Aarkam.Kdouja.SDK.AspNetCore](https://www.nuget.org/packages/Aarkam.Kdouja.SDK.AspNetCore) | `1.5.5` | License-, capacity-, and disk-pressure-aware `/healthz` probes |

> [!NOTE]
> **Package Version Note:** `v1.5.5` is the recommended self-contained release (bundles `Aarkam.Exceptions`, `Aarkam.Fingerprint`, and `Aarkam.License.Validator` privately so public `nuget.org` installs require zero internal feeds; supersedes `v1.5.4`). All C# snippets below match the exact public contracts in `Aarkam.Kdouja.SDK` / `Aarkam.Kdouja.SDK.Embedded`.

---

## 1. Executive Summary

**Aarkam Kdouja Embedded** embeds a full-featured, sovereign **multi-model storage engine** directly inside your .NET 8 or .NET 10 process — combining a high-throughput **Log-Structured Merge-tree (LSM-tree)** with a **Direct-I/O physical `PageStore`** (`FILE_FLAG_NO_BUFFERING` on Windows, `O_DIRECT` on Linux, `F_NOCACHE` on macOS).

Instead of deploying and operating separate infrastructure for a key-value cache, vector database, time-series database, message broker, and blob store, your application embeds **one unified, crash-safe, AES-256-GCM encrypted engine** with sub-microsecond local latency, zero network hops, and zero external daemons.

```mermaid
flowchart TD
    App["Your .NET 8 / .NET 10 Application"]
    App --> Client["IKdoujaClient (Single Unified API)"]
    App --> PageClient["IKdoujaPageClient (Raw Direct-I/O Pages)"]
    App --> StorageClient["IKdoujaStorageClient (Encrypted Chunks)"]
    App --> VolMgr["IKdoujaVolumeManager (Hot Pool Ops)"]

    Client --> KV["Key-Value, TTL, Batches, Scans, Counters & CAS"]
    Client --> Vec["Vectors (SIMD PQ / Binary / DiskANN Graph)"]
    Client --> TS["Time Series (Gorilla Micro-Blocks & Rollups)"]
    Client --> Str["Streams & Consumer Groups (Encrypted Logs)"]
    Client --> Col["Collections (Hash, Sorted Set, List)"]
    Client --> CDC["Live Change Feed (CDC)"]

    KV & Vec & TS & Str & Col & CDC --> Engine["Kdouja 1.5.5 Embedded Engine (In-Process)"]
    PageClient & StorageClient & VolMgr --> Engine

    Engine --> WAL["AES-256-GCM WAL + L0..L6 SSTables"]
    Engine --> Blobs["Blob Store (>64 KB Offload)"]
    Engine --> Pool["Multi-Volume Direct-I/O PageStore (NVMe / JBOD / NVMe-oF)"]
```

### Why Choose Kdouja Embedded?

| Capability | Business & Engineering Value |
| :--- | :--- |
| **Zero-Ops Single Process** | Self-contained NuGet package (`v1.5.5` has **zero private feed dependencies**). No external servers, Docker containers, or network hops. |
| **6 Data Models in One Engine** | Key-Value, Vectors (AI/RAG + DiskANN), Time Series (Gorilla compression), Durable Streams with Consumer Groups, Collections (Hash/SortedSet/List), and Live CDC — all sharing one WAL and crash-recovery boundary. |
| **True OS Direct I/O & Low WAF** | WiscKey-style value separation + 4Kn Direct I/O `PageStore` bypasses OS page-cache double buffering and keeps write amplification low (1.2×–3.5× on large payloads). |
| **100% Air-Gapped Sovereign Security** | Zero phone-home telemetry, zero internet requirement, AES-256-GCM WAL encryption by default, opt-in SSTable/blob encryption at rest (Store Format 6), and offline RSA-4096 PSS node-bound licensing. |
| **Seamless Tier Portability** | Write once against `IKdoujaClient`. Start Embedded today, then run `PrepareForHandoverAsync()` to move your data directory directly to a standalone `kdoujad` HA cluster without changing application code. |

---

## 2. Installation Guide

### 2.1 Prerequisites
- **.NET SDK:** `.NET 8.0 (LTS)` or `.NET 10.0`
- **Operating Systems:** Windows (`x64`/`arm64`), Linux (`x64`/`arm64`), or macOS
- **NuGet Source:** Public `nuget.org` only (`v1.5.5` bundles all internal Kdouja engine, fingerprinting, and license validator assemblies privately — no `C:\Nuget` or private feeds needed).

### 2.2 Install NuGet Packages

```bash
# Core abstractions, multi-model contracts, options & typed extensions
dotnet add package Aarkam.Kdouja.SDK --version 1.5.5

# Self-contained in-process Kdouja 1.5.5 engine
dotnet add package Aarkam.Kdouja.SDK.Embedded --version 1.5.5

# Optional: License-, capacity-, and disk-pressure-aware ASP.NET Core /healthz probes
dotnet add package Aarkam.Kdouja.SDK.AspNetCore --version 1.5.5
```

### 2.3 Dependency Injection Setup (`Program.cs`)

#### Option A — Direct Embedded Registration (Recommended for Embedded-Only Apps)

```csharp
using Aarkam.Kdouja.SDK;
using Aarkam.Kdouja.SDK.Embedded;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddKdoujaEmbedded(
    opts =>
    {
        opts.BaseDirectory = "/var/lib/myapp/kdouja"; // or @"C:\ProgramData\MyApp\Kdouja"
        opts.EnableWalFsync = true;                   // Hardware fsync durability
        opts.MemTableFlushThresholdBytes = 16 * 1024 * 1024; // 16 MB (4 MB .. 256 MB)
        opts.PageSizeBytes = 4096;                    // 4 KB .. 1 MB
    },
    engine =>
    {
        engine.ManifestFormatVersion = 3; // Enables all multi-model types + >64 KB blob offload
        engine.EnableStreams = true;      // Enables client.Streams
        engine.EnableChangeFeed = true;   // Enables client.ChangeFeed
    });
```

#### Option B — Config-Driven Registration (Switch Embedded ↔ Standalone via `appsettings.json`)

```csharp
using Aarkam.Kdouja.SDK;
using Aarkam.Kdouja.SDK.Embedded;

builder.Services.AddKdouja(builder.Configuration)
    .UseEmbedded(engine =>
    {
        engine.ManifestFormatVersion = 3;
        engine.EnableStreams = true;
        engine.EnableChangeFeed = true;
    })
    .WithActivation("/etc/kdouja/license.arkbundle", requireActivation: true)
    .WithTelemetry();
```

Matching `appsettings.json`:

```json
{
  "Kdouja": {
    "Mode": "Embedded",
    "Activation": {
      "LicenseBundlePath": "/etc/kdouja/license.arkbundle",
      "RequireActivation": true,
      "FailFastOnStartup": true,
      "ApplicationId": "my-service-prod"
    },
    "Embedded": {
      "BaseDirectory": "/var/lib/myapp/kdouja",
      "EnableWalFsync": true,
      "EnableDirectIO": false,
      "MemTableFlushThresholdBytes": 16777216,
      "PageSizeBytes": 4096
    }
  }
}
```

### 2.4 Store Format Reference (`engine.ManifestFormatVersion`)

> [!IMPORTANT]
> Pick your `ManifestFormatVersion` before first production write based on the features you need:

| Format Version | Unlocked Capabilities |
| :---: | :--- |
| **`1`** *(default)* | Classic binary Key-Value, Batches, TTL, Scans, Direct-I/O `PageStore`, Encrypted WAL. |
| **`2`** | Adds **Typed Values**, **Atomic Counters**, **Composite Collections** (Hash/SortedSet/List), **Time Series**, and **Vector Search** (PQ/Binary/DiskANN). |
| **`3`** *(recommended)* | Adds automatic **>64 KB value offload** to reference-counted append-only blob files (dramatically lowers compaction WAF). |
| **`4`** | Adds **Time-Window Compaction (TWCS)** for O(1) retention drops without tombstones. |
| **`5`** | Adds **Erasure-Coded `PageStore`** across local multi-volume pools. |
| **`6`** | Adds **Encryption at Rest for SSTables, Blob files, and Manifest table keys** (requires `engine.EncryptFilesAtRest = true`). |

---

## 3. Sovereign Licensing, Node Fingerprint & Activation

Kdouja operates **100% offline / air-gapped** with zero external network calls:
- **Community Evaluation Trial (Default, `RequireActivation = false`):** Starts automatically on any fresh machine for **30 days** (up to **10 TB**, **1 node**). Anchored machine-wide (Windows Registry + OS data directory; `$XDG_DATA_HOME` / `~/.local/share` on non-root Linux). Deleting the DB directory does not reset the trial.
- **Commercial Production (`RequireActivation = true`):** Disables the trial and requires an RSA-4096 / SHA-512 PSS signed `.arklic` or `.arkbundle` file bound to the target machine's hardware fingerprint.

### Step 1 — Print the Target Machine's Node Fingerprint

Run this **on the exact server or VM** where your application will run (no database needs to exist yet):

```csharp
using Aarkam.Kdouja.SDK.Embedded;

// Method 1: Static one-liner before opening any database
string fingerprint = EmbeddedKdoujaExtensions.GetNodeFingerprint();
Console.WriteLine($"Node Fingerprint: {fingerprint}");
// Example output: ARK-T7YO6FP145WWK2Z-9FFE0180-65E78C90-46AB5FFE
```

You can also read the fingerprint from an already-running `IKdoujaClient` or database directory:

```csharp
// Method 2: From injected IKdoujaClient
KdoujaLicenseInfo? liveInfo = kdoujaClient.GetLicenseInfo();
Console.WriteLine($"Fingerprint: {liveInfo?.NodeFingerprint}");

// Method 3: Statically for a specific data directory
KdoujaLicenseInfo dirInfo = EmbeddedKdoujaExtensions.GetLicenseStatus("/var/lib/myapp/kdouja");
Console.WriteLine($"Fingerprint: {dirInfo.NodeFingerprint} | Status: {dirInfo.Status}");
```

### Step 2 — Obtain Your Signed `.arklic` / `.arkbundle`

Submit the printed `ARK-...` fingerprint to the Aarkam Licensing Portal or your Aarkam representative to receive your node-bound `.arklic` / `.arkbundle` file.

### Step 3 — Activate Your Application (4 Supported Paths)

1. **Fluent Startup API (`Program.cs` — Recommended):**
   ```csharp
   builder.Services.AddKdouja(builder.Configuration)
       .UseEmbedded()
       .WithActivation("/etc/kdouja/license.arkbundle", requireActivation: true);
   ```
2. **Environment Variable (Containers / Kubernetes Secrets):**
   ```bash
   export KDOUJA_LICENSE_FILE="/run/secrets/kdouja-license.arkbundle"
   ```
3. **`appsettings.json`:** Set `Kdouja:Activation:LicenseBundlePath` and `Kdouja:Activation:RequireActivation = true`.
4. **Programmatic One-Time Seal (Provisioning / Admin Endpoint):**
   ```csharp
   EmbeddedKdoujaExtensions.ApplyLicenseBundle(
       baseDirectory: "/var/lib/myapp/kdouja",
       bundleFilePath: "/etc/kdouja/license.arkbundle",
       applicationId: "my-service-prod"); // optional 3-factor ApplicationId
   ```

> [!TIP]
> **Resolution priority:** `Kdouja:Activation:LicenseBundlePath` → `Kdouja:Embedded:LicenseBundlePath` → `KDOUJA_LICENSE_FILE` → previously sealed `kdouja.license` inside `BaseDirectory`.
> **Offline Revocation (CRL):** Place an Aarkam-signed `kdouja.crl` file inside `BaseDirectory` (or `%ProgramData%\Aarkam\Kdouja\kdouja.crl` / `/var/lib/aarkam/kdouja/kdouja.crl`) to enforce revocations completely offline.

### Step 4 — Verify Activation Status at Runtime

```csharp
KdoujaLicenseInfo? info = await kdoujaClient.GetLicenseInfoAsync(ct);
Console.WriteLine(
    $"Status={info?.Status}, Tier={info?.TierName}, Trial={info?.IsFreeTrial}, " +
    $"WriteAllowed={info?.IsWriteAllowed}, DaysLeft={info?.DaysRemaining}, Expires={info?.ExpiresAtUtc:O}");
```

---

## 4. Complete Feature-by-Feature Code Snippets

All examples below assume you have injected `IKdoujaClient client` (plus `IKdoujaPageClient`, `IKdoujaStorageClient`, or `IKdoujaVolumeManager` where noted).

---

### 4.1 Key-Value Storage, Typed Primitives, AOT JSON & TTL

```csharp
using System.Text;
using System.Text.Json.Serialization;
using Aarkam.Kdouja.SDK;

// 1. Raw binary Put / Get / Delete
long seq = await client.PutAsync("bin:1"u8.ToArray(), new byte[] { 1, 2, 3, 4 }, sync: true, ct);
byte[]? raw = await client.GetAsync("bin:1"u8.ToArray(), ct);
long latestKeySeq = await client.GetLatestSequenceAsync("bin:1"u8.ToArray(), ct);

// 2. UTF-8 string helpers
await client.PutStringAsync("user:42:name", "Amina Al-Mansoor", sync: false, ct);
string? name = await client.GetStringAsync("user:42:name", ct);

// 3. Per-key TTL (automatic expiration)
await client.PutAsync(
    Encoding.UTF8.GetBytes("session:abc"),
    Encoding.UTF8.GetBytes("active"),
    ttl: TimeSpan.FromMinutes(30),
    sync: false,
    cancellationToken: ct);

// 4. Typed 64-bit integers and IEEE-754 doubles (8-byte little-endian)
await client.PutInt64Async("metrics:total_orders", 1000, cancellationToken: ct);
long? orders = await client.GetInt64Async("metrics:total_orders", ct);

await client.PutDoubleAsync("metrics:avg_score", 98.75, cancellationToken: ct);
double? avgScore = await client.GetDoubleAsync("metrics:avg_score", ct);

// 5. Native AOT-safe JSON serialization via JsonSerializerContext
var profile = new UserProfile("u-42", "Riyadh", true);
await client.PutJsonAsync("profile:u-42", profile, AppJsonContext.Default.UserProfile, cancellationToken: ct);
UserProfile? loaded = await client.GetJsonAsync("profile:u-42", AppJsonContext.Default.UserProfile, ct);

// 6. Delete (tombstone)
await client.DeleteAsync("user:42:name", sync: true, ct);

// Source-generated JSON context (zero reflection, Native AOT safe)
public sealed record UserProfile(string Id, string City, bool Active);

[JsonSerializable(typeof(UserProfile))]
internal partial class AppJsonContext : JsonSerializerContext;
```

---

### 4.2 Atomic Write Batches & Ordered Scans

All mutations inside a `KdoujaWriteBatch` commit atomically as a **single WAL record** (all-or-nothing durability).

```csharp
using System.Text;
using Aarkam.Kdouja.SDK;

// 1. Atomic multi-key batch with Put, TTL Put, and Delete
var batch = new KdoujaWriteBatch()
    .Put("acct:1:balance", "950")
    .Put("acct:2:balance", "1050")
    .Put(Encoding.UTF8.GetBytes("tx:9001"), Encoding.UTF8.GetBytes("committed"), ttl: TimeSpan.FromDays(90))
    .Delete("tx:9001:pending");

int applied = await client.WriteBatchAsync(batch, sync: true, ct);

// 2. Prefix scan (UTF-8 convenience)
await foreach (var kv in client.ScanPrefixAsync("acct:", limit: 100, cancellationToken: ct))
{
    Console.WriteLine($"{kv.Key} = {Encoding.UTF8.GetString(kv.Value)}");
}

// 3. Inclusive binary range scan [startKey .. endKey]
await foreach (var kv in client.ScanAsync(
    startKey: "acct:1"u8.ToArray(),
    endKey: "acct:5"u8.ToArray(),
    limit: 50,
    cancellationToken: ct))
{
    Console.WriteLine($"{Encoding.UTF8.GetString(kv.Key)} ({kv.Value.Length} bytes)");
}
```

---

### 4.3 Atomic Counters & Compare-And-Swap (CAS Locks)

Requires `ManifestFormatVersion >= 2`. Counters use the exact 8-byte little-endian layout written by `PutInt64Async`.

```csharp
using Aarkam.Kdouja.SDK;

// 1. Atomic key-striped counter increment / decrement with optional sliding TTL
long hits = await client.IncrementAsync("rate:api:tenant-1", delta: 1, ttl: TimeSpan.FromMinutes(1), cancellationToken: ct);
long remaining = await client.IncrementAsync("quota:tenant-1", delta: -5, cancellationToken: ct);

// 2. Create-if-absent distributed/local lease lock (expected == null)
bool acquired = await client.CompareAndSwapStringAsync(
    key: "lock:nightly-rollup",
    expected: null,
    replacement: "worker-01",
    ttl: TimeSpan.FromSeconds(30),
    sync: true,
    cancellationToken: ct);

// 3. Optimistic update (only succeeds if current value is still "worker-01")
bool renewed = await client.CompareAndSwapStringAsync(
    key: "lock:nightly-rollup",
    expected: "worker-01",
    replacement: "worker-01-renewed",
    ttl: TimeSpan.FromSeconds(30),
    cancellationToken: ct);

// 4. Conditional delete (replacement == null; only deletes if still owned by us)
bool released = await client.CompareAndSwapStringAsync(
    key: "lock:nightly-rollup",
    expected: "worker-01-renewed",
    replacement: null,
    cancellationToken: ct);
```

---

### 4.4 Vector Search — AI / RAG (PQ, Binary, Hybrid, Exact & DiskANN Graph)

Requires `ManifestFormatVersion >= 2`. Supports up to **16,384 dimensions**, hardware SIMD acceleration (AVX-512 / AVX2 / NEON), and on-disk **DiskANN (Vamana)** graphs stored in `PageStore`.

```csharp
using System.Text;
using Aarkam.Kdouja.SDK;

var vectors = client.Vectors;

// 1. Create a vector collection (Cosine, DotProduct, or Euclidean)
await vectors.CreateAsync("knowledge-base", dimension: 384, KdoujaVectorMetric.Cosine, ct);

// 2. Atomic batch upsert (IDs are arbitrary byte[] — use prefixes for tenant/ACL filtering)
await vectors.UpsertAsync("knowledge-base",
[
    new KdoujaVector("tenantA:doc-1"u8.ToArray(), embedding1),
    new KdoujaVector("tenantA:doc-2"u8.ToArray(), embedding2),
    new KdoujaVector("tenantB:doc-3"u8.ToArray(), embedding3),
], ct);

// 3. Build quantization index (PQ/Binary) and/or on-disk DiskANN graph
await vectors.BuildIndexAsync("knowledge-base", ct);
await vectors.BuildGraphAsync("knowledge-base", ct);

// 4. Search with prefix filtering and DiskANN Graph mode
IReadOnlyList<KdoujaVectorMatch> matches = await vectors.SearchAsync(
    collection: "knowledge-base",
    query: queryEmbedding,
    k: 10,
    options: new KdoujaVectorSearchOptions
    {
        Mode = KdoujaVectorSearchMode.Graph, // ProductQuantization | Binary | Hybrid | Exact | Graph
        Candidates = 100,                    // Exact re-ranking candidate pool size
        IdPrefix = "tenantA:"u8.ToArray(),   // Applied during graph traversal (never leaks tenantB)
        IncludeVectors = false
    },
    cancellationToken: ct);

foreach (var m in matches)
{
    Console.WriteLine($"Id={Encoding.UTF8.GetString(m.Id)}, Distance={m.Distance:F4}");
}

// 5. Inspect collection index/graph stats & delete vectors
KdoujaVectorCollectionInfo? vInfo = await vectors.GetInfoAsync("knowledge-base", ct);
Console.WriteLine($"Count={vInfo?.Count}, Indexed={vInfo?.Indexed}, HasGraph={vInfo?.HasGraph}, GraphNodes={vInfo?.GraphNodes}");

await vectors.DeleteAsync("knowledge-base", ["tenantA:doc-2"u8.ToArray()], ct);
```

---

### 4.5 Time Series — Gorilla Micro-Blocks & Header-Only Rollups

Requires `ManifestFormatVersion >= 2`. Points are sealed in batches of 1,024 into Gorilla / Rice-delta compressed micro-blocks behind a 48-byte rollup header so `AggregateAsync` answers whole blocks **without decompressing points**.

```csharp
using Aarkam.Kdouja.SDK;

var ts = client.TimeSeries;

// 1. Identify a series by metric + tags (or KdoujaSeries.FromKey(bytes))
var gpuTemp = new KdoujaSeries("gpu.temp.c", new Dictionary<string, string>
{
    ["dc"] = "riyadh",
    ["host"] = "gpu-01",
    ["gpu"] = "0"
});

long nowMs = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();

// 2. Append a single point or a batch (up to 10,000 points per call)
await ts.AppendAsync(gpuTemp, nowMs, 64.5, ct);
await ts.AppendAsync(gpuTemp,
[
    new KdoujaPoint(nowMs + 10_000, 66.2),
    new KdoujaPoint(nowMs + 20_000, 68.0),
    new KdoujaPoint(nowMs + 65_000, 71.4),
], ct);

// 3. Optionally flush/compress open points into Gorilla micro-blocks immediately
long sealedCount = await ts.SealAsync(gpuTemp, ct);

// 4. Stream raw points in an inclusive time range
await foreach (var pt in ts.RangeAsync(gpuTemp, from: nowMs, to: nowMs + 120_000, cancellationToken: ct))
{
    Console.WriteLine($"t={pt.Timestamp} value={pt.Value}");
}

// 5. Fast 1-minute bucketed rollups (uses 48-byte block headers whenever possible)
IReadOnlyList<KdoujaAggregate> buckets = await ts.AggregateAsync(
    gpuTemp,
    from: nowMs,
    to: nowMs + 120_000,
    bucket: 60_000, // 60s buckets (0 = single aggregate over the whole range)
    cancellationToken: ct);

foreach (var b in buckets)
{
    Console.WriteLine($"Bucket {b.Start}: count={b.Count}, avg={b.Average:F2}, min={b.Min:F1}, max={b.Max:F1}");
}

// 6. Inspect compression ratio & storage stats
KdoujaTimeSeriesInfo? tsInfo = await ts.GetInfoAsync(gpuTemp, ct);
Console.WriteLine($"Points={tsInfo?.Points}, Sealed={tsInfo?.SealedPoints}, Blocks={tsInfo?.Blocks}, Bytes={tsInfo?.BlockBytes}");
```

---

### 4.6 Durable Encrypted Streams & Consumer Groups

Requires `engine.EnableStreams = true`. Streams are AES-256-GCM encrypted append-only logs with dense monotonic offsets (`1, 2, 3, ...`), retention bounds, live tailing, and at-least-once consumer groups with dead-consumer claiming.

```csharp
using System.Text;
using Aarkam.Kdouja.SDK;

var streams = client.Streams;

// 1. Create a stream with size and age retention
await streams.CreateAsync("orders", new KdoujaStreamOptions
{
    MaxBytes = 512L * 1024 * 1024, // 512 MB cap
    MaxAge = TimeSpan.FromDays(14)
}, ct);

// 2. Append single or atomic batch of records
long offset1 = await streams.AppendAsync("orders", "ord-100"u8.ToArray(), """{"total":49.99}"""u8.ToArray(), ct);
var (firstOffset, lastOffset) = await streams.AppendAsync("orders",
[
    new KdoujaStreamRecord("ord-101"u8.ToArray(), """{"total":12.50}"""u8.ToArray()),
    new KdoujaStreamRecord("ord-102"u8.ToArray(), """{"total":88.00}"""u8.ToArray()),
], ct);

// 3. Read bounded historical slice
await foreach (var entry in streams.ReadAsync("orders", fromOffset: 1, maxCount: 100, cancellationToken: ct))
{
    Console.WriteLine($"#{entry.Offset} [{entry.Timestamp:O}] {Encoding.UTF8.GetString(entry.Key)}");
}

// 4. Live tailing (reads existing from offset, then pushes new records as they arrive)
using var tailCts = CancellationTokenSource.CreateLinkedTokenSource(ct);
_ = Task.Run(async () =>
{
    await foreach (var entry in streams.FollowAsync("orders", fromOffset: lastOffset + 1, cancellationToken: tailCts.Token))
    {
        Console.WriteLine($"LIVE #{entry.Offset}: {Encoding.UTF8.GetString(entry.Value)}");
    }
}, tailCts.Token);

// 5. At-least-once Consumer Groups (Create -> Read -> Process -> Ack -> Claim stale pending)
await streams.CreateGroupAsync("orders", group: "billing-workers", startAfterOffset: 0, ct);

var batch = await streams.ReadGroupAsync(
    stream: "orders",
    group: "billing-workers",
    consumer: "worker-1",
    maxCount: 25,
    wait: TimeSpan.FromSeconds(5),
    cancellationToken: ct);

var ackedOffsets = new List<long>(batch.Count);
foreach (var item in batch)
{
    // Process item.Entry.Value ...
    ackedOffsets.Add(item.Entry.Offset);
}
await streams.AckAsync("orders", "billing-workers", ackedOffsets, ct);

// Inspect pending & reclaim messages stuck on a crashed consumer for > 1 minute
var pending = await streams.PendingAsync("orders", "billing-workers", consumer: null, maxCount: 100, ct);
var reclaimed = await streams.ClaimAsync(
    "orders", "billing-workers", consumer: "worker-2", minIdle: TimeSpan.FromMinutes(1), maxCount: 10, ct);

// 6. Inspect stream info, trim old entries, or reset group cursor
KdoujaStreamInfo? sInfo = await streams.GetInfoAsync("orders", ct);
long oldestRemaining = await streams.TrimAsync("orders", beforeOffset: offset1 + 1, ct);
```

---

### 4.7 Composite Collections — Hashes, Sorted Sets & Lists

Requires `ManifestFormatVersion >= 2`. Stored as ordered LSM keys under one parent collection key (durable, atomic per key, and never limited by RAM).

```csharp
using System.Text;
using Aarkam.Kdouja.SDK;

var col = client.Collections;

// --- A. Hashes (field -> value maps + atomic counter fields) ---
byte[] userKey = "hash:user:42"u8.ToArray();
await col.HashSetAsync(userKey,
[
    new("email"u8.ToArray(), "amina@example.com"u8.ToArray()),
    new("tier"u8.ToArray(), "enterprise"u8.ToArray()),
], ct);
long logins = await col.HashIncrementAsync(userKey, "login_count"u8.ToArray(), delta: 1, ct);
byte[]? tier = await col.HashGetAsync(userKey, "tier"u8.ToArray(), ct);
var allFields = await col.HashGetAllAsync(userKey, ct);
await col.HashDeleteAsync(userKey, ["tier"u8.ToArray()], ct);

// --- B. Sorted Sets (leaderboards, priority queues, time-indexed queues) ---
byte[] boardKey = "zset:leaderboard"u8.ToArray();
await col.SortedSetAddAsync(boardKey,
[
    new("player:1"u8.ToArray(), 1500.0),
    new("player:2"u8.ToArray(), 2400.5),
    new("player:3"u8.ToArray(), 1900.0),
], ct);
double? score = await col.SortedSetScoreAsync(boardKey, "player:2"u8.ToArray(), ct);
long? rank = await col.SortedSetRankAsync(boardKey, "player:2"u8.ToArray(), ct); // 0-based ascending rank
var topRange = await col.SortedSetRangeByScoreAsync(boardKey, min: 1500.0, max: 3000.0, offset: 0, count: 10, ct);
await col.SortedSetRemoveAsync(boardKey, ["player:1"u8.ToArray()], ct);

// --- C. Lists (FIFO queues / LIFO stacks) ---
byte[] queueKey = "list:jobs"u8.ToArray();
await col.ListPushAsync(queueKey, ["job-1"u8.ToArray(), "job-2"u8.ToArray()], left: false, ct); // RPUSH
var preview = await col.ListRangeAsync(queueKey, start: 0, stop: -1, ct);
var popped = await col.ListPopAsync(queueKey, count: 1, left: true, ct); // LPOP

// Delete an entire collection atomically
await col.DeleteAsync(queueKey, ct);
```

---

### 4.8 Live Change Feed (CDC)

Requires `engine.EnableChangeFeed = true`. Streams every committed `Put` and `Delete` in exact LSM sequence order with optional key-prefix filtering and progress watermarks.

```csharp
using System.Text;
using Aarkam.Kdouja.SDK;

long checkpointSequence = 0; // Restore last processed sequence on restart

await foreach (var evt in client.ChangeFeed.WatchAsync(
    afterSequence: checkpointSequence,
    keyPrefix: "orders:"u8.ToArray(),
    includeProgress: true,
    cancellationToken: ct))
{
    switch (evt.Kind)
    {
        case KdoujaChangeKind.Put:
            Console.WriteLine($"[PUT seq={evt.Sequence}] {Encoding.UTF8.GetString(evt.Key)} (expires={evt.ExpiresAt})");
            break;
        case KdoujaChangeKind.Delete:
            Console.WriteLine($"[DEL seq={evt.Sequence}] {Encoding.UTF8.GetString(evt.Key)}");
            break;
        case KdoujaChangeKind.Progress:
            Console.WriteLine($"[PROGRESS] Caught up through sequence {evt.Sequence}");
            break;
    }

    checkpointSequence = evt.Sequence;
}
```

---

### 4.9 Raw Direct-I/O Page Store & Encrypted Chunk Streaming

Use `IKdoujaPageClient` for fixed-size aligned block I/O (4 KB to 1 MB pages, e.g., custom storage engines or erasure-coded stripes) and `IKdoujaStorageClient` for authenticated chunk storage (`IV` + `Tag` + CRC32).

```csharp
using Aarkam.Kdouja.SDK;

// --- A. Raw physical pages (IKdoujaPageClient) ---
KdoujaPageStoreInfo geom = await pageClient.GetPageStoreInfoAsync(ct);
Console.WriteLine($"PageSize={geom.PageSizeBytes}, DirectIO={geom.IsDirectIoActive}, Alignment={geom.AlignmentMode}");

long pageId = await pageClient.AllocatePageAsync(ct);
byte[] pageBuffer = new byte[geom.PageSizeBytes];
Random.Shared.NextBytes(pageBuffer);

await pageClient.WritePageAsync(pageId, pageBuffer, ct);
byte[] readBack = await pageClient.ReadPageAsync(pageId, ct);
await pageClient.ReleasePageAsync(pageId, ct); // Return page to free list

// Contiguous multi-page allocation
long firstPage = await pageClient.AllocatePagesAsync(count: 16, ct);

// --- B. Encrypted Chunk Streaming (IKdoujaStorageClient) ---
KdoujaChunkWriteResult writeRes = await storageClient.StoreChunkAsync(
    fileId: "file-987",
    chunkIndex: 0,
    ciphertext: encryptedBytes,
    iv: nonce12Bytes,
    tag: gcmTag16Bytes,
    cancellationToken: ct);

await foreach (var chunk in storageClient.RetrieveChunkAsync("file-987", chunkIndex: 0, ct))
{
    // Decrypt chunk.Ciphertext using chunk.Iv and chunk.Tag
}
```

---

### 4.10 Heavy-Scale Multi-Volume Pools, Direct I/O & Hot Volume Operations

Configure tiered `LocalNvme` → `LocalJbod` → `RemoteNvmeOf` pools with split WAL/SSTables, 4Kn Direct I/O, bounded open-handle LRU cache, and the 3-tier proactive disk-space guard (`80% Warning` / `90% WriteRejected` / `95% CriticalReadOnly`).

```csharp
using Aarkam.Kdouja.SDK;
using Aarkam.Kdouja.SDK.Embedded;

// Startup configuration
builder.Services.AddKdouja(opts =>
    {
        opts.Mode = KdoujaMode.Embedded;
        opts.Embedded.BaseDirectory = "/var/lib/kdouja/meta";
    })
    .WithScalability(scale =>
    {
        scale.Profile = KdoujaScalabilityProfile.HeavyScale; // DirectIO=true, Aligned4K, 256MB prealloc, 64MB MemTable
        scale.WalDirectory = "/mnt/nvme0/wal";
        scale.SstablesDirectory = "/mnt/nvme0/sstables";
        scale.MaxOpenSegmentHandles = 2048;
        scale.EnableDiskSpaceGuard = true;
        scale.AddVolume("nvme0", "/mnt/nvme0/pages", KdoujaVolumeTier.LocalNvme, weight: 200);
        scale.AddVolume("jbod0", "/mnt/jbod0/pages", KdoujaVolumeTier.LocalJbod, weight: 100);
    })
    .UseEmbedded();
```

Live runtime management via `IKdoujaVolumeManager` (zero restart required):

```csharp
// Subscribe to 3-tier disk pressure transitions
volumeManager.PressureChanged += status =>
    Console.WriteLine($"Volume {status.VolumeId} pressure -> {status.PressureLevel} ({status.UsedRatio:P1} used)");

// Hot-add a new overflow volume online
volumeManager.AddVolume(new KdoujaVolumeOptions
{
    VolumeId = "nvmeof-1",
    DirectoryPath = "/mnt/nvmeof/pages",
    Tier = KdoujaVolumeTier.RemoteNvmeOf,
    Weight = 50
});

// Mark an aging drive read-only (draining — existing pages stay readable, new writes route elsewhere)
volumeManager.SetVolumeReadOnly("jbod0", readOnly: true);

// Inspect aggregate pool health
KdoujaStorageHealthInfo health = volumeManager.GetStorageHealth();
Console.WriteLine($"Pressure={health.OverallPressureLevel}, Handles={health.OpenSegmentHandles}/{health.MaxOpenSegmentHandles}, DirectIO={health.IsDirectIoActive}");
```

---

### 4.11 Encryption at Rest (WAL + SSTables & Blob Files)

- **Default:** Every WAL record, change-feed log, and stream is encrypted with AES-256-GCM using an auto-generated 256-bit CSPRNG key (`.kdouja_wal.key`) or your provided 64-char hex key / passphrase (`opts.WalEncryptionKey`).
- **Full SSTable & Blob Encryption at Rest (Store Format 6):**

```csharp
builder.Services.AddKdoujaEmbedded(
    opts =>
    {
        opts.BaseDirectory = "/var/lib/myapp/kdouja";
        // Supply 64-character hex 256-bit key from a secret manager (keep outside data directory)
        opts.WalEncryptionKey = Environment.GetEnvironmentVariable("MYAPP_KDOUJA_WAL_KEY");
    },
    engine =>
    {
        engine.ManifestFormatVersion = 6;
        engine.EncryptFilesAtRest = true; // Seals every SSTable block, bloom filter, index, blob, and manifest table key
    });
```

> [!WARNING]
> Once a store uses Format 6 (`EncryptFilesAtRest = true`), **never lose or rotate the WAL encryption key** without first exporting/re-ingesting, as SSTable and blob file keys are HKDF-derived from it. Vector index/graph files and raw `PageStore` pages should still reside on an OS-encrypted volume (BitLocker / LUKS) if at-rest encryption is required for them.

---

### 4.12 Maintenance, Tier Handover, OpenTelemetry & ASP.NET Core Health Checks

```csharp
// 1. Operational maintenance & metrics
await client.FlushAsync(ct);   // Flush active MemTable to L0 SSTable
await client.CompactAsync(ct); // Run manual SSTable compaction

KdoujaMetrics metrics = await client.GetMetricsAsync(ct);
Console.WriteLine($"Seq={metrics.CurrentSequenceNumber}, SSTables={metrics.ActiveSstables}, BloomHit={metrics.BloomFilterHitRate:P1}");

// 2. Clean Embedded -> Standalone (kdoujad) handover:
// Flushes MemTables, writes portable manifest filenames, purges replayed WALs, updates KDOUJA_META.json.
await client.PrepareForHandoverAsync(ct);
```

ASP.NET Core `/healthz` readiness probe (`Aarkam.Kdouja.SDK.AspNetCore`) + OpenTelemetry:

```csharp
using Aarkam.Kdouja.SDK.AspNetCore;

builder.Services.AddKdouja(builder.Configuration)
    .UseEmbedded()
    .WithTelemetry(); // Emits ActivitySource & Meter "Aarkam.Kdouja.SDK"

builder.Services.AddHealthChecks()
    .AddKdoujaHealthCheck(name: "kdouja", tags: ["ready", "storage"]);
// Automatically reports:
// - Healthy:   disk < 80% & valid license
// - Degraded:  disk 80%..89% (Warning watermark)
// - Unhealthy: disk >= 90% (WriteRejected / CriticalReadOnly) OR license write-locked
```

---

### 4.13 Error Handling Reference

Always catch the normalized SDK exceptions when writing production code:

```csharp
try
{
    await client.PutStringAsync("k", "v", sync: true, ct);
}
catch (KdoujaLicenseException licEx)
{
    // Expired trial, missing/invalid .arkbundle, revoked CRL, or hardware mismatch.
    // Note: Reads remain open for backup/recovery!
    Console.Error.WriteLine($"License error ({licEx.LicenseStatus}) on node {licEx.NodeFingerprint}: {licEx.SuggestedAction}");
}
catch (KdoujaStorageExhaustedException diskEx)
{
    // Disk-space guard crossed 90% WriteRejected or 95% CriticalReadOnly watermark.
    // Free space, delete old keys, or hot-add a volume via IKdoujaVolumeManager.AddVolume().
    Console.Error.WriteLine($"Storage pressure: {diskEx.Message}");
}
catch (KdoujaSdkException sdkEx)
{
    // General engine or type mismatch error (e.g., WRONG_TYPE on collection/counter key).
    Console.Error.WriteLine($"Kdouja error: {sdkEx.Message}");
}
```
