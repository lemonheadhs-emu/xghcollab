# Hotfix

What to do when production is broken at 23:40 and `main` is mid-sprint and
not releasable.

The emergency is not the hard part. The hard part is shipping the fix without
quietly tearing down the governance that protects every other change, and
leaving behind a record somebody can check afterwards.

## Predict before you touch anything

Two rulesets are in force, and they do not work the way the names suggest.

| Ruleset           | Applies to  | Rules                                                                                     |
| ----------------- | ----------- | ----------------------------------------------------------------------------------------- |
| `main-protection` | `main`      | 1 approving review, `verify (24)`, `verify (25)`, `pr-title`, conventional commit message |
| `hotfix-track`    | `hotfix/**` | `non_fast_forward` only                                                                   |

**A ruleset targeting `hotfix/**` does not relax the rules on `main`.** It
governs pushes to the hotfix branch and pull requests _into_ hotfix branches.
Rulesets have no priority: every applicable rule aggregates and **the most
restrictive wins**. A looser ruleset can never loosen a stricter one.

So the hotfix pull request from `hotfix/42-tax-rounding` into `main` is judged
by `main-protection`, in full. What `hotfix-track` actually buys you is that
you cannot force-push the hotfix branch — the one rule that would otherwise let
a rewritten hotfix branch change history underneath a review.

## Two paths, and what each costs

|                   | A — merge to `main`         | B — ship from the hotfix branch        |
| ----------------- | --------------------------- | -------------------------------------- |
| What ships        | `main` at the hotfix commit | the hotfix branch, unreconciled        |
| Needs             | an approval or a bypass     | a branch policy for production         |
| `main` afterwards | has the fix                 | **does not** have the fix              |
| Reconciliation    | none                        | required                               |
| Audit             | a merge on `main`           | a release tagged off the hotfix branch |

The second path is legitimate and sometimes the right one. It costs you a
branch that has to be reconciled later, and it is the path that needs a
decision recorded rather than assumed.

## Who may authorise a bypass

**The ruleset decides, not the person.** The exemption list on
`main-protection` is:

```bash
gh api repos/lemonheadhs-emu/xghcollab/rulesets/29986441 --jq '.bypass_actors'
```

```json
[{ "actor_id": 21202581, "actor_type": "Team", "bypass_mode": "pull_request" }]
```

`team-core`, in `pull_request` mode: it may merge a pull request without
satisfying the ruleset's requirements. Nobody else may — not even an
administrator. A ruleset applies to administrators too; the admin override
belongs to classic branch protection, and `--admin` to `gh pr merge` only tells
the CLI not to refuse locally. The server decides, and it decides because the
token belongs to a listed actor.

`team-core` holds `lemonheadhs` and `lemonheadhs-mate`, so in practice the
bypass is exercised by the teammate:

```bash
GH_TOKEN="$(gh auth token --user lemonheadhs-mate)" \
  gh pr merge <n> --repo lemonheadhs-emu/xghcollab --merge --admin
```

## How the authorisation is recorded

There is **no bypass-events endpoint on the Free plan**. The platform does not
hand out an event saying "somebody bypassed a rule". What is left is the
merge itself, and the kit reconstructs the trail from it:

```bash
bash curriculum/scripts/audit-trail.sh --since 90d
```

A bypass is inferred from **a merge that carries no approving review** — the
absence of an approval is the signal an `--admin` merge leaves behind. Today
that section lists PRs 1, 2, 8, 10, 11, 26 and 27, every one of them merged
with zero approving reviews.

Two things that script cannot tell you, both worth knowing before you rely on
it:

- **The "merged by" column is empty for every merge.** The list endpoint
  returns `merged_by: null` for all of them; the single-pull-request endpoint
  returns the real name:
  ```bash
  gh api repos/lemonheadhs-emu/xghcollab/pulls/37 --jq '.merged_by.login'
  # lemonheadhs-mate
  ```
  So the script as shipped cannot name who authorised anything. Fetching each
  pull request individually is the one-line fix, and it is the fix Lab 12 makes.
- **It does not read the deployment approvals.** Who approved a production
  deploy lives on the workflow run's `approvals` endpoint, not on the
  deployment. See `release.md`.

And one thing about this repository's own history: **PR #37, the hotfix, is
not in the bypass list.** It carries `lemonheadhs-mate`'s approving review, so
the gate was satisfied rather than bypassed. The teammate is still named in the
pull request's record, but the audit trail's bypass heuristic only fires when
there is no review at all.

## Ship from the hotfix branch instead

Cut the release **before** you merge, so the branch is still there to tag:

```bash
gh release create v0.1.3 --target hotfix/tax-rounding \
  --title "v0.1.3" --generate-notes --repo lemonheadhs-emu/xghcollab
```

`--target` records the branch as the release's `target_commitish`, which is how
the release is later identified as a hotfix release rather than a `main`
release. Use a tag that does not exist yet: `target_commitish` is ignored once
the tag exists.

To deploy it, production has to be told that the hotfix branch is an allowed
source — production's policy allows `main` and nothing else:

```bash
gh api --method POST repos/lemonheadhs-emu/xghcollab/environments/production/deployment-branch-policies \
  -f name=hotfix/tax-rounding -f type=branch

gh workflow run release.yml --ref hotfix/tax-rounding -f target=production
```

The environment's reviewer still applies, so it still waits for a human. Staging
needs nothing: its policy accepts protected branches, and the hotfix branch is
protected by `hotfix-track`.

## The reconciliation step

After the hotfix lands on `main`, every open branch that started before it is
now behind. The sprint branch needs the fix.

**Land the hotfix on `main` first, then merge `main` into the sprint branch.
Do not cherry-pick the hotfix commit into the sprint branch.**

A cherry-pick creates a second copy of the same change under a different
SHA. When `main` later reaches that sprint branch through the ordinary merge,
Git is asked to reconcile two commits that carry the same content but not the
same history — and the merge conflicts on the lines the hotfix touched, in the
middle of the sprint work. The conflict is at best a nuisance to resolve by
hand, and at worst it is resolved by taking the wrong side and losing the fix.

The ordering rule is therefore:

1. the hotfix lands on `main`;
2. the sprint branch is brought up to date by merging `main` into it, as one
   merge, at a point where the team is ready for it;
3. the sprint work continues.

The reconciliation pull request is `main` → the sprint branch. Its head is the
default branch, so it is a **synchronisation, not a change**, and Lab 07's
branch-name job does not run on it. The convention is about branches that carry
work; `main` is not a name anybody chose for a pull request, so the convention
has nothing to say about it. If that job is red on the reconciliation pull
request, it is judging the wrong population — scope the job, do not rename
anything.

## Known gaps

- **The bypass left no event.** On the Free plan there is no bypass-event
  endpoint, and the reconstruction is an inference from a missing review. A
  merge that was reviewed but merged with `--admin` looks identical to one that
  was not. On GHE the org audit log answers the question directly.
- **The shipped audit trail cannot name the merger.** `merged_by` is null in
  the list endpoint, so the script's "merged by" column is empty for every
  merge. It also does not read the deployment approvals. Both are Lab 12's
  work.
- **`delete_branch_on_merge` is off in this repository.** The hotfix branch
  survives its own merge, so there is time to cut the release afterwards — but
  the runbook in this lab assumed the setting was on, and it is not. Turn it
  on if you want the branch gone with the merge.
- **Nothing here checks this document.** The lab's verifier confirms the file
  exists and carries a provenance footer. It cannot tell whether the procedure
  above is the one you actually follow.

## Command reference

```bash
# the rulesets, and what each covers
gh api repos/lemonheadhs-emu/xghcollab/rulesets \
  --jq '.[] | {id, name, enforcement, refs: .conditions.ref_name.include}'

# who may bypass
gh api repos/lemonheadhs-emu/xghcollab/rulesets/29986441 --jq '.bypass_actors'

# merge as a bypass actor
GH_TOKEN="$(gh auth token --user lemonheadhs-mate)" \
  gh pr merge <n> --repo lemonheadhs-emu/xghcollab --merge --admin

# who merged a pull request, and who reviewed it
gh api repos/lemonheadhs-emu/xghcollab/pulls/<n> --jq '.merged_by.login'
gh api repos/lemonheadhs-emu/xghcollab/pulls/<n>/reviews --jq '.[] | "\(.user.login) \(.state)"'

# the reconstructed audit trail
bash curriculum/scripts/audit-trail.sh --since 90d

# cut a release from the hotfix branch
gh release create <tag> --target hotfix/tax-rounding --title "<tag>" --generate-notes

# let production accept the hotfix branch
gh api --method POST repos/lemonheadhs-emu/xghcollab/environments/production/deployment-branch-policies \
  -f name=hotfix/tax-rounding -f type=branch
```

<!-- produced-by: Lab 09 — hotfix-path -->
