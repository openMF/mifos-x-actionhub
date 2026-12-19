# DEVELOPMENT.md — mifos-x-actionhub constellation (Source of Truth)

> **READ THIS FIRST, before ANY change to this repo or any child repo.**
> This is the single source of truth for how the mifos-x-actionhub CI/CD constellation is
> designed and how changes flow through it. The per-repo `CLAUDE.md` (Claude) and `AGENTS.md`
> (Codex / Cursor / other AI) are thin pointers back to this file — if they ever disagree with
> this document, **this document wins**, and that disagreement is a bug to fix.

---

## 1. The constellation (three tiers)

```
Tier 1 — CONSUMERS (apps; each a thin wrapper that pins a tag)
  openMF/kmp-project-template          + its forks:
  openMF/mifos-mobile · openMF/mobile-wallet · openMF/mifos-x-backoffice-next-gen
  openMF/mifos-x-field-officer-app · openMF/mifos-x-group-banking · openMF/mifos-x-open-banking
        │  uses: openMF/mifos-x-actionhub/.github/workflows/<name>.yaml@v1.0.X
        ▼
Tier 2 — ORCHESTRATOR (THIS REPO)
  https://github.com/openMF/mifos-x-actionhub
  Reusable workflows: PR checks, the multi-platform release orchestrator, scheduled tagging,
  rollback, deployment status. Owns workflow_dispatch inputs, version-resolve, cross-platform UX.
        │  uses: openMF/mifos-x-actionhub-publish-<platform>-kmp/.github/workflows/release.yaml@vX.Y.Z
        ▼
Tier 3 — PUBLISH LADDERS (per-platform build/sign/upload)
  https://github.com/openMF/mifos-x-actionhub-publish-android-kmp   (@v2.0.X)
  https://github.com/openMF/mifos-x-actionhub-publish-apple-kmp     (@v2.0.X, iOS + macOS)
  https://github.com/openMF/mifos-x-actionhub-publish-desktop-kmp   (@v3.0.X, Windows + Linux)
  https://github.com/openMF/mifos-x-actionhub-publish-web-kmp       (@v2.0.X)
```

**Canonical home is `openMF` for every tier.** (Historically the publish ladders were developed on
`therajanmaurya/*` standalones and the orchestrator pinned those; that is now retired — see §6.)

---

## 2. Who owns what

| Concern | Repo | File(s) |
|---|---|---|
| Consumer dispatch inputs + `secrets: inherit` | each Tier-1 app | `.github/workflows/*.yml` (thin wrappers) |
| Multi-platform fan-out, rung ladder, version-resolve | **this repo** | `.github/workflows/release-multi-platform.yaml` |
| PR validation (static analysis + per-platform debug builds) | **this repo** | `.github/workflows/pr-check.yaml` |
| Scheduled calendar tags (weekly beta / monthly prod) | **this repo** | `.github/workflows/tag-weekly-release.yaml`, `tag-monthly-release.yaml` |
| Rollback, deployment-status dashboard | **this repo** | `rollback.yaml`, `deployment-status.yaml` |
| A platform's build/sign/upload rung logic | the matching **publish-\*-kmp** | `.github/workflows/release.yaml` + `*/action.yaml` |
| Target-specific secrets, environments, runner image, Fastlane lanes | the matching **publish-\*-kmp** | that repo |

**Governance files are owned by the openMF org and are OUT OF SCOPE for machinery changes:**
`LICENSE`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`, `.github/workflows/cla-check.yml`.
Never rewrite these as part of a pipeline change.

### Where does my change go? (decision router — check this BEFORE editing)

| Your change is about… | It belongs in… |
|---|---|
| How an **app** dispatches a release / PR-check (its inputs, `secrets: inherit`, which rung to reach) | the **consumer app** repo (Tier 1) — `.github/workflows/*.yml` wrapper |
| Cross-platform **fan-out**, the rung ladder, `version_tag` logic, `workflow_dispatch` inputs, scheduled calendar tags, rollback, deployment-status | **this repo** (orchestrator, Tier 2) |
| A **platform job inside the reusable `pr-check.yaml`** — what runs on a *consumer's* PR (e.g. the iOS konan cache, Xcode select, per-platform caching/build wiring) | **this repo** (orchestrator, Tier 2) — `pr-check.yaml` |
| A **publish ladder's OWN `pr-check.yaml`** — validates *that repo's* composite actions (`actionlint` / `validate-sub-actions` / `workflow-tests`) | that platform's **`publish-<p>-kmp`** (Tier 3) |
| The **Fastlane lane** a PR-check / release job *invokes* (e.g. `fastlane ios build_ios`) | the **consumer app** (Tier 1) — its `fastlane/` |
| A platform's **build / sign / upload / store submission** logic, its runner image, Fastlane lanes it *defines*, environments, target secrets | that platform's **`publish-<p>-kmp`** (Tier 3) |
| Android Play/Firebase rungs | `publish-android-kmp` |
| iOS **or** macOS build / sign / TestFlight / App Store / notarization | `publish-apple-kmp` |
| Windows / Linux desktop packaging + signing (EXE/MSI/MSIX/DEB) | `publish-desktop-kmp` |
| Web browser build, or a per-host deploy (gh-pages / cloudflare / netlify / vercel) | `publish-web-kmp` |
| `LICENSE` / `CONTRIBUTING` / `CODE_OF_CONDUCT` / `SECURITY` / CLA | **nobody** — org governance, do not touch |

**If the row points at a repo other than the one you're in: STOP. Go make the change there.**
Never hand-patch the repo you happen to be in to cover for a change that belongs in another tier — that
is the exact failure this SoT exists to prevent. When the change spans tiers, do them **bottom-up and
tag in order** (§5).

### Dry-run routing matrix (worked examples)

Trace any proposed change here before touching code. These cases are the contract that
`tests/routing-contract.sh` checks, so keep them in sync when the topology changes.

| Proposed change | Routes to | Tier | Tag after merge? |
|---|---|---|---|
| Speed up / fix the **iOS PR-check** (konan cache, Xcode select, caching) | `mifos-x-actionhub` · `pr-check.yaml` | 2 | orchestrator `v1.0.X` |
| Change the default rung / add a `workflow_dispatch` input / `version_tag` logic | `mifos-x-actionhub` · `release-multi-platform.yaml` | 2 | orchestrator `v1.0.X` |
| Add/adjust a **scheduled calendar tag**, rollback, or deployment-status behavior | `mifos-x-actionhub` · `tag-*-release.yaml` / `rollback.yaml` / `deployment-status.yaml` | 2 | orchestrator `v1.0.X` |
| Add a **Play Store** promotion rung / change Firebase distribution | `mifos-x-actionhub-publish-android-kmp` | 3 | `v2.0.X` |
| Fix iOS/macOS **code-signing, notarization, TestFlight/App Store** upload | `mifos-x-actionhub-publish-apple-kmp` | 3 | `v2.0.X` |
| Add **Windows MSIX / MSI signing** or a Linux package | `mifos-x-actionhub-publish-desktop-kmp` | 3 | `v3.0.X` |
| Add a **web host** (e.g. Vercel) or change the browser build | `mifos-x-actionhub-publish-web-kmp` | 3 | `v2.0.X` |
| Bump the **Xcode / runner image** for a platform's builds | that platform's `publish-<p>-kmp` | 3 | `vX.Y.Z` |
| Add actionlint / a check to **a publish repo's own CI** | that `publish-<p>-kmp` · `pr-check.yaml` | 3 | `vX.Y.Z` |
| Change the **`fastlane ios build_ios` lane** itself | the consumer app · `fastlane/` | 1 | pins only |
| Change **which platforms** an app validates/releases, or its dispatch inputs | the consumer app · `.github/workflows/*.yml` | 1 | pins only |
| Edit `LICENSE` / `CONTRIBUTING` / `CODE_OF_CONDUCT` / `SECURITY` / CLA | nobody — org governance | — | do not touch |

---

## 3. The canonical (streamlined) workflow set — Tier 2

> **Exact inputs / secrets / Tier-3 pins per workflow:** [`docs/WORKFLOW_CONTRACTS.md`](docs/WORKFLOW_CONTRACTS.md)
> (machine SoT [`docs/WORKFLOW_CONTRACTS.yaml`](docs/WORKFLOW_CONTRACTS.yaml), generated from the live
> `workflow_call` blocks and CI-verified against them — it can't drift).

As of the v2→stable streamline, the orchestrator exposes **one** set of reusable workflows, with
**no `-v2` suffix** (the suffix was a migration artifact; these are now simply the stable workflows):

| Workflow | Trigger | Purpose |
|---|---|---|
| `pr-check.yaml` | `workflow_call` | PR validation across platforms |
| `release-multi-platform.yaml` | `workflow_call` / `workflow_dispatch` | the release orchestrator — fans out to the publish ladders by rung |
| `release-android.yaml` / `release-apple.yaml` / `release-desktop.yaml` / `release-web.yaml` | `workflow_call` / `workflow_dispatch` | single-platform release entrypoints |
| `tag-weekly-release.yaml` / `tag-monthly-release.yaml` | `workflow_call` | scheduled calendar-version tags |
| `rollback.yaml` | `workflow_call` | per-platform rollback |
| `deployment-status.yaml` | `workflow_call` | rung-matrix dashboard |
| `quality-gate.yaml` / `security-scan.yaml` / `release-notes-generate.yaml` | `workflow_call` | support steps |

**Support (unchanged, no `-v2` ever):** `cache-cleanup.yaml`, `cache-management.yml`, `test-coverage.yaml`,
`cla-check.yml`, `workflow-lint.yaml`.

### Retired in the streamline (removed from HEAD; old tags keep them for already-pinned consumers)
`multi-platform-build-and-publish.yaml`, `android-build-and-publish.yaml`, `pr-check-android.yaml`,
`promote-to-production.yaml`, `monthly-version-tag.yaml`, `build-and-deploy-site.yaml`, and the old
non-v2 `pr-check.yaml` (superseded by the renamed `pr-check.yaml` above). These were the pre-v2
generation and are fully superseded by the canonical set.

### Flagged for a maintainer decision (NOT removed here)
`pr-check-orchestrator.yaml` and `promote-dev-to-main-release.yaml` are this repo's **own self-CI /
self-release** (they run `on: push`/`pull_request` against this repo, not consumed by apps). Retiring
or modernising them changes how this repo tests and releases itself, so that is a separate, explicit
maintainer decision — see the open task in Jira (MXAH-22).

---

## 4. Internal reference rules

- A consumer pins a Tier-2 workflow by **immutable tag**: `…/release-multi-platform.yaml@v1.0.X`.
- A Tier-2 workflow pins a Tier-3 publish ladder by **immutable tag**: `openMF/mifos-x-actionhub-publish-<p>-kmp/.github/workflows/release.yaml@vX.Y.Z`. **Never `@v1` / floating tags.**
- A Tier-2 workflow that calls **another workflow in this same repo** uses a **relative path**
  `uses: ./.github/workflows/<name>.yaml` (resolves at the caller's ref — no self-tag chicken-and-egg).
- **Never pin a publish ladder to `therajanmaurya/*`** — the canonical home is `openMF/*` (§6).

---

## 5. The ordered change procedure (change in order — never patch mid-tier)

Dependencies point **upward**, so changes land and tag **bottom-up**. Follow the order; do not skip a
tier and do not hand-patch a workflow at a tier that a lower tier should have supplied.

1. **Tier 3 first.** Change the publish ladder (`release.yaml` / `*/action.yaml`) in the matching
   `openMF/mifos-x-actionhub-publish-<p>-kmp`. Merge → **tag `vX.Y.Z`** (annotated) → GitHub Release.
2. **Tier 2 next.** Bump the pin(s) in this repo's workflows to the new publish tag; make any
   orchestrator change. Merge → **tag `v1.0.X`**.
3. **Tier 1 last.** Bump each consumer wrapper's `uses: …@v1.0.X` to the new orchestrator tag.

**Rules that keep this honest:**
- One concern per PR; a cross-tier change is a *sequence* of PRs in the order above, never one PR
  reaching across repos.
- A rename or removal of a Tier-2 workflow is a **breaking change** for consumers. Old tags keep the
  old filename, so already-pinned consumers are safe; but **every consumer must be swept** to the new
  name on their next bump. The sweep set is the seven Tier-1 repos in §1 — do not forget one.
- Tag **immediately** after a merge; the orchestrator's and a ladder's value is its tag.

---

## 6. Canonical-home migration (therajanmaurya → openMF)

The four publish ladders were developed on `therajanmaurya/*` standalones and the orchestrator pinned
`therajanmaurya/…@vX`. They are now canonical on `openMF/*` (same tags, byte-identical content). The
orchestrator pins `openMF/*`; the therajanmaurya standalones are archived. The `*-openmf` forks under
`therajanmaurya` exist only as the PR vehicle for pushing fixes up to `openMF` (fork workflow) and are
otherwise dormant. Tracking: Jira epic MXAH-14.

---

## 7. Versioning

| Tier | Scheme | Bump when |
|---|---|---|
| Orchestrator (this repo) | `v1.0.X` | ref bumps, workflow changes, input tweaks (patch); new platform (minor) |
| Publish ladder | `v2.0.X` (desktop `v3.0.X`) | any rung build/sign/upload change |
| Consumer | pins only | whenever a lower tier tags |

Every reference is an **immutable patch tag**. Never pin a floating `@v1`/`@v2`.

---

## 8. Tier-3 publish ladders — per-repo reference

Each publish ladder is a standalone repo of **composite sub-actions** (one dir per `action.yaml`) plus
three **reusable workflows**: `release.yaml` (the ladder the orchestrator calls), `pr-check.yaml`
(validates the repo's own actions on every PR), and `tag.yaml` (cuts the repo's release tag).

**Every ladder's `pr-check.yaml` runs the same four jobs:**
`actionlint` (lint all workflows), `validate-sub-actions` (every `action.yaml` parses + declares its
inputs), `validate-shared` / `validate-shared-scripts` (the `_shared/scripts/*` are present +
`bash -n` clean), and `workflow-tests` (runs `tests/workflow-tests.sh`). A change to any sub-action
or shared script must keep these green.

### `publish-android-kmp` — Android (Play ladder) · orchestrator pins `@v2.0.32`
https://github.com/openMF/mifos-x-actionhub-publish-android-kmp
- **Workflows:** `release.yaml` (Release · Android — Play ladder), `release-firebase.yaml` (Stage 0 Firebase, out-of-band), `pr-check.yaml`, `tag.yaml`.
- **Sub-actions (rung order):** `build` (APK + AAB) → `firebase-distribution` (Stage 0, dev/QA) → `play-store-internal` (Stage 1) → `promote-to-closed` (Stage 1b, closed/alpha) → `promote-to-beta` (Stage 2) → `promote-to-production` (Stage 3, staged rollout).
- Orchestrator calls both `release.yaml@v2.0.32` (Play ladder) and `release-firebase.yaml@v2.0.32` (Firebase leg).

### `publish-apple-kmp` — Apple: iOS + macOS · orchestrator pins `@v2.0.28`
https://github.com/openMF/mifos-x-actionhub-publish-apple-kmp
- **Why one repo for both:** iOS and macOS share the App Store Connect API key, Fastlane Match, notarytool and `pilot`/`deliver` — co-located to share that infra.
- **Workflows:** `release.yaml` (Release · Apple ladder), `pr-check.yaml`, `tag.yaml`.
- **iOS sub-actions:** `ios-build` → `ios-testflight-internal` (Stage 1) → `ios-promote-to-testflight-external` (Stage 2) → `ios-app-store` (Stage 3, full rebuild) / `ios-promote-to-app-store` (Stage 3, no rebuild).
- **macOS sub-actions:** `mac-build` → `mac-testflight-internal` (MAS Stage 1) → `mac-promote-to-testflight-external` (MAS Stage 2) → `mac-app-store` / `mac-promote-to-app-store` (MAS Stage 3); plus `mac-dmg-notarized` (Developer ID + notarytool, direct distribution) / `mac-dmg-unsigned` (dev only) and `macos-signing` (Fastlane Match helper).
- The orchestrator calls `release.yaml@v2.0.28` for the iOS, mac-App-Store and mac paths.

### `publish-desktop-kmp` — Desktop: Windows + Linux · orchestrator pins `@v3.0.2`
https://github.com/openMF/mifos-x-actionhub-publish-desktop-kmp
- **Scope:** Windows + Linux only; macOS desktop lives in the Apple repo (shared Apple infra).
- **Workflows:** `release.yaml` (Release · Desktop — Win/Linux ladder), `pr-check.yaml`, `tag.yaml`.
- **Sub-actions:** `build` (Compose Desktop, Win+Linux matrix) → `windows-exe` (unsigned EXE → GH Release) · `windows-msi-signed` (MSI + Azure Trusted Signing) · `windows-microsoft-store` (MSIX + Partner Center submission) · `linux-deb` (DEB → GH Release).

### `publish-web-kmp` — Web (Kotlin/JS + Wasm) · orchestrator pins `@v2.0.19`
https://github.com/openMF/mifos-x-actionhub-publish-web-kmp
- **Workflows:** `release.yaml` (Release · Web ladder), `pr-check.yaml`, `tag.yaml`.
- **Sub-actions:** `build` (browser distribution — JS or Wasm per the consumer's `web.target`) → per-host deploy: `gh-pages` (GitHub Pages, JS-only) · `cloudflare-pages` (full Wasm parity) · `netlify` · `vercel`.
- Promotion per host is preview → staging → production (branch/env per host).

> **Changing a ladder:** edit its `release.yaml` / `*/action.yaml` / `_shared` script → keep its
> `pr-check.yaml` four jobs green → merge → **tag** (`vX.Y.Z`) → then bump the orchestrator pin
> (§5, bottom-up). Never reach into a ladder from the orchestrator or a consumer.

## 9. For AI agents (Claude / Codex / Cursor / others)

`CLAUDE.md` and `AGENTS.md` in every repo of this constellation carry the **same three
non-negotiables**, and both point here:

1. **Read this SoT first.** Do not start editing workflows until you have.
2. **Change in order (bottom-up, §5).** Never hand-patch a mid-tier workflow to paper over a change
   that belongs one tier down. Never rename/remove a Tier-2 workflow without sweeping all seven
   consumers.
3. **Never touch governance files** (`LICENSE`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`,
   `cla-check.yml`) as part of a machinery change.

A change that cannot state which tier it belongs to, and what it tags, is not ready to make.
