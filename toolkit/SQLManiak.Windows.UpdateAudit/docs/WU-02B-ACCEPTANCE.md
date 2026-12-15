# WU-02B — Remote Collection

Status: **VERIFIED offline and positive remote Desktop 5.1 with limitations — Preview**. Module 0.3.0 Preview; WU-02A baseline f59e91d. Operator confirmed collector on Windows / PowerShell 7.6.11 Core with elevated session; worker Windows PowerShell 5.1 Desktop, tested commit `36f55d7c6e5f41984a038605713f6bb76cf38076`.

| Gate | Result |
|---|---|
| WU-01, WU-02A, WU-02B synthetic regression | PASS |
| Remote session target/observed computer | Match |
| Remote OperatingSystem and QFE | Observed |
| Remote DISM and WUAHistory | Observed |
| Remote SystemState | Partial: build/UBR and uptime Observed; one rename signal positive; WuaRebootRequired Unknown |
| CollectionStatus | Partial / IncompleteSources, consistent with contract |
| Remote JSON/CSV synthetic projection and failed target handling | PASS offline |
| Remote independent provider cross-check, live export, session ownership verification | NOT RUN / not reported |
| Remote Core 7.4+, Windows Server/FCI and controlled failure scenarios | NOT RUN |

The WUA history succeeded while WUA SystemInfo.RebootRequired was unavailable/undetermined in the remote context. The exact cause was not established; no code or endpoint settings were changed to force a result. The positive file rename signal was preserved alongside the unknown. The reported names, concrete build/time and real update records are not published. Preview merge records successful Desktop worker evidence, not full remote platform compatibility or production approval.

## Contract

- Local and caller-owned CimSession remain compatible. Optional PSSession parameter set collects OS/QFE and explicitly opted-in DISM, WUA history and SystemState by running the same local collector on the target. No use of network-based WUA calls from the collector; no second-hop resources. Does not install a module on target. It transmits only two fixed trusted local repo source files, InventoryCore.ps1 and SystemState.ps1, and invokes them in a child scope of the existing session, in memory. Do not run with an untrusted repository or untrusted remote endpoint; endpoint controls still apply. No attempt to bypass constrained language/JEA or to modify WinRM, firewall, credentials, delegation, services, updates or registry keys.
- Collector: PowerShell 7.4+ on Windows. Worker intended for Windows Desktop PowerShell 5.1 or Core 7.4+, FullLanguage. Actual worker compatibility on 5.1 and 7.x must be tested separately. Unsupported/restricted endpoints or transport failures are explicit errors. A restricted endpoint can reject invocation before the worker evaluates LanguageMode; do not weaken that endpoint. DISM and WUA may require elevated rights and may be restricted under remoting; errors are preserved, not reinterpreted as empty results.
- Only caller-created PSSession objects, processed sequentially; no discovery, new sessions, reconnection, background jobs or removal by module. Unavailable/busy sessions yield a failed snapshot. New-PSSession failure happens before module call and is operator evidence to log separately. OperationTimeoutSec still applies only to target CIM calls; no guaranteed wall-clock deadline on DISM/WUA or Invoke-Command. WU-02C will address bounded multi-target scheduling and timeout policy.
- JSON worker protocol v1 carries exactly one string envelope so nested source records retain structure, with target engine version/edition. Collector verifies protocol, requested source set, status/count and source completeness. Malformed envelope produces Error (not silent fallback). Trust the authorised endpoint as the observation source; this is schema validation, not cryptographic attestation. JSON dates are preserved as strings where ConvertFrom-Json supports -DateKind; earlier collector versions may return typed ISO dates. Target timestamps are separate from collector UTC times. No synchronized clock assumption.
- Snapshot schema v1 additive: RequestedComputerName (session target), ComputerName (observed target, null on failed invocation), CollectionTransport=PSSession, CollectionStatus (Observed all requested sources observed, Partial some observed/partial and others incomplete, Error no observed/partial sources or invalid invocation), CollectionReason, TargetPowerShellVersion, TargetPSEdition, CollectorStartedUtc, CollectorCompletedUtc. NotRequested remains distinct. OS/QFE always requested; DISM/WUA opted-in, SystemState omitted unless requested. JSON and CSV preserve status including failed target. No automatic compliance decision.

## Offline gate

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU02B.ps1
```

Expected WU-01, WU-02A and WU-02B PASS. New tests exercise synthetic worker, protocol, duplicate/omitted/unrequested sources, invalid counts, malformed/multiple payloads, distinct identities, error vs NotRequested, CSV retention. They do not create a PSSession, read registry/CIM, or access updates. The worker fixture executes only synthetic in-memory functions.

## Authorized live gate — one target first

Use an existing permitted Windows PowerShell Remoting endpoint; do not enable one solely for testing. If no approved endpoint is available, mark NOT RUN. The following example assumes a pre-existing endpoint, sufficient operator rights and the current domain context. Replace the server name. The worker never assumes the endpoint uses PowerShell 7; verify target version in the result. For an existing approved PowerShell 7 endpoint, explicitly select its real ConfigurationName at session creation. For 5.1 test the existing default endpoint separately. No session credentials in scripts/reports.

```powershell
Import-Module ./toolkit/SQLManiak.Windows.UpdateAudit/SQLManiak.Windows.UpdateAudit.psd1 -Force
$session = $null
try {
    $session = New-PSSession -ComputerName 'server01.example.test' -ErrorAction Stop
    $inventory = @(Get-SqlManiakWindowsUpdateInventory -PSSession $session -IncludeSystemState)
    $inventory | Select-Object RequestedComputerName,ComputerName,CollectionStatus,CollectionReason,TargetPowerShellVersion,TargetPSEdition
    $inventory.Sources | Format-Table Source,Status,Reason,RecordCount
    $inventory.Sources | Where-Object Source -eq SystemState | Select-Object -ExpandProperty Records
    # Only for a separately approved elevated read on this target:
    $inventory = @(Get-SqlManiakWindowsUpdateInventory -PSSession $session -IncludeSystemState -IncludePackages -IncludeHistory -HistoryLimit 50)
    $inventory | Select-Object RequestedComputerName,ComputerName,CollectionStatus,CollectionReason,TargetPowerShellVersion,TargetPSEdition
    $inventory.Sources | Format-Table Source,Status,Reason,RecordCount,TotalAvailable
} finally {
    if ($null -ne $session) { Remove-PSSession -Session $session }
}
```

Compare target identity, build, boot and source results with the existing local procedure on the same host if authorised; do not expect identical WUA/DISM counts if servicing changed concurrently. A bounded history is legitimately Partial. Verify the module does not remove a caller-owned session before caller cleanup. Negative cases (restricted/busy/disconnected session, denied DISM/WUA) only in authorised lab; do not induce failures on production. Export into a new approved local directory if authorized, not the repo.

References: [Invoke-Command](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/invoke-command), [about_PSSessions](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_pssessions), [WUA remote limitations](https://learn.microsoft.com/windows/win32/wua_sdk/using-wua-from-a-remote-computer).
