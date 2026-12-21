#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# check-branch-name.sh — fail unless the head branch of a pull request
# follows the convention.
#
#   ^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$|^dependabot/.+
#
# "hotfix" and "lab" are not optional: the hotfix lab creates a hotfix/…
# branch, and the kit's own branches are lab/NN-slug. A pattern that rejects
# them rejects the curriculum's own branches.
#
# Reads: PR_HEAD_REF.
#
# PR_HEAD_REF, not GITHUB_HEAD_REF. The GITHUB_* namespace belongs to
# GitHub: GITHUB_HEAD_REF is one of its own variables, it is filled for a
# pull_request event and empty for a pull_request_review event, and a step
# cannot replace one of them. A variable of our own is the only one the job
# can set on both.
set -uo pipefail

BRANCH="${PR_HEAD_REF:-}"
if [ -z "$BRANCH" ]; then
  printf 'check-branch-name: PR_HEAD_REF must be set\n' >&2
  exit 2
fi

if printf '%s' "$BRANCH" | grep -qE '^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$|^dependabot/.+'; then
  printf 'check-branch-name: %s follows the convention\n' "$BRANCH"
  exit 0
fi

printf 'check-branch-name: %s does not follow the convention\n' "$BRANCH" >&2
printf '  expected: ^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$\n' >&2
exit 1