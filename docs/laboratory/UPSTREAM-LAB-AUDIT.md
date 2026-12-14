# Phase 01F.1 — Upstream Laboratory Requirements Audit

Static review of 12 lab guides and 12 answer keys pinned to d0057f27222e9084e9555e1f184831627e023908. Eleven modules; 705 minutes of source lab durations (not a modern course schedule). Host names normalized to DC1/SVR1/CL1; these are source lab roles, not validated new VM images. Dependencies below are explicit requirements or inferred from commands and scenarios; no assertion that roles/modules are installed. No credentials copied.

| Lab | Module | Minutes | Source hosts | Dependencies | Risks / modernization input |
|---|---|---:|---|---|---|
| L01 | M01 | 60 | DC1, CL1 | Windows PowerShell; ISE; Windows services; Firewall; Security event log; Domain connectivity | Transcript, service startup and event log access; restore service state and remove lab transcript. |
| L02 | M02 | 60 | DC1, SVR1, CL1 | AD DS; ActiveDirectory/RSAT; DNS; NetTCPIP; ServerManager; IIS/WebAdministration | AD mutations, static IP/DNS/gateway and IIS feature/site; console recovery and isolated network. |
| L03A | M03 | 60 | DC1, SVR1, CL1 | DHCP server scopes; DhcpServer/RSAT; ActiveDirectory; NetSecurity; NetTCPIP; DNS cache; Security event log; Certificate provider | Read-only inventories; synthetic data; DHCP scope and certificate fixtures. |
| L03B | M03 | 60 | DC1, SVR1, CL1 | E: drive; WMI; ActiveDirectory; IT department users; HTML/XML/CSV viewer | Reboot and bulk AD change; disposable VM, saved attributes and fixture path. |
| L04 | M04 | 30 | DC1, SVR1, CL1 | SMB administrative share; Registry provider; ActiveDirectory provider | Remote share, HKCU and AD group mutations; scoped share and cleanup. |
| L05 | M05 | 45 | DC1, CL1 | Windows PowerShell 5.1 WMI; CIM Win32 classes; Remote CIM; WinRM service | Reboot/service startup changes; isolated VM and restore original settings. |
| L06 | M06 | 45 | DC1, SVR1, CL1 | ActiveDirectory; Marketing department users; Collections and variables | Bulk department change; scoped synthetic AD users and restore attributes. |
| L07 | M07 | 150 | DC1, SVR1, CL1 | MMC certificates; AD enrollment policy/code signing; E: lab files; ISE or VS Code; ActiveDirectory; Windows services; WSMan remote CIM | Certificate enrollment, policy, AD and services; verify CA/template availability, restrict secrets and restore state. |
| L08 | M08 | 60 | DC1, CL1 | WinRM/PowerShell remoting; ServerManager/NLB; SMBShare; NetSecurity; CIM; Domain authentication | Endpoint/firewall and feature changes; close sessions, restore settings; avoid DC feature mutation in modern design. |
| L09 | M09 | 60 | DC1, CL1 | PowerShell 7; Az; PowerShell Gallery; Azure subscription; Cloud Shell PowerShell/Bash; Azure VM/disk; RDP | Cloud costs and public RDP in source; approved scope and cleanup; see Phase 01E. |
| L10 | M10 | 60 | DC1, CL1 | Microsoft 365 tenant; Graph; ExchangeOnlineManagement; SharePoint Online Management Shell; MicrosoftTeams; User licenses/service plans; Browser | Tenant-wide privilege, licensing and object cleanup; see Phase 01E. |
| L11 | M11 | 15 | DC1, SVR1, CL1 | WinRM; ActiveDirectory; Security event log; PSScheduledJob 5.1; Task Scheduler; E: lab files | Broad remote jobs and scheduled AD mutation; bounded targets and task cleanup. |

## Evidence and traceability

### L01

- [Source line 42](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_01_Configuring_Windows_PowerShell_finding_and_running_commands.md#L42)
- [Source line 86](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_01_Configuring_Windows_PowerShell_finding_and_running_commands.md#L86)
- [Source line 156](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_01_Configuring_Windows_PowerShell_finding_and_running_commands.md#L156)
- [Source line 380](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_01_Configuring_Windows_PowerShell_finding_and_running_commands.md#L380)

Security: SBK01, SBK20; Cloud: None. Proposed delivery: CORE_WITH_SCOPED_LAB_OR_FIXTURE.

### L02

- [Source line 34](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_02_Administering_local_systems_using_PowerShell.md#L34)
- [Source line 66](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_02_Administering_local_systems_using_PowerShell.md#L66)
- [Source line 113](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_02_Administering_local_systems_using_PowerShell.md#L113)
- [Source line 177](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_02_Administering_local_systems_using_PowerShell.md#L177)

Security: SBK02; Cloud: None. Proposed delivery: CORE_WITH_SCOPED_LAB_OR_FIXTURE.

### L03A

- [Source line 32](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_03A_Working_with_Windows_PowerShell_Pipeline.md#L32)
- [Source line 82](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_03A_Working_with_Windows_PowerShell_Pipeline.md#L82)
- [Source line 128](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_03A_Working_with_Windows_PowerShell_Pipeline.md#L128)
- [Source line 144](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_03A_Working_with_Windows_PowerShell_Pipeline.md#L144)

Security: SBK03, SBK04, SBK05; Cloud: None. Proposed delivery: CORE_WITH_SCOPED_LAB_OR_FIXTURE.

### L03B

- [Source line 32](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_03B_Working_with_Windows_PowerShell_Pipeline.md#L32)
- [Source line 60](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_03B_Working_with_Windows_PowerShell_Pipeline.md#L60)
- [Source line 101](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_03B_Working_with_Windows_PowerShell_Pipeline.md#L101)
- [Source line 127](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_03B_Working_with_Windows_PowerShell_Pipeline.md#L127)

Security: SBK03, SBK04, SBK05; Cloud: None. Proposed delivery: CORE_WITH_SCOPED_LAB_OR_FIXTURE.

### L04

- [Source line 34](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_04_Using_PSProviders_and_PSDrives.md#L34)
- [Source line 65](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_04_Using_PSProviders_and_PSDrives.md#L65)
- [Source line 92](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_04_Using_PSProviders_and_PSDrives.md#L92)
- [Source line 131](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_04_Using_PSProviders_and_PSDrives.md#L131)

Security: SBK06; Cloud: None. Proposed delivery: CORE_WITH_SCOPED_LAB_OR_FIXTURE.

### L05

- [Source line 33](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_05_Making_changes_by_using_CIM_and_WMI.md#L33)
- [Source line 47](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_05_Making_changes_by_using_CIM_and_WMI.md#L47)
- [Source line 219](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_05_Making_changes_by_using_CIM_and_WMI.md#L219)
- [Source line 275](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_05_Making_changes_by_using_CIM_and_WMI.md#L275)

Security: SBK07; Cloud: None. Proposed delivery: CORE_WITH_SCOPED_LAB_OR_FIXTURE.

### L06

- [Source line 35](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_06_Working_with_variables_arrays_and_hash_tables.md#L35)
- [Source line 173](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_06_Working_with_variables_arrays_and_hash_tables.md#L173)
- [Source line 205](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_06_Working_with_variables_arrays_and_hash_tables.md#L205)

Security: SBK08; Cloud: None. Proposed delivery: CORE_WITH_SCOPED_LAB_OR_FIXTURE.

### L07

- [Source line 37](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_07_Windows_PowerShell_Scripting.md#L37)
- [Source line 71](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_07_Windows_PowerShell_Scripting.md#L71)
- [Source line 75](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_07_Windows_PowerShell_Scripting.md#L75)
- [Source line 188](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_07_Windows_PowerShell_Scripting.md#L188)

Security: SBK09, SBK10; Cloud: None. Proposed delivery: CORE_WITH_SCOPED_LAB_OR_FIXTURE.

### L08

- [Source line 37](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_08_Performing_remote_administration_with_PowerShell.md#L37)
- [Source line 79](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_08_Performing_remote_administration_with_PowerShell.md#L79)
- [Source line 124](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_08_Performing_remote_administration_with_PowerShell.md#L124)
- [Source line 276](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_08_Performing_remote_administration_with_PowerShell.md#L276)

Security: SBK11, SBK12; Cloud: None. Proposed delivery: CORE_WITH_SCOPED_LAB_OR_FIXTURE.

### L09

- [Source line 34](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L34)
- [Source line 63](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L63)
- [Source line 86](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L86)
- [Source line 140](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L140)

Security: SBK13, SBK14; Cloud: CBK01, CBK02, CBK03, CBK04, CBK05, CBK06, CBK07, CBK08, CBK09, CBK10, CBK11, CBK12. Proposed delivery: OPTIONAL_LIVE_CLOUD_WITH_OFFLINE_ALTERNATIVE.

### L10

- [Source line 36](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_10_Managing_Microsoft_365_services_with_PowerShell.md#L36)
- [Source line 47](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_10_Managing_Microsoft_365_services_with_PowerShell.md#L47)
- [Source line 98](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_10_Managing_Microsoft_365_services_with_PowerShell.md#L98)
- [Source line 383](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_10_Managing_Microsoft_365_services_with_PowerShell.md#L383)

Security: SBK15, SBK16, SBK17; Cloud: CBK13, CBK14, CBK15, CBK16, CBK17, CBK18, CBK19, CBK20, CBK21, CBK22, CBK23, CBK24, CBK25, CBK26, CBK27, CBK28. Proposed delivery: OPTIONAL_LIVE_CLOUD_WITH_OFFLINE_ALTERNATIVE.

### L11

- [Source line 34](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_11_Using_background_jobs_and_scheduled_jobs.md#L34)
- [Source line 62](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_11_Using_background_jobs_and_scheduled_jobs.md#L62)
- [Source line 88](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_11_Using_background_jobs_and_scheduled_jobs.md#L88)
- [Source line 223](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_11_Using_background_jobs_and_scheduled_jobs.md#L223)

Security: SBK18, SBK19; Cloud: None. Proposed delivery: CORE_WITH_SCOPED_LAB_OR_FIXTURE.

## Gaps and boundaries

- Exact VM CPU/RAM/storage sizing not established by reviewed lab instructions
- Host OS versions not consistently specified; no modern image validation
- Installed role/module versions, CA template and dataset availability unverified
- Actual tenant entitlement, subscription budget and external connectivity unverified
- Allfiles contents and vendor lab image provisioning not audited in this subphase

M03A/M03B share module-level security references; they are not duplicate backlog tasks. M01 source WWL tenant terms restrict provided trial use to class; do not assume entitlement or convert to paid. M09/M10 live cloud optional in proposed course, not optional in upstream instructions; offline alternatives do not demonstrate cloud authorization. Windows Server 2025, Windows 11, PS7.6, Linux, Docker and SQL Server are modern design candidates for 01F.2, not upstream requirements. No resource creation, system changes or lab execution.
