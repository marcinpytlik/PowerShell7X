# PowerShell7X — Security Baseline (01D.2)

Projekt standardów szkoleniowych, nie certyfikacja bezpieczeństwa środowiska. Wymagania są decyzjami kursu; odnośniki Microsoft Learn sprawdzono 2026-12-14. Demonstracje są planowane, nie wykonane. Szczegółowe konfiguracje oraz testy w późniejszych fazach.

## SB01 — Execution Policy & Application Control

**Powiązania:** SEC09, SEC19.

**Uzasadnienie:** Windows policy provides guardrails, not a security boundary; non-Windows policy is not enforceable in the same way.

**Wymagania:** Read all scopes; respect organizational GPO; teach App Control for Business and AppLocker separately from policy, including policy-driven constrained language. Any policy change needs an isolated Windows lab and restoration plan.

**Niedopuszczalne:** No routine Bypass or Unrestricted, no attempts to override organizational policy.

**Demo:** Read Get-ExecutionPolicy -List on three profiles; distinguish GPO precedence and Linux behavior.

**Warunek wykonania:** Read-only; no policy mutation.

**Źródła:** [EP](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies?view=powershell-7), [PS](https://learn.microsoft.com/en-us/powershell/scripting/security/security-features)

## SB02 — Authenticode & Code Signing

**Powiązania:** SEC03, SEC09.

**Uzasadnienie:** A signature establishes integrity and signer identity subject to trust validation, not code safety.

**Wymagania:** Windows lab: review certificate purpose, chain, expiry, timestamp and private-key protection; inspect signature before execution; use separate disposable signing identity.

**Niedopuszczalne:** No trusting arbitrary publishers, exporting signing private keys for class distribution, or claiming valid signature means safe code.

**Demo:** Inspect a known signed fixture and a modified copy; explain trust outcomes without trusting a new CA on the host.

**Warunek wykonania:** Dedicated Windows lab; signing and trust changes require instructor approval.

**Źródła:** [PS](https://learn.microsoft.com/en-us/powershell/scripting/security/security-features)

## SB03 — Credentials & Secret Management

**Powiązania:** SEC10, SEC20.

**Uzasadnienie:** PSCredential and SecureString reduce accidental exposure but are not vaults or protection against a compromised process. SecureString is not encrypted in memory on non-Windows.

**Wymagania:** Prompt only when necessary; use SecretManagement as a vault abstraction, review extension trust, use SecretStore for a local user lab with password authentication; for unattended use choose an approved workload identity or vault. Never write secrets to logs.

**Niedopuszczalne:** No literal passwords, plaintext conversion in normal examples, shared credentials or disabling vault authentication for convenience.

**Demo:** Use synthetic secrets in an isolated user vault; verify get/remove without printing the secret.

**Warunek wykonania:** Explicit local vault setup and cleanup; no real credentials.

**Źródła:** [VAULT](https://learn.microsoft.com/en-us/powershell/utility-modules/secretmanagement/security-concepts), [VAULT2](https://learn.microsoft.com/powershell/utility-modules/secretmanagement/overview), [PS](https://learn.microsoft.com/en-us/powershell/scripting/security/security-features)

## SB04 — Least Privilege & Identity Separation

**Powiązania:** SEC02, SEC06, SEC16, SEC17.

**Uzasadnienie:** Authentication is not authorization; elevation is task specific.

**Wymagania:** Separate ordinary user, delegated operator and instructor provisioning identities. Use task-scoped roles and resource ACL; temporary elevation where supported, with recovery planning.

**Niedopuszczalne:** No routine Domain Admin or Global Administrator use; no shared privileged account.

**Demo:** Compare a permitted read and denied write under a delegated lab identity.

**Warunek wykonania:** Dedicated lab accounts and approved target only.

**Źródła:** [IDENTITY](https://learn.microsoft.com/en-us/azure/security/fundamentals/identity-management-best-practices)

## SB05 — Active Directory Administration

**Powiązania:** SEC02, SEC05, SEC08.

**Uzasadnienie:** Broad queries followed by writes can affect unintended objects.

**Wymagania:** Use dedicated OU, explicit search base and identity list; validate target count and ownership, preview with WhatIf where supported; record rollback values and verify postconditions.

**Niedopuszczalne:** No domain-wide write pipeline or unbounded bulk change; WhatIf is not a transaction or rollback.

**Demo:** Show read-only target preview and synthetic before/after record; actual change only in dedicated OU.

**Warunek wykonania:** Windows AD lab; delegated rights, snapshot or tested reversal.

**Źródła:** [IDENTITY](https://learn.microsoft.com/en-us/azure/security/fundamentals/identity-management-best-practices)

## SB06 — Kerberos, NTLM & Double Hop

**Powiązania:** SEC12.

**Uzasadnienie:** Negotiate may select Kerberos or NTLM; authenticating to B does not automatically grant access from B to C.

**Wymagania:** Use DNS names and correct SPNs in domain lab; verify actual authentication with appropriate server evidence. Analyze second hop by service/protocol: delegation support differs; prefer scoped service identities or JEA where suitable. KCD/RBCD are not general solutions for a second WinRM hop.

**Niedopuszczalne:** No unconstrained delegation, blanket CredSSP or wildcard TrustedHosts. CredSSP delegates credentials to remote host and needs exceptional review.

**Demo:** A-to-B-to-C diagram and controlled read to demonstrate denied second hop and approved alternative.

**Warunek wykonania:** Dedicated domain lab; no changes to real SPNs/delegation.

**Źródła:** [HOP](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/ps-remoting-second-hop?view=powershell-7.6), [WINRM](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/winrm-security?source=recommendations&view=powershell-7.5)

## SB07 — WinRM & SSH Remoting

**Powiązania:** SEC07, SEC11, SEC12, SEC18.

**Uzasadnienie:** Transport, authentication, endpoint authorization and execution identity are separate. WinRM with Kerberos/Negotiate can protect message contents over HTTP after authentication; HTTPS adds TLS and server certificate validation.

**Wymagania:** Review listener, network profile, firewall and endpoint ACL; use explicit host/endpoint, verified TLS or Kerberos as appropriate; SSH validates host keys and uses approved key authentication. Close sessions in finally.

**Niedopuszczalne:** No wildcard TrustedHosts, unencrypted WinRM, blanket firewall opening or skipping certificate/host-key validation.

**Demo:** Compare read-only WinRM/SSH session properties in dedicated hosts; no automatic enable-remoting.

**Warunek wykonania:** Windows/SSH lab, preconfigured by instructor.

**Źródła:** [WINRM](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/winrm-security?source=recommendations&view=powershell-7.5), [SSH](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/ssh-remoting-in-powershell?view=powershell-7.5)

## SB08 — Just Enough Administration

**Powiązania:** SEC12, SEC17.

**Uzasadnienie:** JEA restricts Windows PowerShell remoting capabilities and execution identity; SSH remoting does not provide equivalent JEA endpoint support.

**Wymagania:** Define role capabilities, visible commands/parameters and controlled run-as identity; protect role files; review escape paths and audit identity. Test both allowed and denied operations.

**Niedopuszczalne:** No broad wildcard command exposure, arbitrary script execution or unrestricted privileged endpoint for students.

**Demo:** Instructor provisions Windows JEA endpoint; student tests a permitted command and denied operation.

**Warunek wykonania:** Dedicated Windows endpoint; review module and engine compatibility before delivery.

**Źródła:** [HOP](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/ps-remoting-second-hop?view=powershell-7.6), [SSH](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/ssh-remoting-in-powershell?view=powershell-7.5)

## SB09 — Microsoft Entra ID & MFA

**Powiązania:** SEC13, SEC15, SEC16, SEC17.

**Uzasadnienie:** Delegated authorization uses user context and consented permissions, not automatically every directory privilege.

**Wymagania:** Use interactive supported authentication, phishing-resistant MFA where available, dedicated tenant, task-scoped delegated permissions plus appropriate user role. Validate tenant and context before any change.

**Niedopuszczalne:** No routine Global Administrator, password-based automation, or circumventing Conditional Access.

**Demo:** Inspect signed-in tenant and consented scopes without exposing tokens; use read-only operation.

**Warunek wykonania:** Dedicated tenant; licenses and exact task permissions verified in 01E.

**Źródła:** [IDENTITY](https://learn.microsoft.com/en-us/azure/security/fundamentals/identity-management-best-practices)

## SB10 — Managed Identity & Workload Identity

**Powiązania:** SEC13, SEC15, SEC17, SEC19.

**Uzasadnienie:** Non-human identities are not user MFA sessions; compromise of a workload identity can still grant its assigned rights.

**Wymagania:** Prefer managed identity on supported Azure hosts or workload federation where supported; certificate-based service principal where needed; minimize application permissions and RBAC, assign owner and lifecycle. Rotate/revoke credentials and remove assignments.

**Niedopuszczalne:** No shared human login for scheduled cloud automation; no embedded client secret; no broad app permissions by default.

**Demo:** Compare user versus workload identity using a diagram and inspect approved lab identity metadata without tokens.

**Warunek wykonania:** Cloud lab only; exact support and permissions verified in 01E.

**Źródła:** [IDENTITY](https://learn.microsoft.com/en-us/azure/security/fundamentals/identity-management-best-practices), [WORKLOAD](https://learn.microsoft.com/entra/fundamentals/zero-trust-protect-engineering-systems)

## SB11 — Module Supply Chain Security

**Powiązania:** SEC04, SEC09.

**Uzasadnienie:** Installing/importing modules can execute third-party code; repository trust does not prove package safety.

**Wymagania:** Use approved repository, pinned versions/dependencies, review source and publisher, verify integrity where available; distinguish PSResourceGet from legacy PowerShellGet. Stage modules before class, with no network in offline labs.

**Niedopuszczalne:** No blind latest install, global repository trust changes or dynamic evaluation of downloaded text.

**Demo:** Read installed module metadata and compare pinned approved manifest; no install.

**Warunek wykonania:** Offline read-only demonstration; package acquisition separately reviewed.

**Źródła:** [PKG](https://learn.microsoft.com/en-us/powershell/gallery/powershellget/supported-repositories?view=powershellget-3.x), [PKG2](https://learn.microsoft.com/powershell/gallery/powershellget/update-powershell-51), [PS](https://learn.microsoft.com/en-us/powershell/scripting/security/security-features)

## SB12 — Logging, Transcription & Audit

**Powiązania:** SEC01, SEC20.

**Uzasadnienie:** Transcripts and script block logging can contain secrets; platform channels differ.

**Wymagania:** Use synthetic data; restrict ACL, retention and access, stop transcripts in finally. Windows PowerShell and PowerShell Core event channels differ; Linux logging uses platform logging. Evaluate Protected Event Logging with appropriate key handling.

**Niedopuszczalne:** No secret-bearing transcript, public log export or disabling audit to hide operations.

**Demo:** Generate a synthetic transcript in owned folder, inspect and remove; compare configured logging locations.

**Warunek wykonania:** Local fixture only; logging-policy changes reserved for dedicated lab.

**Źródła:** [LOG51](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_logging?view=powershell-5.1), [LOG7](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_logging_windows?view=powershell-7.3), [LOGLINUX](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_logging_non-windows?view=powershell-7.6)

## SB13 — Background Jobs & Scheduled Tasks

**Powiązania:** SEC18, SEC19.

**Uzasadnienie:** Background processes have their own context; scheduling adds persistent execution and identity risk.

**Wymagania:** Use fixed task action and trusted absolute script path with restrictive ACL; explicit least-privileged identity; bounded waits and job cleanup; check result and exit code. Separate legacy PSScheduledJob from Task Scheduler and cross-platform schedulers.

**Niedopuszczalne:** No broad host discovery followed by remote execution; no automatic policy bypass; no stored plaintext task password.

**Demo:** Run fixed local computation with bounded wait and cleanup; scheduled task only in dedicated Windows lab.

**Warunek wykonania:** No persistence on student host; task creation instructor-approved.

**Źródła:** [EP](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies?view=powershell-7), [IDENTITY](https://learn.microsoft.com/en-us/azure/security/fundamentals/identity-management-best-practices)

## SB14 — Laboratory Isolation & Cleanup

**Powiązania:** SEC02, SEC04, SEC06, SEC07, SEC11, SEC14, SEC18, SEC20.

**Uzasadnienie:** Course controls must prevent accidental changes to production and shared resources.

**Wymagania:** Use disposable VM/tenant/subscription or restricted container as appropriate. Verify exact resource IDs, tags and lab ownership before deletion; maintain rollback or restore plan, budgets and cleanup check. Process isolation alone is not a sandbox.

**Niedopuszczalne:** No production endpoints, broad deletes, unknown target or unattended destructive cleanup.

**Demo:** Review preflight manifest and cleanup checklist; simulate deletion on synthetic identifiers.

**Warunek wykonania:** Course design decision; no live deletion in this phase.

**Źródła:** Decyzja projektowa PowerShell7X.
