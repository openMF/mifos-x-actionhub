# AGENTS.md — mifos-x-actionhub (Codex / Cursor / other AI agents)

> **This file is for non-Claude AI agents.** Claude reads `CLAUDE.md`; both carry the same contract
> and both point at the single source of truth: **[`DEVELOPMENT.md`](DEVELOPMENT.md)**.

## Read first

**Before editing anything in this repo or any child repo, read [`DEVELOPMENT.md`](DEVELOPMENT.md).**
It describes the three-tier constellation (consumers → this orchestrator → the per-platform
`publish-*-kmp` ladders), who owns what, the canonical workflow set, and the ordered change
procedure. If this file and `DEVELOPMENT.md` ever disagree, `DEVELOPMENT.md` wins.

## The three non-negotiables

1. **Read `DEVELOPMENT.md` first** — do not start editing workflows until you have.
2. **Change in order (bottom-up): Tier 3 publish ladder → Tier 2 orchestrator → Tier 1 consumers**,
   tagging at each step. Never hand-patch a mid-tier workflow to cover for a change that belongs one
   tier down. Renaming or removing a Tier-2 reusable workflow is a breaking change — sweep **all
   seven** consumer repos (listed in `DEVELOPMENT.md` §1) on their next bump; never forget one.
3. **Never touch governance files** — `LICENSE`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`,
   `SECURITY.md`, `.github/workflows/cla-check.yml`. They are openMF org-owned and out of scope for
   any machinery change.

A change that cannot state which tier it belongs to, and what tag it produces, is not ready to make.

## Where to make a change

See `DEVELOPMENT.md` §2 (who owns what) and the repo's `CONTRIBUTING.md`. Quick rule: rung
build/sign/upload logic lives in a `publish-*-kmp` repo; fan-out / inputs / version-resolve live
here; dispatch wrappers live in each consumer app.
