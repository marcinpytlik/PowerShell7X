# WU-02A — Windows System State & Reboot Detection

Status: **VERIFIED offline and positive local inventory — Preview**. Module 0.2.0 Preview; WU-01 baseline 147cc6b. Operator confirmed Windows / PowerShell 7.6.11 Core at commit `4e6a2db9dc72d78f103aa47d0e6022aaf60e8d8f`. No system changes or reboot required.

| Gate | Result |
|---|---|
| WU-01 offline regression | PASS |
| WU-02A synthetic tests | PASS |
| Local OperatingSystem, QFE, SystemState | Observed |
| Build and UBR | Observed; CIM and registry build match |
| Boot time and uptime | Observed; nonnegative elapsed seconds |
| Reboot indicators | Observed; one selected file-rename signal positive, other four negative |
| JSON/CSV state export | PASS synthetic |
| Independent local provider cross-check and live export | NOT RUN / not reported |
| Remote and controlled live negative tests | NOT RUN |

The positive rename signal does not identify a Windows Update cause or authorize reboot. Specific machine identifiers, timestamps, package names and pending file paths are not published. Operator output was clean; code unchanged. Preview merge is not a full integration or production GA approval.

## Contract

`-IncludeSystemState` is local-only, explicitly opt-in. The original four source results remain unchanged when not requested. An additional `SystemState` source contains one record with per-field statuses. The schema v1 is extended additively; CSV has additional columns. The state collection queries local Win32_OperatingSystem (independent of the original OS source), registry HKLM read-only using native view, and the WUA SystemInfo COM property. Multiple reads are not atomic. `ObservedUtc` records the local CIM sampling time. No registry modification, update search, service startup configuration, or reboot.

- Build uses CIM BuildNumber and the registry CurrentBuildNumber + UBR (DWORD). Only an exact matching build with valid nonnegative UBR (including zero) yields FullBuild. Conflict or unavailable data => null FullBuild; no fallback guessing. FullBuild is build.revision, not the complete Windows marketing version.
- LastBootUtc / UptimeSeconds use typed local CIM LastBootUpTime and UTC sampling time. Unspecified/local datetime uses the target local time zone if unambiguous. Invalid, absent, ambiguous, or future boot time => unknown. Wall-clock elapsed time is not a monotonic timer; clock adjustments and fast startup can affect interpretation.
- Signals: CBS RebootPending key, Windows Update RebootRequired key, Session Manager PendingFileRenameOperations and PendingFileRenameOperations2 nonempty MULTI_SZ, and boolean WUA SystemInfo.RebootRequired. None of the pending file names are retained. Accessible parent key with absent marker is NotObserved; missing/inaccessible parent or malformed value is Unknown. NotObserved is scoped to the specific signal, not proof of no restart requirement.
- RebootAssessment: SignalObserved if any selected signal positive (even with unknowns); Unknown if no positives but at least one unknown; NoSelectedSignalObserved only if all selected signals read and negative. These are diagnostic signals, not instructions to reboot, not a complete assessment of all possible products, and not proof of patch compliance. File rename signals can originate outside Windows Update.
- SystemState status Observed means all selected fields determined; Partial means at least one unknown/conflict; Error indicates unexpected provider failure. Nonempty positive markers do not override the source completeness distinction.

## Offline gate

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU02A.ps1
```

Expected WU-01 PASS and WU-02A PASS, clean tree. No registry, CIM, COM or network calls in synthetic test. Tests cover UBR 0, mismatch, malformed value, typed boot, invalid/future boot, state unknown, positive despite unknown, rename states, JSON/CSV. Actual Windows provider behavior is not established by synthetic tests.

## Authorized local live gate

```powershell
Import-Module ./toolkit/SQLManiak.Windows.UpdateAudit/SQLManiak.Windows.UpdateAudit.psd1 -Force
$inventory = @(Get-SqlManiakWindowsUpdateInventory -Local -IncludeSystemState)
$inventory.Sources | Format-Table Source,Status,Reason,RecordCount
$inventory.Sources | Where-Object Source -eq SystemState |
    Select-Object -ExpandProperty Records | Format-List
Get-CimInstance Win32_OperatingSystem | Select-Object BuildNumber,LastBootUpTime
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' |
    Select-Object CurrentBuildNumber,UBR
(New-Object -ComObject Microsoft.Update.SystemInfo).RebootRequired
```

Compare matching build/UBR, last boot timestamp after timezone conversion, nonnegative uptime (seconds increase between samples), and WUA boolean vs WuaRebootRequired. Unknown or conflict is recorded rather than guessed. If a parent registry key is absent, Unknown is expected. Repeat WU-01 local collection with explicit DISM/WUA only in an authorized elevated session if needed. Do not modify registry to simulate state, install updates, or restart a production host; positive/negative controlled signal tests belong in isolated lab. Test JSON/CSV export into a new approved local directory if authorized, not the repository.

References: [Win32_OperatingSystem](https://learn.microsoft.com/windows/win32/cimwin32prov/win32-operatingsystem), [WMI uptime guidance](https://learn.microsoft.com/windows/win32/wmisdk/wmi-tasks--desktop-management), [WUA SystemInfo.RebootRequired](https://learn.microsoft.com/windows/win32/api/wuapi/nf-wuapi-isysteminformation-get_rebootrequired), [Microsoft reboot signal example (proof of concept, not production DSC recommendation)](https://learn.microsoft.com/powershell/dsc/reference/resources/microsoft/windows/rebootpending/).
