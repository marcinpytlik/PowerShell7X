# Phase 01E.3 — Cloud Modernization Backlog

28 tasks, one per finding (25 P1, 3 P2); 19 permission candidates and SBK13–17 traced. Permission IDs are design dependencies, not instructions to combine or grant roles/scopes, and not exhaustive effective permissions. Empty lists mean local preparation without cloud authorization. Cleanup permissions require separate review. All tasks PLANNED / NOT_TESTED; all permission candidates CANDIDATE_NOT_VALIDATED. P1 must be resolved or safely deferred before delivery. No live execution in this phase. Offline alternatives exercise reasoning only, never prove cloud behavior. Budget alerts do not cap spending. No automatic purchases. Instructor approval before state changes, exact target and ownership checks, no production tenant/subscription.

## CBK01 — Reviewed host provisioning

- Finding: AZ01; M09; P1; SBK13.
- Permission candidates: None — local preparation.
- Environment: LOCAL_FIXTURE; target phases: 03, 04, 05, 10.
- Prerequisites: Isolated local fixture and approved module/host manifest; no cloud access required.
- Cost control: No cloud consumption or purchase.
- Acceptance: Approved installer/package and provenance; no admin download-and-evaluate.
- Denial: Reject unapproved installer or hash.
- Cleanup: Remove temporary installer staging only.
- Offline alternative: Review synthetic package manifest.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK02 — Pinned Az modules

- Finding: AZ02; M09; P1; SBK13.
- Permission candidates: None — local preparation.
- Environment: LOCAL_FIXTURE; target phases: 03, 04, 05, 10.
- Prerequisites: Isolated local fixture and approved module/host manifest; no cloud access required.
- Cost control: No cloud consumption or purchase.
- Acceptance: Pin supported versions/dependencies; verify imports on Windows and Linux and command origins.
- Denial: Reject missing or different version.
- Cleanup: Remove lab-owned staging; no host-wide uninstall.
- Offline alternative: Compare synthetic module inventory.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK03 — Explicit Azure context

- Finding: AZ03; M09; P1; SBK13.
- Permission candidates: AP01.
- Environment: AZURE_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved subscription/RG, explicit context, tested module pins and task permissions; approved region/quota/budget where relevant.
- Cost control: Instructor-approved estimate and time limit before any billable action; budget alerts are not a spending cap; review residual charges.
- Acceptance: Verify MFA sign-in and exact tenant/subscription; process-local context.
- Denial: Reject wrong tenant or subscription before mutation.
- Cleanup: Disconnect dedicated context; no shared token-cache deletion.
- Offline alternative: Compare synthetic context IDs.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK04 — Cloud Shell mode

- Finding: AZ04; M09; P2; SBK13.
- Permission candidates: AP01, AP07.
- Environment: AZURE_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved subscription/RG, explicit context, tested module pins and task permissions; approved region/quota/budget where relevant.
- Cost control: Instructor-approved estimate and time limit before any billable action; budget alerts are not a spending cap; review residual charges.
- Acceptance: Record shell mode, modules, context and storage consequences; instructor handles registration.
- Denial: Reject unapproved subscription or persistent storage.
- Cleanup: Close session; remove only separately approved lab storage.
- Offline alternative: Compare ephemeral and persistent manifests.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK05 — Assigned resource scope

- Finding: AZ05; M09; P1; SBK14.
- Permission candidates: AP01.
- Environment: AZURE_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved subscription/RG, explicit context, tested module pins and task permissions; approved region/quota/budget where relevant.
- Cost control: Instructor-approved estimate and time limit before any billable action; budget alerts are not a spending cap; review residual charges.
- Acceptance: Verify exact RG ID and lab ownership, even in nonempty subscription.
- Denial: Reject unrelated RG.
- Cleanup: Leave unrelated resources untouched; close session.
- Offline alternative: Filter synthetic RG inventory.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK06 — Instructor resource provisioning

- Finding: AZ06; M09; P1; SBK14.
- Permission candidates: AP02.
- Environment: AZURE_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved subscription/RG, explicit context, tested module pins and task permissions; approved region/quota/budget where relevant.
- Cost control: Instructor-approved estimate and time limit before any billable action; budget alerts are not a spending cap; review residual charges.
- Acceptance: Unique RG, approved region, tags, scoped student role; instructor provisions.
- Denial: Reject student attempt at provisioning outside scope.
- Cleanup: Revoke temporary grants; instructor-approved RG cleanup.
- Offline alternative: Review fake provisioning manifest.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK07 — VM image and quota

- Finding: AZ07; M09; P2; SBK13.
- Permission candidates: AP03, AP07.
- Environment: AZURE_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved subscription/RG, explicit context, tested module pins and task permissions; approved region/quota/budget where relevant.
- Cost control: Instructor-approved estimate and time limit before any billable action; budget alerts are not a spending cap; review residual charges.
- Acceptance: Consistent narrative and explicit approved image/SKU; region, quota and cost estimate checked.
- Denial: Reject unavailable or unapproved image/SKU.
- Cleanup: No deployment on failed preflight; approved cleanup if created.
- Offline alternative: Validate synthetic SKU and quota table.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK08 — Private VM networking

- Finding: AZ08; M09; P1; SBK13.
- Permission candidates: AP03, AP04, AP07.
- Environment: AZURE_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved subscription/RG, explicit context, tested module pins and task permissions; approved region/quota/budget where relevant.
- Cost control: Instructor-approved estimate and time limit before any billable action; budget alerts are not a spending cap; review residual charges.
- Acceptance: No public IP or public inbound RDP; approved private access, cost review.
- Denial: Reject public inbound exposure or unapproved subnet.
- Cleanup: Remove approved lab networking dependencies after VM cleanup.
- Offline alternative: Review synthetic network/NSG design.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK09 — Verify VM deallocation

- Finding: AZ09; M09; P1; SBK14.
- Permission candidates: AP05, AP07.
- Environment: AZURE_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved subscription/RG, explicit context, tested module pins and task permissions; approved region/quota/budget where relevant.
- Cost control: Instructor-approved estimate and time limit before any billable action; budget alerts are not a spending cap; review residual charges.
- Acceptance: Observe deallocated state; account for remaining storage/network costs.
- Denial: Reject guest shutdown as proof of deallocation.
- Cleanup: Verify residual resources and delayed billing.
- Offline alternative: Classify synthetic VM states.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK10 — Safe disk attachment

- Finding: AZ10; M09; P1; SBK14.
- Permission candidates: AP03, AP07.
- Environment: AZURE_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved subscription/RG, explicit context, tested module pins and task permissions; approved region/quota/budget where relevant.
- Cost control: Instructor-approved estimate and time limit before any billable action; budget alerts are not a spending cap; review residual charges.
- Acceptance: Exact VM ID, approved disk SKU/size, free LUN; verify resulting attachment.
- Denial: Reject occupied LUN, wrong VM or quota violation.
- Cleanup: Detach/delete only approved lab data disk if safe; verify.
- Offline alternative: Validate synthetic disk/LUN records.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK11 — Guarded RG cleanup

- Finding: AZ11; M09; P1; SBK14.
- Permission candidates: AP06, AP07.
- Environment: AZURE_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved subscription/RG, explicit context, tested module pins and task permissions; approved region/quota/budget where relevant.
- Cost control: Instructor-approved estimate and time limit before any billable action; budget alerts are not a spending cap; review residual charges.
- Acceptance: Instructor approves exact RG ID, ownership, inventory and dependencies; verify absence and residual charges.
- Denial: Reject mismatch, missing approval, lock or unknown dependency.
- Cleanup: Delete only approved disposable RG; deletion irreversible, no rollback promise.
- Offline alternative: Simulate cleanup decision on fake IDs.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK12 — Disposable VM credentials

- Finding: AZ12; M09; P1; SBK13.
- Permission candidates: AP03.
- Environment: AZURE_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved subscription/RG, explicit context, tested module pins and task permissions; approved region/quota/budget where relevant.
- Cost control: Instructor-approved estimate and time limit before any billable action; budget alerts are not a spending cap; review residual charges.
- Acceptance: Unique credentials via protected prompt; no plaintext in files/logs.
- Denial: Reject literal or shared credential fixtures.
- Cleanup: Revoke/dispose lab credentials and remove owned secret artifacts.
- Offline alternative: Use dummy credential metadata, no actual secret.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK13 — Separated tenant identities

- Finding: M36501; M10; P1; SBK17.
- Permission candidates: MP01, MP08, MP09, MP10, MP11.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Instructor provisions tenant; student task-specific role; dedicated tenant; verify actual permissions.
- Denial: Reject routine Global Administrator student context.
- Cleanup: Remove temporary grants; preserve recovery account.
- Offline alternative: Compare synthetic role matrix.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK14 — Graph task consent

- Finding: M36502; M10; P1; SBK15.
- Permission candidates: MP01, MP03, MP04, MP05, MP06, MP07.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Inspect actual task-specific delegated scopes and consent; no unused broad write scopes.
- Denial: Reject extra/unapproved scope or wrong tenant.
- Cleanup: Disconnect; instructor revokes only lab-owned consent.
- Offline alternative: Compare synthetic granted-scope sets.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK15 — Pinned Graph modules

- Finding: M36503; M10; P1; SBK17.
- Permission candidates: None — local preparation.
- Environment: LOCAL_FIXTURE; target phases: 03, 04, 05, 10.
- Prerequisites: Isolated local fixture and approved module/host manifest; no cloud access required.
- Cost control: No cloud consumption or purchase.
- Acceptance: Reviewed Graph v1.0 submodules in supported host, no elevation by default.
- Denial: Reject missing dependency or mismatched module version.
- Cleanup: Remove only lab-owned staging.
- Offline alternative: Compare synthetic module manifest.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK16 — Explicit verified domain

- Finding: M36504; M10; P1; SBK17.
- Permission candidates: MP02, MP01.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Instructor supplies approved domain and tenant ID; capture created user ID.
- Denial: Reject wrong tenant or domain.
- Cleanup: Disconnect and remove only created user via approved cleanup.
- Offline alternative: Validate synthetic tenant/domain records.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK17 — Protected lab credentials

- Finding: M36505; M10; P1; SBK17.
- Permission candidates: MP01.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Unique temporary credentials, protected instructor workflow, no recorded plaintext.
- Denial: Reject literal credentials or shared credential files.
- Cleanup: Revoke temporary credentials and remove owned secret artifacts.
- Offline alternative: Inspect dummy password-profile schema without real secrets.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK18 — Remove routine GA assignment

- Finding: M36506; M10; P1; SBK16.
- Permission candidates: MP08.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Ordinary user and scoped role by default; optional privileged lab separate and instructor-only.
- Denial: Reject student role assignment and unexpected privileged grant.
- Cleanup: Remove temporary approved role grants; preserve recovery account.
- Offline alternative: Compare synthetic directory role assignments.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK19 — License and service plan preflight

- Finding: M36507; M10; P1; SBK15.
- Permission candidates: MP03, MP04, MP05, MP12.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Verify usage location, available units, SKU and enabled service plans; no automatic purchase.
- Denial: Reject unavailable SKU or absent required service plan.
- Cleanup: Remove only lab-assigned licenses after dependency review.
- Offline alternative: Evaluate synthetic SKU and service plan table.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK20 — Group identity by ID

- Finding: M36508; M10; P1; SBK15.
- Permission candidates: MP06, MP07.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Capture exact group/user IDs; ordinary non-role-assignable group; verify membership.
- Denial: Reject duplicate name selection or role-assignable group.
- Cleanup: Remove only approved lab membership/group.
- Offline alternative: Compare synthetic group IDs and types.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK21 — Pinned Exchange process

- Finding: M36509; M10; P1; SBK17.
- Permission candidates: MP09.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Separate supported module process; scoped recipient RBAC and approved tenant.
- Denial: Reject wrong tenant or missing approved cmdlet role.
- Cleanup: Disconnect EXO; remove only lab-owned staging.
- Offline alternative: Review synthetic command and role inventory.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK22 — Room mailbox and booking

- Finding: M36510; M10; P1; SBK17.
- Permission candidates: MP09.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Unique mailbox, approved calendar settings, licensed sender; verify booking.
- Denial: Reject unrelated mailbox or missing license.
- Cleanup: Cancel lab meeting; remove approved mailbox subject to retention.
- Offline alternative: Evaluate synthetic booking results.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK23 — Explicit SharePoint admin URL

- Finding: M36511; M10; P1; SBK17.
- Permission candidates: MP10.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Approved admin endpoint and tenant identity; no domain-derived assumption.
- Denial: Reject unapproved host/tenant.
- Cleanup: Disconnect SPO; no site mutation on failed preflight.
- Offline alternative: Validate synthetic URL allowlist.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK24 — Modern SharePoint provisioning

- Finding: M36512; M10; P2; SBK17.
- Permission candidates: MP10.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Supported template, unique URL/owner, bounded polling, approved quota policy.
- Denial: Reject unsupported template or duplicate URL; timeout is not success.
- Cleanup: Remove only approved site respecting retention and soft delete.
- Offline alternative: Evaluate synthetic site state transitions.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK25 — Pinned Teams process

- Finding: M36513; M10; P1; SBK17.
- Permission candidates: MP11.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Separate approved module process and command origins; avoid blanket clobber.
- Denial: Reject unexpected module source or wrong tenant.
- Cleanup: Disconnect Teams; remove only lab-owned staging.
- Offline alternative: Review fake module manifest.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK26 — Team membership by GroupId

- Finding: M36514; M10; P1; SBK17.
- Permission candidates: MP11.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Capture exact GroupId and owner; private disposable team; verify membership.
- Denial: Reject unknown team or unauthorized membership operation.
- Cleanup: Remove approved membership/team; avoid duplicate group deletion.
- Offline alternative: Compare synthetic team and membership records.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK27 — Teams entitlement and readiness

- Finding: M36515; M10; P1; SBK17.
- Permission candidates: MP12, MP11.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Verify enabled Teams service plan, policy and readiness; harmless synthetic post.
- Denial: Reject absent plan or external/nonlab target.
- Cleanup: Remove lab post where supported; approved team cleanup.
- Offline alternative: Evaluate synthetic entitlement and readiness.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.

## CBK28 — Retention-aware tenant cleanup

- Finding: M36516; M10; P1; SBK17.
- Permission candidates: MP01, MP05, MP07, MP08, MP09, MP10, MP11.
- Environment: M365_LAB; target phases: 03, 04, 05, 08, 10.
- Prerequisites: Dedicated approved tenant, exact identity/target, tested host/module pins and task permissions; verify required service plans and available seats.
- Cost control: Confirm existing entitlement and available seats; no automatic purchase or paid add-on activation.
- Acceptance: Instructor approves exact IDs and dependency order; disconnect all workloads; verify residual grants and objects.
- Denial: Reject unknown ownership, shared consent or recovery account target.
- Cleanup: Remove only lab-owned resources/grants; respect retention, soft delete; no permanent deletion promise.
- Offline alternative: Simulate dependency-aware cleanup registry.
- Gate: INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE; PLANNED; NOT_TESTED.
