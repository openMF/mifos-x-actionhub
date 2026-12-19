# Workflow contracts — reusable workflow I/O reference

> Companion to the machine-readable **[`WORKFLOW_CONTRACTS.yaml`](WORKFLOW_CONTRACTS.yaml)** (the
> SoT, generated from the live `workflow_call` blocks and **verified in CI** — see
> `tests/routing-contract.sh` R8). This page is the human view. For *where a change goes*, see the
> root **[`DEVELOPMENT.md`](../DEVELOPMENT.md)** router; this page answers *what each workflow takes*.

Every row is a **Tier-2 reusable workflow** a consumer calls as
`openMF/mifos-x-actionhub/.github/workflows/<name>.yaml@v1.0.X`. "Pins" are the Tier-3 publish-ladder
tags a workflow fans out to (the only place Tier-3 versions are referenced).

| Workflow | Purpose | Inputs | Secrets | Pins (Tier-3) |
|---|---|---:|---:|---|
| `pr-check` | PR validation across platforms on every consumer PR (static analysis + per-platform debug builds; the iOS job owns the konan cache) | 9 | 0 | — |
| `release-multi-platform` | The release orchestrator — fans out to all four publish ladders by rung | 26 | 40 | android `release-firebase@v2.0.32` + `release@v2.0.32`, apple `release@v2.0.28`, desktop `release@v3.0.2`, web `release@v2.0.19` |
| `release-android` | Single-platform Android release (Firebase + Play ladder) | 5 | 7 | android `release-firebase@v2.0.32` + `release@v2.0.32` |
| `release-apple` | Single-platform Apple (iOS + macOS) release | 5 | 6 | apple `release@v2.0.28` |
| `release-desktop` | Single-platform Desktop (Win/Linux) release | 4 | 0 | desktop `release@v3.0.2` |
| `release-web` | Single-platform Web release (per-host) | 3 | 3 | web `release@v2.0.19` |
| `tag-weekly-release` | Scheduled weekly **beta** calendar tag → lands at the beta rung | 16 | 0 | — (calls `release-multi-platform` relatively) |
| `tag-monthly-release` | Scheduled monthly **production** calendar tag | 16 | 0 | — (calls `release-multi-platform` relatively) |
| `rollback` | Per-platform release rollback (audited) | 8 | 6 | — |
| `deployment-status` | Rung-matrix deployment dashboard | 4 | 4 | — |
| `quality-gate` | Spotless + Detekt + coverage + SBOM gate | 4 | 0 | — |
| `security-scan` | SBOM + vulnerability + secret (gitleaks) scan | 4 | 0 | — |
| `release-notes-generate` | Conventional-commit release notes + GitHub release | 5 | 0 | — |

**Full input/secret names per workflow** are in `WORKFLOW_CONTRACTS.yaml`. Do not hand-edit either
file for the counts/names — change the workflow's `workflow_call` block, then regenerate:

```bash
ruby tests/extract-workflow-contracts.rb > docs/WORKFLOW_CONTRACTS.yaml
```

CI (`pr-check-orchestrator` → `routing-contract`) fails if the committed YAML drifts from the live
workflows, so this contract always matches reality.
