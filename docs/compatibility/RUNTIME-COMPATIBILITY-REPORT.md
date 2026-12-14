# Runtime Compatibility Report — Training baseline

## Observed results (Phase 01C.4e, 2026-12-14)

| Profile | Actual engine | PASS | BLOCKED | SKIPPED |
|---|---|---:|---:|---:|
| WINPS51 | 5.1.26100.9818 Desktop Windows 64-bit | 18 | 6 | 0 |
| PS76_WINDOWS | 7.6.11 Core Windows 64-bit | 18 | 6 | 0 |
| PS76_LINUX | 7.6.11 Core Linux 64-bit | 18 | 3 | 3 |
| Total | | 54 | 15 | 3 |

Local fixtures RT01–RT16, RT18 and RT24 passed on every profile. RT17, RT19, RT20 are Windows lab only and skipped on Linux; RT21–RT23 blocked on all profiles. Deferred cells are not failures or compatibility claims. 188 command candidates, 41 context review items and 564 discovery cells remain separate historical baselines. No universal runtime claim. The 18 demos are reusable in the instructor edition. Dedicated platform, remoting, Azure and Graph labs remain future work.

## Final acceptance

Run scripts/Test-Phase01C4F.ps1 with the explicit three accepted 4e package paths. No new demo execution. It reuses 4e validation, checks recorded Linux metadata, produces a report and JSON/CSV matrix under artifacts/phase-01c4f/<GUID>, hashes three payloads and seven original files and checks five negative cases. The manifest is not a signature or independent attestation. Local acceptance succeeded on 82064d7 (exit 0); accepted package c764feb4-b09f-4c79-b65d-a521c35943eb. Phase 01C is VERIFIED within the documented scope. Continue with 01D–H, then training architecture.

Initial 4f package 8694d5dc-4484-4e4c-90c1-e5b049afcfbb failed CSV validation and is not accepted. Use only a new package from a successful run. Manifest is published after all validation checks.
