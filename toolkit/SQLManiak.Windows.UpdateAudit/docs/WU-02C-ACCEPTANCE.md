# WU-02C — Multi-Server Collection & Throttling

Status: **VERIFIED offline and positive single-target named batch with limitations — Preview**. Module 0.4.0 Preview; WU-02B baseline b8ccd33. Operator confirmed Windows / PowerShell 7.6.11 Core at commit `223d8914b5bbee0a891f4099eba5e45ad4e322f8`.

| Gate | Result |
|---|---|
| WU-01–WU-02C synthetic regression | PASS, clean working tree |
| Named batch (one authorised target) | VERIFIED, requested/observed computer match, batch ordinal 1 |
| OS/QFE/DISM/WUA history | Observed |
| SystemState and CollectionStatus | Partial / IncompleteSources, consistent with contract |
| Collection duration | ~8 s, local observed measurement only |
| CancellationStatus / JobCleanupStatus | NotRequested / Succeeded |
| Throttle, timeout/cancel, fail-closed, JSON/CSV | PASS synthetic |
| Actual simultaneous collection on 2+ targets | NOT RUN |
| Caller-owned session verification, live export and controlled negative tests | NOT RUN / not reported |
| Windows Server/FCI and remote Core endpoint matrix | NOT RUN |

No new provider diagnosis was supplied for the SystemState partial result; WU-02B previously reported an unknown WUA reboot flag on the test context. Real target name, batch ID and other operational details are not published. No code change. Preview merge records successful single-target batch evidence, not proof of multi-target transport concurrency or production approval.

## Contract

- Get-SqlManiakWindowsUpdateBatch accepts 1–64 explicit DNS/NetBIOS/IPv4-style names (no patterns, no enumeration) or 1–64 existing PSSessions. Duplicate literal names/session IDs rejected before contact. Distinct names can refer to the same machine; observed and requested names are kept separately. No automatic discovery, agent installation, changes to WinRM/firewall/updates/registry, or reboot. Name mode uses existing permitted WSMan endpoints, current context, and optional explicitly selected ConfigurationName. No credentials in objects or configuration changes. Only sessions opened by name mode are removed by this function; supplied sessions remain caller-owned.
- Name mode opens sessions sequentially first (up to 64 open sessions); ConnectionTimeoutSec sets WSMan OpenTimeout in milliseconds, not a guaranteed wall-clock deadline or DNS/network timeout. Failure is logged as ConnectionFailed, with connection timestamps; failed targets are never scheduled. All successful sessions are then collected in parallel. To limit even open connections, use smaller batches or supplied sessions. This phase deliberately separates session creation from parallel auditing.
- ThrottleLimit (1–16, default 4) limits tracked active remote jobs. Each target has its own Invoke-Command -AsJob using WU-02B trusted worker. TargetTimeoutSec (1–3600, default 180) is a monotonic elapsed budget from job submission, polled at about 100 ms; time in the connection phase/queue is excluded. Terminal state observed before timeout decision is accepted. OperationTimeoutSec remains CIM-only. Job launching, receiving, cancellation and cleanup may block on transport; no hard wall-clock guarantee. TargetTimeout is a best-effort deadline, not proof remote work stopped.
- On timeout, Stop-Job is attempted only for the job created by this batch, then Remove-Job -Force. CancellationStatus Requested means the cancellation call returned, not that remote execution was proven stopped. Failed means the call threw. JobCleanupStatus is Succeeded/Failed/NotApplicable; if cancellation or job cleanup fails, stop starting new jobs (BatchSchedulingAborted for remaining eligible targets), drain current tracked jobs. Interrupting with Ctrl+C/terminating failure attempts cleanup in finally; uninterrupted execution yields one result per input target, in input order. Even a successful cancellation may leave native work running briefly remotely; the throttle bounds tracked jobs, not an absolute count of all remote operations. No retry or reconnection.
- Output additive schema v1: BatchId, BatchOrdinal (1-based), TargetTimeoutSec, CollectionDurationMilliseconds (monotonic; includes submission/polling until outcome, excludes cleanup; null if no submission), ConnectionStartedUtc and ConnectionCompletedUtc (name mode), CancellationStatus and JobCleanupStatus. Existing per-target/source statuses retained. CollectionReason differentiates ConnectionFailed, SessionUnavailable, JobStartFailed, RemoteJobFailed, RemoteJobStopped, RemoteJobDisconnected, JobStateReadFailed, JobReceiveFailed, TargetTimeout, BatchSchedulingAborted and WU-02B protocol/source errors. Remote identity remains null on failure. JSON/CSV contain all per-target and per-source results.

## Offline gate

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU02C.ps1
```

Expected WU-01, WU-02A, WU-02B, WU-02C PASS. New synthetic scheduler tests use simulated jobs and clock: throttle, result order, independent connection/start/receive/job failures, deadline, cleanup and cancellation failure stop-scheduling, schema JSON/CSV. No real jobs, registry, endpoints, or network in the synthetic tests. Public export allowlist updated for the third command; existing test cases retained. A successful synthetic test does not establish transport behavior.

## Authorized live gate

Start with two approved targets, first OS/QFE and optional SystemState only. Names below are fictitious. Use a configured endpoint and approved current credentials; never enable remoting solely for the test. If only one target available, mark multi-target coverage NOT RUN. If using a Core endpoint, select the existing real name with -ConfigurationName. No credential capture.

```powershell
Import-Module ./toolkit/SQLManiak.Windows.UpdateAudit/SQLManiak.Windows.UpdateAudit.psd1 -Force
$inventory = @(Get-SqlManiakWindowsUpdateBatch `
    -ComputerName 'server01.example.test','server02.example.test' `
    -IncludeSystemState -ThrottleLimit 2 -TargetTimeoutSec 180)
$inventory | Select-Object BatchOrdinal,RequestedComputerName,ComputerName,CollectionStatus,CollectionReason,CollectionDurationMilliseconds,TargetPowerShellVersion,CancellationStatus,JobCleanupStatus | Format-Table -AutoSize
```

Compare sources individually with WU-02B per-host read if authorized. Repeat only if approved with -IncludePackages -IncludeHistory -HistoryLimit 50; DISM/WUA rights/remoting limitations remain unchanged. Review source status (bounded WUA history may legitimately be Partial). Optionally supply two existing PSSessions via -PSSession instead; confirm caller-owned sessions are still open afterwards. Only in an isolated lab simulate denied/disconnected hosts or short deadline, check explicit errors and cleanup; do not intentionally time out DISM or induce outages in production. Export into fresh approved local destination outside repo. Document whether actual batch used 1+ targets, worker edition, observed results, cleanup, any limitations and NOT RUN gates.
