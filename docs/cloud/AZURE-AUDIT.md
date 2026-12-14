# Phase 01E.1 — Azure PowerShell audit

Przegląd statyczny obu plików M09 (60 minut), identyfikatory blob zgodne z zamrożonym baseline. 12 ustaleń. Nie uruchomiono poleceń, nie instalowano Az i nie tworzono zasobów. P1: modernizacja przed dostarczeniem ćwiczenia; P2: korekta dydaktyczna.

| ID | Priorytet | Obserwacja | Zalecenie | Źródło |
|---|---|---|---|---|
| AZ01 | P1 | Downloaded installer executed as elevated code | Provision supported pwsh and pinned reviewed modules before class; no download-and-evaluate pattern. | [81](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_09_Azure_resource_management_with_PowerShell.md#L81) |
| AZ02 | P1 | Unpinned Az installation with Force | Pin tested Az.Accounts, Az.Resources, Az.Compute and Az.Network versions in Phase 05; verify imports on Windows and Linux; no automatic installation. | [100](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_09_Azure_resource_management_with_PowerShell.md#L100) |
| AZ03 | P1 | Implicit sign-in context | Use supported interactive MFA; validate tenant/subscription IDs and explicitly select context; process-scoped autosave disabled in dedicated session. | [67](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L67) |
| AZ04 | P2 | Ephemeral Cloud Shell followed by contradictory storage instruction | Choose ephemeral or persistent explicitly; record preinstalled module versions and context; register provider via instructor if needed. | [137](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_09_Azure_resource_management_with_PowerShell.md#L137) |
| AZ05 | P1 | Assumes empty subscription | Use instructor-provisioned disposable RG with ownership ID; no need to have empty subscription; deny targets outside assigned scope. | [84](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L84) |
| AZ06 | P1 | Student creates resource group with first-name naming | Instructor creates unique RG; delegate scoped access; use fixed approved region and tags. | [86](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L86) |
| AZ07 | P2 | Scenario says Server 2019 but parameters use Server 2022 | Align narrative and explicit image publisher/offer/SKU/version; verify availability, quota, VM size and cost in Phase 05. | [90](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L90) |
| AZ08 | P1 | Public IP and RDP exposure | Default private VM without public IP or inbound internet RDP; approved private access or Bastion only after cost review; read-only fallback. | [111](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L111) |
| AZ09 | P1 | Guest shutdown treated as stopping VM | Verify deallocated power state, not guest shutdown; disks and other resources may still incur charges. | [140](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L140) |
| AZ10 | P1 | Disk addition and VM update | Validate approved VM ID, disk size/SKU, LUN and quota; review changes and verify attachment; account for disk costs. | [150](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L150) |
| AZ11 | P1 | Group deletion by name with Force | Instructor verifies full RG ID, ownership, context, inventory and explicit approval; no unattended deletion; verify residual resources. | [266](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_AK_09_Azure_resource_management_with_PowerShell.md#L266) |
| AZ12 | P1 | VM administrator credential handling | Unique synthetic/disposable lab credentials via secure prompt; never output or persist plaintext; distinguish human from workload identity. | [100](https://github.com/MicrosoftLearning/AZ-040T00-Automating-Administration-with-PowerShell/blob/d0057f27222e9084e9555e1f184831627e023908/Instructions/Labs/LAB_09_Azure_resource_management_with_PowerShell.md#L100) |

## Hosty i moduły

PowerShell 7.6 Windows/Linux jako docelowe hosty; Cloud Shell jako oddzielny profil zarządzany przez Microsoft. Windows PowerShell 5.1 tylko ścieżka legacy, nie domyślny host. Az jest pakietem zbiorczym; wymagane komponenty Accounts, Resources, Compute, Network. Przed dostarczeniem przypiąć wspierane wersje i zależności po testach importu i parametrów; nie deklarujemy kompatybilności konkretnej wersji bez testu. Cloud Shell nie gwarantuje identycznej wersji. MSI Az nie jest instalatorem dla PS7. Nie zmieniamy polityki wykonania ani nie aktualizujemy silnika w trakcie ćwiczenia.

## Koszty i izolacja

Budżet i alert nie stanowią limitu wydatków. Instructor zatwierdza SKU, region, limit czasu, quota i estymację przed wdrożeniem. Brak publicznego RDP w domyślnym wariancie. Bastion może kosztować nawet bez aktywnej sesji; wariant offline/read-only gdy brak zatwierdzonego budżetu. Guest shutdown nie gwarantuje deallocation. Po cleanup zweryfikować zasoby i późniejsze dane kosztowe; billing może być opóźniony. Cloud Shell ephemeral nie wymaga konta storage; trwały tryb może generować koszt. Nie zakładamy darmowych kredytów ani konkretnych cen/licencji.

## Źródła Microsoft Learn

- [install](https://learn.microsoft.com/en-us/powershell/azure/install-azps)
- [support](https://learn.microsoft.com/en-us/powershell/azure/azureps-support-lifecycle)
- [context](https://learn.microsoft.com/en-us/powershell/azure/context-persistence)
- [shell](https://learn.microsoft.com/en-us/azure/cloud-shell/get-started/ephemeral)
- [roles](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles)
- [compute](https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/compute)
- [network](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/networking)
- [billing](https://learn.microsoft.com/azure/virtual-machines/states-billing)
- [budget](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/tutorial-acm-create-budgets)
