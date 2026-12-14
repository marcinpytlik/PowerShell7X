# Azure RBAC — design candidates

Role i akcje poniżej są kandydatami projektowymi, nie kompletnym minimalnym zestawem uprawnień ani wynikiem testu. Konkretne parametry New-AzVM mogą wymagać dodatkowych operacji. Azure RBAC nie jest Entra directory role ani prawem logowania do OS.

| ID | Operacja | Kandydat | Zakres | Przykładowe akcje | Wykonawca |
|---|---|---|---|---|---|
| AP01 | Discover assigned context and RG resources | Reader | Assigned RG; subscription discovery limited by actual access | Microsoft.Resources/subscriptions/resourceGroups/read; resource reads | Student |
| AP02 | Provision dedicated RG and role assignments | Separate instructor provisioning identity | Subscription for RG creation; assignment scope for RBAC | Microsoft.Resources/subscriptions/resourceGroups/write; Microsoft.Authorization/roleAssignments/write (separate authorization) | Instructor |
| AP03 | Create/update VM and managed disk | Virtual Machine Contributor candidate | Dedicated RG; preprovisioned network | Microsoft.Compute/virtualMachines/write; Microsoft.Compute/disks/write; network join rights on target subnet/NIC as needed | Student |
| AP04 | Provision virtual network, NSG and NIC | Network Contributor candidate | Dedicated lab network scope | Microsoft.Network/virtualNetworks/write; networkInterfaces/write; networkSecurityGroups/write; subnet join | Instructor |
| AP05 | Deallocate VM | Virtual Machine Contributor candidate | Assigned VM or RG | Microsoft.Compute/virtualMachines/deallocate/action | Student |
| AP06 | Remove entire dedicated RG | Instructor cleanup identity with explicitly authorized group deletion | Exact disposable RG | Microsoft.Resources/subscriptions/resourceGroups/delete; validate locks, deny assignments and dependencies | Instructor |
| AP07 | Cloud Shell provider registration and budgets | Separate instructor/billing identity | Subscription or applicable billing scope | Microsoft.CloudShell/register/action; budget permissions depend on scope and agreement | Instructor |

Instructor provisions resource group, network and role assignments; student never needs Owner by default. VM Contributor alone does not grant management of the VNet or role assignments. Use explicit tenant/subscription IDs, process-scoped context autosave and context checks before every mutation; use DefaultProfile where supported. No role grants or sign-in in this phase. Test permitted and denied operations in Phase 05/08; verify actual provider operations and scope before delivery. Interactive MFA and workload identity are separate flows; use managed identity/federation only where supported, never embedded secrets. Cleanup requires explicit approval and exact resource ID/ownership verification, not Force alone.

[Built-in roles](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles) · [Compute roles](https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/compute) · [Network roles](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/networking) · [Context](https://learn.microsoft.com/en-us/powershell/azure/context-persistence)
