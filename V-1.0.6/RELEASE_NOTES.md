# Aarkam Kdouja Release Notes (Version kdouja-v1.0.6)

| Release Metadata | Specification |
| :--- | :--- |
| **Release Version** | `kdouja-v1.0.6 (General Availability — Sovereign Security Hardening)` |
| **Release Date** | November 2026 |
| **Product Line** | Aarkam Sovereign Data Fabric & Storage Engine Substrate |
| **Classification** | Official Engineering GA Release Notes |
| **Compliance Level** | Saudi NCA ECC-2:2024, FIPS 140-3 Zero-Trust Architecture |
| **Default Ports (Matrix `N=7`)** | HTTP **`7777`** / HTTPS & gRPC **`57777`** *(Loopback default; `0.0.0.0` with `KDOUJA_API_KEY`)* |
| **Target Distribution** | Zero-Egress Air-Gapped Datacenters (Linux x64, Windows Server x64, Docker, NuGet) |
| **Verification Baseline** | 41/41 Licensing Security Tests + 365/365 SDK Tests Passing (100%) across .NET 8.0 & 10.0 |
| **Official Repository** | `https://github.com/aarkamio/Aarkam.Kdouja` |
| **Official Docker Image** | `https://hub.docker.com/r/aarkam/aarkam.kdouja:v1.0.6` |

---

## 1. What's New in `kdouja-v1.0.6`

**Aarkam Kdouja Version `kdouja-v1.0.6`** delivers a comprehensive sovereign licensing & security hardening milestone across the storage engine, standalone daemon (`kdoujad`), enterprise CLI (`kdouja`), and self-contained .NET SDK (`Aarkam.Kdouja.SDK`):

### Sovereign Licensing & Anti-Tampering Hardening
- **Private Machine-Bound HMAC-V3 Seals (`AUDIT-V3` / `TRIAL-V3`)**: Trial and audit seals are keyed with an internal private pepper combined with the host's Win32 Registry `MachineGuid` (or `/etc/machine-id`) and sorted physical MACs—eliminating `COMPUTERNAME` spoofing and offline forgery.
- **Multi-Store Anti-Reset Anchoring & Anti-Downgrade**: Trial anchors persist across `LocalAppData`, `ProgramData`, and Windows `HKCU\Software\Aarkam\Kdouja\Anchors` (fail-closed on persistence failure). Once a machine activates a commercial license, it cannot downgrade back to a free trial (`TrialFailed_PriorCommercialActivation`).
- **Monotonic Clock-Rollback & Freeze Detection**: High-water-mark tracking (`LastSeenUtc`) is enforced for both trials and paid licenses, combined with release-floor validation (`MinimumPlausibleUtc`) and monotonic tick-vs-wall-clock freeze detection.
- **Unified Cross-Ecosystem Hardware Fingerprint & Multi-Cluster Activation**: Canonical `ARK-{15-char-Base36}-{HEX8}-{HEX8}-{HEX8}` node identity shared identically across Kdouja, Rokka (`am`), Abodi, Aarkam.IO, and the Aarkam Portal, with full multi-cluster `AuthorizedClusters` and unified `Product = "Aarkam"` cross-activation support.
- **V3 Canonical Envelope Signing + Offline RSA-Signed CRL (`kdouja.crl`)**: Full canonical signature binding over all bundle fields (including AES-256-GCM encryption support) and offline revocation by license ID or signing certificate SHA-256.
- **In-Memory Authenticity Sealing & Zero Release Test Hooks**: `ConditionalWeakTable` runtime evaluation seals defeat reflection injection; all test hooks (`KDOUJA_TEST_HOOKS`) and test `InternalsVisibleTo` attributes are strictly excluded from Release NuGet & binary builds.
- **Complete Write & Quota Enforcement**: Pre-write `MaxCapacityBytes` enforcement across `KeyValueEngine` and `PageStore`, `MaxStorageNodes` quota validation, and license gates on `CompactAsync`, `PageStore.ReleasePageAsync`, `DeleteSegmentAsync`, and `PageStoreDefragmenter`. Read operations remain open on expiry for safe data recovery.

### Embedded .NET SDK (`Aarkam.Kdouja.SDK 1.0.6`)
- **Self-Contained `Aarkam.Kdouja.SDK.Embedded 1.0.6`**: Bundles `Aarkam.Kdouja.Abstractions`, `Aarkam.Kdouja.Engine`, and `Aarkam.Kdouja.Primitives` (`1.0.6`) for `.NET 8.0` and `.NET 10.0` with zero private package dependencies.
- **First-Class Embedded License Activation**:
  - Fluent `.WithActivation("/path/to/license.arkbundle", requireActivation: true)`
  - `appsettings.json` `"Kdouja:Activation"` (`LicenseBundlePath`, `RequireActivation`, `FailFastOnStartup`)
  - Environment variable fallback (`KDOUJA_LICENSE_FILE`)
  - Helper APIs: `EmbeddedKdoujaExtensions.GetNodeFingerprint()`, `ApplyLicenseBundle()`, `GetLicenseStatus()`, and `IKdoujaClient.GetLicenseInfo()`
  - Eager host-startup validation (`KdoujaEmbeddedStartupValidator` `IHostedService`)
  - License-aware `/healthz` probes in `Aarkam.Kdouja.SDK.AspNetCore 1.0.6` (`KdoujaHealthCheck`)

### Daemon (`kdoujad`) & CLI (`kdouja`) Security Hardening
- **Loopback-by-Default & Constant-Time `KDOUJA_API_KEY`**: `kdoujad` binds `127.0.0.1` unless `KDOUJA_API_KEY` (verified in constant time across HTTP `/` + `/api/*` and all gRPC services) or explicit remote opt-in is configured. gRPC reflection is disabled by default in Production.
- **CLI Auth & Credentials Hardening**: Closed `AuthGuard` `-v` bypass, removed insecure `LocalAuthService` self-registration / `KDOUJA_TOKEN` bypasses, enforced encrypted `KDJCRED2` credentials store (no plaintext fallback), and hardened `RestoreCommand` against Zip-Slip path traversal.

---

## 2. NuGet Packages (`v1.0.6`)

### Core Engine & CLI Packages
- `Aarkam.Kdouja.Abstractions.1.0.6.nupkg`
- `Aarkam.Kdouja.Engine.1.0.6.nupkg`
- `Aarkam.Kdouja.Client.1.0.6.nupkg`
- `Aarkam.Kdouja.Cli.1.0.6.nupkg`

### Unified .NET SDK Packages
- `Aarkam.Kdouja.SDK.1.0.6.nupkg`
- `Aarkam.Kdouja.SDK.Embedded.1.0.6.nupkg` *(self-contained — no private NuGet feed required)*
- `Aarkam.Kdouja.SDK.Remote.1.0.6.nupkg`
- `Aarkam.Kdouja.SDK.AspNetCore.1.0.6.nupkg`

---

## 3. Release Archive Contents

* **`kdouja-v1.0.6-linux-x64.zip`**: **Self-contained** Linux x64 release (bundled .NET 10 runtime — zero host .NET installation required), server daemon (`kdoujad`), CLI (`kdouja` / `kdouja-cli`), automated installer (`install-kdouja.sh`), and documentation.
* **`kdouja-v1.0.6-win-x64.zip`**: **Self-contained** Windows x64 release (bundled .NET 10 runtime — zero host .NET installation required), server daemon (`kdoujad.exe`), CLI (`kdouja.exe` / `kdouja-cli.exe`), automated installer (`install-kdouja.ps1`), and documentation.
* **`install-kdouja.sh`**: Standalone Linux production installation script (`HTTP 7777` / `HTTPS 57777`).
* **`install-kdouja.ps1`**: Standalone Windows production installation script (`HTTP 7777` / `HTTPS 57777`).
* **`INSTALLATION_GUIDE.md`**: Full Standalone, Docker, and Embedded License Registration guide.
* **`DOCKER_README.md`**: Official Docker Hub documentation for `aarkam/aarkam.kdouja:v1.0.6`.
* **`SHA256SUMS.txt`**: Cryptographic integrity checksums for all release archives.

---

## 4. Verification Checksums

```text
77e923d3a26fe19761c6d8a2833cd93de263d14697d7828efaf86e0dd47184ae  kdouja-v1.0.6-linux-x64.zip
3b7a438098bf1db32f2d753534464d582ff5087e602a29f73748ce53ad7ed7ca  kdouja-v1.0.6-win-x64.zip
```
