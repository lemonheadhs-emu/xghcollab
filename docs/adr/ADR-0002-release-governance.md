# ADR-0002 — Release governance

- **Status:** Accepted
- **Date:** 2026-12-24
- **Lab:** Lab 12

## Context

Change arrives in this repository as a pull request into `main`, and `main` is
protected by two rulesets rather than by classic branch protection. Production
is behind a second gate, a required reviewer on an environment, that the merge
rules do not know about.

Audit time asks four questions: which pull requests touched `src/domain/` in
the last ninety days, who approved each; which merges bypassed a rule, and who
did it; which commits reached `main`; and which environment approval unblocked
each production deployment. The platform holds every answer, and none of them
is in one place.

Three properties of the API make the answers hard to collect, and each one
shaped what the audit script does:

- **The pull-request list endpoint returns `merged_by: null` for every merge.**
  Only the single-pull-request endpoint carries the name. So "who merged this"
  costs one call per pull request.
- **The ruleset list endpoint returns neither the rules nor the conditions.**
  Only the single-ruleset endpoint has them, so a ruleset cannot be asked what
  it requires until it has been read in full.
- **A deployment does not record its approver.** The approver lives on the
  workflow run, and the run is reachable only through the deployment status's
  `log_url`.

There is also no organization audit log on this plan, and no bypass-events
endpoint. A bypass is not an event anybody can subscribe to; it has to be
inferred from the merge that carries it.

## Decision

Change is controlled by two rulesets, by an ownership map, and by an
environment gate. The trail is reconstructed from the API by
`curriculum/scripts/audit-trail.sh`, and this record states the model and the
answers together, so that the two can be checked against each other.

### The rulesets

| Ruleset           | Applies to                 | Requires                                                                                                                      |
| ----------------- | -------------------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| `main-protection` | `main` (`~DEFAULT_BRANCH`) | 1 approving review · `verify (24)` · `verify (25)` · `pr-title` · a conventional-commit subject · no deletion · no force-push |
| `hotfix-track`    | `refs/heads/hotfix/**`     | no force-push                                                                                                                 |

**Rulesets have no priority.** Every applicable rule aggregates and the most
restrictive wins, so a ruleset that targets `hotfix/**` cannot relax anything
about `main`. A pull request into `main` is judged by `main-protection` in
full, whatever branch it came from and whatever else applies to it.

`hotfix-track` buys one thing: a hotfix branch cannot have its history
rewritten underneath a review. It says nothing about what may be merged into
`main`.

### Who may bypass

`main-protection` carries exactly one bypass actor: the **`team-core` team**,
in `pull_request` mode. It may merge a pull request without satisfying the
ruleset's requirements. Nobody else may — not even an administrator, because a
ruleset applies to administrators too. The admin override belongs to classic
branch protection, and `--admin` to `gh pr merge` only tells the CLI not to
refuse locally.

A short exemption list is the point. Emergency access that is recorded is
different from emergency access that is not.

### Who owns what

`.github/CODEOWNERS`, last matching pattern wins:

| Path              | Owner           |
| ----------------- | --------------- |
| `*`               | `team-platform` |
| `/src/domain/`    | `team-core`     |
| `/docs/runbooks/` | `team-platform` |
| `/curriculum/`    | `team-web`      |

The `codeowner-approval` job in CI enforces the ownership map. **It is not a
required status check**, and neither is `branch-name`: the ruleset requires
`verify (24)`, `verify (25)` and `pr-title`, and nothing else. Classic branch
protection on `main` requires one approving review and nothing more — no
code-owner review, no status checks, no push restrictions. So today the
ownership map decides who is _asked_, and the CI job is the only thing that
fails a pull request for an ownership reason. That is a gap, recorded here
rather than papered over.

### The production gate

A second gate sits after the merge, and the merge rules do not know about it.

| Environment  | Reviewers          | Branch policy       | Admin bypass |
| ------------ | ------------------ | ------------------- | ------------ |
| `staging`    | none               | protected branches  | yes          |
| `production` | `lemonheadhs-mate` | custom, `main` only | yes          |

A push to `main` cannot reach production: the deploy job carries
`if: github.event_name == 'workflow_dispatch' && inputs.target == 'production'`,
and staging listens to a trigger production refuses. `can_admins_bypass` is
true on both environments, so an administrator can ship to production without a
reviewer. That is the one hole in "production never ships without a human
saying yes", and it is on by default.

### The emergency path

1. Branch `hotfix/<ticket>-<slug>` off `main`.
2. Cut the release **before** merging, because merging can delete the branch
   and then there is nothing left to tag.
3. Merge as a bypass actor:

   ```bash
   GH_TOKEN="$(gh auth token --user "$TEACHME")" \
     gh pr merge <n> --repo "$REPO_SLUG" --merge --admin
   ```

4. Reconcile: the sprint branch does not have the fix, so `main` is merged
   into it **after** the sprint work lands. One merge, one set of conflicts —
   never a cherry-pick, which puts the same change on the branch twice under
   two different SHAs.

### The audit record

The last ninety days, from `curriculum/scripts/audit-trail.sh`.

#### Which pull requests touched `src/domain/`, and who approved each

Six. Four carried an approving review; two did not.

| PR  | Title                                    | Merged by          | Approving review   |
| --- | ---------------------------------------- | ------------------ | ------------------ |
| #26 | [Lab 04] Fix the tax rounding            | `lemonheadhs`      | **none**           |
| #27 | [Lab 04] docs: update to test pr         | `lemonheadhs-mate` | **none**           |
| #28 | [Lab 04] Feat/9 export report            | `lemonheadhs-mate` | `lemonheadhs-mate` |
| #30 | [Lab 06] feat: extend ci with more gates | `lemonheadhs`      | `lemonheadhs-mate` |
| #32 | [Lab 07] test auto request team review   | `lemonheadhs`      | `lemonheadhs-mate` |
| #37 | [Lab 09] hotfix branch merge             | `lemonheadhs-mate` | `lemonheadhs-mate` |

PR #27 is the one worth reading twice. It carries a `CHANGES_REQUESTED`
review from `lemonheadhs-mate` and two `COMMENTED` reviews — one of them the
approval that was never submitted — and it was merged by `lemonheadhs-mate`
with no approving review on it at all. A comment that reads like an approval
is not one, and the trail is what shows the difference.

PR #26 was merged by its own author, `lemonheadhs`, with no review.

#### Which merges bypassed a rule, and who did it

Seven merges carry no approving review. For each one, the ruleset that governs
it and the rule it skipped:

| PR  | Title                                          | Merged by          | Rules skipped                                                        |
| --- | ---------------------------------------------- | ------------------ | -------------------------------------------------------------------- |
| #1  | docs: design spec for the collaboration labs   | `lemonheadhs`      | `pull_request` · `required_status_checks` · `commit_message_pattern` |
| #2  | docs: implementation plan for the curriculum   | `lemonheadhs`      | `pull_request` · `required_status_checks` · `commit_message_pattern` |
| #8  | [Lab 00] least-privilege drill                 | `lemonheadhs-mate` | `pull_request` · `required_status_checks`                            |
| #10 | [Lab 01] Export order report as CSV            | `lemonheadhs`      | `pull_request` · `required_status_checks` · `commit_message_pattern` |
| #11 | [Lab 01] Give the export filter the loose type | `lemonheadhs`      | `pull_request` · `required_status_checks` · `commit_message_pattern` |
| #26 | [Lab 04] Fix the tax rounding                  | `lemonheadhs`      | `pull_request` · `required_status_checks` · `commit_message_pattern` |
| #27 | [Lab 04] docs: update to test pr               | `lemonheadhs-mate` | `pull_request` · `required_status_checks` · `commit_message_pattern` |

The rules named are the rules of `main-protection`, and the evidence for each
is in the script's output: `pull_request` because the ruleset requires one
approving review and the merge carries none; `required_status_checks` because
the named context is missing from the pull request's head commit;
`commit_message_pattern` because the merge subject does not match
`conventional-commits`.

Two details in that table are not noise. PR #8's subject — "chore: teammate
drill commit" — **does** match the conventional-commit pattern, and the
attribution says so rather than grouping it with the rest. And the missing
status contexts differ between the early merges and the late ones: PRs #1 and
#2 are missing `verify (24)`, `verify (25)` _and_ `pr-title`, because none of
those checks existed yet, while PR #26 and #27 are missing only the two
`verify` legs, because the matrix arrived later. A rule that did not exist
cannot have been broken.

Note also who merged these. Five of the seven were merged by `lemonheadhs`,
the author of the work; two by `lemonheadhs-mate`, who is a `team-core`
member and therefore the bypass actor. The list is short and every name on it
is checkable, which is the property that matters.

#### Which commits reached `main`, and which approval unblocked each production deployment

194 commits reached `main` in the window. Two deployments went to
`production`, and both were gated by the environment's reviewer:

| Deployment   | SHA        | Workflow run  | Decision                         |
| ------------ | ---------- | ------------- | -------------------------------- |
| `8746395747` | `ea0656a4` | `50961595154` | `approved` by `lemonheadhs-mate` |
| `8746649257` | `ea0656a4` | `50963630594` | `rejected` by `lemonheadhs-mate` |

The second is a deployment that was **rejected**, and it is still in the
history with a `failure` status. A red run and a failed deployment are what
"nobody shipped that" looks like, and the record of it is part of the trail.
The approval lives on the workflow run rather than on the deployment, and
`pending_deployments` is empty once the decision is made — so the trail has to
ask the run, or the answer is "nothing" when the truth is "somebody said no".

## Consequences

What this makes easy: every question the audit asks is a query against the
API, and it answers in about ninety seconds. "Who authorised this?" is a fact
with a name and a timestamp, not a question for the person who remembers. The
rules are named per rule rather than per incident, so "a rule was bypassed"
becomes "the `pull_request` rule of `main-protection` was bypassed, because it
requires one approving review and the merge carries none".

What this makes hard: the trail is a **reconstruction**, not a native log.
It infers a bypass from the absence of an approving review, which is the same
signal an `--admin` merge leaves — so a merge that was reviewed and then merged
with `--admin` looks identical to one that was never reviewed. There is no
bypass-events endpoint on this plan to tell them apart. And because the audit
log does not exist here, the trail says what was _merged_ and _deployed_, not
what was _read_: a pull request that was opened and abandoned leaves no trace
in this record at all.

What you now have to remember: that `merged_by` has to be fetched one pull
request at a time, and that the pull-request **list** endpoint will hand you
`null` for every merge and look like it is working. That the ruleset **list**
endpoint returns neither the rules nor the conditions, so a ruleset read from
the list alone cannot answer what it requires. That a deployment's approver is
two hops away, through a `log_url`. And that the ownership map is enforced by
a CI job which is **not** a required check — so a pull request can merge today
with the ownership map unsatisfied, and the only thing that would stop it is
the `codeowner-approval` job going red, which nobody waits for.

## Alternatives considered

**Classic branch protection alone.** It can express required reviews and
required status checks, and it is free on a public repository. It cannot
express "this exemption list, for this team, in this mode", and it cannot
express "no force-push on branches matching a pattern" without applying it to
every branch individually. Two mechanisms expressing one policy is worse than
one mechanism expressing two.

**The ruleset rule that requires a code-owner review.** It is the paid
variant, and this organization is on the Free plan, so it is unavailable. The
`codeowner-approval` CI job is the stand-in, and it is a weaker control than
the native rule: it can be bypassed by a merge that skips the required
checks, and it is not a required check at all. The gap is recorded in this
ADR rather than left implicit, because the alternative to recording it is
believing the map is enforced when it is not.

**A wider exemption list on `main-protection`.** An exemption list that
included administrators would make the ruleset bypassable in more cases. It
was not adopted, because a bypass list is a list of unaccountable actions and
the value of the emergency path is that it is short enough to audit.

**Relying on the organization audit log.** On GitHub Enterprise it exists, and
it answers "what did they push, merge or download" directly, including the
pushes that push protection refused. This organization is on the Free plan
and has none, so the reconstruction in `audit-trail.sh` is the hand-rolled
equivalent. That is itself the lesson: enterprises buy the platform feature to
get this reliably, and a hand-rolled trail is a thing that has to be kept
working.

**Recording no emergency path.** The hotfix path exists in practice whether or
not it is written down. Leaving it undocumented would make it informal, and an
informal emergency path is one nobody can reconstruct afterwards.

<!-- produced-by: Lab 12 — governance-drill -->
