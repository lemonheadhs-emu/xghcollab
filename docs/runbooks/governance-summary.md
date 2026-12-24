# Governance summary

One page: how change is controlled in this repository, who can override it,
and where the record of that is.

## The rules

| Ruleset           | Applies to             | Requires                                                                                                                      |
| ----------------- | ---------------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| `main-protection` | `main`                 | 1 approving review · `verify (24)` · `verify (25)` · `pr-title` · a conventional-commit subject · no deletion · no force-push |
| `hotfix-track`    | `refs/heads/hotfix/**` | no force-push                                                                                                                 |

Rulesets have **no priority**. Every applicable rule aggregates and the most
restrictive wins, so a ruleset that targets `hotfix/**` cannot relax anything
about `main`. A pull request into `main` is judged by `main-protection` in
full, whatever it came from.

`hotfix-track` buys one thing: a hotfix branch cannot have its history
rewritten underneath a review.

## Who owns what

`.github/CODEOWNERS` — the last matching pattern wins.

| Path              | Owner           |
| ----------------- | --------------- |
| `*`               | `team-platform` |
| `/src/domain/`    | `team-core`     |
| `/docs/runbooks/` | `team-platform` |
| `/curriculum/`    | `team-web`      |

## Who may bypass

One entry: the **`team-core` team**, in `pull_request` mode. It may merge a
pull request without satisfying the ruleset's requirements. Nobody else may —
not even an administrator, because a ruleset applies to administrators too.

The list is short on purpose. Emergency access that is recorded is different
from emergency access that is not.

## The second gate

The merge rules and the production gate are separate, and only the first is
visible to a pull request.

| Environment  | Reviewers          | Branch policy       | Admin bypass |
| ------------ | ------------------ | ------------------- | ------------ |
| `staging`    | none               | protected branches  | yes          |
| `production` | `lemonheadhs-mate` | custom, `main` only | yes          |

A push to `main` can never reach production. Staging deploys on every push to
`main`; production is a manual dispatch that waits for the reviewer.

**An administrator can still deploy to production without one.** Both
environments answer `can_admins_bypass: true`, and it is on by default. That
is the one hole in "production never ships without a human saying yes".

## The emergency path

1. Branch `hotfix/<ticket>-<slug>` off `main`.
2. Cut the release **before** merging — merging can delete the branch, and
   then there is nothing left to tag.
3. Merge as a bypass actor: `gh pr merge <n> --merge --admin` with the
   `team-core` member's token.
4. Reconcile afterwards: merge `main` into the sprint branch, once the sprint
   work has landed. One merge, one set of conflicts — never a cherry-pick.

## Where the record is

| Question                                          | Where to look                                         |
| ------------------------------------------------- | ----------------------------------------------------- |
| Which pull requests touched a path?               | `audit-trail.sh --path src/domain/`                   |
| Who approved each?                                | the same script's reviews section                     |
| Which merges bypassed a rule, and who?            | the same script's bypass section, with the rule named |
| Which commits reached `main`?                     | the same script's commits section                     |
| Which approval unblocked a production deployment? | the same script's deployment approvals section        |
| What are the rulesets, and who may bypass them?   | `audit-trail.sh --format json`, key `ruleset_details` |

```bash
bash curriculum/scripts/audit-trail.sh --path src/domain/ --since 90d
bash curriculum/scripts/audit-trail.sh --format json --since 90d | jq .bypassed_rules
```

The script reads it all from the public API, so the trail can be reconstructed
after the fact. That is the difference between "we shipped fast" and "we
shipped fast, and anyone can prove exactly who authorised it".

## What the trail cannot tell you

- **It is a reconstruction, not a log.** A bypass is inferred from a merge
  carrying no approving review, which is the same signal an `--admin` merge
  leaves. A reviewed merge that was then merged with `--admin` looks
  identical to one that was never reviewed.
- **There is no organization audit log on this plan.** The trail says what was
  merged and deployed. It does not say what was read — an abandoned pull
  request leaves no trace in it.
- **The ownership map is not enforced by the platform.** The
  `codeowner-approval` job is a CI check, and it is **not** a required status
  check. A pull request can merge today with the map unsatisfied.

## The model, in full

`docs/adr/ADR-0002-release-governance.md` — the rulesets, the ownership map,
the bypass list, the production gate, the emergency path, and the audit
answers for the last ninety days.

<!-- produced-by: Lab 12 — governance-drill -->
