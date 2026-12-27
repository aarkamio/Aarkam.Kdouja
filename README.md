# Aarkam.Kdouja (Storage Engine v1.5.3)

> **Beta release (`v1.5.3`), with a 30-day evaluation.** A new installation runs as an evaluation until a licence is applied; it works fully offline and sends no telemetry. For commercial activation see the **[Aarkam Wiki — Licensing & Activation](https://aarkam.io/wiki/installation/sovereign-licensing-arkbundle-vs-arklic)**.

[![Status: Beta](https://img.shields.io/badge/Status-Beta%20v1.5.3-orange.svg?style=for-the-badge)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Version](https://img.shields.io/badge/version-kdouja--v1.5.3-blue.svg?style=for-the-badge&logo=semver)](https://github.com/aarkamio/Aarkam.Kdouja)
[![Docker Image](https://img.shields.io/badge/docker-aarkam%2Faarkam.kdouja-2496ED.svg?style=for-the-badge&logo=docker)](https://hub.docker.com/r/aarkam/aarkam.kdouja)
[![.NET](https://img.shields.io/badge/.NET-8.0%20(LTS)%20%7C%2010.0-512BD4.svg?style=for-the-badge&logo=dotnet)](https://dotnet.microsoft.com/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20x64%20%7C%20Linux%20x64-teal.svg?style=for-the-badge&logo=linux)]()

**Aarkam.Kdouja** is a multi-model storage engine written in C# for .NET 8 and .NET 10: an LSM tree with an encrypted write-ahead log and a Direct I/O page store, holding **keys and values, hashes, sorted sets, lists, streams with consumer groups, time series and vectors** in one process and one data folder.

Use it **inside your application** (like RocksDB or SQLite) through the NuGet packages, or as a **server** (`kdoujad`) with the `kdouja` CLI, on Windows, Linux or in Docker (`aarkam/aarkam.kdouja:v1.5.3`).

> **v1.5.3 documentation:** [Release Notes](./V-1.5.3/RELEASE_NOTES.md) · [Installation Guide](./V-1.5.3/INSTALLATION_GUIDE.md) · [CLI Commands Guide](./V-1.5.3/COMMANDS_GUIDE.md) · [Docker Guide](./V-1.5.3/DOCKER_README.md) · [Multi-Language Integration](./MULTI_LANGUAGE_INTEGRATION_GUIDE.md)

---

## ✨ What's New Since `v1.3.9`

- **Vector search (`1.4.0`–`1.4.4`)**: quantized, binary, hybrid, exact and graph-based search, filters by id prefix and by ACL, vectors written with their documents in one batch (`kdouja vector`, `VectorService`).
- **Time-series queries (`1.4.6`)**: every series of a metric matched by tags, bucketed `count/sum/min/max/avg/first/last`, series combined (`kdouja ts query`).
- **Bulk ingest and export (`1.4.1`, `1.4.5`, `1.4.7`)**: sorted NDJSON, CSV or Parquet files built into tables and installed at once; parallel, consistent export to NDJSON or Parquet.
- **Encryption at rest (`1.5.0`)**: tables and blob files encrypted (opt-in), besides the WAL, change log and streams; `1.5.2` asks for the key to be kept apart from the data.
- **Clustering preview (`1.4.8`–`1.4.9`)**: replication on the change feed with manual promotion and fencing, a fixed shard map, and an erasure-coded page store.
- **Clear start-up errors (`1.5.3`)**: a start the daemon refuses ends with one line naming the reason and exit code 78.
- **Linux without root (`1.5.1`)**: the evaluation and licence work for a service account with no root rights.
- **Full .NET SDK (`Aarkam.Kdouja.SDK 1.5.3`)**: typed clients for streams, collections, time series, vectors, the change feed, counters and compare-and-swap, embedded or remote.

The whole list since `v1.1.0`, by area, is in the [release notes](./V-1.5.3/RELEASE_NOTES.md).

---

## ✅ Supported Configurations

| Configuration | Status |
| :--- | :--- |
| Single server or embedded engine: every data model, backups, encryption at rest, bulk data | **Production** |
| Windows x64, Linux x64 (glibc), Docker (Linux image); .NET 8 and .NET 10 applications | **Supported** |
| Replication, shards, erasure-coded page store | **Preview** (evaluation and staging) |

Not covered yet: automatic failover, resharding, replication of streams and ingested tables, long-duration multi-machine soak. Details: [release notes, section 4](./V-1.5.3/RELEASE_NOTES.md#4-supported-configurations).

---

## 🚀 1. Embedded in a .NET Application

```bash
dotnet add package Aarkam.Kdouja.SDK --version 1.5.3
dotnet add package Aarkam.Kdouja.SDK.Embedded --version 1.5.3   # the engine in your process
# or: dotnet add package Aarkam.Kdouja.SDK.Remote --version 1.5.3   # a client of kdoujad
```

```csharp
using Aarkam.Kdouja.SDK;
using Aarkam.Kdouja.SDK.Embedded;

builder.Services.AddKdoujaEmbedded(
    opts => opts.BaseDirectory = "/var/lib/myapp/kdouja",
    engine => { engine.ManifestFormatVersion = 2; engine.EnableStreams = true; engine.EnableChangeFeed = true; });

var kdouja = app.Services.GetRequiredService<IKdoujaClient>();

await kdouja.PutStringAsync("greeting", "hello");
long visits = await kdouja.IncrementAsync("visits");
long offset = await kdouja.Streams.AppendAsync("orders", "order-1001"u8.ToArray(), """{"total":42}"""u8.ToArray());
await kdouja.Vectors.CreateAsync("docs", dimension: 384);
```

The low-level engine is also available directly: `Aarkam.Kdouja.Engine 1.5.3`.

---

## 🛠️ 2. Server (`kdoujad`) and CLI (`kdouja`)

Download `kdouja-v1.5.3-win-x64.zip` or `kdouja-v1.5.3-linux-x64.zip` from [`V-1.5.3/`](./V-1.5.3/), check it against `SHA256SUMS.txt`, and run the installer it contains (`install-kdouja.ps1` / `install-kdouja.sh`); the [installation guide](./V-1.5.3/INSTALLATION_GUIDE.md) goes step by step.

```bash
kdouja health --json
kdouja put "config:mode" "production"
kdouja get "config:mode"
kdouja stream append orders '{"id":1001}' --key order-1001
kdouja ts add "cpu{host=web-1}" 0.42
kdouja vector search docs 0.1,0.2,0.3 -k 5
kdouja backups create --repo nightly
```

Ports: `7777` (HTTP: health, metrics, management API) and `57777` (HTTPS and gRPC). The daemon listens on loopback only until an API key is set.

---

## 🐳 3. Docker

```bash
docker run -d --name kdouja-server \
  -p 127.0.0.1:7777:7777 -p 57777:57777 \
  -v kdouja-data:/var/lib/kdouja \
  -e KDOUJA_API_KEY="<a long random secret>" \
  aarkam/aarkam.kdouja:v1.5.3
```

Or `docker compose up -d` with the [`docker-compose.yml`](./docker-compose.yml) here. Every variable: [Docker guide](./V-1.5.3/DOCKER_README.md).

---

## 🔐 4. Licence Activation

```bash
kdouja license fingerprint --table                 # send the fingerprint to Aarkam
kdouja license inspect --bundle ./kdouja.arkbundle  # check the bundle you receive
kdouja license apply --bundle ./kdouja.arkbundle    # applied without a restart
kdouja license status --table
```

Embedded applications pass the bundle to the SDK (`.WithActivation(...)` or `KdoujaEmbeddedOptions`); see the installation guide, section 7.

---

## 📂 Repository Layout

| Path | Contents |
| :--- | :--- |
| `V-1.5.3/` | Current release: archives, checksums, installers and guides |
| `V-1.0.1/` … `V-1.5.2/` | Earlier releases |
| `protos/` | gRPC contracts of `kdoujad` (`kdouja.proto`, `kdouja_cli.proto`) for clients in other languages |
| `Dockerfile.release`, `entrypoint.sh`, `docker-compose.yml` | The container image and an example deployment |

---

## 📜 License

This software is governed by the **Aarkam Sovereign Commercial Enterprise Software License Agreement (ASCEL-v1.0)**. See `LICENSE` for details. For commercial licensing inquiries, contact [support@aarkam.io](mailto:support@aarkam.io).
