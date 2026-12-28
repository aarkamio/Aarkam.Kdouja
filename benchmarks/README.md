# Kdouja SAT — Verified Performance & Reliability Benchmarks

> **Sovereign, Single-Node AI Vector, KV & Direct-I/O Storage Engine**
> Every benchmark artifact in [`results/`](./results/) is an unmodified raw test output produced on **commodity 8-logical-processor hardware** (.NET 8.0 / .NET 10.0 Server GC, AVX2 SIMD & AES-NI) — proving that enterprise-grade AI RAG, atomic ACL enforcement, erasure-coded durability, and AES-256-GCM encryption at rest do not require multi-cluster sprawl or hundreds of gigabytes of RAM.

---

## Executive Highlights

| Benchmark Suite | Scale & Workload | Headline Verified Result | Raw Artifact |
| :--- | :--- | :--- | :--- |
| **DiskANN 1536d Vectors (OpenAI-scale)** | 1,000,000 × 1536-dim vectors (6.29 GB raw / 8.19 GB graph) | **0.969 recall@10** · **9.9 ms p50** (1t) · **367–418 QPS** (8–16t) · **304 MB RAM** | [`1.4.6/graph1536-r1.txt`](./results/1.4.6/graph1536-r1.txt) |
| **DiskANN 128d High-Scale Vectors** | 10,000,000 × 128-dim vectors (5.56 GB raw / 6.83 GB graph) | **55,036 vec/s ingest** · **471 QPS** (8t, 15.0 ms p50) · **596 MB RAM** | [`1.4.6/graph128-r1.txt`](./results/1.4.6/graph128-r1.txt) |
| **Atomic ACL + Vector RAG Stress Test** | 1,000,000 docs (body + ACL + vector), 300s concurrent writes + reads | **54,277 searches (542,770 results)** across **17,557 live ACL mutations** · **0 stale results** | [`1.4.7/acl-r1.txt`](./results/1.4.7/acl-r1.txt) |
| **AES-256-GCM Encryption at Rest (Linux)** | 1,000,000 × 100B & 200,000 × 4KB random incompressible keys | **181,761 puts/s** · **214,814 gets/s** · **316–789 MB/s scan** · **0.4% disk overhead** | [`1.5.0/atrest-100b-linux-net10.0.txt`](./results/1.5.0/atrest-100b-linux-net10.0.txt) |
| **4+2 Erasure-Coded PageStore** | 200,000 × 4KB pages across 6 volumes, 2-volume failure + rebuild | **126,907 pages/s read** (`1.09×` plain) · **59,047 pages/s** with 2 volumes lost · **8.5s rebuild** | [`1.4.9/erasure-net10.0.txt`](./results/1.4.9/erasure-net10.0.txt) |
| **Multi-Shard Failover & Soak Test** | 3 shards × 3 `kdoujad` daemons, live leader kill & replacement | **265,040 writes (795,120 replica copies)** · **2.12s leader failover** · **0 lost writes** | [`1.4.9/soak-net10.0.txt`](./results/1.4.9/soak-net10.0.txt) |

---

## 1. DiskANN SIMD Vector Search (Eliminating the RAM Vector Tax)

Traditional in-memory vector databases require 6–12 GB+ of DRAM for 1M 1536-dim float32 embeddings. Kdouja SAT stores the DiskANN graph on Direct-I/O NVMe pages with AVX2 hardware population count and product-quantization gathers, keeping RAM usage at **304 MB for 1M × 1536d** and **596 MB for 10M × 128d**.

### 1,000,000 × 1536-dim Vectors (`results/1.4.6/graph1536-r1.txt`)
- **Hardware / Runtime:** 8 logical processors, .NET Server GC, AVX2 256-bit SIMD kernels
- **Ingest:** 1,000,000 vectors in **130.6 s** (`7,660 vectors/s`), 6.29 GB store
- **Graph Footprint:** 8.19 GB on disk, **304 MB in RAM** (10,000 nodes cached)

| Configuration | Threads | Recall@10 | Mean Latency | p50 Latency | p99 Latency | Throughput |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| Graph (L=100, beam=16) | 1 | **0.969** | 10.5 ms | **9.9 ms** | 17.9 ms | — |
| Graph (L=100, beam=16) | 8 | **0.969** | — | 20.5 ms | 38.9 ms | **367 QPS** |
| Graph (L=100, default) | 16 | 0.930 | — | 34.7 ms | 67.6 ms | **418 QPS** |
| Graph (L=200) | 1 | **0.980** | 23.1 ms | 21.3 ms | 41.0 ms | — |
| Filtered Search (1% selectivity, graph) | 1 | **0.965** | 90.3 ms | 81.1 ms | 156.4 ms | — |

### 10,000,000 × 128-dim Vectors (`results/1.4.6/graph128-r1.txt`)
- **Ingest:** 10,000,000 vectors in **181.7 s** (**55,036 vectors/s**), 5.56 GB store
- **Graph Footprint:** 6.83 GB on disk, **596 MB in RAM** (100,000 nodes cached)
- **8-Thread Throughput (L=100):** **471 QPS** at `0.900 recall@10`, **15.0 ms p50**, **32.2 ms p99**

---

## 2. Atomic ACL + Vector RAG — Zero Stale Permissions (`results/1.4.7/acl-r1.txt`)

In fragmented multi-cluster stacks (separate SQL/IAM DB + separate Vector DB), revoking a user's document ACL creates a synchronization lag where AI RAG pipelines leak unauthorized chunks. Kdouja SAT writes **document body + ACL + vector embedding in a single atomic MVCC batch**.

- **Ingest:** 1,000,000 documents (body + ACL + 128d vector) in **27.2 s** (**36,821 docs/s**)
- **300-Second Concurrent Stress Test (4 ACL writers + 8 concurrent searchers):**
  - **17,557 live ACL mutations** while executing **54,277 vector searches (542,770 returned results)**
  - **Mean Latency:** 44.23 ms (`p99 117.40 ms`) · **181 searches/s**
  - **Stale / Unauthorized Results:** **`0` (100% Gate Met)**

---

## 3. AES-256-GCM Encryption at Rest (`results/1.5.0/`)

Tested on Linux (.NET 10.0, AES-NI enabled) with **random incompressible payloads**, 4 concurrent writers (batches of 100), 4 readers, and a constrained 4 MB block cache (best of 3 rounds):

| Workload | Metric | Encryption OFF | Encryption ON (AES-256-GCM) | Ratio (ON / OFF) |
| :--- | :--- | :---: | :---: | :---: |
| **1,000,000 × 100B keys** | Puts/s (with flushes) | 173,083 | **181,761** | `1.05×` |
| **1,000,000 × 100B keys** | Random Gets/s | 301,522 | **214,814** | `0.71×` |
| **1,000,000 × 100B keys** | Full Scan | 401 MB/s | **316 MB/s** | `0.79×` |
| **1,000,000 × 100B keys** | On-Disk Size | 124.4 MiB | **124.8 MiB** | **`1.004×` (+0.4%)** |
| **200,000 × 4KB keys** | Puts/s (with flushes) | 6,626 | **6,725** | `1.01×` |
| **200,000 × 4KB keys** | Random Gets/s | 49,519 | **46,207** | `0.93×` |
| **200,000 × 4KB keys** | Full Scan | 1,745 MB/s | **789 MB/s** | `0.45×` |
| **200,000 × 4KB keys** | On-Disk Size | 800.9 MiB | **804.0 MiB** | **`1.004×` (+0.4%)** |

*Every value verified byte-for-byte on readback in both stores. Windows `.NET 8.0` and `.NET 10.0` runs are also included in [`results/1.5.0/`](./results/1.5.0/).*

---

## 4. 4+2 Erasure-Coded PageStore & Multi-Shard Failover (`results/1.4.9/`)

### 4+2 Erasure-Coded PageStore (`erasure-net10.0.txt`)
- **Dataset:** 200,000 × 4,096-byte pages across 6 volumes, 8 writers
- **Read Throughput (Healthy):** **126,907 pages/s** (`1.09×` plain single-volume store)
- **Degraded Read (2 of 6 Volumes Lost):** **59,047 pages/s** (66,667 pages decoded on-the-fly)
- **Volume Rebuild:** 100,000 stripes (392 MiB) rebuilt in **8.5 s**; full 2-volume fault tolerance restored
- **Storage Overhead:** **1.51 bytes per byte** (vs. `3.00×` for 3-way replication) · **100% integrity verified**

### Multi-Shard Cluster Soak & Leader Failover (`soak-net10.0.txt`)
- **Topology:** 3 shards × 3 `kdoujad` daemons (9 active + 1 replacement), 6 writers per shard
- **Throughput:** **2,053 calls/s** across 3 shards (`p50 8.64 ms`, `p99 20.91 ms`)
- **Live Leader Kill Under Load:** Secondary promoted in **2.12 s**; shard resumed writes in **2.67 s** (`0` unacknowledged calls)
- **Empty-Drive Replacement Catch-Up:** Caught up to sequence `85,511` in **1.8 s**
- **Durability Audit:** **265,040 acknowledged writes** verified across all **795,120 replica copies** — **`lost: 0`**

---

## Evaluate on Your Own Hardware

- **30-Day Free Trial (Kdouja SAT):** [https://aarkam.io/subscriptions](https://aarkam.io/subscriptions)
- **Request an Air-Gapped Enterprise PoC / Architecture Review:** [https://aarkam.io/EnterprisePoC](https://aarkam.io/EnterprisePoC)
- **Documentation & Quickstart:** [https://aarkam.io/docs](https://aarkam.io/docs)
