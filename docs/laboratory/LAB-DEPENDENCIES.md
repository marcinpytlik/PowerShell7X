# Laboratory dependencies and delivery mapping

Design candidates, not a compatibility certification. Exact versions and image hashes pending Phase 05. Use PowerShell 7.6 primarily; Windows PowerShell 5.1 only for explicitly labelled legacy tasks; no Linux claim for Windows providers. Preserve Phase 01C evidence boundaries.

| Lab | Primary | Fallback | Source dependency observations |
|---|---|---|---|
| L01 | LAB-WINDOWS | LAB-CORE (partial) | Windows PowerShell; ISE; Windows services; Firewall; Security event log; Domain connectivity |
| L02 | LAB-WINDOWS | LAB-CORE (partial) | AD DS; ActiveDirectory/RSAT; DNS; NetTCPIP; ServerManager; IIS/WebAdministration |
| L03A | LAB-WINDOWS | LAB-CORE (partial) | DHCP server scopes; DhcpServer/RSAT; ActiveDirectory; NetSecurity; NetTCPIP; DNS cache; Security event log; Certificate provider |
| L03B | LAB-WINDOWS | LAB-CORE (partial) | E: drive; WMI; ActiveDirectory; IT department users; HTML/XML/CSV viewer |
| L04 | LAB-WINDOWS | LAB-CORE (partial) | SMB administrative share; Registry provider; ActiveDirectory provider |
| L05 | LAB-WINDOWS | LAB-CORE (partial) | Windows PowerShell 5.1 WMI; CIM Win32 classes; Remote CIM; WinRM service |
| L06 | LAB-WINDOWS | LAB-CORE (partial) | ActiveDirectory; Marketing department users; Collections and variables |
| L07 | LAB-WINDOWS | LAB-CORE (partial) | MMC certificates; AD enrollment policy/code signing; E: lab files; ISE or VS Code; ActiveDirectory; Windows services; WSMan remote CIM |
| L08 | LAB-WINDOWS | LAB-CORE (partial) | WinRM/PowerShell remoting; ServerManager/NLB; SMBShare; NetSecurity; CIM; Domain authentication |
| L09 | LAB-CLOUD | LAB-CORE (partial) | PowerShell 7; Az; PowerShell Gallery; Azure subscription; Cloud Shell PowerShell/Bash; Azure VM/disk; RDP |
| L10 | LAB-CLOUD | LAB-CORE (partial) | Microsoft 365 tenant; Graph; ExchangeOnlineManagement; SharePoint Online Management Shell; MicrosoftTeams; User licenses/service plans; Browser |
| L11 | LAB-WINDOWS | LAB-CORE (partial) | WinRM; ActiveDirectory; Security event log; PSScheduledJob 5.1; Task Scheduler; E: lab files |

## Profile gates

### LAB-CORE

- Licensing: Check host and tool terms; no cloud entitlement required.
- Preflight: Verify exact engine/module versions, writable fixture root, command origins, offline fixtures and no production credentials.
- Cleanup: Remove only run-owned fixture directory and terminate lab processes.

### LAB-WINDOWS

- Licensing: Verify Windows Server and Windows client guest/host entitlements and evaluation conditions; no assumed production use rights.
- Preflight: Verify virtualization, isolated switch, unique domain, DNS, clock, roles, delegated identities, console recovery and baseline reset.
- Cleanup: Remove scoped objects and restore service/network/task settings; rebuild coordinated disposable domain environment when needed.

### LAB-CROSSPLATFORM

- Licensing: SQL Developer nonproduction only; verify Docker Desktop commercial terms and Linux distribution terms.
- Preflight: Verify architecture, engine, SSH host identity, approved image digest, storage, ports and synthetic SQL credentials.
- Cleanup: Remove only lab-owned containers, networks and volumes after approval; retain required evidence.

### LAB-CLOUD

- Licensing: Azure and M365 independent optional tracks; approved budget, entitlements and service plans; no automatic purchase or assumed trial.
- Preflight: Separate tenant/subscription and identity, module/OS checks, permissions, approved cost and exact target IDs; SPO Windows compatibility where required.
- Cleanup: Instructor-approved resource/object and grant cleanup, retention-aware verification and residual cost review.

Module candidates: ActiveDirectory, DhcpServer, NetTCPIP, NetSecurity, DnsClient, ServerManager, WebAdministration, SMBShare, ScheduledTasks, CimCmdlets, PKI; verify exact host/edition and compatibility import. PSScheduledJob and Get-WmiObject are explicit 5.1 legacy exercises, not native PS7. Graph, EXO, SPO and Teams run in separate processes; Az and M365 tracks independently enabled. Pester/PSScriptAnalyzer and SqlServer module pins deferred. No automatic installation or license activation. See security and cloud backlogs for specific permission and cost gates.
