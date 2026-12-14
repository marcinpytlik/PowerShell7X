# Phase 01D.3 — Security Backlog

20 tasks (18 P1, 2 P2), one per audit finding. All 14 baseline standards traced; every task remains PLANNED / NOT_TESTED. P1 must be resolved or explicitly deferred with a safe alternative before delivery. P2 requires teaching clarification. Phase references are proposed delivery destinations, not completed work. 01E verifies cloud permissions, 03/04 builds materials, 05 provisions labs, 07/08 develop security/cloud content. No production execution. Changes of state need explicit instructor approval, verified targets and a rollback plan.

## SBK01 — Safe transcription

- Finding: SEC01; module: M01; priority: P1.
- Standards: SB12.
- Environment: LOCAL_FIXTURE; target phases: 03, 04.
- Acceptance: Synthetic transcript in owned folder; no credentials; verify restricted access and Stop-Transcript on failure.
- Rollback/cleanup: Remove owned transcript according to lab retention rules.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK02 — Delegated AD and network changes

- Finding: SEC02; module: M02; priority: P1.
- Standards: SB04, SB05, SB14.
- Environment: WINDOWS_AD_LAB; target phases: 03, 04, 05.
- Acceptance: Separate delegated OU exercise from network changes; demonstrate denied write outside OU, confirm VM console and saved network configuration.
- Rollback/cleanup: Remove only created lab objects; restore network settings via console or approved snapshot.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK03 — Read-only certificate inventory

- Finding: SEC03; module: M03; priority: P2.
- Standards: SB02.
- Environment: WINDOWS_LAB; target phases: 03, 04.
- Acceptance: Show certificate metadata without key export or elevation unless justified; explain expiry and private-key presence.
- Rollback/cleanup: Remove only temporary report.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK04 — Replace dynamic report evaluation

- Finding: SEC04; module: M03; priority: P1.
- Standards: SB11, SB14.
- Environment: LOCAL_FIXTURE; target phases: 03, 04.
- Acceptance: Use known local report path and platform-specific viewer; no Invoke-Expression; test missing file and untrusted path rejection.
- Rollback/cleanup: Remove generated report within owned fixture.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK05 — Bounded AD pipeline updates

- Finding: SEC05; module: M03; priority: P1.
- Standards: SB05.
- Environment: WINDOWS_AD_LAB; target phases: 03, 04, 05.
- Acceptance: Use explicit OU and approved identity list; validate count; preview WhatIf; test rejection of out-of-scope identity.
- Rollback/cleanup: Restore recorded attributes on exact approved objects.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK06 — Scoped SMB share

- Finding: SEC06; module: M04; priority: P1.
- Standards: SB04, SB14.
- Environment: WINDOWS_AD_LAB; target phases: 03, 04, 05.
- Acceptance: Use dedicated share and ACL; prove allowed access and denied access to unrelated share; no administrative share.
- Rollback/cleanup: Remove lab PSDrive and instructor-owned temporary share if provisioned.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK07 — WinRM service state and endpoint separation

- Finding: SEC07; module: M05; priority: P1.
- Standards: SB07, SB14.
- Environment: WINDOWS_LAB; target phases: 03, 04, 05.
- Acceptance: Record original startup type and service state; teach distinction from endpoint permissions; actual change only after approval.
- Rollback/cleanup: Restore original service startup/state and verify access via VM console.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK08 — Reversible AD attribute update

- Finding: SEC08; module: M06; priority: P1.
- Standards: SB05.
- Environment: WINDOWS_AD_LAB; target phases: 03, 04, 05.
- Acceptance: Validate OU, target list and count; record non-secret original attributes; test preview and approved update.
- Rollback/cleanup: Restore attributes and verify exact original values.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK09 — Execution policy and signing

- Finding: SEC09; module: M07; priority: P1.
- Standards: SB01, SB02, SB11.
- Environment: WINDOWS_LAB; target phases: 03, 04, 07.
- Acceptance: Read policy scopes without modification by default; demonstrate signature validation and modified fixture rejection; explain policy is not boundary.
- Rollback/cleanup: Restore approved temporary policy/trust changes in isolated VM; remove lab certificate only.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK10 — Explicit credentials and vault boundary

- Finding: SEC10; module: M07; priority: P2.
- Standards: SB03.
- Environment: LOCAL_FIXTURE; target phases: 03, 04, 07.
- Acceptance: Use PSCredential interface and synthetic vault data; no secret output; distinguish local user vault from workload identity.
- Rollback/cleanup: Remove synthetic vault entry and lab-owned registration; clear session references.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK11 — Restricted remoting configuration

- Finding: SEC11; module: M08; priority: P1.
- Standards: SB07, SB14.
- Environment: WINDOWS_LAB; target phases: 03, 04, 05, 07.
- Acceptance: Preconfigured lab listener, endpoint ACL and firewall; verify target and authentication; no wildcard TrustedHosts or blanket network exceptions.
- Rollback/cleanup: Close sessions; instructor restores only lab-owned changes.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK12 — Remote identity and second hop

- Finding: SEC12; module: M08; priority: P1.
- Standards: SB06, SB07, SB08.
- Environment: WINDOWS_AD_LAB; target phases: 03, 04, 05, 07.
- Acceptance: Test allowed/denied endpoint actions and second-hop behavior; document actual execution identity; separate JEA and SSH limitations.
- Rollback/cleanup: Remove lab sessions and temporary role assignments; instructor restores lab endpoint.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK13 — Azure interactive context and VM credentials

- Finding: SEC13; module: M09; priority: P1.
- Standards: SB09, SB10.
- Environment: CLOUD_LAB; target phases: 01E, 03, 04, 05, 08.
- Acceptance: Verify exact tenant/subscription and approved role; supported MFA, unique lab credentials, no token/password output; permissions verified in 01E.
- Rollback/cleanup: Disconnect lab context; revoke temporary access and dispose of lab credentials.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK14 — Guarded Azure cleanup

- Finding: SEC14; module: M09; priority: P1.
- Standards: SB14.
- Environment: CLOUD_LAB; target phases: 01E, 03, 04, 05, 08.
- Acceptance: Preview exact resource IDs and ownership tags; reject mismatched subscription or ownership; instructor approval before destructive action.
- Rollback/cleanup: Remove only verified disposable resources; verify remaining inventory and cost exposure.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK15 — Task-scoped Graph permissions

- Finding: SEC15; module: M10; priority: P1.
- Standards: SB09, SB10.
- Environment: CLOUD_LAB; target phases: 01E, 03, 04, 08.
- Acceptance: Document delegated versus application permissions per operation; verify minimum supported scope/role in 01E; test denied excess operation.
- Rollback/cleanup: Revoke temporary consent/assignments using approved lab procedure; disconnect.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK16 — Replace routine Global Administrator assignment

- Finding: SEC16; module: M10; priority: P1.
- Standards: SB04, SB09.
- Environment: CLOUD_LAB; target phases: 01E, 03, 04, 08.
- Acceptance: Use appropriate narrow role for routine task; privileged assignment only separately approved in disposable tenant; verify denied unauthorized role change.
- Rollback/cleanup: Remove only temporary assignments; verify recovery administrator remains available.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK17 — Separate tenant provisioning and student identity

- Finding: SEC17; module: M10; priority: P1.
- Standards: SB04, SB08, SB09, SB10.
- Environment: CLOUD_LAB; target phases: 01E, 03, 04, 08.
- Acceptance: Instructor provisions resources; students use scoped identities; verify unauthorized task denied; JEA is separate Windows model, not cloud role control.
- Rollback/cleanup: Revoke student lab grants and verify instructor recovery access.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK18 — Bounded remote jobs

- Finding: SEC18; module: M11; priority: P1.
- Standards: SB07, SB13, SB14.
- Environment: WINDOWS_AD_LAB; target phases: 03, 04, 05.
- Acceptance: Fixed approved host list, explicit identity, timeout and job result handling; reject unknown host; no broad AD discovery followed by execution.
- Rollback/cleanup: Stop/remove only lab-owned jobs and sessions; verify no residual job.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK19 — Trusted scheduled task

- Finding: SEC19; module: M11; priority: P1.
- Standards: SB01, SB10, SB13.
- Environment: WINDOWS_LAB; target phases: 03, 04, 05, 07.
- Acceptance: Approved absolute script path, explicit task identity, restrictive ACL, no routine Bypass; test result and exit code; cloud workload identity separate.
- Rollback/cleanup: Remove only named lab task and its fixture; verify task absent.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## SBK20 — Unique disposable lab credentials

- Finding: SEC20; module: M01; priority: P1.
- Standards: SB03, SB12, SB14.
- Environment: LOCAL_FIXTURE; target phases: 03, 04, 05, 07.
- Acceptance: Use instructor-provisioned unique lab credentials; no literal passwords in new materials, logs or repository; synthetic examples only.
- Rollback/cleanup: Revoke disposable credentials and remove lab-owned secret artifacts.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; status: PLANNED; execution: NOT_TESTED.

## Delivery gate

Review exact platform support, permissions and prerequisites before implementing each lab. Negative outcomes must be expected and checked; no evidence of a safe runtime is implied by acceptance of this backlog. Retain the immutable upstream inventory and compatibility evidence.
