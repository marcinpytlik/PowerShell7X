# Phase 01F.2 — Modern laboratory architecture

Design only; no VM or cloud deployment. Host budgets are course estimates, not vendor minimums or observed benchmarks. Profiles are alternatives/add-ons; do not sum or assume simultaneous workloads fit. All values require Phase 05 measurements. LAB-CORE is required; other profiles optional for delivery, but full Windows administration objectives require LAB-WINDOWS. Offline substitutions must be labelled partial.

| Profile | Minimum host logical CPU / RAM GiB / free disk GiB | Recommended | Purpose |
|---|---|---|---|
| LAB-CORE | 4 / 8 / 30 | 8 / 16 / 60 | PowerShell 7.6; Git; VS Code; Pester; PSScriptAnalyzer |
| LAB-WINDOWS | 8 / 24 / 180 | 12 / 32 / 300 | Hyper-V capable Windows host; Windows Server 2025 DC and member server; Windows 11 guest; AD DS; DNS; DHCP; RSAT; IIS; SMB; WinRM; Windows PowerShell 5.1 |
| LAB-CROSSPLATFORM | 8 / 16 / 100 | 12 / 32 / 160 | Linux x64 VM or supported host; PowerShell 7.6; SSH; Docker Engine or Docker Desktop; SQL Server 2022 Developer container |
| LAB-CLOUD | 4 / 8 / 30 | 8 / 16 / 60 | Azure sandbox subscription; Microsoft 365 sandbox tenant; Az; Microsoft.Graph; ExchangeOnlineManagement; Microsoft.Online.SharePoint.PowerShell; MicrosoftTeams |

## Windows topology

Proposed Hyper-V private switch, 192.168.241.0/24, domain psx.test, no gateway or Internet by default. Check collisions with host/VPN/other networks before creation; change the entire addressing plan consistently if necessary. Host administration via VM console; no production bridge. DHCP only inside private switch, pool .100–.149; static infrastructure addresses excluded. DNS points to lab DC; time synchronization and domain health verified. Any update staging uses separately approved temporary path, removed before exercises. Never connect lab DHCP to a production LAN.

| VM | OS | IP | vCPU | RAM GiB | Virtual disk GiB | Roles |
|---|---|---|---:|---:|---:|---|
| PSX-DC01 | Windows Server 2025 | 192.168.241.10 | 2 | 4 | 60 | AD DS, DNS, DHCP |
| PSX-SRV01 | Windows Server 2025 | 192.168.241.20 | 2 | 4 | 60 | IIS, SMB, WinRM |
| PSX-CL01 | Windows 11 | 192.168.241.30 | 4 | 8 | 80 | RSAT, PowerShell 7.6, Windows PowerShell 5.1 |

VM allocations are initial proposals (8 vCPU, 16 GiB RAM, 200 GiB nominal virtual disks); 180 GiB free host disk minimum assumes dynamically allocated disks and controlled growth, not full provisioning or snapshot capacity. Use 300 GiB recommended or greater for fully allocated disks/checkpoints. Stop if storage reserve insufficient. Optional CA on separate disposable VM, not assumed in baseline. NLB and other feature changes on member server, not DC. Synthetic OU, IT/Marketing users, groups and scoped share; no production data. Replace E: with approved fixture root. Core profile uses local safe fixtures; Windows-specific providers cannot be made portable by assertion.

## Cross-platform and SQL

Linux x64 VM or supported host; SSH only with known host keys, scoped accounts and isolated connectivity. SQL Server 2022 Developer nonproduction container on supported x64 Linux container host; use pinned image digest after verification; publish only loopback for local access, unique port and disposable secrets, no public exposure. Docker Desktop may require commercial subscription. Do not assume Docker Desktop and Hyper-V guests have enough concurrent resources. Validate container memory and disk separately in Phase 05; SQL automation extensions assigned in Phase 02.

## Reset and recovery

Record baseline IDs, configuration, owners and exact changes. Stop sessions/jobs before teardown. For domain recovery prefer coordinated disposable lab rebuild from documented provisioning or supported VM-generation-ID-aware recovery; do not independently revert DC/member snapshots as a general rollback plan. Check AD replication (if applicable), DNS, secure channel and time before reuse. Checkpoint is not backup. Avoid shared host changes; destructive network tests require VM console. Cloud cleanup is separate and retention-aware; no claim of reversible deletion.

## Instructor and student

Instructor owns provisioning, images, approved manifests, lab identities, licensing, cost gates and cleanup. Student receives scoped task permissions, unique synthetic data and fixture roots; no routine Domain Admin or Global Administrator. Never expose real secrets in transcripts or public repository. All mutations require instructor approval before execution. If prerequisite fails, stop and use labelled partial offline alternative.

## Acceptance

Phase 05 must measure resource usage, verify OS/edition and licensing, pinned modules, network isolation, positive and denied operations, reset/rebuild and cleanup. Phase 01F.2 validates design structure only.
