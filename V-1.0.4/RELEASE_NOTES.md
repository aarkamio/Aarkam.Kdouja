# Aarkam Kdouja Release Notes (Version kdouja-v1.0.4)

| Release Metadata | Specification |
| :--- | :--- |
| **Release Version** | `kdouja-v1.0.4 (General Availability)` |
| **Release Date** | November 2026 |
| **Product Line** | Aarkam Sovereign Data Fabric & Storage Engine Substrate |
| **Classification** | Official Engineering GA Release Notes |
| **Compliance Level** | Saudi NCA ECC-2:2024, FIPS 140-3 Zero-Trust Architecture |
| **Default Ports (Matrix `N=7`)** | HTTP **`7777`** / HTTPS & gRPC **`57777`** *(Zero Default Ports Policy)* |
| **Target Distribution** | Zero-Egress Air-Gapped Datacenters (Linux x64, Windows Server x64, Docker, NuGet) |
| **Verification Baseline** | 519 / 519 Automated Tests Passing (100% Pass Rate) across .NET 8.0 & 10.0 |
| **Official Repository** | `https://github.com/aarkamio/Aarkam.Kdouja` |
| **Official Docker Image** | `https://hub.docker.com/r/aarkam/aarkam.kdouja:v1.0.4` |

---

## 1. What's New in `kdouja-v1.0.4`

**Aarkam Kdouja Version `kdouja-v1.0.4`** resolves port durability and host socket collision issues by aligning `kdoujad`, `kdouja` CLI, `Aarkam.Kdouja.Client`, installers, and containers with the **Aarkam V2 Unified Master Port Allocation Scheme (Index `N=7`)**:

- **Dedicated Dual-Range Port Allocation (`7777` / `57777`)**:
  - **HTTP `7777`**: Dedicated HTTP/1.1 management, `/healthz` probes, and CLI bridge (`/api/v1/*`) endpoint.
  - **HTTPS `57777`**: Dedicated TLS HTTP/1.1 & HTTP/2 endpoint for high-throughput gRPC (`KeyValueService`, `StorageService`) and HTTPS traffic.
  - **Eliminates Port `57771` Collision**: Frees port `57771` exclusively for `Aarkam.IO` HTTPS (`N=1`).
  - **Zero Default Ports Policy**: Never binds `80`, `443`, `8080`, `5000`, `5001`, `5088`, or `5089` (clears ASP.NET Core container `ASPNETCORE_HTTP_PORTS=8080` in Docker images).
- **Resilient Automatic TLS Certificate Provisioning (`TlsCertificateProvider`)**:
  - Uses explicit custom PFX/PEM certificates (`KDOUJA_TLS_CERT_PATH` / `Kdouja:TlsCertificatePath`) or readable inherited `Kestrel:Certificates:Default:Path` certificates (e.g., cluster `rokka-server-tls.pfx` when running as `NT AUTHORITY\SYSTEM`).
  - Automatically provisions a persistent 10-year RSA-2048 self-signed certificate at `{BaseDirectory}/certs/kdoujad-selfsigned.pfx` when no certificate is supplied or when an inherited machine-level certificate is ACL-restricted—guaranteeing reliable HTTPS startup across Windows Services, Linux systemd, non-admin shells, and containers.
- **Automated Upgrade & Migration in Production Installers**:
  - `install-kdouja.ps1` (Windows) and `install-kdouja.sh` (Linux) now default to HTTP `7777` & HTTPS `57777`, export `KDOUJA_ENDPOINT=http://localhost:7777`, migrate legacy `57771` `appsettings.json` files, and reconfigure existing `KdoujaServer` Windows Services / `kdoujad.service` systemd units cleanly.
- **Updated NuGet Packages (`v1.0.4`)**:
  - `Aarkam.Kdouja.Abstractions.1.0.4.nupkg`
  - `Aarkam.Kdouja.Engine.1.0.4.nupkg`
  - `Aarkam.Kdouja.Client.1.0.4.nupkg`
  - `Aarkam.Kdouja.Cli.1.0.4.nupkg`

---

## 2. Aarkam V2 Port Matrix Alignment

| Index (`N`) | Component | HTTP Port | HTTPS Port |
| :---: | :--- | :---: | :---: |
| `1` | `Aarkam.IO` | `7771` | `57771` |
| `2` | `Aarkam.Gateway` | `7772` | `57772` |
| `3` | `Rokka.Gateway` | `7773` | `57773` |
| `4` | `Rokka.Coordinator` | `7774` | `57774` |
| `5` | `Rokka.StorageNode` | `7775` | `57775` |
| `6` | `Abodi` | `7776` | `57776` |
| **`7`** | **`Kdouja` (`kdoujad`)** | **`7777`** | **`57777`** |

---

## 3. Package Contents & Artifacts

* **`kdouja-v1.0.4-linux-x64.zip`**: **Self-contained** Linux x64 release (bundled .NET 10 runtime — zero host .NET installation required), server daemon (`kdoujad`), CLI (`kdouja` / `kdouja-cli`), automated installer (`install-kdouja.sh`), and documentation.
* **`kdouja-v1.0.4-win-x64.zip`**: **Self-contained** Windows x64 release (bundled .NET 10 runtime — zero host .NET installation required), server daemon (`kdoujad.exe`), CLI (`kdouja.exe` / `kdouja-cli.exe`), automated installer (`install-kdouja.ps1`), and documentation.
* **`install-kdouja.sh`**: Standalone Linux production installation script (`HTTP 7777` / `HTTPS 57777`).
* **`install-kdouja.ps1`**: Standalone Windows production installation script (`HTTP 7777` / `HTTPS 57777`).
* **`DOCKER_README.md`**: Official Docker Hub documentation for `aarkam/aarkam.kdouja:v1.0.4`.
* **`SHA256SUMS.txt`**: Cryptographic integrity checksums for all release archives.
* **Docker Container**: `aarkam/aarkam.kdouja:v1.0.4` and `aarkam/aarkam.kdouja:latest`.

---

## 4. Verification Checksums

```text
98901a366534a155b5902ca1a7e9751f7edc1dc60600294e8ad9316da8ad21d7  kdouja-v1.0.4-linux-x64.zip
05b2bdfe75475f124ee7e31f67f48c1aab3f8c177ee780e98b152dc864993ba1  kdouja-v1.0.4-win-x64.zip
```
