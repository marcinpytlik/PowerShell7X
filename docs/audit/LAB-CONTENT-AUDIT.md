# Phase 01B — Laboratory Content Audit

Przegląd statyczny 12 par instrukcja/klucz na przypiętym baseline. Priorytet high oznacza potrzebę wcześniejszej walidacji ze względu na legacy, zmianę stanu, uprawnienia lub koszt, nie ocenę podatności. Nie potwierdzamy kompletnej analizy każdego polecenia. Materiały Allfiles i testy wykonania pozostają do kolejnych etapów.

| Lab | Priorytet | Obserwacja | Modernizacja |
|---|---|---|---|
| 01 | medium | ISE, Get-EventLog, zmiana BITS i transkrypcja | VS Code/pwsh, Get-WinEvent, przywrócenie BITS; kontrola transkrypcji |
| 02 | high | AD, zmiana IP/DNS/gateway, IIS i Internet Explorer | Izolowany OU, snapshot sieci, konsola VM, nowoczesny klient HTTP |
| 03A | medium | Pipeline, DHCP, firewall, AD, certyfikaty i Get-EventLog | Get-WinEvent z filtrem u źródła, sprawdzenie modułów Windows |
| 03B | high | WMI, Invoke-Expression w kluczu, zmiana AD i eksport | CIM, bez ewaluacji tekstu, syntetyczny OU, eksport do katalogu labu |
| 04 | medium | SMB/PSDrive, rejestr i AD provider | Rozdzielić filesystem od providerów Windows, kontrolować ścieżki i cleanup |
| 05 | high | WMI legacy, restart DC, zmiana WinRM | CIM na Windows, kontrola ReturnValue; restart tylko dedykowanej VM |
| 06 | medium | Kolekcje, LastLogonDate, masowa zmiana department | List[T], Join-Path, zakres AD, wyjaśnić przybliżony LastLogonDate |
| 07 | high | Podpisywanie, ExecutionPolicy Unrestricted w kluczu, CSV, AD i usługi | VS Code, parametry, walidacja CSV, ShouldProcess, restore polityki |
| 08 | high | WinRM, multi-hop, implicit remoting i instalacja roli | Jawny endpoint, Kerberos/SSH, cleanup sesji i testy double hop |
| 09 | high | Az, VM i dyski, Remove-AzResourceGroup -Force | Tenant/subscription, tag ownership, SKU/region, ograniczony cleanup |
| 10 | high | Graph, EXO, SPO, Teams, szersze scopes w kluczu niż instrukcji, rola admina | Minimalne scopes per zadanie, izolowany tenant, hosty wg zgodności |
| 11 | high | Get-EventLog, PSScheduledJob legacy, ExecutionPolicy Bypass, zmiana AD | Get-WinEvent, Start-Job, Task Scheduler z pwsh, jawna tożsamość |

## Źródła

### 01
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_01_Configuring_Windows_PowerShell_finding_and_running_commands.md) — `a5dd58cd4168d6074e06b7552ed1c3de4b97b864`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_01_Configuring_Windows_PowerShell_finding_and_running_commands.md) — `1446861b89ebedbbe1f7372c0bbcb4129979f90a`

### 02
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_02_Administering_local_systems_using_PowerShell.md) — `2c41bb57f9bd531fe67d5ad4d253edbcce30b6a9`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_02_Administering_local_systems_using_PowerShell.md) — `bd6bb48c057846737378b7a4f2e03ca4915cfcb9`

### 03A
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_03A_Working_with_Windows_PowerShell_Pipeline.md) — `4bb1476bd1632bb4137acd0c9f0b09d4a604293a`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_03A_Working_with_Windows_PowerShell_Pipeline.md) — `25d2da25b54b606c40007c330bd5022815b84c73`

### 03B
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_03B_Working_with_Windows_PowerShell_Pipeline.md) — `38810111f4d8cfe6ce1bdcdf137218e71fb0c74a`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_03B_Working_with_Windows_PowerShell_Pipeline.md) — `c8722b7331ac62b10fffaf96c83aca01477c30b1`

### 04
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_04_Using_PSProviders_and_PSDrives.md) — `eb394c4c6ae3135396b99fb4727309e6a7fe6609`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_04_Using_PSProviders_and_PSDrives.md) — `86edfd70f5f27a41963436651feffc1946f860bf`

### 05
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_05_Making_changes_by_using_CIM_and_WMI.md) — `4d50d6e761204744688d813529719782e0fe641c`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_05_Making_changes_by_using_CIM_and_WMI.md) — `7c68650dd8f6eef7b4c246e7303e60c43ea928f1`

### 06
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_06_Working_with_variables_arrays_and_hash_tables.md) — `0dc0bd7b7186f4a79b5bd9f2f0821502bf8f1894`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_06_Working_with_variables_arrays_and_hash_tables.md) — `8a5b2d2e88e06b09f92cd1f2613e2b2eefe99a2e`

### 07
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_07_Windows_PowerShell_Scripting.md) — `1acaa20f3d4c03120b6c76a222fb649c2f5d33db`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_07_Windows_PowerShell_Scripting.md) — `d89314fe80e510619b0ff74d4e701d5db39cf4a0`

### 08
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_08_Performing_remote_administration_with_PowerShell.md) — `3f4ab633c7601b5b3a3172727918a1603646b954`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_08_Performing_remote_administration_with_PowerShell.md) — `2d3cd76eedd27b169c760e1070c7e1330b51d8bb`

### 09
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md) — `ee7b07982cc4edff0341feab44c7baa7aa77fb75`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_09_Azure_resource_management_with_PowerShell.md) — `c64c6ec63a58225817795c6e76cfe69c4a25f5b1`

### 10
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_10_Managing_Microsoft_365_services_with_PowerShell.md) — `a8c2cfacd6b254aec0338d2f445f5a5dae85e4ce`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_10_Managing_Microsoft_365_services_with_PowerShell.md) — `05a55379c76ad103c0cfaf7503ee9f8c5090d09a`

### 11
- [lab](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_11_Using_background_jobs_and_scheduled_jobs.md) — `d8393999548c3c5c80e0036f90d9f13b790c08c9`
- [answer-key](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_11_Using_background_jobs_and_scheduled_jobs.md) — `c1cb0cebfda7ec170d6de8edc4a671b8fbf61f64`

Runtime: NOT_TESTED dla wszystkich par. Nie kopiujemy odpowiedzi ani danych logowania.
