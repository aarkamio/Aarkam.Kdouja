# Aarkam Kdouja CLI — Complete Commands Guide (`v1.1.0`)

> **Applies to:** `kdouja` / `kdouja-cli` (`v1.1.0`)  
> **Runtime:** Self-Contained `.NET 10.0` (binaries) & `.NET 8.0 LTS / .NET 10.0` (NuGet CLI tool)  
> **Platforms:** Windows x64, Linux x64, macOS, Docker (`aarkam/aarkam.kdouja:v1.1.0`)  
> **Default Daemon Ports (Aarkam V2 Matrix `N=7`):** HTTP `7777` / HTTPS & gRPC `57777`

This guide is the authoritative command-line reference for **Kdouja CLI (`kdouja`)** — the administrative, diagnostics, backup/recovery, integrity verification, data migration, sovereign licensing, and benchmarking tool for the **Aarkam.Kdouja** standalone LSM-Tree and Direct-I/O `.aarkam` PageStore storage engine.

> [!NOTE]
> On systems installed with `install-kdouja.ps1` (Windows) or `install-kdouja.sh` (Linux), both `kdouja` and `kdouja-cli` invoke the exact same binary and accept identical arguments. Both installers auto-select the highest-ranked non-OS storage volume (`NVMe → SSD → Virtual → HDD` by default, or `Capacity` mode) and export `KDOUJA_BASE_DIRECTORY` and `KDOUJA_ENDPOINT=http://localhost:7777` globally. See [V-1.1.0/INSTALLATION_GUIDE.md](./V-1.1.0/INSTALLATION_GUIDE.md) for all installer shell parameters.

---

## Table of Contents

1. [Quick Reference Matrix](#1-quick-reference-matrix)
2. [Global Options & Output Formats](#2-global-options--output-formats)
3. [Zero-Trust Authentication Guard, Daemon Bridge & Lock Behavior (v1.1.0)](#3-zero-trust-authentication-guard-daemon-bridge--lock-behavior-v110)
4. [Authentication Commands (`auth`)](#4-authentication-commands-auth)
5. [Key-Value Operations (`kv` & Direct Shortcuts)](#5-key-value-operations-kv--direct-shortcuts)
6. [Engine Diagnostics & Metrics (`info` / `stats`)](#6-engine-diagnostics--metrics-info--stats)
7. [Live Daemon Health Probe (`health` / `ping`)](#7-live-daemon-health-probe-health--ping)
8. [Effective Configuration Inspector (`config`)](#8-effective-configuration-inspector-config)
9. [Storage Integrity Verification (`verify` / `check`)](#9-storage-integrity-verification-verify--check)
10. [Sovereign Backup & Restore (`backup` / `restore`)](#10-sovereign-backup--restore-backup--restore)
11. [Bulk Data Migration (`export` / `import`)](#11-bulk-data-migration-export--import)
12. [PageStore Secured Storage Inspector (`pages`)](#12-pagestore-secured-storage-inspector-pages)
13. [Manual Compaction (`compact`)](#13-manual-compaction-compact)
14. [Performance Benchmarking (`bench`)](#14-performance-benchmarking-bench)
15. [SSTable Physical Inspector (`dump-sst` / `sst`)](#15-sstable-physical-inspector-dump-sst--sst)
16. [Sovereign Licensing & Unified Node Fingerprinting (`license`)](#16-sovereign-licensing--unified-node-fingerprinting-license)
17. [Interactive REPL Shell (`repl` / `shell`)](#17-interactive-repl-shell-repl--shell)
18. [On-Disk Storage Layout & `.aarkam` Segments](#18-on-disk-storage-layout--aarkam-segments)
19. [Environment Variables Reference](#19-environment-variables-reference)
20. [Standardized Exit Codes](#20-standardized-exit-codes)
21. [Docker CLI Usage & Production Automation Recipes](#21-docker-cli-usage--production-automation-recipes)

---

## 1. Quick Reference Matrix

| Command | Aliases | Auth Required | Safe While `kdoujad` Runs? | Description |
| :--- | :--- | :---: | :---: | :--- |
| `kdouja` | — | No* | Yes | Launches interactive REPL shell when called with no arguments |
| `kdouja --version` | — | No | Yes | Prints clean semantic version (`1.1.0`); must be standalone root flag |
| `kdouja --help` | `-h`, `-?`, `/?` | No | Yes | Prints root or subcommand usage help |
| `kdouja auth login` | — | No | Yes | Authenticates operator session (password or registered PEM key) |
| `kdouja auth logout` | — | No | Yes | Invalidates and deletes encrypted `~/.kdouja/credentials.json` |
| `kdouja auth status` | — | No | Yes | Displays active session identity, tenant, roles, endpoint, and expiry |
| `kdouja auth whoami` | — | No | Yes | Prints authenticated username, tenant, and roles |
| `kdouja kv put` | `kdouja put` | Yes | **Yes** (Auto Daemon Bridge) | Inserts or updates a UTF-8 key-value record |
| `kdouja kv get` | `kdouja get` | Yes | **Yes** (Auto Daemon Bridge) | Retrieves a value by key |
| `kdouja kv delete` | `delete`, `del`, `kv del` | Yes | **Yes** (Auto Daemon Bridge) | Writes a deletion tombstone for a key |
| `kdouja kv scan` | `kdouja scan` | Yes | **Yes** (Auto Daemon Bridge) | Scans lexicographically ordered key-value records |
| `kdouja kv count` | — | Yes | **Yes** (Auto Daemon Bridge) | Counts keys and total value bytes in an optional inclusive range |
| `kdouja info` | `kdouja stats` | Yes | **Yes** (Live Bridge / RO) | Displays paths, metrics, SSTables, WAL, and `.aarkam` segments |
| `kdouja health` | `kdouja ping` | Yes | **Yes** (HTTP Probe) | Checks live `kdoujad` `/healthz`, latency, version, and license state |
| `kdouja config` | — | Yes | **Yes** (Lock-Free) | Displays resolved effective paths, env overrides, and engine tuning |
| `kdouja verify` | `kdouja check` | Yes | **Yes** (Read-Only) | Validates SSTables, WAL readability, `.aarkam` alignment, and license |
| `kdouja backup` | — | Yes | **Yes** (Read-Share) | Creates a SHA-256 verified `.zip` database backup archive |
| `kdouja restore` | — | Yes | Target must be idle | Verifies SHA-256 manifest, blocks Zip-Slip, and restores backup archive |
| `kdouja export` | — | Yes | No (Exclusive Lock) | Streams key-value records to a portable NDJSON file |
| `kdouja import` | — | Yes | No (Exclusive Lock) | Bulk-imports NDJSON records via atomic `WriteBatch` commits |
| `kdouja pages list` | — | Yes | **Yes** (Lock-Free) | Lists `.aarkam` PageStore segments, sizes, and 512B alignment |
| `kdouja compact` | — | Yes | **Yes** (Auto Daemon Bridge) | Triggers a manual SSTable merge compaction pass |
| `kdouja bench` | — | Yes | Uses own `--dir` | Runs parallel write ingestion and point-lookup benchmarks |
| `kdouja dump-sst` | `kdouja sst` | Yes | **Yes** (Read-Only) | Inspects an individual `.sst` file's level, size, and key boundaries |
| `kdouja license status` | — | No | **Yes** (Lock-Free) | Inspects license state, trial expiry, node lock, and `HMAC-V3` audit seal |
| `kdouja license fingerprint` | `probe`, `node-id` | No | **Yes** (Lock-Free) | Extracts unified Aarkam V2 Node Fingerprint (`ARK-{15B36}-{8}-{8}-{8}`) |
| `kdouja license apply` | — | No | **Yes** | Registers and seals an Aarkam-signed `.arkbundle` / `.arklic` |
| `kdouja license reaudit` | — | No | **Yes** | Re-audits node hardware against registered license and reseals |
| `kdouja license inspect` | — | No | **Yes** (Offline) | Verifies an activation bundle offline and checks node compatibility |
| `kdouja repl` | `shell`, `interactive` | Yes | Depends on command | Starts the interactive administrative REPL shell |

*\*Running `kdouja` with no arguments enters the REPL immediately; every protected command typed inside the REPL enforces authentication through `AuthGuard`.*

---

## 2. Global Options & Output Formats

All global options are **recursive** and may be placed before or after any subcommand.

| Option | Short / Alias | Type | Default | Description |
| :--- | :--- | :--- | :--- | :--- |
| `--json` | — | `bool` | `false` | Output results as indented JSON |
| `--yaml` | — | `bool` | `false` | Output results as YAML |
| `--table` | — | `bool` | `false` | Format output as an aligned terminal table (default) |
| `--output-format` | `--format` | `enum` | `null` | Explicit format: `Table`, `Json`, `Yaml`, `Ndjson`, or `Csv` |
| `--output` | `-o` | `FILE` | `null` | Write command output directly to a file path instead of `stdout` |
| `--verbose` | `-v` | `bool` | `false` | Enable verbose diagnostic logging and operation timings *(does NOT bypass auth)* |
| `--quiet` | `-q` | `bool` | `false` | Suppress headers, banners, and non-essential status messages |
| `--timeout` | `-t` | `int` | `30` | Maximum operation execution timeout in seconds |
| `--log-file` | `-l` | `FILE` | `null` | Write structured Serilog diagnostic logs to the specified file path |
| `--log-level` | — | `LEVEL` | `null` | Minimum log level: `Verbose`, `Debug`, `Information`, `Warning`, `Error`, `Fatal` |
| `--help` | `-h`, `-?`, `/?` | — | — | Show help and usage information for the root or subcommand |
| `--version` | — | — | — | Show the clean semantic CLI version (`1.1.0`) and exit |

### Format Resolution Precedence
1. `--output-format` / `--format` *(highest priority)*
2. `--json`
3. `--yaml`
4. `--table` *(default when no format flag is specified)*

### Global Option Examples
```bash
# Export engine diagnostics as JSON to a report file
kdouja info --json -o ./reports/engine-info.json

# Stream scanned records as newline-delimited JSON (NDJSON)
kdouja scan --start "user:" --limit 500 --format Ndjson

# Export scanned keys to CSV for spreadsheet auditing
kdouja scan --start "user:" --output-format Csv -o ./users.csv

# Run compaction with Debug logs written to a file
kdouja compact --dir /mnt/nvme/aarkam/kdouja --verbose --log-level Debug --log-file ./compact.log

# Suppress banners for shell scripting
kdouja get "app:version" --quiet
```

---

## 3. Zero-Trust Authentication Guard, Daemon Bridge & Lock Behavior (`v1.1.0`)

### Preflight Authentication Guard (`AuthGuard`)
Kdouja CLI enforces an active authenticated operator session before running **any** protected command. Only the following are exempt:
- `auth` (`login`, `logout`, `status`, `whoami`)
- `license` (`status`, `fingerprint`, `apply`, `reaudit`, `inspect`)
- Explicit help flags (`--help`, `-h`, `-?`, `/?`) and **standalone root** `kdouja --version`
- REPL meta commands (`help`, `version`, `exit`, `quit`, `q`, `clear`, `cls`)

> **v1.1.0 Security Hardening:** `-v` is strictly `--verbose` and never bypasses `AuthGuard` (e.g., `kdouja kv get foo -v` still requires authentication).

Unauthenticated invocations exit with code **`3`** (`AuthenticationFailure`) and emit a structured `ErrorEnvelope` under `--json` / `--yaml`:

```json
{
  "success": false,
  "error": {
    "code": "AUTH_REQUIRED",
    "message": "Authentication Required: You are not currently logged in.",
    "suggestedAction": "Execute 'kdouja auth login --username <user>' to establish an operator session."
  }
}
```

### Credential Store & Headless CI/CD Hardening (`v1.1.0`)
- **Encrypted Credential Store (`KDJCRED2`):** `~/.kdouja/credentials.json` (`%USERPROFILE%\.kdouja\credentials.json` on Windows) is strictly encrypted at rest using **AES-256-GCM** keyed from the host Node Fingerprint, OS username, and machine name (`0600` permissions on Linux/macOS) with **zero plaintext fallback**.
- **First-Operator-Only Bootstrap:** `~/.kdouja/operators.json` stores salted **PBKDF2-SHA512** (100,000 iterations) hashes or RSA public-key SHA-256 thumbprints. Open bootstrap registration is permitted **only when `operators.json` has zero registered operators**; once initialized, unknown usernames or unregistered PEM keys are rejected with `AUTH_FAILED` (exit `3`).
- **Session Tokens:** Node-bound `kdj_v1_...` tokens valid for **7 days**.
- **Verified Headless CI/CD Auth:** Setting `KDOUJA_TOKEN` is accepted **only** when `KDOUJA_API_KEY` is also configured and `KDOUJA_TOKEN` matches `KDOUJA_API_KEY` in constant time (`CryptographicOperations.FixedTimeEquals`). Arbitrary tokens are rejected.

### Transparent Daemon Bridge & `DirectoryLock` Behavior
When `kdoujad` (`KdoujaServer` Windows Service / `kdoujad.service`) is running, it holds an exclusive OS lock on `<BaseDirectory>/LOCK` to protect LSM consistency.

- **Auto Daemon Bridge (`DaemonBridgeClient`):** When `kv put`, `kv get`, `kv delete`, `kv scan`, `kv count`, `compact`, or `info` detects `StorageLockException`, the CLI transparently forwards the operation over HTTP to `KDOUJA_ENDPOINT` (default `http://localhost:7777`) via `/api/v1/kv/*`, `/api/v1/compact`, and `/api/v1/metrics` — **automatically attaching `x-api-key: $KDOUJA_API_KEY`** when configured. *(In `v1.1.0`, `kdoujad` also exposes authenticated HTTP license endpoints at `GET /api/v1/license/status` and `POST /api/v1/license/apply`.)*
- **Lock-Free / Read-Only Commands (always safe while `kdoujad` runs):** `health`, `info`, `config`, `verify`, `backup`, `pages list`, `dump-sst`, `license *`, `auth *`.
- **Direct Exclusive-Lock Commands (stop `kdoujad` first or target an offline `--dir`):** `export`, `import`, `restore` (target directory must be idle).

---

## 4. Authentication Commands (`auth`)

Manage operator authentication, encrypted `KDJCRED2` sessions, and active identity context.

### `kdouja auth login`
Authenticates an operator via password or registered PEM private key and persists the encrypted 7-day local session.

**Syntax:**
```bash
kdouja auth login --username <USER> [--password <PASS>] [--tenant <TENANT>] [--key-file <PEM>] [--endpoint <URL>]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--username` | `-u` | Yes | — | Operator username |
| `--password` | `-p` | No | *(masked prompt)* | Operator password (prompts with `*` masking when omitted interactively) |
| `--tenant` | `-t` | No | `system` | Tenant context identifier |
| `--key-file` | `-k` | No | — | Path to an Aarkam-issued PKCS#8 or RSA PEM private key |
| `--endpoint` | `-e` | No | `KDOUJA_ENDPOINT` or `http://localhost:7777` | Kdouja server daemon endpoint |

**Security Behavior (`v1.1.0`):**
- On a brand-new node (`operators.json` empty), the very first login bootstraps the initial operator with `ClusterAdmin`, `StorageOperator`, and `AuthorityOfficer` roles.
- Subsequent logins are verified against `~/.kdouja/operators.json` (PBKDF2-SHA512 for passwords, constant-time SHA-256 SPKI thumbprint match for `--key-file`). Unregistered usernames or mismatched keys fail with `AUTH_FAILED` (`3`).

**Error Codes:** `INVALID_ARGUMENTS` (`2`), `CREDENTIALS_REQUIRED` (`3`), `AUTH_FAILED` (`3`), `INVALID_KEY_FILE` (`3`), `KEY_FILE_NOT_FOUND` (`9`).

**Examples:**
```bash
# Interactive masked password login (bootstraps admin on first run)
kdouja auth login --username admin

# Non-interactive password login with custom tenant and JSON output
kdouja auth login -u admin -p "S3cur3P@ss!" --tenant prod-riyadh --json

# PKI PEM private-key login pointing at a remote daemon endpoint
kdouja auth login -u node-admin --key-file /etc/aarkam/operator.key --endpoint http://10.20.30.11:7777
```

---

### `kdouja auth logout`
Invalidates the active operator session and deletes `~/.kdouja/credentials.json`.

```bash
kdouja auth logout
kdouja auth logout --json
```

---

### `kdouja auth status`
Displays the active operator session, tenant, assigned roles, daemon endpoint, and authentication/expiration timestamps in both UTC and local time.

```bash
kdouja auth status
kdouja auth status --json
```

**Sample JSON Output:**
```json
{
  "authenticated": true,
  "username": "admin",
  "tenantId": "system",
  "roles": ["ClusterAdmin", "StorageOperator", "AuthorityOfficer"],
  "clusterEndpoint": "http://localhost:7777",
  "authenticatedUtc": "2026-12-02T03:00:00Z",
  "tokenExpiresUtc": "2026-12-09T03:00:00Z"
}
```

---

### `kdouja auth whoami`
Prints a single-line summary of the authenticated identity (`anonymous` when not logged in).

```bash
kdouja auth whoami
# Output: admin (tenant: system, roles: [ClusterAdmin, StorageOperator, AuthorityOfficer])
```

---

## 5. Key-Value Operations (`kv` & Direct Shortcuts)

Perform LSM-Tree CRUD, range scanning, and key counting against either a local database directory or a running `kdoujad` daemon (automatically bridged when `LOCK` is held).

> [!TIP]
> Top-level shortcuts exist for the four primary operations:  
> `kdouja put` ≡ `kdouja kv put` · `kdouja get` ≡ `kdouja kv get` · `kdouja delete` / `kdouja del` ≡ `kdouja kv delete` · `kdouja scan` ≡ `kdouja kv scan`.

### `kdouja put` / `kdouja kv put`
Writes or updates a UTF-8 key-value pair. Enforces pre-write license & `MaxCapacityBytes` quotas, appends to the AES-256 encrypted WAL first, then inserts into the active SkipList MemTable, returning the committed sequence number.

**Syntax:**
```bash
kdouja put <key> <value> [--dir <PATH>] [--sync]
```

| Argument / Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `<key>` | — | Yes | — | Database key (UTF-8) |
| `<value>` | — | Yes | — | Value payload (UTF-8) |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Target database directory |
| `--sync` | — | No | `false` | Force hardware `fsync` barrier on WAL commit |

**Examples:**
```bash
kdouja put "sensor:riyadh:01" '{"temp":24.5,"unit":"C"}' --sync --json
kdouja kv put "config:tier" "sovereign" --dir /mnt/nvme/aarkam/kdouja
```

**JSON Schema:** `{ "key": "sensor:riyadh:01", "valueSizeBytes": 24, "sequenceNumber": 42 }`

---

### `kdouja get` / `kdouja kv get`
Performs a point lookup across MemTable → Immutable MemTable → L0..L6 SSTables (accelerated by SIMD xxHash64 Bloom filters). **Read operations remain allowed even if a license or trial is expired.**

**Syntax:**
```bash
kdouja get <key> [--dir <PATH>]
```

**Error Codes:** `KEY_NOT_FOUND` (exit code `9`) if the key does not exist or has a deletion tombstone.  
**Examples:**
```bash
kdouja get "sensor:riyadh:01"
kdouja get "sensor:riyadh:01" --json
```
**JSON Schema:** `{ "key": "sensor:riyadh:01", "value": "{\"temp\":24.5,\"unit\":\"C\"}", "valueSizeBytes": 24 }`

---

### `kdouja delete` / `kdouja del` / `kdouja kv delete`
Appends a deletion tombstone to the WAL and MemTable. Physical disk space is reclaimed on the next compaction (`kdouja compact`).

**Syntax:**
```bash
kdouja delete <key> [--dir <PATH>] [--sync]
```

**Examples:**
```bash
kdouja delete "sensor:riyadh:01" --sync
kdouja del "temp:cache:01" --json
```
**JSON Schema:** `{ "key": "sensor:riyadh:01", "sequenceNumber": 43 }`

---

### `kdouja scan` / `kdouja kv scan`
Iterates keys in lexicographical UTF-8 byte order between optional inclusive bounds.

**Syntax:**
```bash
kdouja scan [--dir <PATH>] [--start <KEY>] [--end <KEY>] [--limit <N>]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Database directory |
| `--start` | `-s` | No | *(beginning)* | Inclusive start key |
| `--end` | `-e` | No | *(unbounded)* | Inclusive end key |
| `--limit` | `-n` | No | `100` | Maximum records to return |

**Examples:**
```bash
# Prefix range scan using '~' upper bound
kdouja scan --start "sensor:riyadh:" --end "sensor:riyadh:~" --limit 50 --table

# Export matching range directly to CSV
kdouja scan --start "user:" --end "user:~" --limit 1000 --format Csv -o ./users.csv
```

---

### `kdouja kv count`
Counts matching keys and aggregates total value bytes across an optional inclusive key range without printing values.

**Syntax:**
```bash
kdouja kv count [--dir <PATH>] [--start <KEY>] [--end <KEY>]
```

**Examples:**
```bash
kdouja kv count --start "user:" --end "user:~"
kdouja kv count --dir /mnt/nvme/aarkam/kdouja --json
```

**JSON Schema:**
```json
{
  "databasePath": "/mnt/nvme/aarkam/kdouja",
  "startKey": "user:",
  "endKey": "user:~",
  "keyCount": 1420,
  "totalValueBytes": 184320
}
```

---

## 6. Engine Diagnostics & Metrics (`info` / `stats`)

Displays base directory paths, lock state, live runtime metrics, SSTables, WAL segments, and `.aarkam` PageStore segments.

**Lock-Safe Behavior:**
- When `kdoujad` is idle, opens the engine directly and prints full metrics (sequence number, MemTable sizing, WAF/RAF, Bloom filter hit rate).
- When `kdoujad` holds `DirectoryLock`, queries `/api/v1/metrics` via the Daemon Bridge (when reachable) and inspects on-disk `.sst`, `.wal`, and `.aarkam` segments lock-free (`exit 0`).

**Syntax:**
```bash
kdouja info [--dir <PATH>] [--detailed]
kdouja stats [--dir <PATH>] [--detailed]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Database directory |
| `--detailed` | — | No | `false` | List all `.sst` files even when more than 10 exist |

**Examples:**
```bash
kdouja info
kdouja stats --detailed --json -o ./engine-stats.json
```

**Sample Output (While Daemon Is Running):**
```text
================================================================================
  Aarkam.Kdouja Engine Diagnostics — F:\Aarkam\Kdouja\data
================================================================================
  Base Data Directory         : F:\Aarkam\Kdouja\data
  PageStore (.aarkam) Dir     : F:\Aarkam\Kdouja\data\pages
  Storage Lock Status         : Active Daemon Running (Read-Only Inspection)
  Active SSTable Files        : 4
  WAL Segment Files           : 1
  PageStore (.aarkam) Files   : 2
  On-Disk Storage Footprint   : 545,259,520 bytes (520.00 MB)

  PageStore Secured Storage Segments (.aarkam) (2):
    • segment_00000000.aarkam      256.00 MB  (modified: 2026-12-01 18:10)
    • segment_00000001.aarkam      256.00 MB  (modified: 2026-12-01 18:25)
```

---

## 7. Live Daemon Health Probe (`health` / `ping`)

Probes a running `kdoujad` daemon over HTTP (`/healthz` and `/`, forwarding `x-api-key` if `KDOUJA_API_KEY` is set) to verify liveness, measure round-trip latency, and report daemon version, write/read-only state, and active license summary. Never touches disk locks.

**Syntax:**
```bash
kdouja health [--endpoint <URL>] [--timeout <SEC>]
kdouja ping [--endpoint <URL>]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--endpoint` | `-e` | No | `KDOUJA_ENDPOINT` or `http://localhost:7777` | Target `kdoujad` HTTP base URL |

**Exit Codes:**
- `0` — Daemon responded healthy (`HTTP 2xx`)
- `5` (`NetworkFailure`, `DAEMON_UNREACHABLE`) — Connection refused or host unreachable
- `6` (`Timeout`, `HEALTH_TIMEOUT`) — Probe exceeded `--timeout`
- `8` (`ClusterUnhealthy`) — Daemon responded with non-2xx health status

**Examples:**
```bash
kdouja health
kdouja ping --endpoint http://10.20.30.11:7777 --timeout 5 --json
```

**Sample JSON Output:**
```json
{
  "endpoint": "http://localhost:7777",
  "healthy": true,
  "httpStatusCode": 200,
  "latencyMs": 2.84,
  "healthMessage": "Healthy",
  "daemonVersion": "1.1.0",
  "daemonStatus": "Healthy",
  "licenseStatus": "Active",
  "licenseTier": "Sovereign Enterprise",
  "nodeFingerprint": "ARK-T7YO6FP145WWK2Z-9FFE0180-65E78C90-46AB5FFE"
}
```

---

## 8. Effective Configuration Inspector (`config`)

Resolves and displays the effective CLI and engine configuration — including **which source** (`--dir` flag, `KDOUJA_BASE_DIRECTORY` env var, or default) provided `BaseDirectory` — without opening or locking the database.

**Syntax:**
```bash
kdouja config [--dir <PATH>]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--dir` | `-d` | No | *(auto-resolved)* | Optional directory override to preview resolved subpaths |

> **Security Note:** `kdouja config` never prints raw WAL encryption keys, API keys, or session tokens; it reports only whether an environment override is active.

**Examples:**
```bash
kdouja config
kdouja config --dir /mnt/nvme/aarkam/kdouja --json
```

---

## 9. Storage Integrity Verification (`verify` / `check`)

Performs a read-only storage integrity audit across the database directory (safe while `kdoujad` is running):
1. Checks every `.sst` file in `sstables/` for zero-byte truncation; with `--deep`, opens each SSTable via `SSTableReader.Open` to validate headers, footers, and key-boundary metadata.
2. Verifies readability of every `.wal` segment in `wal/` (using `FileShare.ReadWrite`).
3. Verifies every `.aarkam` PageStore segment in `pages/` is non-empty and **512-byte sector aligned** for Direct I/O.
4. Evaluates the active license and cryptographic `HMAC-V3` audit seal.

**Syntax:**
```bash
kdouja verify [--dir <PATH>] [--deep]
kdouja check [--dir <PATH>] [--deep]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Database directory to verify |
| `--deep` | — | No | `false` | Structurally open and validate every `.sst` reader header/footer |

**Exit Codes:** `0` if all checks pass; `13` (`DataIntegrityFailure`) if any corruption/truncation/alignment error is detected; `9` (`DIRECTORY_NOT_FOUND`) if `--dir` does not exist.

**Examples:**
```bash
kdouja verify
kdouja verify --dir F:\Aarkam\Kdouja\data --deep --json
```

---

## 10. Sovereign Backup & Restore (`backup` / `restore`)

Creates and restores cryptographically verified point-in-time `.zip` backups containing `BACKUP_MANIFEST.json` with per-file **SHA-256** digests.

### `kdouja backup`
Packages `sstables/`, `wal/`, `pages/*.aarkam`, `CURRENT`, `MANIFEST*`, and (by default) license/audit seal files into a `.zip` archive while automatically excluding lock files (`LOCK`, `*.lock`).

**Syntax:**
```bash
kdouja backup --dest <ARCHIVE.zip> [--dir <PATH>] [--include-license <true|false>]
```

| Option | Aliases | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--dest` | `-f`, `--to` | Yes | — | Destination `.zip` archive path (`.zip` appended if omitted) |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Source database directory |
| `--include-license` | — | No | `true` | Include `kdouja.license`, `.kdouja_audit`, and `.kdouja_init` |

> [!TIP]
> For strict point-in-time snapshot consistency on high-write production nodes, pause writes or stop `KdoujaServer` / `kdoujad.service` briefly before running `kdouja backup`.

**Example:**
```bash
kdouja backup --dir F:\Aarkam\Kdouja\data --dest D:\Backups\kdouja-2026-12-02.zip --json
```

---

### `kdouja restore`
Reads `BACKUP_MANIFEST.json`, enforces **Zip-Slip path-traversal hardening** (since `v1.0.9`: rejects `..`, rooted paths, and canonical target-directory escapes before writing any byte), extracts all files, and verifies every file's **SHA-256** hash against the manifest.

**Syntax:**
```bash
kdouja restore --from <ARCHIVE.zip> [--dir <PATH>] [--force] [--verify-only]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--from` | `-f` | Yes | — | Source backup `.zip` archive |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Target directory to restore into (must be idle) |
| `--force` | — | No | `false` | Allow restoring into a non-empty target directory |
| `--verify-only` | — | No | `false` | Validate archive structure and SHA-256 checksums without extracting |

**Error Codes:** `ARCHIVE_NOT_FOUND` (`9`), `TARGET_NOT_EMPTY` (`10`), `MANIFEST_MISSING` / `CHECKSUM_MISMATCH` / `PATH_TRAVERSAL_BLOCKED` (`13`).

**Examples:**
```bash
# Dry-run cryptographic verification of a backup archive
kdouja restore --from D:\Backups\kdouja-2026-12-02.zip --verify-only

# Restore into a clean recovery directory
kdouja restore --from D:\Backups\kdouja-2026-12-02.zip --dir F:\Aarkam\Kdouja\restored --json
```

---

## 11. Bulk Data Migration (`export` / `import`)

Stream key-value records out to portable newline-delimited JSON (`NDJSON`) and bulk-load them back using atomic `WriteBatch` commits.

> [!NOTE]
> `export` and `import` acquire an exclusive engine lock on `--dir`. Stop `kdoujad` or target an offline/staged directory before running.

### `kdouja export`
```bash
kdouja export --file <OUT.ndjson> [--dir <PATH>] [--start <KEY>] [--end <KEY>] [--limit <N>]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--file` | `-f` | Yes | — | Output NDJSON file path |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Source database directory |
| `--start` | `-s` | No | *(beginning)* | Inclusive start key |
| `--end` | `-e` | No | *(unbounded)* | Inclusive end key |
| `--limit` | `-n` | No | `0` *(unlimited)* | Maximum records to export |

**Output File Format (one JSON object per line):**
```json
{"key":"user:1001","value":"{\"name\":\"Alice\"}"}
{"key":"user:1002","value":"{\"name\":\"Bob\"}"}
```

### `kdouja import`
```bash
kdouja import --file <IN.ndjson> [--dir <PATH>] [--batch-size <N>]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--file` | `-f` | Yes | — | Input NDJSON file path |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Target database directory |
| `--batch-size` | `-b` | No | `1000` | Records committed per atomic `WriteBatch` |

**Example:**
```bash
kdouja export --start "tenant:riyadh:" --end "tenant:riyadh:~" --file ./riyadh.ndjson
kdouja import --file ./riyadh.ndjson --dir F:\Aarkam\Kdouja\staging --batch-size 2000 --json
```

---

## 12. PageStore Secured Storage Inspector (`pages`)

Inspects the physical 256 MB Direct-I/O PageStore segment files (`segment_XXXXXXXX.aarkam`) located in `<BaseDirectory>/pages`. Completely lock-free and safe while `kdoujad` is running.

### `kdouja pages list`
```bash
kdouja pages list [--dir <PATH>]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Database directory |

**Sample Output:**
```text
================================================================================
  Aarkam.Kdouja PageStore (.aarkam) Segments — F:\Aarkam\Kdouja\data\pages
================================================================================
  Total Segments : 2
  Total Size     : 536,870,912 bytes (512.00 MB)

    • segment_00000000.aarkam      256.00 MB  [512B-Aligned]  (modified: 2026-12-01 18:10)
    • segment_00000001.aarkam      256.00 MB  [512B-Aligned]  (modified: 2026-12-01 18:25)
```

---

## 13. Manual Compaction (`compact`)

Forces a synchronous SSTable merge compaction pass to consolidate LSM levels, drop superseded key versions, and reclaim disk space from deletion tombstones. Automatically routes over the Daemon Bridge (`/api/v1/compact`) when `kdoujad` is running.

**Syntax:**
```bash
kdouja compact [--dir <PATH>]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Database directory |

**JSON Schema:** `{ "databasePath": "F:\\Aarkam\\Kdouja\\data", "sstablesBefore": 12, "sstablesAfter": 3, "elapsedMilliseconds": 342 }`

---

## 14. Performance Benchmarking (`bench`)

Executes a two-phase multi-threaded embedded engine benchmark:
1. **Parallel Write Ingestion:** Writes `--ops` random 128-byte payloads across `--threads` parallel workers.
2. **Parallel Point Lookups:** Reads back every written key across `--threads` workers and reports ops/sec and latency.

**Syntax:**
```bash
kdouja bench [--dir <PATH>] [--ops <N>] [--threads <T>] [--clean]
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--dir` | `-d` | No | `./bench_data` | Isolated benchmark database directory |
| `--ops` | `-n` | No | `25000` | Total operations per phase |
| `--threads` | `-t` | No | `max(2, CPU_CORES / 2)` | Parallel worker task count |
| `--clean` | — | No | `false` | Delete benchmark directory before starting |

**Example:**
```bash
kdouja bench --dir F:\Aarkam\bench --ops 100000 --threads 8 --clean --json
```

---

## 15. SSTable Physical Inspector (`dump-sst` / `sst`)

Opens an individual physical `.sst` file on disk (read-only, lock-free) and inspects its LSM level, file size, and smallest/largest key boundaries.

**Syntax:**
```bash
kdouja dump-sst <file>
kdouja sst <file>
```

**Examples:**
```bash
kdouja dump-sst F:\Aarkam\Kdouja\data\sstables\sst_000001.sst
kdouja sst /mnt/nvme/aarkam/kdouja/sstables/sst_000001.sst --json
```

---

## 16. Sovereign Licensing & Unified Node Fingerprinting (`license`)

Manages air-gapped Aarkam Sovereign Enterprise licensing (`RSA-4096 / SHA-512 PSS`, `V3` canonical `AES-256-GCM` & `V2` `AES-256-CBC` envelopes), the 30-day Community Evaluation trial, unified Aarkam V2 hardware fingerprinting (`ARK-{15-char-Base36}-{HEX8}-{HEX8}-{HEX8}`), multi-cluster `AuthorizedClusters` & unified cross-product scopes (`Kdouja`, `Rokka`, `Rokka.SAT`, `Aarkam.SAT`, `Aarkam`, `Aarkam.IO`, `Aarkam.SCT`, `All`), single-registration `HMAC-V3` sealing, offline `kdouja.crl` revocation, and upgrade re-auditing.

> [!NOTE]
> All `license` subcommands are **exempt** from operator authentication so servers can be fingerprinted and activated before operator accounts exist. Only the Aarkam Portal/Root CA can sign valid `.arkbundle` / `.arklic` files.

### `kdouja license fingerprint` *(aliases: `probe`, `node-id`)*
Extracts the host's deterministic **46-character unified Aarkam V2 Node Fingerprint** (`ARK-{15B36}-{HEX8}-{HEX8}-{HEX8}` — 100% identical to `am cluster fingerprint`, `rokka-coordinator --fingerprint`, `Abodi --fingerprint`, `Aarkam.IO`, and the Aarkam Portal).

```bash
kdouja license fingerprint --table
kdouja license fingerprint --json
```

**Sample Output:**
```text
╔══════════════════════════════════════════════════════════════════════════════╗
║            AARKAM KDOUJA NODE CRYPTOGRAPHIC HARDWARE FINGERPRINT             ║
╠══════════════════════════════════════════════════════════════════════════════╣
║ Node Fingerprint :  ARK-T7YO6FP145WWK2Z-9FFE0180-65E78C90-46AB5FFE           ║
║ Host Name        :  MOHAMEDELHELBAW                                          ║
║ Architecture     :  X64                                                      ║
║ CPU Cores        :  8                                                        ║
║ System Machine ID:  CCE689CA-4F4D-4614-B739-8999360FE696                     ║
║ Primary MAC      :  1CBFC0369059                                             ║
╚══════════════════════════════════════════════════════════════════════════════╝
```

---

### `kdouja license inspect`
Cryptographically verifies an Aarkam-signed `.arkbundle` / `.arklic` file completely offline and reports signer, tier, validity window, capacity quota, and node hardware compatibility.

```bash
kdouja license inspect --bundle ./kdouja-license.arkbundle
kdouja license inspect --file ./kdouja-license.arklic --json
```

| Option | Aliases | Required | Description |
| :--- | :--- | :---: | :--- |
| `--bundle` | `-b`, `--file`, `-f` | Yes | Path to `.arkbundle` or `.arklic` activation file |

---

### `kdouja license apply`
Verifies, registers, and seals an Aarkam-signed activation bundle (supporting single-node `TargetClusterFingerprint`, multi-cluster `AuthorizedClusters`, and cross-product `Kdouja`, `Rokka`, `Rokka.SAT`, `Aarkam.SAT`, `Aarkam`, `Aarkam.IO`, `Aarkam.SCT`, and `All` scopes) into `<BaseDirectory>/kdouja.license` and `.kdouja_audit`.

> [!TIP]
> **Remote HTTP Activation (since `v1.0.9`):** Running `kdoujad` instances also expose `GET /api/v1/license/status` and `POST /api/v1/license/apply` (`{ "bundleContent": "..." }`) behind `KDOUJA_API_KEY` authentication for zero-restart remote bundle sealing.

```bash
kdouja license apply --bundle ./kdouja-license.arkbundle --dir F:\Aarkam\Kdouja\data
kdouja license apply --file /etc/aarkam/kdouja.arklic --dir /var/lib/kdouja --json
```

| Option | Aliases | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--bundle` | `-b`, `--file`, `-f` | Yes | — | Path to `.arkbundle` or `.arklic` activation file |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Target database directory |

---

### `kdouja license status`
Displays current license state (`TrialActive`, `Active`, `InGracePeriod`, `TrialExpired`, `Expired`, `Invalid`), tier, UTC expiration, days remaining, node fingerprint, hardware lock, and `HMAC-V3` audit seal status.

```bash
kdouja license status --dir F:\Aarkam\Kdouja\data
kdouja license status --dir /var/lib/kdouja --json
```

---

### `kdouja license reaudit`
Re-audits the current host hardware against the registered license and refreshes `.kdouja_audit` (pass `--force` to force re-auditing even when the engine version has not changed).

```bash
kdouja license reaudit --dir F:\Aarkam\Kdouja\data --force
```

| Option | Short | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `--dir` | `-d` | No | Resolved `BaseDirectory` | Target database directory |
| `--force` | — | No | `false` | Force re-audit even when engine version is unchanged |

---

## 17. Interactive REPL Shell (`repl` / `shell`)

Launches an interactive administrative shell with session-scoped `dir` state, live `(username | directory)` prompt, shorthand normalization, and full support for all global format flags (`--json`, `--yaml`, `--table`).

```bash
kdouja
kdouja repl --dir F:\Aarkam\Kdouja\data
```

**Built-In REPL Meta Commands:** `help` / `?`, `dir [path]`, `clear` / `cls`, `exit` / `quit` / `q`.  
**Shorthand Normalizations:** `put`/`get`/`del`/`delete`/`scan` → `kv <verb>`, `fingerprint`/`probe`/`node-id` → `license fingerprint`, `sst` → `dump-sst`. Active `--dir` is automatically injected for all directory-scoped commands (`info`, `config`, `verify`, `backup`, `restore`, `export`, `import`, `pages list`, `compact`, `bench`, `kv *`, `license status|apply|reaudit`).

---

## 18. On-Disk Storage Layout & `.aarkam` Segments

```text
<BaseDirectory>/                     # Auto-placed on fastest non-OS partition (e.g. F:\Aarkam\Kdouja\data)
├── pages/
│   ├── segment_00000000.aarkam      # 256 MB Direct-I/O PageStore secured storage segments
│   └── segment_00000001.aarkam
├── wal/
│   └── *.wal                        # AES-256 encrypted Write-Ahead Log segments
├── sstables/
│   └── *.sst                        # Flushed & compacted LSM-Tree SSTables (L0..L6)
├── CURRENT / MANIFEST-*             # LSM-Tree version set metadata
├── LOCK                             # Exclusive DirectoryLock held by active engine/daemon
├── kdouja.license                   # Activated Aarkam Sovereign license bundle
├── kdouja.crl                       # Optional offline RSA-signed Certificate/License Revocation List
├── .kdouja_audit                    # Private machine-bound HMAC-V3 hardware & monotonic HWM audit seal
└── .kdouja_init                     # Private machine-bound HMAC-V3 30-day evaluation anchor marker
```

---

## 19. Environment Variables Reference (`v1.1.0`)

| Variable | Fallback / Alias | Default | Description |
| :--- | :--- | :--- | :--- |
| `KDOUJA_BASE_DIRECTORY` | `KDOUJA_DATA_DIR`, `KDOUJA_DIR` | `./kdouja_data` | Default database directory when `--dir` is omitted |
| `KDOUJA_ENDPOINT` | — | `http://localhost:7777` | Default `kdoujad` HTTP endpoint for `health` and Daemon Bridge |
| `KDOUJA_API_KEY` | — | *(none)* | Daemon API key (binds `0.0.0.0`, enforced via constant-time comparison on HTTP & gRPC, forwarded by CLI Daemon Bridge, and validates `KDOUJA_TOKEN`) |
| `KDOUJA_TOKEN` | — | *(none)* | Headless CI/CD CLI session token (must match `KDOUJA_API_KEY` in constant time in `v1.1.0`) |
| `KDOUJA_USER` | — | `service-account` | Operator username reported with verified `KDOUJA_TOKEN` |
| `KDOUJA_TENANT` | — | `system` | Tenant namespace reported with verified `KDOUJA_TOKEN` |
| `KDOUJA_WAL_KEY` | `KDOUJA_WAL_ENCRYPTION_KEY`, `KDOUJA__WALKEY` | *(Auto-generated / path-derived)* | 64-char hex AES-256 key for WAL at-rest encryption |
| `KDOUJA_LICENSE_FILE` | — | *(none)* | Optional activation bundle path for Embedded SDK / containerized startup |
| `KDOUJA_MEMTABLE_FLUSH_MB` | — | `32` (`64` in Docker) | MemTable flush threshold in MiB (1–1024; any other value is an error) |
| `KDOUJA_ENABLE_DIRECT_IO` | — | `false` (`true` in Docker) | Enable Direct I/O write-through on `.aarkam` PageStore |
| `KDOUJA_ENABLE_WAL_FSYNC` | — | `true` | Force hardware `fsync` barrier on WAL commits |
| `KDOUJA_PAGE_SIZE_BYTES` | — | `4096` | 4 KB sector-aligned PageStore allocation size |
| `KDOUJA_WAL_KEY_FILE` | — | *(none)* | `v1.1.0`: file holding the WAL key (64 hex) or passphrase; must match `KDOUJA_WAL_KEY` if both are set |
| `KDOUJA_WAL_KEY_ROTATE_LEGACY` | — | `true` | `v1.1.0`: replace pre-`v1.0.7` WAL keys on the first start |
| `KDOUJA_API_KEYS_FILE` | — | *(none)* | `v1.1.0` daemon: JSON file of scoped, hashed API keys (`read`/`write`/`admin`/`license`) |
| `KDOUJA_ALLOW_INSECURE_HTTP` | — | `false` | `v1.1.0` daemon: allow keyed API calls over remote plain HTTP |
| `KDOUJA_VOLUME_ROOTS` | — | *(none)* | `v1.1.0` daemon: directories `AddVolume` may use; unset = refused |

---

## 20. Standardized Exit Codes

| Exit Code | Constant | Meaning |
| :---: | :--- | :--- |
| `0` | `Success` | Command executed successfully |
| `1` | `GeneralFailure` | Generic or unhandled command failure |
| `2` | `InvalidArguments` | Invalid/missing CLI arguments, NDJSON parse error, or invalid license |
| `3` | `AuthenticationFailure` | Not logged in, invalid password/token, unregistered operator, or invalid PEM key |
| `4` | `AuthorizationDenied` | Security, license write-lock, or permission violation |
| `5` | `NetworkFailure` | Daemon unreachable or transport connection failure |
| `6` | `Timeout` | Operation exceeded `--timeout` |
| `8` | `ClusterUnhealthy` | Daemon health check returned non-2xx / unhealthy status |
| `9` | `ResourceNotFound` | Key, file, directory, archive, or bundle not found |
| `10` | `Conflict` | State conflict (e.g., non-empty restore target without `--force`) |
| `12` | `OperationCancelled` | Operation cancelled by operator (`Ctrl+C`) or signal |
| `13` | `DataIntegrityFailure` | Checksum mismatch, Zip-Slip blocked, bitrot detected, or `verify` / `restore` integrity failure |

---

## 21. Docker CLI Usage & Production Automation Recipes (`v1.1.0`)

### Recipe A: Authenticated Health Check & Live Diagnostics
```bash
export KDOUJA_API_KEY="your-strong-secret-api-key"
export KDOUJA_TOKEN="$KDOUJA_API_KEY"

docker run --rm --network host -e KDOUJA_API_KEY -e KDOUJA_TOKEN \
  aarkam/aarkam.kdouja:v1.1.0 health --json

docker run --rm -e KDOUJA_API_KEY -e KDOUJA_TOKEN \
  -v /mnt/nvme/aarkam/kdouja:/var/lib/kdouja \
  aarkam/aarkam.kdouja:v1.1.0 info --json
```

### Recipe B: Nightly Deep Integrity Audit & SHA-256 Verified Backup
```bash
export KDOUJA_API_KEY="your-strong-secret-api-key"
export KDOUJA_TOKEN="$KDOUJA_API_KEY"

# 1. Deep structural integrity check (exit 0 = clean, exit 13 = corruption)
docker run --rm -e KDOUJA_API_KEY -e KDOUJA_TOKEN \
  -v /mnt/nvme/aarkam/kdouja:/var/lib/kdouja \
  aarkam/aarkam.kdouja:v1.1.0 verify --deep --json

# 2. Create SHA-256 verified backup archive
docker run --rm -e KDOUJA_API_KEY -e KDOUJA_TOKEN \
  -v /mnt/nvme/aarkam/kdouja:/var/lib/kdouja \
  -v /mnt/backups:/backups \
  aarkam/aarkam.kdouja:v1.1.0 backup --dest /backups/kdouja-$(date +%F).zip --json

# 3. Verify the generated backup archive offline without extracting
docker run --rm -e KDOUJA_API_KEY -e KDOUJA_TOKEN \
  -v /mnt/backups:/backups:ro \
  aarkam/aarkam.kdouja:v1.1.0 restore --from /backups/kdouja-$(date +%F).zip --verify-only --json
```

### Recipe C: Air-Gapped License Provisioning (No Auth Required)
```bash
# 1. Extract unified Node Fingerprint
docker run --rm aarkam/aarkam.kdouja:v1.1.0 license fingerprint --json

# 2. Inspect signed bundle offline before activating
docker run --rm -v /opt/licenses:/licenses:ro \
  aarkam/aarkam.kdouja:v1.1.0 license inspect --bundle /licenses/kdouja.arkbundle --json

# 3. Apply & seal bundle into persistent volume
docker run --rm \
  -v /mnt/nvme/aarkam/kdouja:/var/lib/kdouja \
  -v /opt/licenses:/licenses:ro \
  aarkam/aarkam.kdouja:v1.1.0 license apply --bundle /licenses/kdouja.arkbundle --dir /var/lib/kdouja
```
