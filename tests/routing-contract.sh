#!/usr/bin/env bash
# =============================================================================
# routing-contract.sh — verifies the SoT routing system end-to-end.
#
# The constellation's "where does my change go?" routing lives in DEVELOPMENT.md
# (§2 router + dry-run matrix), is echoed by CLAUDE.md / AGENTS.md here, and by a
# thin spoke in every child publish repo. This test proves those stay aligned and
# that EVERY change type / workflow / repo is actually routed — so a future edit
# can't silently create an unrouted surface or a contradicting guide.
#
# Pure bash. Exit 0 = all pass, 1 = any failure.
# Local run: bash tests/routing-contract.sh   (R7 cross-repo checks skip without gh)
# CI: wired into pr-check-orchestrator.yaml (gh + github.token present → R7 runs).
# =============================================================================
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
DEV="DEVELOPMENT.md"
PASS=0; FAIL=0
ok()  { echo "  ✓ $1"; PASS=$((PASS+1)); }
bad() { echo "  ✗ $1"; FAIL=$((FAIL+1)); }
hasf(){ grep -qF -- "$2" "$1" 2>/dev/null; }   # file contains literal substring

echo "== R1: DEVELOPMENT.md SoT structure =="
[ -f "$DEV" ] && ok "DEVELOPMENT.md exists" || { bad "DEVELOPMENT.md missing"; }
hasf "$DEV" "Where does my change go" && ok "has §2 decision router"        || bad "missing §2 router"
hasf "$DEV" "Dry-run routing matrix"  && ok "has dry-run routing matrix"    || bad "missing dry-run matrix"
hasf "$DEV" "platform job inside the reusable" && ok "router: iOS-PR-check → orchestrator row" || bad "missing orchestrator pr-check row"
hasf "$DEV" "publish ladder's OWN"             && ok "router: publish-repo own pr-check row"    || bad "missing publish-own pr-check row"
hasf "$DEV" "Fastlane lane"                    && ok "router: fastlane-lane → consumer row"     || bad "missing fastlane-lane row"
hasf "$DEV" "bottom-up"                         && ok "states ordered (bottom-up) change procedure" || bad "missing ordered-change procedure"

echo "== R2: hub guides aligned (CLAUDE.md + AGENTS.md) =="
for g in CLAUDE.md AGENTS.md; do
  if [ ! -f "$g" ]; then bad "$g missing"; continue; fi
  hasf "$g" "DEVELOPMENT.md"   && ok "$g → points at SoT"              || bad "$g missing SoT pointer"
  grep -qi "non-negotiable" "$g" && ok "$g carries the non-negotiables" || bad "$g missing non-negotiables"
  grep -qi "bottom-up"      "$g" && ok "$g states bottom-up order"      || bad "$g missing bottom-up rule"
  grep -qi "governance"     "$g" && ok "$g states governance-off-limits"|| bad "$g missing governance rule"
done

echo "== R3: no stale section cross-reference =="
# CLAUDE.md cites the AI-agents section of DEVELOPMENT.md by number — it must exist with that number.
ref="$(grep -oE 'DEVELOPMENT\.md. §[0-9]+' CLAUDE.md | grep -oE '§[0-9]+' | head -1)"
if [ -n "$ref" ]; then
  n="${ref#§}"
  grep -qE "^## ${n}\. For AI agents" "$DEV" \
    && ok "CLAUDE.md ${ref} → DEVELOPMENT.md ## ${n}. For AI agents" \
    || bad "CLAUDE.md cites ${ref} but DEVELOPMENT.md ## ${n} is not 'For AI agents'"
else
  ok "no numbered section cross-reference to drift"
fi

echo "== R4: every canonical reusable workflow is documented in the SoT =="
SUPPORT=" cache-cleanup cache-management cla-check test-coverage workflow-lint pr-check-orchestrator promote-dev-to-main-release "
for f in .github/workflows/*.y*ml; do
  [ -e "$f" ] || continue
  b="$(basename "$f")"; nm="${b%.*}"
  case "$SUPPORT" in *" $nm "*) continue;; esac       # skip support + self-CI
  grep -q "workflow_call" "$f" || continue            # only consumer-facing reusable workflows
  hasf "$DEV" "$b" && ok "$b documented in SoT" || bad "$b NOT documented in DEVELOPMENT.md"
done

echo "== R5: streamline invariants (v2→stable; pre-v2 removed) =="
if ls .github/workflows/ | grep -q -- "-v2\."; then bad "a -v2 workflow file still exists"; else ok "no -v2 workflow files"; fi
dead_found=0
for dead in multi-platform-build-and-publish android-build-and-publish pr-check-android promote-to-production monthly-version-tag build-and-deploy-site; do
  [ -f ".github/workflows/$dead.yaml" ] && { bad "removed pre-v2 workflow still present: $dead"; dead_found=1; }
done
[ $dead_found -eq 0 ] && ok "all pre-v2 workflows absent"

echo "== R6: dry-run matrix routes every tier + every publish repo =="
for repo in mifos-x-actionhub-publish-android-kmp mifos-x-actionhub-publish-apple-kmp mifos-x-actionhub-publish-desktop-kmp mifos-x-actionhub-publish-web-kmp; do
  hasf "$DEV" "$repo" && ok "routed: $repo" || bad "$repo not routed in SoT"
done
for kw in "Tier 1" "Tier 2" "Tier 3"; do hasf "$DEV" "$kw" && ok "matrix covers $kw" || bad "no $kw routing"; done

echo "== R7: child-repo spokes point back at the SoT (end-to-end, needs gh) =="
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  for p in android apple desktop web; do
    repo="openMF/mifos-x-actionhub-publish-$p-kmp"
    for f in CLAUDE.md AGENTS.md; do
      c="$(gh api "repos/$repo/contents/$f?ref=dev" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null || true)"
      if [ -z "$c" ]; then bad "$repo:$f missing"; continue; fi
      echo "$c" | grep -q "DEVELOPMENT.md" && ok "$repo:$f → SoT" || bad "$repo:$f missing SoT pointer"
      echo "$c" | grep -qiE "tier.?3|tier 3" && ok "$repo:$f declares Tier-3" || bad "$repo:$f missing Tier-3 label"
    done
  done
else
  echo "  (skipped — gh not available/authed; runs in CI)"
fi

echo "== R8: workflow contracts match the live workflows (no drift) =="
if command -v ruby >/dev/null 2>&1; then
  [ -f docs/WORKFLOW_CONTRACTS.yaml ] && ok "docs/WORKFLOW_CONTRACTS.yaml exists" || bad "WORKFLOW_CONTRACTS.yaml missing"
  [ -f docs/WORKFLOW_CONTRACTS.md ]   && ok "docs/WORKFLOW_CONTRACTS.md exists"   || bad "WORKFLOW_CONTRACTS.md missing"
  if ruby tests/extract-workflow-contracts.rb > /tmp/wc.regen 2>/tmp/wc.err; then
    if diff -u docs/WORKFLOW_CONTRACTS.yaml /tmp/wc.regen > /tmp/wc.diff 2>&1; then
      ok "WORKFLOW_CONTRACTS.yaml matches live workflow_call blocks"
    else
      bad "WORKFLOW_CONTRACTS.yaml DRIFTED (regenerate: ruby tests/extract-workflow-contracts.rb > docs/WORKFLOW_CONTRACTS.yaml)"
      sed -n '1,20p' /tmp/wc.diff
    fi
  else
    bad "extractor failed: $(cat /tmp/wc.err)"
  fi
  miss=0
  for n in pr-check release-multi-platform release-android release-apple release-desktop release-web tag-weekly-release tag-monthly-release rollback deployment-status quality-gate security-scan release-notes-generate; do
    hasf docs/WORKFLOW_CONTRACTS.md "\`$n\`" || { bad "WORKFLOW_CONTRACTS.md missing row for $n"; miss=1; }
  done
  [ $miss -eq 0 ] && ok "WORKFLOW_CONTRACTS.md covers all canonical workflows"
  hasf docs/WORKFLOW_CONTRACTS.md "WORKFLOW_CONTRACTS.yaml" && ok "md references the yaml SoT" || bad "md missing yaml reference"
  hasf "$DEV" "WORKFLOW_CONTRACTS" && ok "DEVELOPMENT.md links the contracts doc" || bad "DEVELOPMENT.md missing contracts link"
else
  echo "  (skipped — ruby not available; runs in CI)"
fi

echo
echo "routing-contract: PASS=$PASS FAIL=$FAIL"
[ $FAIL -eq 0 ]
