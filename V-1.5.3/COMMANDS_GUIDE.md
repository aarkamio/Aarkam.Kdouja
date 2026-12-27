# Aarkam Kdouja CLI — Commands Guide (`v1.5.3`)

> **Applies to:** `kdouja` / `kdouja-cli` `1.5.3` (the same binary under two names)
> **Runtime:** self-contained .NET 10 (release archives and Docker image)
> **Talks to:** a running `kdoujad` over gRPC, `https://localhost:57777` by default (`--endpoint` or `KDOUJA_ENDPOINT` to change it)

Every data command goes to the daemon, so the CLI is safe to use while `kdoujad` runs, locally or against a remote node. Only `restore --dir` (an offline restore) and `repl` work on a directory of their own.

---

## Table of Contents

1. [Quick Reference](#1-quick-reference)
2. [Global Options & Output Formats](#2-global-options--output-formats)
3. [Signing In (`auth`)](#3-signing-in-auth)
4. [Keys and Values (`kv`, `put`, `get`, `del`, `scan`)](#4-keys-and-values)
5. [Streams and Consumer Groups (`stream`)](#5-streams-and-consumer-groups-stream)
6. [Hashes, Sorted Sets and Lists (`hash`, `zset`, `list`)](#6-hashes-sorted-sets-and-lists)
7. [Time Series (`ts`)](#7-time-series-ts)
8. [Vector Collections (`vector`)](#8-vector-collections-vector)
9. [Bulk Data (`ingest`, `export`, `import`)](#9-bulk-data-ingest-export-import)
10. [Backups (`backup`, `restore`, `backups`)](#10-backups-backup-restore-backups)
11. [Diagnostics (`health`, `info`, `config`, `verify`, `pages`, `sst`, `bench`)](#11-diagnostics)
12. [Maintenance (`compact`, `volumes`, `prepare-cutover`)](#12-maintenance-compact-volumes-prepare-cutover)
13. [Replication (`replication`) — Preview](#13-replication-replication--preview)
14. [Licensing (`license`)](#14-licensing-license)
15. [Interactive Shell (`repl`)](#15-interactive-shell-repl)
16. [Environment Variables](#16-environment-variables)
17. [Exit Codes](#17-exit-codes)
18. [Automation Recipes](#18-automation-recipes)

---

## 1. Quick Reference

| Command | What it does |
| :--- | :--- |
| `kdouja --version` / `--help` | Version (`1.5.3`) / help for any command |
| `kdouja auth login \| logout \| status \| whoami` | Operator session |
| `kdouja put \| get \| del \| scan`, `kdouja kv count` | Keys and values |
| `kdouja stream append \| read \| list \| info \| trim \| delete \| group ...` | Streams and consumer groups (needs `Kdouja:EnableStreams`) |
| `kdouja hash set \| get \| del \| getall \| incr \| len \| delete` | Hashes |
| `kdouja zset add \| rem \| score \| rank \| range \| len \| delete` | Sorted sets |
| `kdouja list push \| pop \| range \| len \| delete` | Lists |
| `kdouja ts add \| range \| agg \| query \| info \| seal \| delete` | Time series |
| `kdouja vector create \| upsert \| del \| search \| info \| build-graph \| delete` | Vector collections |
| `kdouja ingest`, `kdouja export`, `kdouja import` | Bulk data in and out |
| `kdouja backup`, `kdouja restore`, `kdouja backups create \| list \| verify \| restore \| delete` | Backups |
| `kdouja health`, `info`, `config`, `verify`, `pages list`, `sst`, `bench` | Diagnostics |
| `kdouja compact`, `kdouja volumes ...`, `kdouja prepare-cutover` | Maintenance |
| `kdouja replication status \| promote \| fence` | Replication (preview) |
| `kdouja license status \| fingerprint \| inspect \| apply \| reaudit` | Licensing |
| `kdouja repl` | Interactive shell |

---

## 2. Global Options & Output Formats

Global options go before or after any command.

| Option | Default | Meaning |
| :--- | :--- | :--- |
| `--json`, `--yaml`, `--table` | table | Output format |
| `--format <Table\|Json\|Yaml\|Ndjson\|Csv>` | | Output format, explicitly (wins over the flags above) |
| `-o, --output <FILE>` | stdout | Write the output to a file |
| `-e, --endpoint <URL>` | `https://localhost:57777` | The daemon's gRPC endpoint (overrides `KDOUJA_ENDPOINT`) |
| `--api-key <KEY>` | `KDOUJA_API_KEY` | API key or bearer token for the daemon |
| `-t, --timeout <seconds>` | `30` | Time limit of the call |
| `-v, --verbose` | | Diagnostic logging and timings |
| `-q, --quiet` | | No banners or headers |
| `-l, --log-file <FILE>`, `--log-level <LEVEL>` | | Structured logs to a file; `Verbose` to `Fatal` |

```bash
kdouja info --json -o ./engine-info.json
kdouja scan --start "user:" --end "user:~" --limit 500 --format Ndjson
kdouja get "app:version" --quiet
kdouja health --endpoint https://kdouja-01.internal:57777 --api-key "$KDOUJA_API_KEY"
```

---

## 3. Signing In (`auth`)

Protected commands need an operator session or an API key. The first `auth login` on a machine registers the first operator; later logins must match a registered operator.

```bash
kdouja auth login --username admin                 # prompts for the password
kdouja auth login -u admin -p "$PASS" --tenant system --verify-daemon
kdouja auth login -u ops --key-file ./ops-key.pem  # key-based sign-in
kdouja auth status
kdouja auth whoami
kdouja auth logout
```

For scripts, set `KDOUJA_API_KEY` (and `KDOUJA_TOKEN` to the same value) instead of signing in. `auth`, `license`, `--help` and `--version` need no session.

---

## 4. Keys and Values

```bash
kdouja put "config:mode" "production"          # same as: kdouja kv put
kdouja put "orders:1001" '{"total":42}' --sync # wait for the WAL fsync
kdouja get "config:mode"
kdouja del "config:mode"
kdouja scan --start "orders:" --end "orders:~" --limit 100
kdouja kv count --start "orders:" --end "orders:~"
```

| Command | Arguments / options |
| :--- | :--- |
| `put <key> <value>` | `--sync` |
| `get <key>` | |
| `del <key>` (`delete`) | |
| `scan` | `-s, --start`, `-e, --end` (both included), `-n, --limit` (default 100) |
| `kv count` | `--start`, `--end` |

---

## 5. Streams and Consumer Groups (`stream`)

The daemon needs `Kdouja:EnableStreams=true`.

```bash
kdouja stream append orders '{"id":1001,"total":42}' --key order-1001   # prints the offset
kdouja stream read orders --from 1 --max 100
kdouja stream read orders --from 250 --follow                         # live, until Ctrl+C
kdouja stream list
kdouja stream info orders
kdouja stream trim orders --before 10000
kdouja stream delete orders

# Consumer groups: each record goes to one consumer of the group and stays pending until acknowledged
kdouja stream group create orders billing --from-start      # or --after <offset>; default: new records only
kdouja stream group read orders billing worker-1 --max 10 --wait-ms 5000
kdouja stream group ack orders billing 1 2 3
kdouja stream group pending orders billing --consumer worker-1
kdouja stream group claim orders billing worker-2 --min-idle-ms 60000 --max 10
kdouja stream group set-offset orders billing --last-delivered 500
kdouja stream group delete orders billing
```

---

## 6. Hashes, Sorted Sets and Lists

Keys and members are UTF-8 text. `--ttl <seconds>` on a write sets the time to live of the whole collection.

```bash
# Hash: fields with values under one key
kdouja hash set user:42 name Ada plan pro      # field value field value ...
kdouja hash get user:42 name
kdouja hash incr user:42 logins --by 1
kdouja hash getall user:42
kdouja hash del user:42 plan
kdouja hash len user:42

# Sorted set: members ordered by score
kdouja zset add leaderboard 1520 ada 1490 lin  # score member score member ...
kdouja zset range leaderboard --min 1500 --count 10
kdouja zset rank leaderboard lin
kdouja zset score leaderboard ada
kdouja zset rem leaderboard lin

# List: push and pop at either end
kdouja list push jobs job-1 job-2              # at the end; --left for the front
kdouja list pop jobs                           # from the front; --right for the end; -n for several
kdouja list range jobs --start 0 --stop -1
kdouja list len jobs

# Any of them
kdouja hash delete user:42                     # zset delete / list delete alike
```

---

## 7. Time Series (`ts`)

A series is named by a key such as `cpu{host=web-1}` (metric and tags). Times are milliseconds since the epoch or ISO 8601.

```bash
kdouja ts add "cpu{host=web-1}" 0.42                                  # one point, now
kdouja ts add "cpu{host=web-1}" 0.40 0.41 0.47 --at 2026-12-27T10:00:00Z --every 10000
kdouja ts range "cpu{host=web-1}" --from 2026-12-27T10:00:00Z --to 2026-12-27T11:00:00Z
kdouja ts agg "cpu{host=web-1}" --from 2026-12-27T00:00:00Z --bucket 3600       # hourly buckets
kdouja ts info "cpu{host=web-1}"
kdouja ts seal "cpu{host=web-1}"

# Queries over one series or every series of a metric
kdouja ts query --metric cpu --tag host=* --from 2026-12-20T00:00:00Z --step 1d --agg avg,max
kdouja ts query --metric cpu --tag dc=east --step 5m --combine
kdouja ts query --series "cpu{host=web-1}" --step 1h --agg count,min,max,avg,first,last
```

| `ts query` option | Meaning |
| :--- | :--- |
| `--series <key>` or `--metric <name>` with `--tag name=value` (repeatable; `name=*` for any) | Which series |
| `--from`, `--to` | Time range, both included |
| `--step <n><ms\|s\|m\|h\|d\|w>` | Bucket width; one bucket by default |
| `--agg` | `count,sum,min,max,avg,first,last` (default `count,sum,min,max,avg`) |
| `--combine` | One result for all matching series |
| `--max-series` | Most series matched (default 1,000, at most 10,000) |

---

## 8. Vector Collections (`vector`)

```bash
kdouja vector create docs --dimension 3 --metric cosine           # cosine, dot or euclidean
kdouja vector upsert docs doc-1 0.12,-0.40,0.88
kdouja vector upsert docs doc-2 0.10,-0.35,0.90 --put "doc:doc-2={\"title\":\"Q4 report\"}" --put "acl:doc-2=finance"
kdouja vector search docs 0.11,-0.38,0.89 -k 5
kdouja vector search docs 0.11,-0.38,0.89 -k 5 --mode exact --with-vectors
kdouja vector search docs 0.11,-0.38,0.89 -k 5 --acl-prefix acl: --principal finance
kdouja vector info docs
kdouja vector build-graph docs                                     # then: search --mode graph
kdouja vector del docs doc-1
kdouja vector delete docs
```

| `vector search` option | Meaning |
| :--- | :--- |
| `-k <n>` | Results (default 10) |
| `--mode <pq\|binary\|hybrid\|exact\|graph>` | How candidates are found (default `pq`) |
| `--candidates <n>` | Candidates compared exactly; in graph mode, the walk's list |
| `--prefix <text>` | Only ids starting with this |
| `--acl-prefix <key>` with `--principal <name>` | Only vectors whose ACL (the value at `<key><id>`) lists the principal (or `*`) |
| `--with-vectors` | Print each result's components |

`vector upsert --put key=value` (repeatable) writes those keys in the same batch as the vector: the document, its ACL and its vector are stored together or not at all.

---

## 9. Bulk Data (`ingest`, `export`, `import`)

```bash
# Export a key range (or everything) as of one moment
kdouja export --file ./orders.parquet --from "orders:" --to "orders:~"
kdouja export --file ./all.ndjson --format ndjson --parallel 4
kdouja export --file ./parts-dir --format parquet --parallel 8   # a directory of parts in key order

# Ingest sorted files straight into the tree (admin scope); far faster than writes
kdouja ingest ./orders.parquet
kdouja ingest ./part-0001.ndjson ./part-0002.ndjson --parallel 4
kdouja ingest /data/drop/orders.csv --server                    # a file on the daemon's machine, under Kdouja:IngestRoot

# Import unsorted NDJSON through ordinary atomic batches
kdouja import --file ./records.ndjson --batch-size 1000
```

- `ingest` takes NDJSON (`{"key":..,"value":..}` a line, as `export` writes), CSV (`key,value`) or Parquet; each file sorted by key, no key twice, files not overlapping. A directory means its files in name order.
- `export` keeps each value's type and expiry, so what it writes ingests back as it was. Collections and time series are not exported.

---

## 10. Backups (`backup`, `restore`, `backups`)

Backups are written by the daemon under its backup root (`KDOUJA_BACKUP_ROOT` / `Kdouja:BackupRoot`).

```bash
# One archive (.zip with SHA-256 sums)
kdouja backup --dest /var/backups/kdouja/nightly-2026-12-27.zip
kdouja restore --from /var/backups/kdouja/nightly-2026-12-27.zip --verify-only
kdouja restore --from ./nightly-2026-12-27.zip --dir /var/lib/kdouja-restored      # offline, no daemon needed; --force for a non-empty directory

# Online incremental backups in a repository
kdouja backups create --repo nightly --parallel 4 --max-mbps 200
kdouja backups list --repo nightly
kdouja backups verify --repo nightly
kdouja backups restore --repo nightly --dir /var/backups/kdouja/restore-1 --id <backup-id>
kdouja backups delete --repo nightly --id <backup-id>
```

Vector graphs are not part of a backup: build them again after a restore (`kdouja vector build-graph`).

---

## 11. Diagnostics

```bash
kdouja health --json          # liveness, latency, version, licence state
kdouja info --detailed        # metrics, levels, per-file tables
kdouja config                 # effective paths and tuning
kdouja verify --deep --json   # tables, WAL, page-store alignment (exit 13 on damage)
kdouja pages list
kdouja sst                    # every table; or: kdouja sst <file>
kdouja bench --ops 100000 --threads 8
```

---

## 12. Maintenance (`compact`, `volumes`, `prepare-cutover`)

```bash
kdouja compact

kdouja volumes list
kdouja volumes add nvme2 /mnt/nvme2/kdouja --media Nvme --weight 100     # under Kdouja:VolumeRoots
kdouja volumes drain hdd1          # move its segments away while serving
kdouja volumes remove hdd1         # once drained
kdouja volumes readonly ssd1       # --off to make it writable again
kdouja volumes resume hdd1

kdouja prepare-cutover             # flush and checkpoint before moving a store between embedded use and the daemon
```

---

## 13. Replication (`replication`) — Preview

Replication is a preview in `1.5.3` (see the release notes). A node is configured with `KDOUJA_REPLICATION_NODE_ID`, `KDOUJA_REPLICATION_NODES`, `KDOUJA_REPLICATION_INITIAL_ROLE` and `KDOUJA_REPLICATION_REQUIRED_ACKS`.

```bash
kdouja replication status --endpoint https://node-b:57777     # role, term, sequence; a leader shows each follower's lag
kdouja replication promote --endpoint https://node-b:57777    # manual failover: fences the others, refused if unsafe
kdouja replication fence --term 7 --endpoint https://node-a:57777
```

---

## 14. Licensing (`license`)

```bash
kdouja license status --table
kdouja license fingerprint --table                  # the node fingerprint to send to Aarkam
kdouja license inspect --bundle ./kdouja.arkbundle  # check a bundle before applying it
kdouja license apply --bundle ./kdouja.arkbundle    # takes effect without a restart
kdouja license reaudit
```

`--crl <file>` adds an offline revocation list to `inspect` and `apply`.

---

## 15. Interactive Shell (`repl`)

```bash
kdouja repl            # also: kdouja shell, kdouja interactive
```

Type any command without the leading `kdouja`; `help`, `exit` and `clear` work inside.

---

## 16. Environment Variables

| Variable | Meaning |
| :--- | :--- |
| `KDOUJA_ENDPOINT` | The daemon's endpoint (default `https://localhost:57777`) |
| `KDOUJA_API_KEY` | API key sent to the daemon |
| `KDOUJA_TOKEN` | Session token for scripts (equal to `KDOUJA_API_KEY`) |
| `KDOUJA_USER`, `KDOUJA_TENANT` | Identity reported with `KDOUJA_TOKEN` |
| `KDOUJA_BASE_DIRECTORY` | Default directory for `repl` and offline restores |

Daemon settings (ports, keys, features) are listed in `INSTALLATION_GUIDE.md` and `DOCKER_README.md`.

---

## 17. Exit Codes

| Code | Name | Meaning |
| :---: | :--- | :--- |
| `0` | Success | |
| `1` | GeneralFailure | Unexpected failure |
| `2` | InvalidArguments | Bad or missing arguments, unreadable input, invalid licence file |
| `3` | AuthenticationFailure | Not signed in, wrong password, token or key |
| `4` | AuthorizationDenied | Missing scope, or writes refused by the licence |
| `5` | NetworkFailure | Daemon unreachable |
| `6` | Timeout | Took longer than `--timeout` |
| `8` | ClusterUnhealthy | Health check failed |
| `9` | ResourceNotFound | Key, file, stream, collection or archive not found |
| `10` | Conflict | State conflict, such as a non-empty restore target without `--force` |
| `12` | OperationCancelled | Cancelled (Ctrl+C) |
| `13` | DataIntegrityFailure | Checksum mismatch or damage found by `verify` / `restore` |

---

## 18. Automation Recipes

```bash
# Health gate in a deployment pipeline
export KDOUJA_API_KEY=... KDOUJA_TOKEN=$KDOUJA_API_KEY
kdouja health --quiet || exit 1

# Nightly: integrity check, then an incremental backup
kdouja verify --deep --quiet && kdouja backups create --repo nightly --quiet

# Move a key range to another node
kdouja export --file /tmp/range.parquet --from "tenant-7:" --to "tenant-7:~"
kdouja ingest /tmp/range.parquet --endpoint https://kdouja-02.internal:57777

# In Docker
docker exec -e KDOUJA_API_KEY -e KDOUJA_TOKEN kdouja-server kdouja info --json
```
